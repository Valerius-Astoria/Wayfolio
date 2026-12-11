CREATE TABLE "users"(
    "id" VARCHAR(128) NOT NULL,
    "username" VARCHAR(50) NOT NULL,
    "nickname" VARCHAR(50) NOT NULL,
    "avatar_url" TEXT NULL,
    "intro" TEXT NOT NULL DEFAULT 'the user says nothing',
    "created_at" TIMESTAMP(0) WITH
        TIME zone NOT NULL
);
ALTER TABLE
    "users" ADD PRIMARY KEY("id");
ALTER TABLE
    "users" ADD CONSTRAINT "users_username_unique" UNIQUE("username");
COMMENT
ON COLUMN
    "users"."avatar_url" IS '头像链接，可空';
COMMENT
ON COLUMN
    "users"."intro" IS '自我介绍';
COMMENT
ON COLUMN
    "users"."created_at" IS '用户账号创建时间，timestampt是带时区语义的时间点';
CREATE TABLE "adventures"(
    "id" UUID NOT NULL,
    "name" TEXT NOT NULL,
    "brief" TEXT NULL,
    "intro" TEXT NOT NULL DEFAULT '‘’',
    "types" VARCHAR(255) CHECK
        (
            "types" IN(
                'HIKING',
                'CITY_WALK',
                'FESTIVAL',
                'PILGRIMAGE'
            )
        )[] NOT NULL,
        "image" TEXT NULL,
        "day_count" INTEGER NOT NULL,
        "visibility" VARCHAR(255)
    CHECK
        (
            "visibility" IN('PRIVATE', 'PUBLIC')
        ) NOT NULL DEFAULT 'PRIVATE',
        "owner_id" VARCHAR(128) NOT NULL,
        "source_adventure_id" UUID NULL,
        "created_at" TIMESTAMP(0)
    WITH
        TIME zone NOT NULL DEFAULT NOW(), "updated_at" TIMESTAMP(0)
    WITH
        TIME zone NOT NULL DEFAULT NOW(), "creator_id" VARCHAR(128) NOT NULL,
        "progress_status" VARCHAR(255)
    CHECK
        (
            "progress_status" IN(
                'not_started',
                'in_progress',
                'completed'
            )
        ) NOT NULL);
ALTER TABLE
    "adventures" ADD PRIMARY KEY("id");
CREATE INDEX "adventures_owner_id_index" ON
    "adventures"("owner_id");
CREATE INDEX "adventures_source_adventure_id_index" ON
    "adventures"("source_adventure_id");
COMMENT
ON COLUMN
    "adventures"."id" IS '自动生成';
COMMENT
ON COLUMN
    "adventures"."types" IS '一份 Adventure 可以同时属于多个类型，（Array type 是 PostgreSQL 专用功能，可以将字段标记为数组类型。）';
COMMENT
ON COLUMN
    "adventures"."day_count" IS '要check范围在1-7，但这里没有设置约束的地方，所以我们在后端创建、更新冒险的时候要记得校验';
COMMENT
ON COLUMN
    "adventures"."visibility" IS '用户创建冒险时，默认不公开。只有用户主动发布，才把 visibility 修改为 PUBLIC。';
COMMENT
ON COLUMN
    "adventures"."owner_id" IS '关联user，当前副本的所有者';
COMMENT
ON COLUMN
    "adventures"."source_adventure_id" IS 'source_adventure_id 是自关联外键，设置约束ON DELETE SET NULL，这样就不会因为原作者删除冒险，而导致其他用户的副本也消失。';
COMMENT
ON COLUMN
    "adventures"."updated_at" IS 'DEFAULT now() 不会自动更新,要在后端逻辑中处理';
COMMENT
ON COLUMN
    "adventures"."creator_id" IS '原始创建者，保留来源作者';
CREATE TABLE "routes"(
    "id" UUID NOT NULL,
    "name" TEXT NOT NULL,
    "brief" TEXT NOT NULL,
    "intro" TEXT NOT NULL,
    "day" INTEGER NOT NULL,
    "sort_order" INTEGER NOT NULL,
    "default_transport_type" VARCHAR(255) CHECK
        (
            "default_transport_type" IN(
                'walking',
                'cycling',
                'automobile',
                'transit'
            )
        ) NOT NULL,
        "adventure_id" UUID NOT NULL
);
ALTER TABLE
    "routes" ADD CONSTRAINT "routes_adventure_id_day_sort_order_unique" UNIQUE("adventure_id", "day", "sort_order");
ALTER TABLE
    "routes" ADD PRIMARY KEY("id");
CREATE INDEX "routes_adventure_id_index" ON
    "routes"("adventure_id");
COMMENT
ON COLUMN
    "routes"."sort_order" IS '我们可以根据order大小确定起点和终点，不用额外设置字段。后续添加组合唯一约束：
UNIQUE (adventure_id, day, sort_order)
防止同一天出现两个相同的排序位置。';
COMMENT
ON COLUMN
    "routes"."default_transport_type" IS '默认通行方式';
