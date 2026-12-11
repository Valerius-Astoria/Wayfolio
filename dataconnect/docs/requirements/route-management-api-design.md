# Wayfolio 第三阶段：Route 管理接口设计

## 1. 设计范围与业务背景

### 1.1 本次设计范围

本文设计以下四个 GraphQL Mutation：

1. `CreateRoute`
2. `UpdateRoute`
3. `DeleteRoute`
4. `ReorderRoutes`

本阶段只负责 Route 的创建、修改、删除和排序，不实施 GraphQL、Schema 迁移或前端代码修改。

设计依据：

- 当前后端 `schema.gql`
- 当前后端 `mutations.gql`
- 前端 SwiftData `Route.swift`
- 前端 SwiftData `Adventure.swift`
- 前端 Route 编辑及 Adventure 详情页面
- 已确认的 Wayfolio 数据模型和业务规则

### 1.2 Wayfolio 全局产品规则

以下规则适用于所有 Adventure 内容管理接口：

1. 一个 Adventure 只能由其所有者修改。
2. 不支持多个用户共同编辑同一个 Adventure。
3. 不允许同一用户同时在多个设备登录。
4. 公开 Adventure 对其他用户只读。
5. 用户必须先克隆公开 Adventure，才能编辑自己的独立副本。
6. 克隆后的 Adventure 具有独立的 owner_id 和内容树，修改副本不影响原始 Adventure。
7. 不设计实时协同编辑功能。

所有写接口都必须验证 Adventure 的所有权。

数据库事务和父 Adventure 行锁仍然需要保留，用于保证关联数据操作的一致性。

本阶段不引入 `routeOrderVersion`，不增加专门的排序版本字段。

前端应保证同一个 Adventure 的排序保存请求串行执行，避免重复提交和旧请求覆盖新请求。

### 1.3 Route 的基本业务规则

Route 是 Adventure 的直接子资源。

一个 Adventure 可以包含多个 Route。

Route 通过 `day` 表示所属天数，通过 `sortOrder` 表示同一天内的显示顺序。

已经确认：

- 每个 Adventure 最多允许 10 个 Route。
- 允许创建暂时没有 Waypoint 的空 Route。
- 同一天内 Route 的 sortOrder 从 0 开始，连续且唯一。
- Route 可以在同一天内拖动调整顺序。
- Route 可以跨 Day 拖动到目标 Day 的任意位置。
- 删除 Route 后，其下级内容永久删除。
- 修改 Route 的基本信息不会改变其下属 Waypoint 和 PointLeg。

旧需求文档中关于不允许持久化空 Route、创建时至少需要两个 Waypoint 的限制，以本次确认的业务规则为准。

---

## 2. Route 数据模型与 Schema 差异

### 2.1 Route 字段

| 字段                 | 业务规则                 |
| -------------------- | ------------------------ |
| id                   | UUID，服务端生成         |
| adventureId          | 必填，关联所属 Adventure |
| name                 | 必填，最大长度 50        |
| brief                | 可选，最大长度 200       |
| intro                | 可选，最大长度 2000      |
| day                  | 必填，所属天数           |
| sortOrder            | 服务端维护，同一天内唯一 |
| defaultTransportType | 默认交通方式             |
| createdAt            | 服务端生成               |
| updatedAt            | 服务端维护               |

### 2.2 字段约束

- `name` 不能为空白字符，保存前进行首尾空白修剪。
- `brief` 和 `intro` 允许 NULL。
- `day` 必须处于所属 Adventure 的 `1...dayCount` 范围内。
- `sortOrder` 不允许客户端通过普通修改接口直接设置。
- `defaultTransportType` 使用现有 TransportType Enum。
- 客户端不能修改 Route 的 ID、Adventure 归属和服务端时间字段。

### 2.3 当前 Schema 差异

