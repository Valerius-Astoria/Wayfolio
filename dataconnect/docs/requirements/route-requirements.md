# Wayfolio Route 模块需求文档

> 文档版本：v1.0  
> 模块：Route  
> 技术栈：Firebase Data Connect、GraphQL、PostgreSQL、Node.js（TypeScript）  
> 文档用途：指导后续 Query、Mutation 设计及后端业务逻辑实现。

---

# 1. 模块概述

Route 是 Adventure 下的路线规划单元。

一个 Adventure 可以包含多个 Route。每个 Route 对应一个具体日期，并按照排序顺序组织。

Route 采用线性路线结构，由多个 RouteWaypoint 和 PointLeg 组成。

- RouteWaypoint：表示路线中的一个地点。
- PointLeg：表示两个相邻地点之间的路段。
- Clue：表示与某个地点关联的任务或线索。
- ClueCondition：表示 Clue 的具体验证条件。

Route 模块负责路线的创建、查询、编辑、删除，以及地点和路段的自动维护。

## 1.1 数据关系

```text
Adventure
  │
  └── Route
        │
        ├── RouteWaypoint
        │     │
        │     └── Clue
        │           ├── LocationCondition
        │           ├── PhotoCondition
        │           └── QuestionCondition
        │
        └── PointLeg
              ├── starting_route_waypoint_id
              └── ending_route_waypoint_id
```

## 1.2 核心设计原则

1. 一个 Adventure 可以没有 Route。
2. 一个 Route 至少包含两个不同的 RouteWaypoint。
3. Route 采用线性结构，不允许分支。
4. Waypoint 的排列顺序决定路线顺序。
5. PointLeg 自动维护相邻 Waypoint 之间的连接。
6. Route 完成取决于所有 Waypoint 的签到状态。
7. Clue 完成状态不参与 Route 完成判定。

---

# 2. 功能性需求（Functional Requirements）

## 2.1 Route 创建与基本管理

### FR-ROUTE-001 创建 Route

用户可以在自己拥有的 Adventure 下创建 Route。

业务规则：

- Route 必须关联一个有效的 Adventure。
- 创建时必须指定起点和终点。
- 起点和终点必须是两个不同的 Apple Maps POI。
- 创建时必须同时创建两个 RouteWaypoint。
- 创建时立即创建连接起点和终点的 PointLeg。
- 不允许先在数据库中创建空 Route，再分次补齐起点和终点。
- 初始 PointLeg 使用 Route.default_transport_type。
- 新 Route 的 sort_order 自动分配为目标日期下最后一个编号加 1。
- Route 创建必须保证 Route、Waypoint 和 PointLeg 同时成功。

Adventure 创建时不要求必须存在 Route。用户可以先创建 Adventure，再逐步规划路线。

### FR-ROUTE-002 查看 Route 列表

用户可以查看指定 Adventure 下的全部 Route。

返回内容至少包括：

- Route ID
- Route 名称
- Route 简介
- 所属日期
- sort_order
- default_transport_type
- 完成状态
- Waypoint 总数
- 已签到 Waypoint 数量

排序规则：

- 首先按照 day 升序。
- 同一天内按照 sort_order 升序。

### FR-ROUTE-003 查看 Route 详情

用户可以查看单条 Route 的完整信息。

返回内容包括：

**Route 基本信息**

- ID
- 名称
- 简介
- 详细介绍
- 所属日期
- 排序
- 默认交通方式
- 完成状态

**RouteWaypoints**

- 地点 ID
- Apple Place ID
- 地点名称
- 图标
- 地点介绍
- 计划开始时间
- 计划结束时间
- 签到半径
- 排序
- 签到状态

**PointLegs**

- 路段 ID
- 起点 Waypoint ID
- 终点 Waypoint ID
- 交通方式
- 路段排序

**Clues**

- Clue 基本信息
- Clue 完成状态
- Location Conditions
- Photo Conditions
- Question Conditions

详情数据按照 Waypoint 的 sort_order 组织。

### FR-ROUTE-004 编辑 Route 基本信息

Owner 可以修改：

- Route 名称
- Route 简介
- Route 详细介绍
- 所属日期
- 默认交通方式

修改名称、简介和详细介绍不影响 Route 完成状态。

修改默认交通方式不覆盖已有 PointLeg 的交通方式，也不影响 Route 完成状态。

修改日期时：