COMMENT
ON COLUMN
    "routes"."adventure_id" IS 'route所属的adventure';
CREATE TABLE "notes"(
    "id" UUID NOT NULL,
    "adventure_id" UUID NOT NULL,
    "sort_order" INTEGER NOT NULL,
    "icon" TEXT NOT NULL,
    "body" TEXT NOT NULL
);
ALTER TABLE
    "notes" ADD CONSTRAINT "notes_adventure_id_sort_order_unique" UNIQUE("adventure_id", "sort_order");
ALTER TABLE
    "notes" ADD PRIMARY KEY("id");
CREATE INDEX "notes_adventure_id_index" ON
    "notes"("adventure_id");
CREATE TABLE "route_waypoints"(
    "id" UUID NOT NULL,
    "route_id" UUID NOT NULL,
    "apple_place_id" TEXT NOT NULL,
    "display_name" TEXT NULL,
    "icon" TEXT NOT NULL,
    "intro" TEXT NULL,
    "start_time" TIME(0) WITHOUT TIME ZONE NULL,
    "end_time" TIME(0) WITHOUT TIME ZONE NULL,
    "check_in_radius" DOUBLE PRECISION NOT NULL DEFAULT 100,
    "sort_order" INTEGER NOT NULL,
    "is_checked" BOOLEAN NOT NULL,
    "checked_at" TIMESTAMP(0) WITH
        TIME zone NULL,
        "check_in_operation_id" UUID NULL
);
ALTER TABLE
    "route_waypoints" ADD CONSTRAINT "route_waypoints_check_in_operation_id_unique" UNIQUE("check_in_operation_id");
ALTER TABLE
    "route_waypoints" ADD CONSTRAINT "route_waypoints_route_id_sort_order_unique" UNIQUE("route_id", "sort_order");
ALTER TABLE
    "route_waypoints" ADD PRIMARY KEY("id");
COMMENT
ON COLUMN
    "route_waypoints"."route_id" IS '所属路线';
COMMENT
ON COLUMN
    "route_waypoints"."apple_place_id" IS 'apple官方地点ID';
COMMENT
ON COLUMN
    "route_waypoints"."display_name" IS '自定义现实名称';
COMMENT
ON COLUMN
    "route_waypoints"."icon" IS '地点图标';
COMMENT
ON COLUMN
    "route_waypoints"."start_time" IS '计划开始到访时间';
COMMENT
ON COLUMN
    "route_waypoints"."end_time" IS '计划结束访问时间';
COMMENT
ON COLUMN
    "route_waypoints"."check_in_radius" IS '允许打卡半径';
COMMENT
ON COLUMN
    "route_waypoints"."sort_order" IS '地点排列顺序';
COMMENT
ON COLUMN
    "route_waypoints"."is_checked" IS '是否已经完成签到';
COMMENT
ON COLUMN
    "route_waypoints"."check_in_operation_id" IS '实现签到 Operation ID 幂等';
CREATE TABLE "point_legs"(
    "id" UUID NOT NULL,
    "route_id" UUID NOT NULL,
    "starting_route_waypoint_id" UUID NOT NULL,
    "ending_route_waypoint_id" UUID NOT NULL,
    "transport_type" VARCHAR(255) CHECK
        (
            "transport_type" IN(
                'walking',
                'cycling',
                'automobile',
                'transit'
            )
        ) NOT NULL,
        "sort_order" INTEGER NOT NULL
);
ALTER TABLE
    "point_legs" ADD CONSTRAINT "point_legs_starting_route_waypoint_id_unique" UNIQUE("starting_route_waypoint_id");
ALTER TABLE
    "point_legs" ADD CONSTRAINT "point_legs_ending_route_waypoint_id_unique" UNIQUE("ending_route_waypoint_id");
ALTER TABLE
    "point_legs" ADD CONSTRAINT "point_legs_route_id_sort_order_unique" UNIQUE("route_id", "sort_order");
ALTER TABLE
    "point_legs" ADD PRIMARY KEY("id");
CREATE INDEX "point_legs_route_id_index" ON
    "point_legs"("route_id");
CREATE INDEX "point_legs_starting_route_waypoint_id_index" ON
    "point_legs"("starting_route_waypoint_id");
CREATE INDEX "point_legs_ending_route_waypoint_id_index" ON
    "point_legs"("ending_route_waypoint_id");
COMMENT
ON COLUMN
    "point_legs"."transport_type" IS '复用  transport_type 枚举类型，与 routes.default_transport_type 共用';
CREATE TABLE "clues"(
    "id" UUID NOT NULL,
    "name" TEXT NOT NULL,
    "brief" TEXT NULL,
    "detail" TEXT NOT NULL,
    "icon" TEXT NOT NULL,
    "is_completed" BOOLEAN NOT NULL,
    "sort_order" INTEGER NOT NULL,
    "route_waypoint_id" UUID NOT NULL
);
ALTER TABLE
    "clues" ADD CONSTRAINT "clues_route_waypoint_id_sort_order_unique" UNIQUE("route_waypoint_id", "sort_order");
