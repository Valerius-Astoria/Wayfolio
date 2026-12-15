# Wayfolio RouteWaypoint 模块需求文档

> 状态：业务规则已确认；部分技术实现待验证。\
> 用途：作为后续 Firebase Data Connect Query、Mutation
> 及服务端业务逻辑设计的依据。本文件不定义具体 API。

## 1. 模块概述

RouteWaypoint 表示 Route 中的一个地点，通过 `route_id` 关联所属
Route，并通过 `sort_order` 确定访问顺序。

模块负责地点增删改、替换、排序、Apple POI 标识、签到半径、GPS
签到、签到时间，以及与 PointLeg、Clue、Route、Adventure 的联动。

核心原则：

-   Route 为线性结构，不允许分支。
-   每条 Route 至少有两个不同的 Waypoint。
-   第一版仅使用 Apple Maps POI，不支持任意坐标地点。
-   同一 Route 可以重复经过同一个 Apple POI，但每次经过使用独立 Waypoint
    ID。
-   Route 完成只取决于全部 Waypoint 是否签到，Clue 不参与判定。
-   必须由用户主动点击签到，不允许自动签到。
-   签到结果必须由可信服务端验证和写入。

## 2. 功能需求（FR）

### FR-RW-001 添加 Waypoint

用户可以向自己拥有的 Route 添加 Waypoint。

前置条件：用户已登录；目标 Route 存在；用户拥有其所属
Adventure；地点来自 Apple Maps POI。

业务规则：

-   新 Waypoint 使用独立 UUID，并保存 `apple_place_id`。
-   新 Waypoint 默认未签到。
-   `check_in_radius` 默认 100 米。
-   同一 Route 可以重复使用同一 Apple POI，但必须创建不同 Waypoint
    记录。
-   `apple_place_id` 不作为 Waypoint 唯一标识，不设置唯一约束。
-   添加中间地点时，将原 A → C 替换为 A → B 和 B → C。
-   两条新 PointLeg 继承原 A → C 的交通方式。
-   不得产生分支。

### FR-RW-002 编辑 Waypoint

Owner 可以编辑 Wayfolio
自定义信息：`display_name`、`icon`、`intro`、`start_time`、`end_time`、`check_in_radius`。

规则：

-   只有 Adventure Owner 可以编辑。
-   用户可以设置自定义名称；自定义名称与 Apple 官方地点名称应区分。
-   `apple_place_id` 不是普通自定义文本字段，不允许任意编辑。
-   时间采用 `HH:mm` 格式，由服务端校验。
-   `check_in_radius` 非空，默认 100 米，Owner 可针对单个地点修改。
-   普通编辑不得直接修改
    `is_checked`、`checked_at`、`check_in_operation_id`，不得绕过 GPS
    验证。

### FR-RW-003 替换 Waypoint

Owner 可以将一个 Waypoint 替换为另一个 Apple Maps POI。

规则：

-   创建新的 Waypoint 记录和新 ID。
-   原 Waypoint 下的全部 Clue 及 Conditions 一并删除。
-   原地点的签到状态、签到时间和 Operation ID 不迁移。
-   新地点默认未签到。
-   替换起点或终点时，其他中间 Waypoint 保持不变。
-   允许新旧记录使用同一个 Apple POI，但记录仍然独立。
-   必须维护线性结构和 PointLeg。
-   替换后重新评估 Route 和 Adventure 完成状态。

### FR-RW-004 删除 Waypoint

Owner 可以删除起点、终点或中间地点。

规则：

-   删除后剩余 Waypoint 重新排序。
-   删除后必须至少保留两个
    Waypoint；若操作将导致只剩一个，拒绝删除并提示用户。
-   删除 Waypoint 时，连同其下全部 Clue 和 Conditions 一起删除。
-   删除中间 B：删除 A → B、B → C，创建 A → C，保留其他未受影响路段。
-   新建的 A → C 使用 Route 的 `default_transport_type`。
-   删除起点或终点时，按剩余地点重新维护线性路线及 PointLeg。
-   删除后重新评估 Route 和 Adventure 完成状态。

### FR-RW-005 调整 Waypoint 顺序

Owner 可以调整同一 Route 内的地点顺序。

规则：