1. 将 Route 移动到目标日期。
2. 自动分配目标日期下一个可用排序编号。
3. 整理原日期剩余 Route 的排序编号。
4. 保证同一天的 sort_order 连续且不重复。

目标日期必须在 Adventure.day_count 范围内。

### FR-ROUTE-005 删除 Route

Owner 可以删除 Route。

删除 Route 时，必须完整删除：

- Route
- 所有 RouteWaypoints
- 所有 PointLegs
- 所有 Clues
- 所有 ClueConditions

删除后，重新整理同一天剩余 Route 的 sort_order。

删除 Route 后，重新计算所属 Adventure 的完成状态。

允许删除 Adventure 下的最后一条 Route。Adventure 可以暂时没有任何 Route。

---

## 2.2 RouteWaypoint 地点管理

### FR-WAYPOINT-001 添加中间地点

用户可以在已有 Route 的任意相邻 Waypoint 之间添加新的地点。

例如：

```text
原路线：

A → C

添加 B：

A → B → C
```

系统需要：

1. 删除原有 A → C PointLeg。
2. 创建 A → B PointLeg。
3. 创建 B → C PointLeg。
4. 两条新 PointLeg 继承原 A → C 的交通方式。
5. 更新 Waypoint 的 sort_order。

新 Waypoint 的签到状态默认为 false。

### FR-WAYPOINT-002 删除 Waypoint

用户可以删除起点、终点或中间地点。

前置条件：

- 删除后必须至少保留两个 Waypoint。
- 如果删除后只剩一个 Waypoint，拒绝操作。
- 不允许将 Route 删除为零个 Waypoint。

删除中间地点时：

原路线：

```text
A → B → C → D
```

删除 B 后：

```text
A → C → D
```

系统需要：

1. 删除 A → B。
2. 删除 B → C。
3. 删除 B。
4. 删除 B 下属的全部 Clues。
5. 删除这些 Clues 下属的全部 Conditions。
6. 创建 A → C。
7. 新 PointLeg 使用 Route.default_transport_type。
8. 重新整理 Waypoint 排序。
9. 重新计算 Route 和 Adventure 的完成状态。

删除起点或终点时：

- 允许删除。
- 剩余地点自动重新排序。
- 删除与原地点相关的 PointLeg。
- 自动维护新的相邻路段。
- 新建路段使用 Route.default_transport_type。
- 清理被删除地点下属的 Clues 和 Conditions。

### FR-WAYPOINT-003 替换起点或终点

用户可以替换 Route 的起点或终点。

例如：

```text
原路线：

A → B → C → D

替换起点 A 为 E：

E → B → C → D
```

业务规则：

- 原有中间 Waypoints 保持不变。
- 新地点生成独立的 UUID。
- 原地点下属的 Clues 和 Conditions 一并删除。
- 新地点的签到状态重置为 false。
- 更新受影响的 PointLeg。
- 新建的 PointLeg 使用 Route.default_transport_type。
- 重新计算 Route 和 Adventure 的完成状态。

替换地点时，即使新旧 Waypoint 使用相同的 Apple POI，也允许创建新的 Waypoint 记录。

### FR-WAYPOINT-004 调整 Waypoint 顺序

用户可以调整 Route 内 Waypoint 的排列顺序。

业务规则：

- Route 必须保持线性结构。
- 所有受影响的 PointLeg 需要重新维护。
- 所有受影响的新 PointLeg 使用 Route.default_transport_type。
- 不再尝试保留原有路段的交通方式。
- Waypoint sort_order 必须重新整理为连续编号。
- 重新计算 Route 和 Adventure 的完成状态。

### FR-WAYPOINT-005 重复 Apple POI

同一条 Route 允许多次经过同一个 Apple POI。

例如：

```text
Waypoint A:
id = UUID-001
apple_place_id = Apple-123

Waypoint B:
id = UUID-002
apple_place_id = Apple-123
```

这是合法的数据。

route_waypoints.id 是 Wayfolio 内部记录的唯一标识。

apple_place_id 仅用于标识 Apple Maps 中的现实地点。

`apple_place_id` 不设置唯一约束；同一 Route 中的每次经过由各自的 RouteWaypoint ID 标识。

不同 Waypoint 不得因为 Apple Place ID 相同而自动合并。

### FR-WAYPOINT-006 Apple POI 获取失败

添加或替换地点之前，需要成功获取有效的 Apple POI 信息。

如果获取失败：

- 拒绝添加或替换。
- 不创建 Waypoint。
- 不修改原有 PointLeg。
- 向用户提示获取失败。
- 允许用户重新尝试。