| 字段                 | 当前情况           | 建议调整                 |
| -------------------- | ------------------ | ------------------------ |
| id                   | UUID，无默认值     | 服务端生成 UUID          |
| adventureId          | UUID 外键          | 保留                     |
| name                 | String，无长度限制 | 调整为 varchar(50)       |
| brief                | String，当前不可空 | 调整为可空 varchar(200)  |
| intro                | String，当前不可空 | 调整为可空 varchar(2000) |
| day                  | Int                | 保留                     |
| sortOrder            | Int，联合唯一约束  | 保留                     |
| defaultTransportType | TransportType      | 保留                     |
| createdAt            | 当前缺失           | 建议新增                 |
| updatedAt            | 当前缺失           | 建议新增                 |

时间字段建议使用 Timestamp，创建和更新时间由服务端维护。

Schema 变更只作为设计建议，本次不直接修改。

### 2.4 Route 数量限制

每个 Adventure 最多允许 10 个 Route。

这一限制必须由后端执行，不能只依靠前端控制。

`CreateRoute` 创建前检查当前 Route 数量。

`ReorderRoutes` 检查提交的完整 Route 集合，确保总数不超过 10。

如果当前 Adventure 已经达到 10 个 Route，拒绝创建。

删除 Route 后，可以重新创建，数量限制随之释放。

---

## 3. 通用权限与事务设计

### 3.1 身份认证

所有 Route 写操作要求用户登录。

建议采用：

`@auth(level: USER)`

通过 `auth.uid` 获取当前用户 UID。

未登录时由认证层拒绝请求。

### 3.2 Adventure 所有权验证

所有 Route 写操作遵循统一流程：

1. 获取客户端提供的 adventureId。
2. 在事务中锁定所属 Adventure 行。
3. 验证 Adventure 是否存在。
4. 验证 `Adventure.owner_id = auth.uid`。
5. 定位目标 Route。
6. 验证 Route 的 adventureId 与请求中的 adventureId 一致。
7. 执行对应操作。

不能只凭客户端传入的 Route ID 判断权限。

公开 Adventure 对非所有者只读。

其他用户必须先克隆，才能编辑自己的副本。

### 3.3 父 Adventure 行锁

所有 Route 创建、修改、删除和排序操作都必须先锁定所属 Adventure 行。

建议使用：

`SELECT ... FOR UPDATE`

锁定顺序统一为：

Adventure → Route → 下级资源。

这样可以让同一个 Adventure 的多个写事务串行执行，避免多个 Mutation 同时修改其内容树。

### 3.4 事务

所有涉及多个数据库写操作的 Mutation 都必须使用事务。

建议采用：

`@transaction`

确保：

- 所有操作全部成功，事务才提交。
- 任意步骤失败，全部回滚。
- 不允许出现部分更新。
- 排序和关联维护保持一致。

---

## 4. CreateRoute：创建 Route

### 4.1 接口用途

创建一个新的 Route，并将其添加到指定 Adventure 的某一天。

允许创建暂时没有 Waypoint 的空 Route。

### 4.2 输入参数

建议输入：

| 参数                 | 类型          | 必填 | 说明           |
| -------------------- | ------------- | ---- | -------------- |
| adventureId          | UUID          | 是   | 所属 Adventure |
| name                 | String        | 是   | Route 名称     |
| brief                | String        | 否   | 简介           |
| intro                | String        | 否   | 详细介绍       |
| day                  | Int           | 是   | 所属天数       |
| defaultTransportType | TransportType | 是   | 默认交通方式   |

不接受客户端传入：

- id
- sortOrder
- ownerId
- createdAt
- updatedAt

`brief` 和 `intro` 允许缺省或显式 NULL，最终均保存为 NULL。

### 4.3 业务校验

1. 用户必须登录。
2. 必须拥有目标 Adventure。
3. Adventure 必须存在。
4. 当前 Route 数量必须小于 10。
5. name 修剪后不能为空。
6. name 长度不能超过 50。
7. brief 长度不能超过 200。
8. intro 长度不能超过 2000。
9. day 必须处于 `1...dayCount`。
10. defaultTransportType 必须是合法 Enum。

### 4.4 执行流程

