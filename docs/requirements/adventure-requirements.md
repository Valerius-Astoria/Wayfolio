# Wayfolio — Adventure 模块功能需求文档

**文档名称：** Adventure 模块需求  
**版本：** 1.2  
**状态：** 已确认需求  
**范围：** Adventure 管理、发布、克隆与进度跟踪

---

# 1. 模块概述

## 1.1 编写目的

本文档定义 Wayfolio 中 Adventure 模块的功能需求。

Adventure 模块负责冒险的创建、管理、发布、浏览和克隆，同时负责管理 Adventure 的整体进度。

本文档作为后续后端开发的业务需求依据。Query 和 Mutation 的设计必须以本文档中的需求为基础。

## 1.2 功能范围

Adventure 模块包含以下功能：

1. 创建 Adventure。
2. 查看我的 Adventure。
3. 查看 Adventure 详情。
4. 编辑 Adventure。
5. 删除 Adventure。
6. 发布 Adventure。
7. 将 Adventure 设为私有。
8. 浏览公开 Adventure。
9. 克隆 Adventure。
10. 开始 Adventure。
11. 自动完成 Adventure。
12. 查看 Adventure 进度。
13. 手动结束 Adventure。

## 1.3 相关数据模型

Adventure 模块涉及以下数据库表：

| 数据表                   | 主要职责                                                |
| ------------------------ | ------------------------------------------------------- |
| users                    | 存储用户资料信息                                        |
| adventures               | 存储 Adventure 的基本信息、所有权、公开状态、来源及进度 |
| routes                   | 存储 Adventure 下的路线                                 |
| route_waypoints          | 存储路线中的地点                                        |
| point_legs               | 存储地点之间的交通路段                                  |
| clues                    | 存储与路线地点关联的线索                                |
| clue_location_conditions | 存储位置验证条件                                        |
| clue_photo_conditions    | 存储照片验证条件                                        |
| clue_question_conditions | 存储问答验证条件                                        |
| notes                    | 存储 Adventure 下的笔记                                 |

Adventure 模块可能涉及多张关联数据表。业务操作必须保证相关数据的一致性。

---

# 2. 核心业务概念

## 2.1 Adventure 所有权

每个 Adventure 都有一个通过 `owner_id` 标识的所有者。

- 所有者是当前拥有和管理该 Adventure 的用户。
- 只有所有者可以编辑、删除、发布 Adventure 或修改其公开状态。
- 克隆 Adventure 后，新副本归执行克隆操作的用户所有。

## 2.2 原始创建者

`creator_id` 字段用于标识 Adventure 最初的创建者。

- 用户创建 Adventure 时，`creator_id` 设置为当前用户的 UID。
- 用户克隆 Adventure 时，`creator_id` 保留原始创建者的 UID。
- 克隆操作不会改变原始 Adventure 的创建者信息。

## 2.3 Adventure 公开状态

`visibility` 字段用于控制其他用户是否可以访问 Adventure。

| 枚举值  | 含义                             |
| ------- | -------------------------------- |
| PRIVATE | 只有所有者可以访问 Adventure     |
| PUBLIC  | 其他用户可以查看和克隆 Adventure |

发布 Adventure 或修改其公开状态不会转移所有权。

## 2.4 Adventure 进度状态

`progress_status` 字段表示 Adventure 的整体执行状态。

| 枚举值      | 含义                                    |
| ----------- | --------------------------------------- |
| NOT_STARTED | 尚未开始                                |
| IN_PROGRESS | 正在进行中                              |
| COMPLETED   | 所有 Route 均已完成                     |
| ENDED       | 所有者手动结束；不表示所有 Route 已完成 |

`ENDED` 与自动产生的 `COMPLETED` 是不同状态。本阶段不设计 Restart。

## 2.5 Route、Waypoint 与 Clue 的完成关系

完成状态遵循以下层级：

1. 用户在某个地点成功签到后，该 RouteWaypoint 即视为完成。
2. 一条 Route 下的所有 RouteWaypoint 均完成签到后，该 Route 才算完成。
3. 一个 Adventure 下的所有 Route 均完成后，该 Adventure 才算完成。
4. Clue 的完成状态独立计算，不影响 Route 或 Adventure 的完成状态。

Clue 属于可选挑战，不是完成 Adventure 的必要条件。

---

# 3. 功能性需求（Functional Requirements）