ALTER TABLE
    "clues" ADD PRIMARY KEY("id");
CREATE INDEX "clues_route_waypoint_id_index" ON
    "clues"("route_waypoint_id");
COMMENT
ON COLUMN
    "clues"."is_completed" IS '线索是否完成';
CREATE TABLE "clue_location_conditions"(
    "clue_id" UUID NOT NULL,
    "latitude" DOUBLE PRECISION NOT NULL,
    "longitude" DOUBLE PRECISION NOT NULL,
    "radius" DOUBLE PRECISION NOT NULL,
    "guide" TEXT NOT NULL DEFAULT 'Move to the right position',
    "is_completed" BOOLEAN NOT NULL,
    "id" UUID NOT NULL
);
COMMENT
ON TABLE
    "clue_location_conditions" IS '位置验证条件';
ALTER TABLE
    "clue_location_conditions" ADD CONSTRAINT "clue_location_conditions_clue_id_unique" UNIQUE("clue_id");
ALTER TABLE
    "clue_location_conditions" ADD PRIMARY KEY("id");
CREATE TABLE "clue_question_conditions"(
    "clue_id" UUID NOT NULL,
    "question" TEXT NOT NULL,
    "answer" TEXT NOT NULL,
    "response" TEXT NULL,
    "hint" TEXT NOT NULL,
    "is_completed" BOOLEAN NOT NULL,
    "id" UUID NOT NULL
);
CREATE INDEX "clue_question_conditions_clue_id_index" ON
    "clue_question_conditions"("clue_id");
ALTER TABLE
    "clue_question_conditions" ADD PRIMARY KEY("id");
COMMENT
ON COLUMN
    "clue_question_conditions"."response" IS '用户提交的答案可以为空';
CREATE TABLE "clue_photo_conditions"(
    "clue_id" UUID NOT NULL,
    "name" TEXT NOT NULL,
    "is_completed" BOOLEAN NOT NULL,
    "reference_image_url" TEXT NOT NULL,
    "id" UUID NOT NULL
);
CREATE INDEX "clue_photo_conditions_clue_id_index" ON
    "clue_photo_conditions"("clue_id");
ALTER TABLE
    "clue_photo_conditions" ADD PRIMARY KEY("id");
ALTER TABLE
    "point_legs" ADD CONSTRAINT "point_legs_ending_route_waypoint_id_foreign" FOREIGN KEY("ending_route_waypoint_id") REFERENCES "route_waypoints"("id");
ALTER TABLE
    "clue_photo_conditions" ADD CONSTRAINT "clue_photo_conditions_clue_id_foreign" FOREIGN KEY("clue_id") REFERENCES "clues"("id");
ALTER TABLE
    "routes" ADD CONSTRAINT "routes_adventure_id_foreign" FOREIGN KEY("adventure_id") REFERENCES "adventures"("id");
ALTER TABLE
    "clues" ADD CONSTRAINT "clues_route_waypoint_id_foreign" FOREIGN KEY("route_waypoint_id") REFERENCES "route_waypoints"("id");
ALTER TABLE
    "point_legs" ADD CONSTRAINT "point_legs_route_id_foreign" FOREIGN KEY("route_id") REFERENCES "routes"("id");
ALTER TABLE
    "clue_question_conditions" ADD CONSTRAINT "clue_question_conditions_clue_id_foreign" FOREIGN KEY("clue_id") REFERENCES "clues"("id");
ALTER TABLE
    "adventures" ADD CONSTRAINT "adventures_creator_id_foreign" FOREIGN KEY("creator_id") REFERENCES "users"("id");
ALTER TABLE
    "clue_location_conditions" ADD CONSTRAINT "clue_location_conditions_clue_id_foreign" FOREIGN KEY("clue_id") REFERENCES "clues"("id");
ALTER TABLE
    "notes" ADD CONSTRAINT "notes_adventure_id_foreign" FOREIGN KEY("adventure_id") REFERENCES "adventures"("id");
ALTER TABLE
    "point_legs" ADD CONSTRAINT "point_legs_starting_route_waypoint_id_foreign" FOREIGN KEY("starting_route_waypoint_id") REFERENCES "route_waypoints"("id");
ALTER TABLE
    "adventures" ADD CONSTRAINT "adventures_owner_id_foreign" FOREIGN KEY("owner_id") REFERENCES "users"("id");
ALTER TABLE
    "route_waypoints" ADD CONSTRAINT "route_waypoints_route_id_foreign" FOREIGN KEY("route_id") REFERENCES "routes"("id");
ALTER TABLE
    "adventures" ADD CONSTRAINT "adventures_source_adventure_id_foreign" FOREIGN KEY("source_adventure_id") REFERENCES "adventures"("id");