1. 开启事务。
2. 锁定 Adventure 行。
3. 验证所有权。
4. 查询当前 Route 数量。
5. 检查数量是否达到 10。
6. 验证输入字段。
7. 查询指定 Day 当前最大 sortOrder。
8. 新 Route 的 sortOrder 设置为 `MAX(sortOrder) + 1`，空 Day 从 0 开始。
9. 服务端生成 UUID 和时间。
10. 插入 Route。
11. 返回创建结果。

### 4.5 排序规则

创建 Route 时始终追加到指定 Day 的末尾。

例如：

原有：

- Route A：0
- Route B：1

创建 Route C 后：

- Route A：0
- Route B：1
- Route C：2

客户端不能指定任意 sortOrder。

### 4.6 返回值

返回新建 Route 的基础信息：

- id
- adventureId
- name
- brief
- intro
- day
- sortOrder
- defaultTransportType
- createdAt
- updatedAt

### 4.7 测试场景

- 正常创建。
- 创建空 Route。
- brief、intro 缺省。
- brief、intro 显式 NULL。
- 名称长度边界。
- 简介长度边界。
- 空白名称。
- day 为 1。
- day 等于 dayCount。
- day 超出范围。
- 非法交通方式。
- Adventure 不存在。
- 用户未登录。
- 非 Adventure 所有者。
- 已有 10 个 Route 时拒绝创建。
- 同一 Adventure 连续创建多个 Route 后顺序连续。

---

## 5. UpdateRoute：修改 Route 基本信息

### 5.1 接口用途

修改已有 Route 的基本信息。

**UpdateRoute 不负责修改 Route 的 day 和 sortOrder。**

Route 的所属 Day 和显示顺序统一由 `ReorderRoutes` 管理。

### 5.2 输入参数

| 参数                 | 类型          | 必填 | 说明           |
| -------------------- | ------------- | ---- | -------------- |
| adventureId          | UUID          | 是   | 所属 Adventure |
| id                   | UUID          | 是   | Route ID       |
| name                 | String        | 否   | 名称           |
| brief                | String        | 否   | 简介           |
| intro                | String        | 否   | 详细介绍       |
| defaultTransportType | TransportType | 否   | 默认交通方式   |

不接受：

- day
- sortOrder
- adventureId 修改
- id 修改
- createdAt
- updatedAt

### 5.3 业务规则

1. 用户必须登录。
2. Route 必须属于当前用户拥有的 Adventure。
3. 可以修改 Route 的名称。
4. 可以修改 Route 的简介。
5. 可以修改 Route 的详细介绍。
6. 可以修改默认交通方式。
7. brief 和 intro 允许显式设置为 NULL。
8. 未提供的字段保持原值。
9. 不允许空更新。
10. 不允许修改 Route 的 day 和 sortOrder。

**Route 是否已经包含 Waypoint，不影响其基本信息修改权限。**

即使 Route 已经包含多个 Waypoint，用户仍然可以正常修改其名称、简介和默认交通方式。

### 5.4 字段存在性判断

沿用第一阶段 UpdateAdventure 的实现思路。

需要区分：

| 输入情况                  | 后端行为 |
| ------------------------- | -------- |
| 不传 name                 | 保留原值 |
| 不传 brief                | 保留原值 |
| brief = null              | 清空简介 |
| brief = 新文本            | 更新简介 |
| intro = null              | 清空介绍 |
| 不传 defaultTransportType | 保留原值 |
| 不提供任何可编辑字段      | 拒绝     |

使用 `has(vars.field)` 判断字段是否存在。

使用 SQL CASE 区分缺省、NULL 和实际值。

### 5.5 默认交通方式规则

修改 Route 的 defaultTransportType：

- 只修改 Route 的默认交通方式。
- 不修改已经存在的 PointLeg。
- 不修改 Waypoint。
- 不修改 Route 的所属 Day。
- 不调整 sortOrder。

例如：

原有 PointLeg：

- A → B：WALKING
- B → C：CYCLING
- C → D：TRANSIT

用户将 Route 默认交通方式修改为 WALKING 以外的其他值时，以上已有路段全部保持不变。

新的默认值只影响未来新增的 PointLeg。