## 3.1 Adventure 创建与管理

### FR-ADV-001：创建 Adventure

**需求描述**

系统应允许通过身份验证的用户创建 Adventure。

**前置条件**

- 用户必须通过 Firebase Authentication 完成身份验证。
- `users` 表中必须存在与当前 Firebase UID 对应的 User 记录。

**业务规则**

1. 新创建的 Adventure 必须归当前登录用户所有。
2. `owner_id` 必须设置为当前用户的 UID。
3. `creator_id` 必须设置为当前用户的 UID。
4. `source_adventure_id` 必须设置为 NULL。
5. `visibility` 默认设置为 `PRIVATE`。
6. `progress_status` 默认设置为 `NOT_STARTED`。
7. `day_count` 必须在 1 到 7 之间。
8. `name` 去除首尾空格后不能为空，长度必须在 1 到 50 个字符之间。
9. `types` 至少包含一种合法的 Adventure 类型。
10. `brief` 为可选字段，最多允许 200 个字符。
11. `intro` 为可选字段，最多允许 2000 个字符。
12. `image` 为可选字段，允许为空。
13. 创建 Adventure 时不要求必须包含 Route。
14. 用户可以先创建 Adventure，再逐步添加和规划 Route。
15. 创建之前，系统必须验证所有必填字段及相关业务规则。
16. 创建操作必须在数据库事务中完成。
17. 第一版不增加创建幂等键。客户端应通过防止重复提交，避免因重复点击产生多个 Adventure。

**预期结果**

成功创建一个新的 Adventure，并将其关联到当前用户。新 Adventure 可以暂时不包含任何 Route 或 Note。

### FR-ADV-002：查看我的 Adventure

**需求描述**

系统应允许通过身份验证的用户分页查看当前归自己所有的 Adventure。

**前置条件**

- 用户必须通过 Firebase Authentication 完成身份验证。

**业务规则**

1. 只能返回 `owner_id` 与当前用户 UID 匹配的 Adventure。
2. 当前用户拥有的 PRIVATE 和 PUBLIC Adventure 都必须显示。
3. 返回的 Adventure 应包含其进度状态。
4. 用户克隆得到的 Adventure 也必须出现在当前用户的 Adventure 列表中。
5. 第一版只支持 `limit` 和 `offset` 分页，不提供筛选参数。
6. 默认 `limit` 为 20，默认 `offset` 为 0。
7. `limit` 必须在 1 到 50 之间。
8. `offset` 必须大于等于 0。
9. 按 `created_at DESC`、`id DESC` 排序，确保相同创建时间下仍具有稳定的排序结果。
10. 返回结果必须包含未分页的 Adventure 总数。
11. 列表查询只返回 Adventure 卡片所需的基本字段，不返回 Routes、RouteWaypoints、Clues、PointLegs 和 Notes 等关联内容。

**预期结果**

系统分页返回当前用户拥有的 Adventure，并提供未分页的总记录数。

### FR-ADV-003：查看 Adventure 详情

**需求描述**

当用户具有访问权限时，系统应允许其查看 Adventure 的详细信息。

**前置条件**

- Adventure 必须存在。
- 当前用户必须具有访问该 Adventure 的权限。

**业务规则**

1. 所有者可以查看 PRIVATE 和 PUBLIC Adventure。
2. 其他用户只能查看 PUBLIC Adventure。
3. Adventure 详情包括基本信息及其关联内容。
4. 关联内容包括 Routes、RouteWaypoints、PointLegs、Clues、ClueConditions 和 Notes。
5. 用户查看其他人的 PUBLIC Adventure 时，只能进行只读访问。
6. 查看 Adventure 不得修改其原始数据。
7. 如果 Adventure 尚未添加 Route，系统仍应允许查看其基本信息及其他已有内容。
8. Adventure 总览和 Route 详情应根据页面展示场景分别加载，避免不必要地获取完整内容树。
9. 公开详情不得返回不应向其他用户公开的个人执行进度及问答答案等信息。

**预期结果**

系统根据用户的访问权限和页面场景，返回 Adventure 的相应信息。

### FR-ADV-004：编辑 Adventure

**需求描述**

系统应允许 Adventure 的所有者修改其基本信息。

**前置条件**

- Adventure 必须存在。
- 当前用户必须是该 Adventure 的所有者。

