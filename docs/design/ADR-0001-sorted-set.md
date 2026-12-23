# ADR-0001：新增 SortedSet（第 13 种结构）

- **状态**：已接受（Accepted）
- **日期**：2026-12-22
- **决策**：新增 `sortedset` 包，提供按键升序排列的集合 `SortedSet[K]`；同步补齐根包工厂函数与 `convert` 双向转换
- **影响版本**：v0.3.0（新增能力，无破坏性变更）

---

## 1. 背景

现有 12 种结构中存在一处明显的对称性缺口：

| 语义 | 保序（插入序） | 有序（键序） |
|------|:--------------:|:------------:|
| Map | `IndexMap` | `SortedMap` |
| Set | `IndexSet` | **缺失** |

`SortedMap` 已经提供二分查找、`floor`/`ceil`/`range` 与 `merge`，但用户若只需要"有序键集合"，目前只能：

1. 用 `SortedMap[K, Unit]` 手工包一层 —— 语义泄漏（`Unit` 噪音）、集合代数（交/并/差）需要自己写；
2. 用 `IndexSet` 再每次排序 —— O(n log n) 变为常态，且丢失 `floor`/`ceil` 能力。

C++ `std::set`、Rust `BTreeSet`、Java `TreeSet`、Go（第三方）都把有序集合作为基础容器。缺少 `SortedSet` 会让"12 种结构"的全家桶在集合一侧不闭环，也是评审最容易指出的 API 不完整点。

## 2. 目标与非目标

**目标**

- 提供 O(log n) 的插入/删除/查找，O(log n + k) 的区间查询。
- 提供完整集合代数：`union` / `intersect` / `difference` / `symmetric_difference` / 子集判断。
- 复用现有确定性框架：`Collection` + `Deterministic`，指纹惰性缓存。
- 语义与 `SortedMap`、`IndexSet` 保持一致（无 panic、`Option` 返回、默认无隐藏分配）。

**非目标**

- 不实现平衡树（AVL/红黑）。当前 `SortedMap` 采用有序数组 + 二分，插入 O(n) 位移；`SortedSet` 与其保持同一实现策略，换取实现简单、缓存友好与零额外指针。**性能取舍在本 ADR 第 7 节显式记录。**
- 不提供 `SortedMultiSet`（允许重复元素）——需求未验证，避免过度设计。
- 不改变 `IndexSet` 的插入序语义。

## 3. 数据模型与不变量

```moonbit
pub struct SortedSet[K] {
  mut keys : Array[K]   // 严格升序，无重复
  mut fp_cache : UInt64
  mut fp_dirty : Bool
}
```

不变量（whitebox 测试逐条覆盖）：

| # | 不变量 |
|---|--------|
| I1 | `keys` 严格升序：`keys[i].compare(keys[i+1]) < 0` |
| I2 | 无重复：`contains(k)` 为真当且仅当存在且仅存在一个 `k` |
| I3 | `len() == keys.length()`，`is_empty()` 与 `len()==0` 等价 |
| I4 | 任何写操作（insert/remove/pop/clear/retain/filter 结果构造）后 `fp_dirty == true` |
| I5 | 空集合上所有查询返回 `None` / `false` / `[]`，不越界、不 trap |
| I6 | 集合代数结果仍满足 I1–I3 |

## 4. 确定性语义（本 ADR 的关键决策）

`SortedSet` 的**规范序 = 键升序**，因此：

> **两个内容相同的 `SortedSet`，无论插入顺序如何，指纹必然相同。**

这与 `IndexSet`（指纹随插入顺序变化）形成互补：

| 结构 | 规范序 | 指纹对插入顺序 |
|------|--------|:--------------:|
| `IndexSet` | 插入序 | 敏感（不同顺序 → 不同指纹） |
| `SortedSet` | 键升序 | **不敏感**（同集合 → 同指纹） |

这一性质让 `SortedSet` 可直接用于"集合内容寻址"：跨节点、跨进程只需交换指纹即可判断集合是否一致，无需约定插入顺序。指纹计算为：

```
h = FNV_OFFSET_BASIS
for i, k in keys: h = fnv1a_hash_int(i, h); h = fnv1a_hash_int(k.hash(), h)
```

含位置下标 `i`，避免 `["ab","c"]` 与 `["a","bc"]` 之类的拼接歧义。

> **排序语义由 `K: Compare` 决定。** 本库不内置字符串"字母序"：MoonBit 标准库的 `String` 实现为
> shortlex 序（先比长度，再比码元），`SortedSet` 与 `SortedMap` 全部遵循同一个 `Compare` 实例，
> 保证两个有序结构的行为一致。需要字典序时应传入自定义的 key 包装类型。

## 5. API 设计