### 5.6 执行流程

1. 开启事务。
2. 锁定 Adventure。
3. 验证所有权。
4. 查询 Route 并验证所属关系。
5. 检查至少提供一个可编辑字段。
6. 使用字段存在性判断构造更新。
7. 校验名称及文本长度。
8. 更新指定字段。
9. 刷新 updatedAt。
10. 返回 Route 基础信息。

### 5.7 测试场景

- 修改名称。
- 修改简介。
- 修改详细介绍。
- 修改默认交通方式。
- 同时修改多个字段。
- brief 显式 NULL。
- intro 显式 NULL。
- 缺省字段保持原值。
- 空更新拒绝。
- name 显式 NULL 拒绝。
- 名称超长拒绝。
- 简介超长拒绝。
- 已有 Waypoint 时正常修改。
- 修改默认交通方式后已有 PointLeg 不变。
- 非所有者修改。
- Route 不存在。
- Route 不属于指定 Adventure。

---

## 6. DeleteRoute：删除 Route

### 6.1 接口用途

永久删除一个 Route 及其全部下级内容。

### 6.2 输入参数

| 参数        | 类型 | 必填 |
| ----------- | ---- | ---- |
| adventureId | UUID | 是   |
| id          | UUID | 是   |

### 6.3 删除范围

删除 Route 时，永久删除：

- Route
- RouteWaypoint
- PointLeg
- Clue
- LocationCondition
- PhotoCondition
- QuestionCondition
- 与上述资源关联的用户进度记录

Route 下的所有 Waypoint 和 Clue 都属于该 Route 的内容，不允许脱离 Route 单独保留。

删除后不转移、不保留其下级进度。

其他 Route 不受影响。

### 6.4 执行流程

当前 Schema 只声明了外键关系，线上数据库实际删除动作尚未核实。

在确认级联策略前，建议采用显式倒序删除：

1. 开启事务。
2. 锁定 Adventure。
3. 验证所有权。
4. 查询 Route，验证其属于 Adventure。
5. 查询该 Route 下的 Waypoint。
6. 删除三种 Condition。
7. 删除 Clue。
8. 删除 PointLeg。
9. 删除 RouteWaypoint。
10. 删除 Route。
11. 查询原 Day 剩余 Route。
12. 重新整理 sortOrder，使其连续。
13. 提交事务。

PointLeg 同时关联两个 Waypoint，因此必须在删除 Waypoint 之前处理。

如果后续确认线上外键已具备正确的 ON DELETE CASCADE，可以省略相应的冗余显式删除，但必须先核实真实约束。

### 6.5 删除后的排序

例如：

删除前：

- Route A：0
- Route B：1
- Route C：2

删除 Route B 后：

- Route A：0
- Route C：1

同一天剩余 Route 自动压实顺序。

### 6.6 事务回滚

如果删除过程中任意步骤失败：

- Route 必须保留。
- Waypoint 必须保留。
- PointLeg 必须保留。
- Clue 必须保留。
- Condition 必须保留。
- 原有 sortOrder 必须保留。

不允许部分删除。

### 6.7 返回值

返回：

- 删除的 Route ID。
- 所属 Adventure ID。
- 原 day。

### 6.8 测试场景

- 正常删除空 Route。
- 删除包含 Waypoint 的 Route。
- 删除包含 PointLeg 的 Route。
- 删除包含 Clue 和三种 Condition 的 Route。
- 删除后完整内容树清理。
- 删除后用户进度记录清理。
- 删除后同 Day 顺序压实。
- 删除不存在的 Route。
- 删除其他 Adventure 的 Route。
- 非所有者删除。
- 外键阻止删除时事务完整回滚。

---

## 7. ReorderRoutes：统一管理 Route 的 Day 和顺序

### 7.1 接口用途

`ReorderRoutes` 负责 Adventure 内所有 Route 的排序结构调整。

包括：

1. 同一天内调整 Route 顺序。
2. 将 Route 移动到其他 Day。
3. 将 Route 插入目标 Day 的任意位置。
4. 同时调整多个 Route 的所属 Day 和顺序。