-   保持线性结构，不允许分支。
-   同一 Route 内 `sort_order` 不得重复。
-   调整后重新维护 PointLeg 的起点、终点和顺序。
-   所有受影响路段使用 Route 的 `default_transport_type`。
-   调整后重新评估 Route 和 Adventure 完成状态。

### FR-RW-006 设置签到半径

-   每个 Waypoint 独立设置签到半径。
-   默认 100 米，字段非空。
-   Owner 可以按地点规模调整。
-   最小值、最大值等范围校验尚未确定具体数字，实施时应增加合理输入校验，不得擅自把未确认数值写成业务要求。

### FR-RW-007 主动 GPS 签到

前置条件：用户已登录；拥有该 Adventure；Adventure
已开始且允许签到；Waypoint 存在且未签到。

规则：

-   用户必须主动点击签到。
-   每次签到重新获取 GPS，不得复用过期定位。
-   前端提交本次用户坐标、水平精度和定位时间。
-   服务端验证定位有效性、定位精度、目标地点坐标及距离。
-   定位精度合格且距离不超过 `check_in_radius`，两个条件必须同时满足。
-   定位精度阈值暂不设置具体数字，开发后使用真实设备测试。
-   不保存用户签到时的位置。
-   不允许取消签到、手动绕过 GPS 验证，或直接修改 `is_checked`。
-   无法取得可信目标坐标时拒绝签到。

### FR-RW-008 保存签到结果

GPS 验证成功后，由服务端：

-   设置 `is_checked = true`。
-   写入服务端生成的 `checked_at`。
-   保存本次成功签到的 `check_in_operation_id`。
-   未签到时 `checked_at` 和 `check_in_operation_id` 均允许为 NULL。
-   不接受客户端指定签到时间。
-   重复请求不得覆盖原签到时间；已签到地点不再执行状态变更。

### FR-RW-009 维护 Route 完成状态

-   Route 下全部 Waypoint 均已签到，Route 完成。
-   只要存在未签到 Waypoint，Route 未完成。
-   Clue 是否完成不参与 Route 完成判定。
-   Route 完成状态根据 Waypoint 实时计算，不增加独立完成字段。

### FR-RW-010 维护 Adventure 完成状态

-   Adventure 下所有 Route 完成时，Adventure 进入 `COMPLETED`。
-   已完成 Adventure 中的 Route 因地点结构修改重新未完成时，Adventure
    回退到 `IN_PROGRESS`。
-   所有 Route 再次完成时，Adventure 自动恢复 `COMPLETED`。
-   Adventure 的开始、手动 `ENDED` 及 `NOT_STARTED` 状态由 Adventure 模块负责；`ENDED` 与自动 `COMPLETED` 不同。

### FR-RW-011 删除 Route 时清理下级数据

删除 Route 时，RouteWaypoint、PointLeg、Clue 和全部 Clue Conditions
一并删除。删除后重新评估 Adventure 完成状态。

### FR-RW-012 查询 Waypoint

-   有权限的用户可以查询 Route 的 Waypoint 列表及详情。
-   列表按 `sort_order` 排序。
-   查询内容包括地点自定义信息、Apple Place
    ID、签到半径、签到状态和签到时间。
-   公开 Adventure 的查看者只读；Owner 可查看和管理自己的 Waypoint。

## 3. 非功能需求（NFR）

### NFR-RW-001 数据一致性

-   Waypoint 增删改、PointLeg 重建、Clue
    清理等相关多表操作必须保证一致性。
-   任何关键步骤失败，整个操作回滚。
-   签到状态、签到时间和 Operation ID 必须一致。

### NFR-RW-002 并发控制

-   Route 结构性修改使用 Route 数据库锁及 Version 检查。
-   签到与 Route 结构性修改使用同一 Route 级别数据库锁协调。
-   冲突时拒绝本次签到并提示重试。
-   Adventure 完成状态更新使用 Adventure 级别数据库锁或 Version 控制。
-   锁的获取顺序应统一，避免死锁。

### NFR-RW-003 幂等性

-   重要签到写入使用 Operation ID。
-   新的签到尝试生成新 ID。
-   网络中断且无法确认原请求结果时，使用原 ID 重试。
-   GPS 验证失败后重新定位，生成新 ID。
-   同一 Operation ID 不得用于不同用户或不同 Waypoint。
-   第一版仅在 RouteWaypoint 保存成功签到的 Operation
    ID，不建独立操作记录表。