**业务规则**

1. 只有所有者可以编辑 Adventure。
2. 其他用户查看 PUBLIC Adventure 时，只能进行只读访问。
3. 可编辑的信息包括名称、简介、详细介绍、类型、图片和天数。
4. `name` 去除首尾空格后必须为 1 到 50 个字符。
5. `types` 至少包含一种合法的 Adventure 类型。
6. 更新后的 `day_count` 必须保持在 1 到 7 之间。
7. `brief` 最多允许 200 个字符。
8. `intro` 最多允许 2000 个字符。
9. `brief`、`intro` 和 `image` 允许通过显式传入 NULL 清空原值。
10. 对于未提供的可选字段，系统必须保留数据库中的原值。
11. 必填字段不得通过传入 NULL 清空。
12. 不允许空更新。若客户端只提供 Adventure ID，而没有提供任何需要修改的字段，系统必须拒绝本次操作。
13. 修改 `day_count` 时，系统必须检查已有 Route 的 `day` 是否超出新的天数范围。如果存在越界 Route，必须拒绝修改，不得自动删除或调整已有 Route。
14. 修改成功后，必须更新 `updated_at`。
15. 编辑 Adventure 不得改变其所有权、原始创建者、来源关系、公开状态和进度状态。
16. 更新操作必须在数据库事务中完成。

**预期结果**

Adventure 信息成功更新。任何校验失败都不得造成部分字段被修改。

### FR-ADV-005：删除 Adventure

**需求描述**

系统应允许 Adventure 的所有者删除 Adventure。

**前置条件**

- Adventure 必须存在。
- 当前用户必须是该 Adventure 的所有者。

**业务规则**

1. 只有所有者可以删除 Adventure。
2. 前端必须在删除前要求用户进行二次确认。
3. 后端 `DeleteAdventure` 不需要接收额外的 `confirm` 参数。
4. PRIVATE 和 PUBLIC Adventure 均允许删除。
5. 不论 Adventure 当前处于 `NOT_STARTED`、`IN_PROGRESS`、`COMPLETED` 或 `ENDED` 状态，均允许删除。
6. 删除 Adventure 时，必须物理删除其依赖的数据，包括 Routes、RouteWaypoints、PointLegs、Clues、ClueLocationConditions、CluePhotoConditions、ClueQuestionConditions 和 Notes。
7. 删除操作必须在数据库事务中完成。
8. 删除失败时，整个操作必须回滚，不得留下部分删除的数据。
9. 删除原始 Adventure 不得导致其他用户拥有的克隆 Adventure 被删除。
10. 删除原始 Adventure 时，其克隆 Adventure 的 `source_adventure_id` 必须设置为 NULL。
11. 删除操作必须保证其他无关 Adventure 的数据完整性。
12. 删除操作必须先锁定目标 Adventure 主记录，再执行后续删除操作。
13. 删除操作必须与其他子资源写入操作遵循统一的父 Adventure 行锁协议。

**预期结果**

指定的 Adventure 及其依赖内容被物理删除。其他用户的克隆副本仍然保留，其 `source_adventure_id` 设置为 NULL。

---

## 3.2 Adventure 发布与分享

### FR-ADV-006：发布 Adventure

**需求描述**

系统应允许 Adventure 的所有者发布 Adventure。

**前置条件**

- Adventure 必须存在。
- 当前用户必须是该 Adventure 的所有者。

**业务规则**

1. 只有所有者可以发布 Adventure。
2. 发布操作将 `visibility` 从 `PRIVATE` 修改为 `PUBLIC`。
3. 其他用户可以查看已发布的 Adventure。
4. 其他用户可以克隆已发布的 Adventure。
5. 其他用户不能直接修改原始 Adventure。
6. 发布操作不会改变所有权或创建者信息。

**预期结果**

Adventure 成为公开可访问的内容。

### FR-ADV-007：将 Adventure 设为私有

**需求描述**

系统应允许所有者将已经公开的 Adventure 重新设置为私有。

**前置条件**

- Adventure 必须存在。
- Adventure 当前必须处于 PUBLIC 状态。
- 当前用户必须是该 Adventure 的所有者。

**业务规则**

1. 只有所有者可以修改公开状态。
2. 系统将 `visibility` 从 `PUBLIC` 修改为 `PRIVATE`。
3. 其他用户不再能够访问原始 Adventure。
4. 已经创建的克隆 Adventure 不受影响。
5. 修改公开状态不得删除已有的克隆 Adventure。

