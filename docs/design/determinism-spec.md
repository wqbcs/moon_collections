# 确定性规范（Determinism Spec）

> 状态：生效中 · 版本：v1.0 · 适用于 `wqbcs/moon_collections` v0.3.0 起

本文件是库的**契约**。README 讲"为什么"，这里讲"到底保证什么、如何验收"。

## 1. 术语

| 术语 | 定义 |
|------|------|
| 规范序（canonical order） | 结构对外暴露的唯一迭代顺序。`IndexMap`/`IndexSet` 为插入顺序；`SortedMap`/`SortedSet`/`CompactIntMap` 为键升序；`BitSet` 为位下标升序 |
| 指纹（fingerprint） | 对规范序逐元素做 FNV-1a 累积哈希得到的 `UInt64`，含位置下标 |
| 惰性缓存 | `fp_cache` + `fp_dirty`：任何写操作置脏，首次读时重算并缓存 |
| 逻辑等价 | 两个结构在规范序下逐元素相等（`ordered_eq`） |

## 2. 保证清单

| # | 保证 | 适用范围 |
|---|------|----------|
| G1 | 同一进程内，内容相同且规范序相同的两个结构，`fingerprint()` 相等 | 全部 12 个 `Deterministic` 实现 |
| G2 | 同一份程序在不同运行、不同后端（wasm / wasm-gc / js / native）下，`fingerprint()` 相等 | 同上（CI 四后端验证） |
| G3 | 写操作后指纹必然变化感知：下一次 `fingerprint()` 反映最新内容（不存在脏读） | 同上 |
| G4 | `ordered_eq()` 与 `fingerprint()` 对"规范序 + 内容"的判断一致 | 同上 |
| G5 | 集合类结构（`SortedSet`）的指纹与**插入顺序无关**，只与最终元素集合有关 | `SortedSet` |

## 3. 不保证（显式排除）

| # | 不保证 | 原因 |
|---|--------|------|
| N1 | 密码学强度 | FNV-1a 为快速非加密哈希，存在可构造碰撞 |
| N2 | 跨库/跨语言指纹一致 | 指纹是本库内部契约，不承诺与 Rust/Python 等实现对齐 |
| N3 | 默认值参与指纹 | `DefaultMap` 的默认值是不可比较的闭包，指纹只覆盖已存键值 |
| N4 | 无界内存安全 | `BitSet` 按需扩容，超大下标会分配对应内存 |

## 4. 验收方式

```bash
moon test --target all          # G1–G5 的全部断言
moon run cmd/main               # 跨后端演示（G2 的可执行证据）
```

任何破坏 G1–G5 的 PR 一律阻塞合并；新增结构必须同时补齐 `fingerprint` / `ordered_eq` 的对照测试。