-   GPS 验证失败不保存失败记录。

### NFR-RW-004 安全性

-   写入操作必须验证 Firebase Authentication 身份。
-   服务端验证 Adventure 所有权。
-   不信任客户端直接提交的签到状态、签到时间或目标 POI 坐标。
-   公开 Adventure 查看者不得修改原始 Adventure。

### NFR-RW-005 可靠性

-   GPS 定位失败时提示重新尝试。
-   Apple POI 暂时不可用时不删除 Waypoint。
-   无法取得可信目标坐标时拒绝签到。
-   数据库事务失败时回滚。
-   网络中断时允许使用原 Operation ID 恢复请求结果。

### NFR-RW-006 性能

当前暂不设定具体响应时间和吞吐量指标。开发后通过接口基准测试及真实设备测试评估。需关注
Apple API 延迟、失败率及调用限制。

## 4. 权限规则

  操作                     Adventure Owner                 公开 Adventure 查看者   克隆副本 Owner
  ------------------------ ------------------------------- ----------------------- --------------------
  查看 Waypoint            允许                            允许，仅公开内容        允许
  添加、编辑、替换、删除   允许                            禁止                    允许
  调整顺序                 允许                            禁止                    允许
  修改签到半径             允许                            禁止                    允许
  GPS 签到                 满足 Adventure 状态要求时允许   禁止                    满足状态要求时允许
  直接修改签到状态         禁止                            禁止                    禁止

克隆后产生独立副本。克隆副本的 Owner 可以管理其 Waypoint；原始 Adventure
和副本的数据相互独立。

## 5. Waypoint 与 PointLeg 维护规则

### 5.1 线性结构

Waypoint 按顺序连接，例如 A → B → C → D。每两个相邻地点之间存在一个
PointLeg。不允许分支、跨 Route 端点或不连续连接。

### 5.2 添加中间地点

A → C 添加 B 后变为 A → B → C：

-   删除 A → C。
-   创建 A → B 和 B → C。
-   两条新路段继承原 A → C 的交通方式。

### 5.3 删除中间地点

A → B → C → D 删除 B 后变为 A → C → D：

-   删除 A → B、B → C。
-   创建 A → C。
-   保留 C → D。
-   新建 A → C 使用 Route 的 `default_transport_type`。
-   删除 B 及其 Clue、Conditions。

### 5.4 替换起点或终点

-   保留其他中间 Waypoint。
-   原地点的 Clue 和 Conditions 一起删除。
-   新地点创建独立记录，默认未签到。
-   重新维护受影响 PointLeg。

### 5.5 调整顺序

-   重新建立受影响 PointLeg。
-   所有受影响路段使用 Route 默认交通方式。
-   更新 `sort_order`，保证同一 Route 内唯一。

### 5.6 交通方式

-   `Route.default_transport_type` 是默认交通方式。
-   `PointLeg.transport_type` 是具体路段的交通方式。
-   添加中间地点时，新路段继承原路段交通方式。
-   删除中间地点或调整顺序时，新建或受影响路段使用 Route 默认交通方式。
-   PointLeg 的独立交通方式编辑由 Route/PointLeg 业务负责。

## 6. 状态变化

### 6.1 Waypoint

  当前状态   操作           结果
  ---------- -------------- --------------------------
  未签到     GPS 验证成功   已签到
  未签到     GPS 验证失败   保持未签到
  已签到     重复签到请求   保持已签到，不改签到时间
  已签到     取消签到       拒绝
  已签到     替换地点       旧记录删除，新记录未签到
  已签到     删除地点       记录及下级数据删除

### 6.2 Route

-   全部 Waypoint 已签到：完成。
-   存在未签到 Waypoint：未完成。
-   Clue 完成情况不参与判定。

### 6.3 Adventure

-   所有 Route 完成：`COMPLETED`。
-   结构修改导致某 Route 未完成：从 `COMPLETED` 回退到 `IN_PROGRESS`。
-   所有 Route 再次完成：恢复 `COMPLETED`。
-   Adventure 开始和手动 `ENDED` 由 Adventure 模块负责。`ENDED` 后 Route 状态变化与自动完成如何协调，留待接口设计前确认。