**预期结果**

Adventure 重新变为仅所有者可以访问的内容。

### FR-ADV-008：浏览公开 Adventure

**需求描述**

系统应允许用户浏览当前公开的 Adventure。

**前置条件**

- 被浏览的 Adventure 必须满足 `visibility = PUBLIC`。

**业务规则**

1. 只有 PUBLIC Adventure 可以出现在公开浏览结果中。
2. PRIVATE Adventure 不得暴露给其他用户。
3. 用户可以查看公开 Adventure 的基本信息。
4. 用户可以打开 PUBLIC Adventure 的详情。
5. 用户可以克隆 PUBLIC Adventure。
6. 浏览公开 Adventure 不会赋予用户编辑权限。
7. 公开浏览允许匿名用户访问。

**预期结果**

系统返回当前可以公开访问的 Adventure。

### FR-ADV-009：克隆 Adventure

**需求描述**

系统应允许用户将一个 PUBLIC Adventure 克隆为一份独立副本。

**前置条件**

- 原始 Adventure 必须存在。
- 原始 Adventure 必须处于 PUBLIC 状态。
- 用户必须通过身份验证。

**业务规则**

1. 用户可以克隆其他用户创建的 PUBLIC Adventure。
2. 用户也可以克隆自己创建的 PUBLIC Adventure。
3. 其他用户不能克隆 PRIVATE Adventure。
4. 新 Adventure 必须归执行克隆操作的用户所有。
5. 新 Adventure 的 `owner_id` 必须设置为当前用户的 UID。
6. 新 Adventure 的 `creator_id` 必须保留原始创建者的 UID。
7. 新 Adventure 的 `source_adventure_id` 必须关联原始 Adventure。
8. 新 Adventure 的 `visibility` 默认设置为 `PRIVATE`。
9. 新 Adventure 的 `progress_status` 默认设置为 `NOT_STARTED`。
10. 克隆操作必须复制完整的数据内容树。
11. 每条被复制的记录都必须生成新的 UUID。
12. 所有关联关系都必须使用新生成的 ID 重新建立。
13. 原始 Adventure 必须保持不变。
14. 原始 Adventure 和克隆副本在克隆完成后必须相互独立。
15. 后续修改任意一方，都不得影响另一方。
16. 克隆操作必须完整保留原始内容及其层级结构。

**需要克隆的数据**

- Adventure
- Routes
- RouteWaypoints
- PointLegs
- Clues
- ClueLocationConditions
- ClueQuestionConditions
- CluePhotoConditions
- Notes

**执行数据处理规则**

1. 克隆后的 Adventure 进度必须重置为 `NOT_STARTED`。
2. 所有 RouteWaypoint 的签到状态必须重置为未签到。
3. 签到时间、签到操作标识等执行记录不得复制。
4. Clue 及其 Condition 的完成状态必须重置。
5. 用户作答等个人执行数据不得复制。
6. Route 结构、地点信息、线索配置和 Notes 等内容必须保留。

**预期结果**

为当前用户创建一份完整、独立且处于 PRIVATE 状态的 Adventure 副本。

---

## 3.3 Adventure 进度管理

### FR-ADV-010：开始 Adventure

**需求描述**

系统应允许所有者通过主动操作开始 Adventure。

**前置条件**

- Adventure 必须存在。
- 当前用户必须是该 Adventure 的所有者。
- 当前进度状态必须为 `NOT_STARTED`。

**业务规则**

1. 开始 Adventure 必须由用户主动操作。
2. 用户必须点击「开始 Adventure」操作。
3. 仅仅打开 Adventure 不得自动开始。
4. 完成第一次地点签到不得自动开始 Adventure。
5. 开始操作成功后，`progress_status` 必须变为 `IN_PROGRESS`。
6. 只有所有者可以开始 Adventure。

**预期结果**

Adventure 进入 `IN_PROGRESS` 状态。

### FR-ADV-011：自动完成 Adventure

**需求描述**

当 Adventure 下的所有 Route 均完成时，系统应自动将 Adventure 标记为已完成。

**前置条件**

- Adventure 必须存在。
- Adventure 至少包含一条 Route。

**业务规则**