---

## 2.3 PointLeg 自动维护

### FR-LEG-001 创建 PointLeg

Route 中每两个相邻 Waypoint 之间必须存在一条 PointLeg。

如果 Route 有 N 个 Waypoint，则正常情况下必须存在 N-1 条 PointLeg。

### FR-LEG-002 线性结构

PointLeg 必须满足：

1. 起点和终点属于同一条 Route。
2. 起点和终点不能是同一个 Waypoint。
3. 不能跨 Route 连接。
4. 只能连接相邻 Waypoint。
5. 不允许重复路段。
6. 路段方向必须符合 Waypoint 的排列顺序。
7. 不允许分支。

### FR-LEG-003 自动维护

所有 Waypoint 增删改操作都必须同步维护 PointLeg。

PointLeg 不能由前端独立维护路线结构。

服务端需要根据最新 Waypoint 排列统一维护 PointLeg。

---

## 2.4 交通方式管理

### FR-TRANSPORT-001 默认交通方式

Route.default_transport_type 表示整条路线的默认交通方式。

PointLeg.transport_type 表示具体路段实际采用的交通方式。

### FR-TRANSPORT-002 交通方式继承

| 场景                    | 新 PointLeg 的交通方式     |
| ----------------------- | -------------------------- |
| 创建 Route              | Route 默认交通方式         |
| 添加中间地点            | 继承原 PointLeg 的交通方式 |
| 删除中间地点            | Route 默认交通方式         |
| 删除起点或终点          | Route 默认交通方式         |
| 替换起点或终点          | Route 默认交通方式         |
| 调整 Waypoint 顺序      | Route 默认交通方式         |
| 修改 Route 默认交通方式 | 不覆盖已有 PointLeg        |

用户可以单独修改 PointLeg 的交通方式。

---

## 2.5 Route 完成状态管理

### FR-ROUTE-STATUS-001 Route 完成条件

Route 的完成条件是：

**该 Route 下所有 RouteWaypoints 均已完成签到。**

Clue 是否完成不影响 Route 的完成状态。

### FR-ROUTE-STATUS-002 状态更新

以下操作发生后，需要重新计算 Route 完成状态：

- Waypoint 签到。
- 添加 Waypoint。
- 删除 Waypoint。
- 替换 Waypoint。
- 调整 Waypoint 顺序。

新增地点默认未签到，因此可能导致已经完成的 Route 重新变为未完成。

修改 Route 名称、简介、介绍、日期或默认交通方式，不影响完成状态。

### FR-ROUTE-STATUS-003 Adventure 状态联动

Route 状态发生变化后，服务端需要重新检查所属 Adventure。

业务规则：

- Adventure 没有 Route 时，不自动判定为完成。
- 所有 Route 完成后，Adventure 自动变为 COMPLETED。
- Adventure 已完成，但某条 Route 后续变为未完成时，Adventure 回退为 IN_PROGRESS。
- 所有 Route 再次完成后，Adventure 自动恢复为 COMPLETED。
- NOT_STARTED Adventure 只有用户主动点击开始后才进入 IN_PROGRESS。
- 所有者手动 End 产生的 `ENDED` 与自动完成的 `COMPLETED` 不同；`ENDED` 后 Route 状态变化如何影响 Adventure 状态，留待接口设计前确认。

---

# 3. 权限规则（Authorization）

Route 不独立管理权限，继承所属 Adventure 的访问权限。

## 3.1 权限矩阵

| 操作               | Adventure Owner | 其他用户（PUBLIC） | 其他用户（PRIVATE） |
| ------------------ | --------------- | ------------------ | ------------------- |
| 查看 Route 列表    | 允许            | 允许               | 拒绝                |
| 查看 Route 详情    | 允许            | 允许               | 拒绝                |
| 创建 Route         | 允许            | 拒绝               | 拒绝                |
| 编辑 Route         | 允许            | 拒绝               | 拒绝                |
| 删除 Route         | 允许            | 拒绝               | 拒绝                |
| 添加 Waypoint      | 允许            | 拒绝               | 拒绝                |
| 删除 Waypoint      | 允许            | 拒绝               | 拒绝                |
| 替换 Waypoint      | 允许            | 拒绝               | 拒绝                |
| 调整 Waypoint 顺序 | 允许            | 拒绝               | 拒绝                |
| 修改 PointLeg      | 允许            | 拒绝               | 拒绝                |

## 3.2 服务端权限验证