| 分类 | 方法 | 复杂度 | 说明 |
|------|------|:------:|------|
| 构造 | `new()` | O(1) | 空集合 |
| | `from_array(arr)` | O(n log n) | 排序 + 去重 |
| | `from_sorted_array(arr)` | O(n)（回退时 O(n log n)） | 校验已升序去重；不合规时回退 `from_array` |
| | `clone()` | O(n) | 深拷贝，含指纹缓存状态 |
| 查询 | `len()` / `is_empty()` | O(1) | |
| | `contains(k)` | O(log n) | |
| | `first()` / `last()` | O(1) | `K?` |
| | `get_index(i)` | O(1) | `K?`，越界返回 `None` |
| | `get_index_of(k)` | O(log n) | `Int?` |
| | `floor(k)` / `ceil(k)` | O(log n) | 最大 ≤ k / 最小 ≥ k |
| 修改 | `insert(k)` | O(n) | 返回是否新增 |
| | `remove(k)` | O(n) | 返回是否存在 |
| | `pop_first()` / `pop_last()` | O(n) / O(1) | `K?` |
| | `clear()` | O(1) | |
| | `retain(pred)` | O(n) | 原地过滤 |
| 集合代数 | `union(other)` | O(n+m) | 双指针归并 |
| | `intersect(other)` | O(n+m) | |
| | `difference(other)` | O(n+m) | self − other |
| | `symmetric_difference(other)` | O(n+m) | |
| | `is_subset` / `is_superset` / `is_disjoint` | O(n+m) | 短路 |
| 转换 | `filter(pred)` | O(n) | 返回新集合 |
| | `iter()` / `rev_iter()` | O(1) 起 | 升序 / 降序 |
| | `each(f)` | O(n) | |
| | `to_array()` / `keys_array()` | O(n) | 升序数组 |
| 确定性 | `fingerprint()` | O(n) 首次 / O(1) 缓存 | |
| | `ordered_eq(other)` | O(n) | 逐元素短路 |

`insert`/`remove` 为 O(n) 是数组存储的固有代价，与 `SortedMap.insert` 一致；查询路径全部 O(log n)，这是本结构的主战场。

## 6. 算法要点

- **二分查找**返回编码：命中返回下标；未命中返回 `-(插入点 + 1)`。与 `SortedMap` 完全一致，便于复用测试心智模型。
- **集合代数**：两侧均为升序数组，使用双指针一次归并；`is_disjoint` 一旦发现相等立即返回。
- **`from_array`**：先 `sort_by(compare)`，再单遍扫描去重（`compare == 0` 跳过），复杂度 O(n log n)，避免逐元素 `insert` 的 O(n²)。
- **指纹**：惰性缓存 + 脏位，写路径统一置脏，与其余 11 个结构一致。

## 7. 备选方案与被否原因

| 方案 | 优点 | 否因 |
|------|------|------|
| A. 包装 `SortedMap[K, Unit]` | 代码量最少 | 集合代数仍需另写；`Unit` 泄漏到 Debug 输出；指纹含 `Unit.hash()` 噪音，语义不干净 |
| B. 平衡树（AVL/红黑） | 插入 O(log n) | 实现与测试成本高，与 `SortedMap` 策略分裂；当前场景 n 较小，O(n) 位移可接受；后续可作为 v0.4 独立 ADR |
| C. 基于 `Array[K]`（**采纳**） | 与 `SortedMap` 同构、缓存友好、实现可审计 | 插入 O(n)（已记录于非目标） |

## 8. 兼容性

- 新增独立包 `wqbcs/moon_collections/sortedset`，不改动任何既有公开签名。
- 根包新增 `new_sorted_set()`、`to_sorted_set()`、`to_index_set()`。
- `convert` 新增 `IndexSet ↔ SortedSet` 双向转换；`convert` 仍为叶包，无循环依赖。
- 版本号 `0.2.4 → 0.3.0`（minor：新增能力）。

## 9. 测试计划（验收标准）

| 组 | 用例 |
|----|------|
| T1 构造 | `new`、`from_array` 排序去重、`from_sorted_array`、`clone` 独立性 |
| T2 增删查 | insert 新增/重复、remove 命中/未命中、contains、len 一致性 |
| T3 边界 | 空集合 first/last/floor/ceil/pop；越界 get_index；单元素 |
| T4 有序查询 | floor/ceil 五种位置（空、低于最小、命中、区间中、高于最大）、range 闭区间与 `from > to` |
| T5 集合代数 | union/intersect/difference/symmetric_difference（空集、子集、相交、互斥）、subset/superset/disjoint |
| T6 迭代 | iter 升序、rev_iter 降序、each 次数、to_array 快照 |
| T7 确定性 | 不同插入顺序 → 相同指纹；内容不同 → 不同指纹；写后缓存失效；`ordered_eq` 与指纹一致 |
| T8 转换 | `IndexSet → SortedSet → IndexSet` 内容守恒、排序生效 |
| T9 不变量 | whitebox：随机 500 次操作后 I1–I3 仍成立；集合代数结果仍有序 |
| T10 规模 | 1000 元素插入/查询/遍历正确 |

全部用例需在 `wasm`、`wasm-gc`、`js`、`native` 四后端通过，且 `moon check --deny-warn` 零警告。