**Route 的 day 和 sortOrder 统一由 ReorderRoutes 管理。**

UpdateRoute 不再负责修改 day。

### 7.2 前端交互

前端支持两种拖动方式。

**同一天内拖动：**

用户可以将 Route A 拖到 Route B 前面或后面，与同一天的其他 Route 调整位置。

**跨天拖动：**

用户可以将 Route 从 Day 1 拖动到 Day 2 的任意位置，包括：

- 目标 Day 的第一个位置。
- 两个 Route 之间。
- 目标 Day 的最后一个位置。

拖动完成后：

- 原 Day 自动压实顺序。
- 目标 Day 自动调整顺序。
- 其他 Route 根据最终位置重新编号。

### 7.3 输入参数

建议采用完整排序快照。

输入：

| 参数        | 类型              | 说明                  |
| ----------- | ----------------- | --------------------- |
| adventureId | UUID              | 所属 Adventure        |
| routes      | RouteOrderInput[] | 全部 Route 的最终排序 |

每个 RouteOrderInput：

| 字段      | 类型 | 说明         |
| --------- | ---- | ------------ |
| id        | UUID | Route ID     |
| day       | Int  | 最终所属 Day |
| sortOrder | Int  | 最终显示顺序 |

不接受：

- 新建 Route。
- 删除 Route。
- 修改 Route 的基本信息。
- 修改 Adventure.dayCount。

### 7.4 完整排序快照

假设当前有：

Day 1：

- Route A：0
- Route B：1
- Route C：2

Day 2：

- Route D：0
- Route E：1

用户将 Route B 移动到 Day 2 的 Route D 和 Route E 之间。

最终结果：

Day 1：

- Route A：0
- Route C：1

Day 2：

- Route D：0
- Route B：1
- Route E：2

前端将全部五个 Route 的最终结果一次性提交。

这样后端可以完整检查整个 Adventure 的排序结果。

### 7.5 完整快照校验

后端必须验证：

1. 输入 Route ID 不重复。
2. 输入 Route 数量与数据库当前 Route 数量一致。
3. 输入必须包含当前 Adventure 的全部 Route。
4. 不允许遗漏 Route。
5. 不允许额外添加 Route。
6. 不允许包含其他 Adventure 的 Route。
7. 每个 day 必须处于 `1...dayCount`。
8. 同一天的 sortOrder 必须从 0 开始。
9. 同一天的 sortOrder 必须连续。
10. 同一天不能出现重复 sortOrder。
11. 全部 Route 数量不能超过 10。

例如：

三个 Route 的合法顺序：

`0、1、2`

以下情况拒绝：

- `0、2、3`：存在顺序缺口。
- `0、1、1`：存在重复位置。
- `1、2、3`：没有从 0 开始。
- `-1、0、1`：存在负数。
- Route ID 重复。
- 缺少现有 Route。
- 混入其他 Adventure 的 Route。

空列表只在当前 Adventure 没有 Route 时允许。

### 7.6 排序更新策略

采用两阶段更新，避免唯一约束冲突。

当前数据库存在：

`(adventureId, day, sortOrder)`

联合唯一约束。

例如交换两个 Route 的位置：

原始：

- Route A：0
- Route B：1

如果直接将 A 改为 1，会与 B 发生唯一约束冲突。

因此：

第一阶段：将参与排序的 Route 移动到彼此不同的临时顺序值。

例如：

- Route A：-1
- Route B：-2

第二阶段：将所有 Route 更新为最终目标 day 和 sortOrder。

最终：

- Route A：1
- Route B：0

两个阶段必须在同一个事务中完成。

临时值必须确保不与现有位置冲突，并防止整数下溢。

如果当前 Data Connect 无法可靠执行多步 SQL，应使用受信任的服务端事务实现，不能退化为前端逐条调用 Mutation。

### 7.7 幂等性

如果提交的完整排序与数据库当前排序完全一致：

- 不需要重复修改数据库。
- 返回当前完整排序。
- 视为成功。

### 7.8 前端保存策略