所有修改操作必须：

1. 获取当前经过 Firebase Authentication 验证的用户身份。
2. 根据 Route 或下级记录找到所属 Adventure。
3. 获取 Adventure.owner_id。
4. 检查当前用户是否为 Owner。
5. 验证通过后才允许执行修改。

不得相信客户端自行提交的 owner_id。

修改 Waypoint、PointLeg、Clue 和 Conditions 时，同样必须追溯所属 Adventure 并验证权限。

---

# 4. 克隆规则（Cloning Rules）

Adventure 克隆时，需要完整复制其内容树。

Route 模块需要复制：

- Routes
- RouteWaypoints
- PointLegs
- Clues
- ClueConditions

业务规则：

1. 所有复制记录生成新的 UUID。
2. 所有外键重新指向副本中的对应记录。
3. 保留 Route 名称、介绍、日期、排序和交通方式。
4. 保留 Waypoint 的顺序和 Apple Place ID。
5. 保留 PointLeg 的起点、终点及交通方式。
6. 保留 Clue 内容及验证条件。
7. 所有 Waypoint 签到状态重置为 false。
8. 所有 Clue 和 Conditions 完成状态重置为未完成。
9. 克隆后的 Adventure 从 NOT_STARTED 开始。

克隆过程必须保证完整性，不能只复制 Route 而遗漏其下级数据。

---

# 5. 异常处理（Exception Handling）

## 5.1 身份和权限异常

| 场景                             | 处理方式       |
| -------------------------------- | -------------- |
| 用户未登录                       | 拒绝操作       |
| 身份验证失败                     | 拒绝操作       |
| Route 不存在                     | 返回资源不存在 |
| 用户修改他人的 Route             | 拒绝操作       |
| 修改已删除的 Route               | 拒绝操作       |
| 客户端提交其他用户的 Waypoint ID | 拒绝操作       |

对于无权访问的 PRIVATE Adventure，不应泄露其内部数据是否存在。

## 5.2 地点异常

| 场景                    | 处理方式           |
| ----------------------- | ------------------ |
| Apple POI 获取失败      | 拒绝操作，提示重试 |
| Apple Place ID 缺失     | 拒绝操作           |
| 起点和终点相同          | 拒绝创建           |
| 删除后只剩一个 Waypoint | 拒绝删除           |
| 新地点不属于目标 Route  | 拒绝操作           |
| 重复 Apple POI          | 允许               |
| 替换为相同 Apple POI    | 允许               |

## 5.3 PointLeg 异常

| 场景                         | 处理方式         |
| ---------------------------- | ---------------- |
| 起点和终点相同               | 拒绝操作         |
| 两个 Waypoint 属于不同 Route | 拒绝操作         |
| 连接非相邻 Waypoint          | 拒绝操作         |
| 出现重复 PointLeg            | 拒绝操作         |
| PointLeg 创建失败            | 整个业务操作回滚 |
| PointLeg 删除或重建失败      | 整个业务操作回滚 |

## 5.4 重复请求

重要写入操作采用 Operation ID 实现幂等。

适用操作：

- 创建 Route
- 添加、删除、替换 Waypoint
- 调整 Waypoint 顺序
- 删除 Route
- 克隆 Adventure

同一个 Operation ID 的重复请求不得重复执行。

用户主动重新执行相同业务操作时，必须生成新的 Operation ID。

## 5.5 网络中断

网络中断后，客户端不能直接假定操作失败。

处理流程：

1. 客户端生成并保存 Operation ID。
2. 发送业务请求。
3. 如果收到成功响应，正常更新页面。
4. 如果收到明确失败响应，展示错误信息。
5. 如果请求结果未知，保留原 Operation ID。
6. 网络恢复后查询该 Operation ID 的执行结果。
7. 如果已经成功，使用原操作结果更新页面。
8. 如果尚未执行，使用原 Operation ID 重试。
9. 必要时重新查询 Route 最新数据，以服务端数据为准。

---

# 6. 并发控制（Concurrency Control）

## 6.1 单设备会话

Wayfolio 采用单设备有效会话规则。

同一个用户同一时刻只允许一个有效设备会话。

Firebase Authentication 默认不提供完整的单设备登录限制，需要额外实现服务端会话管理。

单设备登录不能替代后端并发控制。

## 6.2 Route 级别并发控制

同一条 Route 的结构性修改必须受到并发控制。

结构性修改包括：

