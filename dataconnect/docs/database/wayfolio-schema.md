# Schema: Copy of wayfolio

Database: pgsql
Tables: 10
Columns are NOT NULL unless marked nullable.

## users

id: varchar(128) PK
username: varchar(50) unique
nickname: varchar(50)
avatar_url: text nullable -- 头像链接，可空
intro: text default:'the user says nothing' -- 自我介绍
created_at: timestamptz -- 用户账号创建时间，timestampt是带时区语义的时间点

## adventures

id: uuid PK -- 自动生成
name: text
brief: text nullable
intro: text default:‘’
types: enum[] -- 一份 Adventure 可以同时属于多个类型，（Array type 是 PostgreSQL 专用功能，可以将字段标记为数组类型。）
image: text nullable
day_count: int -- 要check范围在1-7，但这里没有设置约束的地方，所以我们在后端创建、更新冒险的时候要记得校验
visibility: enum default:PRIVATE -- 用户创建冒险时，默认不公开。只有用户主动发布，才把 visibility 修改为 PUBLIC。
owner_id: varchar(128) FK indexed -- 关联user，当前副本的所有者
source_adventure_id: uuid FK indexed nullable -- source_adventure_id 是自关联外键，设置约束ON DELETE SET NULL，这样就不会因为原作者删除冒险，而导致其他用户的副本也消失。
created_at: timestamptz default:now()
updated_at: timestamptz default:now() -- DEFAULT now() 不会自动更新,要在后端逻辑中处理
creator_id: varchar(128) FK -- 原始创建者，保留来源作者
progress_status: enum

## routes

id: uuid PK
name: text
brief: text
intro: text
day: int
sort_order: int -- 我们可以根据order大小确定起点和终点，不用额外设置字段。后续添加组合唯一约束： UNIQUE (adventure_id, day, sort_order) 防止同一天出现两个相同的排序位置。
default_transport_type: enum -- 默认通行方式
adventure_id: uuid FK indexed -- route所属的adventure

## notes

id: uuid PK
adventure_id: uuid FK indexed
sort_order: int
icon: text
body: text

## route_waypoints

id: uuid PK
route_id: uuid FK -- 所属路线
apple_place_id: text -- apple官方地点ID
display_name: text nullable -- 自定义现实名称
icon: text -- 地点图标
intro: text nullable
start_time: time nullable -- 计划开始到访时间
end_time: time nullable -- 计划结束访问时间
check_in_radius: double precision nullable -- 允许打卡半径
sort_order: int -- 地点排列顺序
is_checked: boolean -- 是否已经完成签到

## point_legs

id: uuid PK
route_id: uuid FK indexed
starting_route_waypoint_id: uuid FK indexed
ending_route_waypoint_id: uuid FK indexed
transport_type: enum -- 复用 transport_type 枚举类型，与 routes.default_transport_type 共用
sort_order: int

## clues

id: uuid PK
name: text
brief: text nullable
detail: text
icon: text
is_completed: boolean -- 线索是否完成
sort_order: int
route_waypoint_id: uuid FK indexed

## clue_location_conditions -- 位置验证条件

clue_id: uuid FK indexed
latitude: double precision
longitude: double precision
radius: double precision
is_completed: boolean
id: uuid PK

## clue_question_conditions

clue_id: uuid FK indexed
question: text
answer: text
response: text nullable -- 用户提交的答案可以为空
hint: text
is_completed: boolean
id: uuid PK

## clue_photo_conditions

clue_id: uuid FK indexed
name: text
is_completed: boolean
reference_image_url: text
id: uuid PK

## Relationships

users.id → adventures.owner_id (one-to-many)
adventures.id → notes.adventure_id (one-to-many)
route_waypoints.id → point_legs.starting_route_waypoint_id (one-to-many)
route_waypoints.id → point_legs.ending_route_waypoint_id (one-to-many)
route_waypoints.id → clues.route_waypoint_id (one-to-many)
clues.id → clue_location_conditions.clue_id (one-to-many)
clues.id → clue_question_conditions.clue_id (one-to-many)
clues.id → clue_photo_conditions.clue_id (one-to-many)
users.id → adventures.creator_id (one-to-many)
adventures.id → routes.adventure_id (one-to-many)
routes.id → route_waypoints.route_id (one-to-many)
adventures.source_adventure_id → adventures.id (many-to-one)
routes.id → point_legs.route_id (one-to-many)