## 7. 异常处理

  异常                        处理
  --------------------------- --------------------------------
  未登录                      拒绝请求
  非 Owner 写入               拒绝
  Route 不存在                返回资源不存在
  Apple POI 无效              拒绝添加或替换
  Apple POI 暂时不可用        保留 Waypoint，提示重试
  GPS 定位失败或过期          拒绝签到，不改数据库
  GPS 精度不合格              拒绝签到，提示重新定位
  距离超过签到半径            拒绝签到
  Waypoint 已签到             返回已签到，不覆盖时间
  删除后只剩一个地点          拒绝删除
  排序值重复                  数据库唯一约束拒绝
  PointLeg 重建失败           整个结构修改事务回滚
  Clue 清理失败               整个删除/替换事务回滚
  Route 锁冲突                拒绝操作并提示重试
  Adventure 状态更新失败      签到事务回滚
  网络中断                    使用原 Operation ID 恢复或重试
  Operation ID 用于不同资源   拒绝请求

## 8. 事务与并发边界

### 8.1 结构性修改事务

添加、删除、替换、排序 Waypoint，以及删除 Route
时的下级数据清理，均涉及多表维护。关键步骤必须在同一事务中；任一步失败全部回滚。

### 8.2 签到事务

一次成功签到的以下操作必须处于同一数据库事务：

1.  更新 `is_checked`。
2.  写入 `checked_at`。
3.  保存 `check_in_operation_id`。
4.  重新计算 Route 完成情况。
5.  重新计算 Adventure 进度。
6.  提交事务。

任何关键步骤失败，全部回滚。Route 完成状态可实时计算，不写入独立字段。

### 8.3 并发控制

-   Route 结构性修改：Route 数据库锁 + Version 检查。
-   签到与结构修改：共用 Route 级别锁协调。
-   Adventure 进度：Adventure 级别数据库锁或 Version 控制。
-   锁模式、获取顺序和具体 Data Connect 实现待技术验证。

## 9. Apple POI 生命周期

-   数据库保存 `apple_place_id`。
-   Apple 官方地点信息由前端 MapKit 按需获取。
-   用户自定义名称和介绍作为 Wayfolio 自有内容保存。
-   签到时服务端通过 Apple Place ID 查询目标坐标，仅用于本次距离验证。
-   不长期保存 Apple 官方地图坐标。
-   不保存用户签到时的 GPS 坐标。
-   Apple POI 暂时不可用时不自动删除 Waypoint。
-   无法取得可信目标坐标时拒绝签到。

## 10. 数据模型与约束

  字段                      PostgreSQL 类型    约束及用途
  ------------------------- ------------------ ----------------------------
  `id`                      UUID               PK
  `route_id`                UUID               NOT NULL，FK → `routes.id`
  `apple_place_id`          TEXT               NOT NULL
  `display_name`            TEXT               NULL
  `icon`                    TEXT               NOT NULL
  `intro`                   TEXT               NULL
  `start_time`              VARCHAR(5)         NULL，`HH:mm`
  `end_time`                VARCHAR(5)         NULL，`HH:mm`
  `check_in_radius`         DOUBLE PRECISION   NOT NULL，DEFAULT 100.0
  `sort_order`              INTEGER            NOT NULL
  `is_checked`              BOOLEAN            NOT NULL，DEFAULT false
  `checked_at`              TIMESTAMPTZ        NULL
  `check_in_operation_id`   UUID               NULL，UNIQUE

约束：

-   `PRIMARY KEY(id)`。
-   `FOREIGN KEY(route_id) REFERENCES routes(id)`。
-   `UNIQUE(route_id, sort_order)`。
-   `apple_place_id` 不设置唯一约束；同一 Place ID 可对应多条独立 Waypoint 记录。
-   `UNIQUE(check_in_operation_id)`。
-   `check_in_radius NOT NULL DEFAULT 100.0`。
-   `is_checked NOT NULL DEFAULT false`。
-   `checked_at`、`check_in_operation_id` 允许 NULL。
-   PostgreSQL 可空 UNIQUE 约束允许多条 NULL。