- 添加 Waypoint
- 删除 Waypoint
- 替换 Waypoint
- 调整 Waypoint 顺序
- 修改起点或终点

技术决策：

- 采用 Route 级别数据库锁。
- 同时采用 Version 版本检查。
- 锁定、版本检查、数据修改应在具备事务保证的服务端操作中完成。
- 不同 Route 的修改可以并行执行。

## 6.3 Version 版本控制

routes 表增加：

```text
version INT NOT NULL DEFAULT 1
```

每次结构性修改：

1. 获取当前 Route。
2. 检查请求携带的 expected_version。
3. 与数据库当前 version 比较。
4. 版本一致时执行修改。
5. 成功后 version 加一。
6. 版本不一致时拒绝旧版本请求，提示客户端刷新路线。

版本检查和更新必须具有原子性。

## 6.4 Adventure 状态并发

多个 Route 同时发生完成状态变化时，Adventure 的完成状态可能出现竞争。

因此：

- Adventure 状态由统一的服务端逻辑重新计算。
- 计算必须基于最新数据。
- 同一 Adventure 的并发状态更新必须保证一致性。
- 不允许两个 Route 的完成事件相互覆盖，造成错误的 Adventure 状态。

具体技术实现待结合 Data Connect 的事务能力验证。

---

# 7. 事务边界（Transaction Boundaries）

涉及多表的业务操作必须保证原子性。

**全部成功才提交，任意关键步骤失败则全部回滚。**

## 7.1 创建 Route

同一事务中完成：

1. 创建 Route。
2. 创建起点 RouteWaypoint。
3. 创建终点 RouteWaypoint。
4. 创建 PointLeg。
5. 设置排序和初始状态。

## 7.2 添加中间 Waypoint

同一事务中完成：

1. 删除原 PointLeg。
2. 创建新 Waypoint。
3. 创建两条新 PointLeg。
4. 更新 Waypoint 排序。
5. 更新 Route version。
6. 重新计算完成状态。

## 7.3 删除 Waypoint

同一事务中完成：

1. 验证删除后仍至少有两个 Waypoint。
2. 删除相关 PointLeg。
3. 删除 Waypoint。
4. 删除下属 Clues。
5. 删除 ClueConditions。
6. 创建新的相邻 PointLeg。
7. 更新排序。
8. 更新 Route version。
9. 重新计算 Route 和 Adventure 状态。

## 7.4 删除 Route

同一事务中完成：

1. 删除 Route 下属数据。
2. 整理同一天剩余 Route 的排序。
3. 重新计算 Adventure 完成状态。

## 7.5 修改 Route 日期

同一事务中完成：

1. 修改 Route.day。
2. 分配目标日期的新 sort_order。
3. 整理原日期剩余 Route 的排序。
4. 整理目标日期排序。
5. 保证两组排序均连续且唯一。

## 7.6 事务实现要求

不能让前端依次调用多个独立 Mutation 来完成一个必须保持原子性的业务操作。

后续需要验证 Firebase Data Connect 的实际事务能力，必要时使用额外的服务端业务逻辑。

---

# 8. 非功能性需求（Non-functional Requirements）

## 8.1 安全性

- NFR-ROUTE-001：所有写入操作必须验证 Firebase Auth 身份。
- NFR-ROUTE-002：Route 权限继承 Adventure。
- NFR-ROUTE-003：所有嵌套数据操作必须验证所属 Adventure 的权限。
- NFR-ROUTE-004：客户端不能自行指定并伪造数据所有者。

## 8.2 数据一致性

- NFR-ROUTE-005：Route 至少包含两个 Waypoint。
- NFR-ROUTE-006：Waypoint.sort_order 必须唯一且连续。
- NFR-ROUTE-007：同一 Route 的 Waypoint 不允许重复排序值。
- NFR-ROUTE-008：PointLeg 必须符合 Waypoint 实际排列顺序。
- NFR-ROUTE-009：PointLeg 不允许跨 Route。
- NFR-ROUTE-010：PointLeg 必须保持线性结构。
- NFR-ROUTE-011：Route 与 Adventure 完成状态必须反映最新签到情况。

## 8.3 可靠性

- NFR-ROUTE-012：多表操作必须保证事务原子性。
- NFR-ROUTE-013：Waypoints 与 PointLegs 必须同步维护。
- NFR-ROUTE-014：删除 Waypoint 时必须完整清理 Clue 和 Conditions。
- NFR-ROUTE-015：重要写入操作必须支持幂等处理。
- NFR-ROUTE-016：网络中断后必须能够识别操作结果。
- NFR-ROUTE-017：失败操作不能留下不完整的路线结构。