## Groups

clue: clues, clue_location_conditions, clue_question_conditions, clue_photo_conditions
route: routes, route_waypoints, point_legs

## Enums

adventures.types: HIKING, CITY_WALK, FESTIVAL, PILGRIMAGE
adventures.visibility: PRIVATE, PUBLIC
adventures.progress_status: not_started, in_progress, completed
routes.default_transport_type: walking, cycling, automobile, transit
point_legs.transport_type: walking, cycling, automobile, transit

## Indexes

routes.a4ce4e37-5ac7-48cb-bea7-e86c31b51020 (unique): adventure_id, day, sort_order
notes.c91d62a4-b094-4ae3-bb41-163617d9b188 (unique): adventure_id, sort_order
point_legs.5595f571-05f4-45c7-b61d-75b3c8c4960f (unique): starting_route_waypoint_id
point_legs.c47b625b-9599-4881-b4c3-f801540eba37 (unique): ending_route_waypoint_id
point_legs.d76193a5-a862-4186-a3c6-da2676643619 (unique): route_id, sort_order
clues.f6cb7abe-31ef-4a5d-9b40-0e6050f66891 (unique): route_waypoint_id, sort_order

---

If you suggest changes to this schema, ALSO return them as a DrawSQL patch: one fenced ```json code block, so I can apply them to my diagram. If you are only answering a question, skip the patch.

Patch rules:

- One JSON object with "strategy": "merge"; combine every change into that single patch.
- Reference tables and columns by name. Only include what changes — omit unchanged columns and unused optional fields.
- Column: {"name","type","length","is_primary_key","is_auto_increment","is_nullable","is_unique_key","is_index","is_unsigned","default","enum_values"} — use exact type names for pgsql as shown in the schema above.
- Relationship: {"type":"one-to-many","source_table":"users","source_column":"id","target_table":"posts","target_column":"user_id"} — for "one-to-many" the source is the "one" side; for "many-to-one" the source is the "many" (foreign-key) side. Prefer "one-to-many".
- Add "default_type" ("string" | "function" | "number" | "boolean") when a default could be misread — a literal string "CURRENT_TIMESTAMP" or "0" needs "default_type":"string".
- SET columns (MySQL) list their members in "set_values", not "enum_values".
- Index: {"indexes":[{"name":"idx_posts_user_created","type":"index","columns":["user_id","created_at"]}]} on its table — "type" is "index" or "unique"; delete via "deletions".
- Group: {"name":"Billing"}. A group never lists its members — put "parent_name":"Billing" on each table that belongs to it.
- Sticky note: {"sticky_notes":[{"content":"..."}]}.
- Delete via "deletions"; rename via "old_name". Do not include left/top coordinates.

Examples:
Add table: `{"strategy":"merge","tables":[{"name":"posts","comment":"Blog posts","columns":[{"name":"id","type":"bigint","is_primary_key":true,"is_auto_increment":true},{"name":"user_id","type":"bigint","is_index":true},{"name":"title","type":"varchar","length":255},{"name":"body","type":"text","is_nullable":true},{"name":"created_at","type":"timestamp","is_nullable":true},{"name":"updated_at","type":"timestamp","is_nullable":true}]}]}`
Rename table and column (use old_name only when renaming): `{"strategy":"merge","tables":[{"name":"articles","old_name":"posts","columns":[{"name":"content","old_name":"body"}]}]}`
Delete: `{"strategy":"merge","deletions":{"tables":["tmp"],"columns":[{"table":"users","columns":["legacy"]}],"relationships":[{"source_table":"users","source_column":"id","target_table":"posts","target_column":"user_id"}]}}`
Multiple groups with nested tables (every table sets parent_name): `{"strategy":"merge","groups":[{"name":"Auth"},{"name":"Content"}],"tables":[{"name":"users","parent_name":"Auth","columns":[{"name":"id","type":"bigint","is_primary_key":true,"is_auto_increment":true}]},{"name":"roles","parent_name":"Auth","columns":[{"name":"id","type":"bigint","is_primary_key":true,"is_auto_increment":true}]},{"name":"posts","parent_name":"Content","columns":[{"name":"id","type":"bigint","is_primary_key":true,"is_auto_increment":true}]}]}`