1. 只有所有 Route 均完成后，Adventure 才能完成。
2. 一条 Route 下的所有 RouteWaypoint 均成功签到后，该 Route 才算完成。
3. 不要求用户完成 Clue。
4. 未完成的 Clue 不得阻止 Route 完成。
5. 当所有 Route 均完成时，系统必须自动将 `progress_status` 更新为 `COMPLETED`。
6. 完成状态必须根据关联记录的实际完成状态确定。
7. 客户端不得任意将 Adventure 标记为已完成。
8. 如果 Adventure 没有任何 Route，则不得判定为已完成。

**预期结果**

当 Adventure 下至少存在一条 Route，且所有 Route 均完成时，Adventure 进入 `COMPLETED` 状态。

### FR-ADV-012：查看 Adventure 进度

**需求描述**

系统应允许具有 Adventure 访问权限的用户查看其整体进度。

**前置条件**

- Adventure 必须存在。
- 当前用户必须具有查看权限。

**业务规则**

1. 系统必须返回整体 `progress_status`。
2. 系统应提供已完成的 Route 数量。
3. 系统应提供 Route 总数量。
4. 系统可以提供额外的 Waypoint 和 Clue 进度信息。
5. Clue 完成统计必须独立于 Adventure 完成状态计算。
6. 如果 Adventure 尚未添加 Route，应显示尚未规划路线的状态，不得显示为已完成。
7. 公开访问者不得获取其他用户的个人执行进度。

**预期结果**

用户能够根据访问权限查看 Adventure 当前的整体进度。

### FR-ADV-013：手动结束 Adventure

**需求描述**

系统应允许所有者主动结束 Adventure，并将 `progress_status` 设置为 `ENDED`。

**业务规则**

1. 只有 Adventure 所有者可以执行手动 End。
2. 手动 End 不等于所有 Route 已完成，也不得写成 `COMPLETED`。
3. 本阶段不设计 Restart，也不通过 Restart 清除签到进度。

**待后续接口设计确认**

`ENDED` 可从哪些状态进入，以及处于 `ENDED` 后若 Route 签到或结构发生变化，如何与自动 `COMPLETED` 状态协调。不得在 Mutation 中自行假定这些转换规则。

---

# 4. 跨模块业务规则

以下规则适用于 Adventure 模块中的多个业务操作。

## 4.1 所有权与权限

| 操作                   | 所有者 | 其他用户                    |
| ---------------------- | ------ | --------------------------- |
| 查看 PRIVATE Adventure | 允许   | 拒绝                        |
| 查看 PUBLIC Adventure  | 允许   | 允许                        |
| 编辑 Adventure         | 允许   | 拒绝                        |
| 删除 Adventure         | 允许   | 拒绝                        |
| 发布 Adventure         | 允许   | 拒绝                        |
| 修改公开状态           | 允许   | 拒绝                        |
| 克隆 PUBLIC Adventure  | 允许   | 允许                        |
| 开始 Adventure         | 允许   | 拒绝                        |
| 手动 End Adventure     | 允许   | 拒绝                        |
| 查看进度               | 允许   | 仅允许访问 PUBLIC Adventure |

所有权和权限检查必须在服务端执行。

不能信任客户端自行判断所有权或决定是否允许执行受保护的操作。

## 4.2 Adventure 创建默认值

| 字段                | 创建规则                         |
| ------------------- | -------------------------------- |
| id                  | 自动生成 UUID                    |
| owner_id            | 当前经过身份验证的用户 UID       |
| creator_id          | 当前经过身份验证的用户 UID       |
| visibility          | PRIVATE                          |
| progress_status     | NOT_STARTED                      |
| day_count           | 1 到 7 之间的整数                |
| source_adventure_id | 原始创建的 Adventure 设置为 NULL |

Adventure 创建时不要求必须包含 Route。用户可以先创建 Adventure，再逐步添加 Route。

创建 Adventure 前必须检查 `users` 表中是否存在与当前 UID 对应的 User 记录。

## 4.3 克隆规则

克隆后的 Adventure 必须是完整且独立的副本。

克隆过程必须：

- 为所有复制的记录生成新的 ID。
- 保留原始创建者信息。
- 将所有权分配给当前用户。
- 将公开状态设置为 PRIVATE。
- 将进度设置为 NOT_STARTED。
- 重置所有个人执行进度和签到记录。
- 使用新 ID 重新建立所有关联关系。
- 保留原始 Adventure。