建议采用：

1. 用户拖动时，先修改前端临时排序。
2. 用户完成拖动后，生成完整排序快照。
3. 一次调用 ReorderRoutes。
4. 前端同一时刻只允许一个排序保存请求执行。
5. 请求成功后，同步服务端返回的排序。
6. 请求失败时，重新获取服务端最新排序并恢复展示。

同一 Adventure 不允许并发编辑，因此不设计多人协作排序、实时同步和 CRDT。

本阶段不增加 routeOrderVersion 字段。

需要注意：数据库父行锁只保证写事务串行，不能识别所有客户端旧请求。因此前端必须串行执行排序保存，不能同时提交多个排序快照。

### 7.9 与 UpdateAdventure 的关系

已经确定：

当 Adventure 的 dayCount 缩短时，如果仍然存在：

`Route.day > newDayCount`

则拒绝修改。

不自动迁移 Route。

用户必须先通过 ReorderRoutes 将越界 Route 移动到有效 Day，再调用 UpdateAdventure。

ReorderRoutes：

- 不修改 dayCount。
- 只允许移动到当前有效天数范围。
- 不自动修改 Adventure 的其他字段。

### 7.10 测试场景

- 同一天交换两个 Route。
- 同一天将 Route 移动到任意位置。
- 跨 Day 移动 Route。
- 跨 Day 插入目标 Day 的第一个位置。
- 跨 Day 插入目标 Day 的中间位置。
- 跨 Day 插入目标 Day 的最后一个位置。
- 同时移动多个 Route。
- 输入重复 Route ID。
- 输入遗漏 Route。
- 输入额外 Route。
- 输入其他 Adventure 的 Route。
- day 超出范围。
- sortOrder 重复。
- sortOrder 不连续。
- Route 总数超过 10。
- 空 Adventure 提交空列表。
- 非空 Adventure 提交空列表。
- 完全不改变排序的幂等请求。
- 唯一约束中间阶段无冲突。
- 任意阶段失败后完整回滚。
- ReorderRoutes 后缩短 dayCount。
- 未移动越界 Route 时缩短 dayCount 应拒绝。

---

## 8. 错误码设计

| 错误码                   | 含义                               |
| ------------------------ | ---------------------------------- |
| UNAUTHENTICATED          | 用户未登录                         |
| ADVENTURE_ACCESS_DENIED  | Adventure 不存在或当前用户无权修改 |
| ADVENTURE_NOT_FOUND      | 内部诊断使用                       |
| ROUTE_NOT_FOUND          | 指定 Adventure 下不存在该 Route    |
| ROUTE_LIMIT_EXCEEDED     | 每个 Adventure 最多 10 个 Route    |
| INVALID_ROUTE_NAME       | 名称为空或超长                     |
| INVALID_ROUTE_BRIEF      | 简介超长                           |
| INVALID_ROUTE_INTRO      | 详细介绍超长                       |
| INVALID_ROUTE_DAY        | day 不合法或超出范围               |
| INVALID_TRANSPORT_TYPE   | 交通方式非法                       |
| ROUTE_ORDER_INVALID      | 完整排序快照不合法                 |
| ROUTE_ORDER_CONFLICT     | 数据库唯一约束冲突或排序状态异常   |
| EMPTY_UPDATE_NOT_ALLOWED | 没有提供任何可编辑字段             |
| ROUTE_DELETE_FAILED      | Route 删除失败                     |
| ROUTE_WRITE_FAILED       | Route 写入失败                     |

对不存在和无权限的父 Adventure，沿用第一阶段 DeleteAdventure 的访问拒绝语义。

对已经授权的 Adventure 下不存在或不属于该 Adventure 的 Route，统一返回 ROUTE_NOT_FOUND。

具体错误码需要通过 Data Connect 编译和集成测试验证，不能只根据 SQL 异常文本推断业务错误。

---

## 9. 测试与验收要求

所有接口必须在隔离的本地模拟器环境测试。

重点验证：