## 8.4 并发控制

- NFR-ROUTE-018：同一 Route 的结构性修改必须受到并发保护。
- NFR-ROUTE-019：采用数据库锁与 Version 版本检查。
- NFR-ROUTE-020：Adventure 完成状态更新必须保证并发一致性。

## 8.5 性能

- NFR-ROUTE-021：Route 列表查询应避免不必要地读取全部下级数据。
- NFR-ROUTE-022：Route 详情查询应合理组织关联数据读取。
- NFR-ROUTE-023：数据库查询应利用合适的索引。
- NFR-ROUTE-024：避免因关联 Clue 和 Conditions 产生大量重复查询。

当前不设定具体响应时间和并发量指标。开发完成后，通过基准测试确定性能目标。

---

# 9. Query 设计需求

本节规定查询需要提供的数据，不提前限定 GraphQL 的具体字段命名和接口签名。

## 9.1 Route 列表查询

输入：

- Adventure ID

返回：

- Route 基本信息
- day
- sort_order
- default_transport_type
- 完成状态
- Waypoint 总数
- 已签到数量

排序：

- day ASC
- sort_order ASC

## 9.2 Route 详情查询

输入：

- Route ID

返回：

- Route 基本信息
- 所属 Adventure 的必要信息
- 按顺序排列的 RouteWaypoints
- PointLegs
- 每个 Waypoint 下的 Clues
- Clue 对应的全部 Conditions
- Route 完成状态
- 地点签到统计

## 9.3 Waypoint 详情查询

输入：

- Waypoint ID

返回：

- 地点基本信息
- Apple Place ID
- 计划到访时间
- 签到状态
- 所属 Route 的必要信息
- 下属 Clues
- Clue Conditions

## 9.4 Route 进度查询

返回：

- Waypoint 总数
- 已签到 Waypoint 数量
- 未签到 Waypoint 数量
- 完成百分比
- Route 完成状态

计算公式：

```text
progress =
checked_waypoint_count / total_waypoint_count × 100%
```

Clue 完成数量不参与 Route 进度计算。

---

# 10. 待确认事项与技术验证

以下事项不应由 Codex 擅自假设。

## 10.1 技术实现待验证

| 编号 | 事项                                | 当前状态 |
| ---- | ----------------------------------- | -------- |
| T-01 | Data Connect 如何实现事务内多表操作 | 待验证   |
| T-02 | 如何实现 Route 级别 PostgreSQL 行锁 | 待验证   |
| T-03 | Version 检查和更新如何保证原子性    | 待验证   |
| T-04 | Operation ID 的数据库记录结构       | 待设计   |
| T-05 | Operation ID 的状态查询接口         | 待设计   |
| T-06 | Operation ID 记录保留期限           | 待确认   |
| T-07 | Adventure 状态并发更新机制          | 待设计   |
| T-08 | 单设备登录的服务端会话实现          | 待设计   |

## 10.2 性能测试待开展

- Route 列表查询。
- Route 详情查询。
- Waypoint 增删改。
- PointLeg 自动维护。
- Adventure 完整克隆。
- 多用户并发操作。

具体性能指标在基准测试后确定。

---

# 11. 给后续 Codex 的实施要求

1. 以本需求文档作为 Route 模块业务规则的主要依据。
2. 设计 Query 和 Mutation 前，先检查现有 schema.gql。
3. 不得擅自修改已确认的数据库字段和业务关系。
4. 不得将多个必须原子执行的业务操作拆成前端独立调用的多个 Mutation。
5. 需要区分普通 GraphQL CRUD 与涉及多表的业务操作。
6. 检查 Data Connect 对事务、锁、Version 和幂等机制的实际支持情况。
7. 对无法直接实现的技术要求，先说明限制和可行方案，不得假设已经得到支持。
8. 优先保证数据一致性和权限安全。
9. 所有修改必须验证所属 Adventure 的 Owner 权限。
10. 设计完成后提供 Query、Mutation 与 FR/NFR 的对应关系，方便后续检查需求覆盖情况。
11. 后续 Mutation 必须原子创建含两个不同 Apple POI 的 Route、两个 RouteWaypoint 和一条 PointLeg；删除 Waypoint 后仍须至少保留两个地点。Schema 关系和唯一约束本身不能保证这些数量及线性结构规则。

---

**文档结束**