## 4.4 删除规则

删除 Adventure 时，必须物理清理其依赖的全部内容。

删除范围包括：

- Routes
- RouteWaypoints
- PointLegs
- Clues
- ClueLocationConditions
- CluePhotoConditions
- ClueQuestionConditions
- Notes

删除操作必须遵循以下规则：

1. 只有所有者可以删除 Adventure。
2. PUBLIC 和 PRIVATE Adventure 均允许删除。
3. 所有进度状态均允许删除。
4. 前端负责二次确认，后端不接收额外的确认参数。
5. 删除必须在事务中完成。
6. 删除原始 Adventure 不得删除其他用户拥有的克隆副本。
7. `source_adventure_id` 关系必须支持 `ON DELETE SET NULL`。
8. 删除原始 Adventure 后，相关克隆副本的 `source_adventure_id` 必须自动设置为 NULL。

## 4.5 进度规则

进度判定遵循以下层级：

1. RouteWaypoint 是否完成取决于是否成功签到。
2. Route 是否完成取决于其下所有 RouteWaypoint 是否完成签到。
3. Adventure 的 `COMPLETED` 状态取决于其下所有 Route 是否完成；`ENDED` 表示所有者手动结束。
4. Clue 完成状态独立计算，属于可选任务。

没有 Route 的 Adventure 不得被判定为已完成。

## 4.6 关联数据数量约束

为保证 Adventure 内容规模合理，并使详情查询能够在确定的范围内返回完整数据，Adventure 及其关联内容必须遵守以下数量约束：

| 关联数据           | 最大数量 | 约束范围           |
| ------------------ | -------: | ------------------ |
| Route              |       10 | 每个 Adventure     |
| RouteWaypoint      |       20 | 每条 Route         |
| Clue               |        5 | 每个 RouteWaypoint |
| PointLeg           |       19 | 每条 Route         |
| Location Condition |        1 | 每个 Clue          |
| Photo Condition    |        1 | 每个 Clue          |
| Question Condition |        1 | 每个 Clue          |
| Note               |       10 | 每个 Adventure     |

其他规则：

1. Adventure 可以暂时不包含 Route。
2. 新增 Route 时必须遵守 Route 数量上限。
3. Route 必须至少包含两个 Waypoint。
4. 新增 Waypoint 时必须遵守每条 Route 的数量上限。
5. PointLeg 只允许连接同一 Route 中相邻的两个 Waypoint。
6. Condition 每种类型最多只能存在一条。
7. 超出数量上限的创建操作必须被拒绝。
8. 数量检查必须由服务端执行，不能只依赖前端限制。

---

# 5. 非功能性需求（Non-functional Requirements）

以下非功能性需求适用于 Adventure 模块。

| 编号        | 类别       | 需求描述                                                                                                        |
| ----------- | ---------- | --------------------------------------------------------------------------------------------------------------- |
| NFR-ADV-001 | 安全性     | 所有需要身份验证的操作都必须验证 Firebase Authentication 身份。                                                 |
| NFR-ADV-002 | 安全性     | 所有权检查必须在服务端执行。                                                                                    |
| NFR-ADV-003 | 安全性     | PRIVATE Adventure 不得被未经授权的用户访问。                                                                    |
| NFR-ADV-004 | 安全性     | 公开读取权限不得赋予用户修改权限。                                                                              |
| NFR-ADV-005 | 数据一致性 | 克隆 Adventure 必须保留完整的内容层级和关联关系。                                                               |
| NFR-ADV-006 | 数据一致性 | 删除原始 Adventure 不得删除独立存在的克隆副本。                                                                 |
| NFR-ADV-007 | 数据一致性 | Adventure 完成状态必须反映其 Route 的实际完成状态。                                                             |
| NFR-ADV-008 | 可靠性     | 重要操作，尤其是克隆和删除操作，发生失败时不得留下不完整的数据。                                                |
| NFR-ADV-009 | 可靠性     | 第一版 CreateAdventure 不使用幂等键，客户端必须防止重复提交。其他状态转换操作必须拒绝不符合当前状态的重复操作。 |
| NFR-ADV-010 | 性能       | Adventure 列表查询必须支持分页。                                                                                |
| NFR-ADV-011 | 性能       | Adventure 详情查询应避免获取不必要的数据。                                                                      |
| NFR-ADV-012 | 可维护性   | 业务规则和权限检查应在服务端统一实现。                                                                          |
| NFR-ADV-013 | 并发控制   | Adventure 删除与其子资源写入必须遵循统一的父 Adventure 行锁协议。                                               |
| NFR-ADV-014 | 数据一致性 | 子资源新增、修改和删除操作必须在事务中先锁定所属 Adventure 主记录，再执行后续操作。                             |
| NFR-ADV-015 | 数据一致性 | Adventure 删除与并发子资源写入不得产生孤儿记录或部分提交。                                                      |