1. Adventure 所有权隔离。
2. Route 数量上限。
3. 空 Route 创建和保存。
4. Route 基本信息修改。
5. Route 删除及完整内容树清理。
6. 同一天排序。
7. 跨 Day 任意位置移动。
8. sortOrder 连续性。
9. 联合唯一约束。
10. 事务失败回滚。
11. 与 UpdateAdventure 缩短 dayCount 的配合。
12. 已有 PointLeg 交通方式不被覆盖。

不能将本地模拟器的并发测试结果直接当作真实 PostgreSQL 的并发安全证明。

涉及实际锁行为、事务执行顺序和唯一约束的部分，应在真实 PostgreSQL 环境进行专项验证。

---

## 10. 尚待确认及实施前检查

### 10.1 Schema 调整

当前 Route Schema 需要检查：

- brief、intro 的可空性。
- name、brief、intro 的长度约束。
- createdAt、updatedAt 是否需要新增。
- UUID 的服务端生成方式。
- Route 数量限制的后端校验。

### 10.2 外键策略

当前 Schema 和已有数据库设计 SQL 尚不足以证明线上数据库实际外键删除策略。

实施 DeleteRoute 前，需要检查 PostgreSQL 的 `pg_constraint`，确认：

- Adventure → Route
- Route → RouteWaypoint
- Route → PointLeg
- RouteWaypoint → Clue
- Clue → 三种 Condition

根据实际外键决定显式删除还是使用级联删除。

### 10.3 Data Connect 技术验证

实施前需要验证：

- 多步 `_execute` 是否处于同一个事务。
- 批量排序输入如何安全传入 SQL。
- `UPDATE ... FROM (VALUES ...)` 是否能在当前 Data Connect 环境正常编译。
- 两阶段排序能否可靠执行。
- 事务回滚是否符合预期。
- 业务错误码能否稳定传递给前端。

未经编译和测试验证的 SQL 方案不能视为已经实现。

### 10.4 前端配合

前端目前使用 SwiftData 管理 Route。

未来接入后端时，需要调整以下行为：

- 创建 Route 时调用 CreateRoute。
- 修改 Route 基本信息时调用 UpdateRoute。
- 删除 Route 时调用 DeleteRoute。
- 拖动 Route 后统一调用 ReorderRoutes。
- 同一个 Adventure 的排序保存请求必须串行执行。
- Adventure.dayCount 缩短前，先检查并处理越界 Route。

本阶段不修改前端代码。

---

## 11. 本阶段最终接口清单

| Mutation      | 负责内容                               |
| ------------- | -------------------------------------- |
| CreateRoute   | 创建 Route，自动追加到指定 Day 末尾    |
| UpdateRoute   | 修改名称、简介、详细介绍、默认交通方式 |
| DeleteRoute   | 永久删除 Route 及其全部下级内容        |
| ReorderRoutes | 统一管理 Route 的 Day 和 sortOrder     |

核心职责划分：

- CreateRoute 负责创建。
- UpdateRoute 负责基本信息修改。
- DeleteRoute 负责永久删除。
- ReorderRoutes 负责所有 Day 和排序调整。

`UpdateRoute` 不允许修改 day 和 sortOrder。

`ReorderRoutes` 是唯一负责 Route 所属 Day 和显示顺序的接口。

---

## 12. 本次实施范围

本设计文档通过人工审核后，才能进入接口实现阶段。

实现阶段严格遵循：

1. 先检查当前工作区及未提交修改。
2. 先完成必要的 Schema 调整方案审核。
3. 编译验证 Schema。
4. 逐个实现四个 Mutation。
5. 每个 Mutation 完成后进行独立测试。
6. 所有接口完成后进行联合测试。
7. 不擅自修改第一阶段已完成的 Adventure 接口。
8. 不擅自修改前端业务规则。
9. 未经确认不执行生产数据库迁移。
10. 未经确认不部署或推送。

**最终设计原则：Route 的创建、基本信息编辑、删除和排序职责分离；Day 与顺序统一由 ReorderRoutes 管理；所有修改都必须经过 Adventure 所有权验证，并在事务中保证数据一致性。**