## 11. 已确认的技术决策

  -----------------------------------------------------------------------------------------
  编号                    决策                    方案
  ----------------------- ----------------------- -----------------------------------------
  TD-RW-01                签到后端                优先验证 Data Connect
                                                  原生事务和条件更新；不足时使用 Cloud Run
                                                  / Cloud Functions

  TD-RW-02                Apple POI 坐标          服务端通过 Apple Place ID
                                                  获取坐标，仅用于本次签到

  TD-RW-03                Operation ID            RouteWaypoint 增加
                                                  `check_in_operation_id`，不建独立操作表

  TD-RW-04                签到半径                非空，默认 100 米

  TD-RW-05                GPS 失败记录            不保存失败记录；重新定位后使用新 ID

  TD-RW-06                签到时间                保存服务端生成的 `checked_at`

  TD-RW-07                位置隐私                不保存用户签到位置

  TD-RW-08                取消签到                不允许

  TD-RW-09                Route 完成              所有 Waypoint 签到；Clue 不参与

  TD-RW-10                Route 并发              Route 锁 + Version 检查

  TD-RW-11                Adventure 并发          Adventure 级别锁或 Version 控制

  TD-RW-12                事务                    关键多表操作全部成功才提交，否则回滚
  -----------------------------------------------------------------------------------------

## 12. 待技术验证事项

以下不是待确认的业务规则，而是开发前需要通过官方文档、编译或实际测试验证的实现细节。

### TV-RW-01 Data Connect 原生事务

验证 `@transaction`
是否覆盖所需多表写入、条件更新、回滚，以及同一事务内更新 Waypoint 和
Adventure 的能力。

### TV-RW-02 数据库锁与并发

验证 Data Connect 是否支持所需 Route/Adventure 行锁；验证 Version
检查、锁获取顺序及死锁处理。原生能力不足时，再通过服务端函数协调
PostgreSQL 事务。

### TV-RW-03 Apple Maps Server API

验证 Place ID 查询坐标能力、服务端认证、调用限制、失败处理及 Apple
地图数据临时处理和使用条款。

### TV-RW-04 Operation ID

验证可空 UUID UNIQUE 约束、重复请求识别、跨用户/跨资源复用 ID
的拒绝，以及并发签到下的唯一成功结果。

### TV-RW-05 Schema 与 PostgreSQL 映射

验证 `checkInRadius` 默认值、`checkedAt` 的可空
TIMESTAMPTZ、`checkInOperationId` 的可空 UUID UNIQUE，以及历史数据迁移。

## 13. 暂不实现的扩展功能

-   任意地图坐标地点。
-   GPS 位置历史轨迹。
-   复杂 GPS 反作弊系统及概率模型。
-   签到失败操作审计表。
-   通用 Operation 管理平台。
-   Apple POI 定期同步或自动修复。
-   多设备同时编辑。
-   独立 Route 完成状态字段。
-   Clue 完成参与 Route 完成判定。
-   管理员手动绕过 GPS 的签到入口。

## 14. 与其他模块的边界

### Adventure

负责 Adventure
创建、编辑、发布、克隆、删除、开始和整体进度。RouteWaypoint
在地点签到或路线结构变化后触发 Adventure 完成状态重新计算。

### Route

负责 Route
创建、编辑、删除、所属日期、排序、默认交通方式及线性结构。RouteWaypoint
负责 Route 内地点及其 PointLeg 关系维护。

### Clue

负责 Clue 和 Location、Question、Photo Conditions。Waypoint
删除或替换时，触发其下 Clue 和 Conditions 清理。Clue 完成不影响 Route
完成判定。

### PointLeg

负责相邻 Waypoint 之间的路段、交通方式及顺序。Waypoint
增删、替换和排序时同步维护 PointLeg。

## 15. 文档使用约定

1.  本文档是 RouteWaypoint 模块的业务需求依据。
2.  Codex 设计 Query 和 Mutation 时必须遵守已确认规则。
3.  不得擅自改变线性结构、签到条件、完成规则和权限。
4.  待技术验证事项不得误认为已经实现。
5.  如果技术栈无法满足某项规则，先报告限制和替代方案，不得静默改变业务规则。
6.  本文档不定义具体 GraphQL Query、Mutation、Resolver 或 Cloud
    Functions 代码。
7.  后续签到 Mutation 必须每次验证 GPS、目标 Apple POI 坐标、定位精度和半径；只允许服务端写入 `is_checked`、`checked_at` 和 `check_in_operation_id`，并重新计算 Route 与 Adventure 进度。Schema 默认值与可空性不能替代这些验证和状态联动。