这些需求定义了初期的质量要求。具体的响应延迟、吞吐量和可用性指标，可以在实现和测试后进一步确定。

---

# 6. 业务状态转换

## 6.1 公开状态转换

| 当前状态 | 触发操作 | 新状态  |
| -------- | -------- | ------- |
| PRIVATE  | 发布     | PUBLIC  |
| PUBLIC   | 设为私有 | PRIVATE |

只有 Adventure 的所有者可以执行上述状态转换。

重复执行相同的状态转换必须返回明确的状态冲突错误，不得将其视为成功的状态更新。

## 6.2 进度状态转换

| 当前状态    | 触发条件                 | 新状态      |
| ----------- | ------------------------ | ----------- |
| NOT_STARTED | 所有者主动开始 Adventure | IN_PROGRESS |
| IN_PROGRESS | 所有 Route 均完成        | COMPLETED   |

**进度规则：**

1. 打开 Adventure 不会改变其进度状态。
2. 第一次地点签到不会自动开始 Adventure。
3. 用户必须主动开始 Adventure，进度才变为 `IN_PROGRESS`。
4. 用户可以同时开始多个 Adventure，各 Adventure 的进度独立管理。
5. 用户暂时中断或切换到其他 Adventure，不会改变当前 Adventure 的进度状态。
6. 用户重新进入尚未完成的 Adventure 时，保留原有进度，无需重新开始。
7. 所有 Route 均完成后，Adventure 自动变为 `COMPLETED`。
8. 本阶段不设计手动 End、Abandon 或 Restart 操作。

**补充说明：**

`IN_PROGRESS` 表示用户已经开始但尚未完成 Adventure，不代表用户当前正在实际执行该 Adventure。暂时中断不会产生新的进度状态。

## 6.3 完成状态依赖关系

```text
RouteWaypoint 完成签到
        |
        v
一条 Route 下的所有 RouteWaypoint 均完成签到
        |
        v
Route 完成
        |
        v
一个 Adventure 下的所有 Route 均完成
        |
        v
Adventure.progress_status = COMPLETED
```

Clue 的完成状态独立于上述流程。

---

# 7. 技术约束与实现注意事项

后续后端实现必须考虑以下约束：

1. 后端必须使用经过身份验证的当前用户 UID，而不能信任客户端传入的 owner ID。
2. 创建 Adventure 时，不要求同时创建 Route。Route 可以在 Adventure 创建后单独添加。
3. 创建 Adventure 前，必须检查 `users` 表中存在与当前 UID 对应的 User 记录。
4. 创建和更新 Adventure 时，必须执行名称、简介、详细介绍、类型及天数的业务校验。
5. CreateAdventure 第一版不使用幂等键，前端应防止重复提交。
6. 克隆 Adventure 时，必须复制完整的数据内容树，并重新建立所有关联关系。
7. 克隆过程应保证事务一致性。克隆失败后不得留下不完整的副本。
8. 删除 Adventure 时必须保留已经独立存在的克隆 Adventure。
9. 进度状态必须与 Route 的实际完成状态保持一致。
10. 所有涉及多条关联记录的操作，都必须考虑事务边界。
11. 后端必须独立执行访问控制，不能只依赖前端的可见性控制。
12. Query 和 Mutation 必须根据业务需求设计，而不是简单地根据数据库表自动生成。
13. 后续 Mutation 必须验证手动 End 的所有者身份；Schema 枚举本身不能限制状态转换，也不能按 Route 签到结果自动维护 COMPLETED。
14. 后续创建和克隆 Mutation 必须从已验证身份确定 `owner_id`，正确设置或保留 `creator_id`、`source_adventure_id`；读取与修改操作必须按 `visibility` 和所有权校验权限。

## 7.1 统一父 Adventure 行锁协议

