# moon_collections 文档中心

> 文档驱动开发（Document-Driven Development）：**先写设计，再写代码，最后用测试与文档互相校验。**

本目录存放库的设计文档、架构决策记录（ADR）与维护手册。面向用户的使用说明仍以仓库根目录的
[`README.md`](../README.md) 为唯一入口，避免两处内容漂移。

## 目录结构

| 路径 | 类型 | 内容 |
|------|------|------|
| [`design/ADR-0001-sorted-set.md`](./design/ADR-0001-sorted-set.md) | ADR | SortedSet（第 13 种结构）的设计决策、API、复杂度与测试计划 |
| [`design/determinism-spec.md`](./design/determinism-spec.md) | 规范 | 确定性语义的形式化约定：什么被保证、什么不被保证、如何验证 |

## 文档规则

1. **ADR 先行**：任何新增公开包、变更公开 API 语义、调整确定性不变量的改动，先提交 ADR。
2. **一份事实，多处引用**：结构数量、测试数量等易漂移数字，以 `moon test` 与 `moon info` 的实际输出为准，README 中的数字必须在发版前重新核对。
3. **ADR 不删除**：决策被推翻时新增 ADR 并标注 `Supersedes`，保留历史。
4. **验收闭合**：每个 ADR 的「测试计划」必须能在 `moon test --target all` 中找到对应用例。
