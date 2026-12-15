# Wayfolio — Adventure 内容数量与关联约束规范

**文档名称：** Adventure 内容数量与关联约束规范  
**版本：** 1.0  
**状态：** 已确认业务规则  
**适用范围：** Adventure、Route、Waypoint、PointLeg、Clue、Condition、Note

---

## 1. 编写目的

本文档统一规定 Wayfolio 中 Adventure 内容树的数量上限和关联约束。

所有相关 Query 和 Mutation 的设计与实现必须遵循本文档。

后端必须负责执行这些约束，不能仅依赖前端限制。

## 2. 内容数量上限

| 数据对象          | 最大数量 | 约束范围       |
| ----------------- | -------: | -------------- |
| Route             |       10 | 每个 Adventure |
| Waypoint          |       20 | 每条 Route     |
| PointLeg          |       19 | 每条 Route     |
| Clue              |        5 | 每个 Waypoint  |
| LocationCondition |        1 | 每个 Clue      |
| PhotoCondition    |        1 | 每个 Clue      |
| QuestionCondition |        1 | 每个 Clue      |
| Note              |       10 | 每个 Adventure |

### 2.1 Route

- 一个 Adventure 最多包含 10 条 Route。
- Adventure 可以暂时不包含任何 Route。
- 不允许持久化空 Route。
- 创建 Route 时，必须同时创建至少两个 Waypoint。

### 2.2 Waypoint

- 一条 Route 最多包含 20 个 Waypoint。
- Waypoint 必须属于一条 Route。
- 同一 Route 内通过 `sortOrder` 确定地点顺序。

### 2.3 PointLeg

- PointLeg 只允许连接同一 Route 中相邻的两个 Waypoint。
- 起点和终点不能相同。
- 起点和终点必须属于 PointLeg 所属的 Route。
- 一条 Route 最多包含 19 条 PointLeg。
- 每个相邻 Waypoint 对之间最多存在一条 PointLeg。

### 2.4 Clue

- 一个 Waypoint 最多包含 5 个 Clue。
- Clue 必须关联一个 Waypoint。
- 同一 Waypoint 内通过 `sortOrder` 确定顺序。

### 2.5 Condition

每个 Clue 最多包含以下三种 Condition 各一个：

- LocationCondition：最多一个。
- PhotoCondition：最多一个。
- QuestionCondition：最多一个。

三种 Condition 可以同时存在，也可以只配置其中部分条件。

所有已配置 Condition 继续采用 AND 逻辑，全部通过后 Clue 才算完成。

Clue 的完成状态独立于 Route 和 Adventure 的完成状态。

### 2.6 Note

- 一个 Adventure 最多包含 10 条 Note。
- Note 必须关联一个 Adventure。
- 按 `sortOrder ASC` 排序。

## 3. 关联关系约束

内容树遵循以下结构：

Adventure

- Route
  - Waypoint
    - Clue
      - LocationCondition
      - PhotoCondition
      - QuestionCondition
  - PointLeg
- Note

所有子记录必须属于正确的父级。

不得通过客户端提交的关联 ID 绕过所有权和关联关系校验。

## 4. 后端执行要求

1. 所有数量上限必须在服务端执行。
2. 创建操作必须在事务中完成必要的数量检查与插入。
3. 涉及并发创建的操作必须采用一致的锁定或数据库约束策略。
4. 删除父级内容时，必须按已确认的级联及副本保护规则处理关联记录。
5. 更新 Waypoint 顺序时，必须重新验证 PointLeg 的相邻关系。
6. 克隆 Adventure 时，必须保证新副本符合全部数量及关联约束。

## 5. 数据库约束要求

- 三种 Condition 分别对 `clue_id` 建立唯一约束，保证每个 Clue 每种类型最多一个。
- Route、Waypoint、Clue、Note 等跨记录数量限制由后端事务逻辑执行。
- PointLeg 的同 Route 约束、相邻关系和起终点约束必须由后端校验，并在可行范围内增加数据库约束。

## 6. 查询接口要求

在业务数量上限得到后端强制保证的前提下，允许读取接口一次性返回完整关联集合。

所有 GraphQL 一对多关联字段应显式设置足以覆盖业务上限的 `limit`，避免 Data Connect 默认 100 条造成静默截断。

查询排序应尽可能使用稳定排序，例如 `sortOrder ASC, id ASC`。

## 7. 文档维护

后续新增或修改内容数量上限时，必须同步检查：

1. 本文档。
2. 对应的创建、删除和更新 Mutation。
3. 数据库唯一约束及其他相关约束。
4. 完整内容树 Query。
5. 对应的本地模拟器测试。

未经确认，不得擅自修改已确认的业务数量上限。