为了防止 Adventure 删除与子资源写入并发执行时产生数据不一致，所有涉及 Adventure 内容树的写入操作必须遵循统一的父记录行锁协议。

**统一执行流程：**

1. 开启数据库事务。
2. 根据子资源 ID 或 Adventure ID 定位所属 Adventure。
3. 使用 `SELECT ... FOR UPDATE` 锁定所属 Adventure 主记录。
4. 验证 Adventure 是否存在，以及当前用户是否具有操作权限。
5. 验证相关业务约束。
6. 执行子资源新增、修改或删除操作。
7. 提交事务。

**适用范围：**

- CreateRoute、UpdateRoute、DeleteRoute。
- CreateWaypoint、UpdateWaypoint、DeleteWaypoint。
- CreateClue、UpdateClue、DeleteClue。
- CreatePointLeg、UpdatePointLeg、DeletePointLeg。
- CreateNote、UpdateNote、DeleteNote。
- 其他会改变 Adventure 内容树的 Mutation。

**DeleteAdventure 的特殊要求：**

1. 开启数据库事务。
2. 锁定目标 Adventure 主记录。
3. 验证当前用户是所有者。
4. 执行完整内容树删除。
5. 保留其他用户的克隆副本，并将其 `source_adventure_id` 设置为 NULL。
6. 提交事务。

**并发控制规则：**

- 所有子资源写入操作必须与 DeleteAdventure 使用相同的父 Adventure 行锁。
- 如果删除操作先获得锁，后续子资源写入必须等待。删除提交后，写入操作必须重新检查 Adventure 是否存在，并拒绝操作。
- 如果子资源写入先获得锁，删除操作必须等待。写入提交后，删除操作再继续执行。
- 父记录锁定、权限检查和实际数据操作必须处于同一事务中。
- 涉及多个 Adventure 的操作必须按照一致的顺序获取锁，以降低死锁风险。

上述规则是后续 Route、Waypoint、Clue、PointLeg 和 Note 模块设计及实现必须遵守的约束。

## 7.2 数据库外键与删除策略

删除 Adventure 及其关联内容时，应根据实际关联关系配置 PostgreSQL 外键删除策略。

1. Adventure 与其直接依赖的 Routes、Notes 等记录，应根据业务要求配置级联删除。
2. Route 与 RouteWaypoint、PointLeg 的依赖关系，应支持父 Route 删除时清理相关子记录。
3. RouteWaypoint 与 Clue 的依赖关系，应支持父 Waypoint 删除时清理相关 Clue。
4. Clue 与三种 Condition 的依赖关系，应支持父 Clue 删除时清理相关 Condition。
5. Adventure 的 `source_adventure_id` 外键必须使用 `ON DELETE SET NULL`，避免删除原始 Adventure 时级联删除克隆副本。
6. 外键策略必须与实际 Schema 保持一致，不能仅依赖 Mutation 中的业务代码维护关联关系。

本文档不规定具体 SQL 实现方式。实际实现时，应核对 Schema 中的外键约束及 Data Connect 支持的事务行为。

---

# 8. 不在本模块范围内的功能

以下功能属于 Wayfolio 的其他模块，不在本文档中详细规定：

- Route 的详细创建与编辑。
- RouteWaypoint 的管理和签到验证。
- PointLeg 交通方式管理。
- Clue 的创建和验证。
- Notes 管理。
- 用户资料管理。
- 用户账号注销与匿名化。
- 图片相似度计算。
- GPS 位置验证。

这些功能可能被 Adventure 模块中的业务操作调用，但需要单独编写对应的功能需求文档。

---

# 9. 文档状态

本文档记录了 Adventure 模块目前已经确认的功能需求及跨模块业务约束。

**当前版本：1.2**

本版本重点固定了以下内容：

1. Adventure 第一阶段四个接口的基础业务规则。
2. Adventure 创建、更新及删除的字段和权限约束。
3. Adventure 列表查询的分页及排序规则。
4. Adventure 删除与克隆副本之间的关系处理。
5. Adventure 关联内容的数量上限。
6. Adventure 删除与子资源写入的统一并发控制规则。
7. Adventure 的事务及数据一致性要求。

本文档将作为后续 API 设计和后端实现的业务需求基准。

任何业务规则发生变化时，都应先更新本文档，再修改对应的后端实现。
