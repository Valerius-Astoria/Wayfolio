# User 模块需求文档

## 1. 模块概述（Overview）

User 模块负责维护 Wayfolio 用户的应用内个人资料，并将 Firebase Authentication 的用户身份与 PostgreSQL 中的 User 记录关联。

Firebase Auth 负责用户注册、登录、退出登录及身份认证。User 模块负责用户资料的初始化、查询和修改。

User 模块为 Adventure 等其他业务模块提供统一的用户身份标识及关联基础。

### 1.1 数据模型

User 实体包含以下字段：

| 字段      | 类型        | 必填 | 说明                                 |
| --------- | ----------- | ---- | ------------------------------------ |
| id        | String(128) | 是   | 用户唯一标识，对应 Firebase Auth UID |
| username  | String(50)  | 是   | 用户名，全局唯一，区分大小写         |
| nickname  | String(50)  | 是   | 用户展示昵称，允许重复               |
| avatarUrl | String      | 否   | 用户头像图片 URL                     |
| motto     | String      | 否   | 用户个人签名                         |
| intro     | String      | 否   | 用户个人简介                         |
| createdAt | Timestamp   | 是   | 用户记录创建时间                     |

### 1.2 系统职责

- Firebase Authentication 负责用户注册、登录、退出登录及身份认证。
- Firebase Storage 负责用户头像图片的存储。
- PostgreSQL User 表负责保存用户的应用内个人资料。
- Firebase Data Connect 提供用户资料的 GraphQL 查询和修改接口。
- User 模块为其他业务模块提供稳定的用户 ID。

---

## 2. 功能需求（Functional Requirements）

### FR-USER-001：用户资料初始化

用户通过 Firebase Authentication 成功注册后，系统应创建对应的 PostgreSQL User 记录。

初始化时需要提供以下信息：

- `id`：使用经过身份认证的 Firebase Auth UID。
- `username`：用户设置的用户名。
- `nickname`：用户设置的展示昵称。
- `avatarUrl`：允许为空。
- `motto`：允许为空。
- `intro`：允许为空。
- `createdAt`：由数据库自动生成。

系统不得允许客户端使用其他用户的 UID 创建个人资料。用户 ID 必须来自经过验证的 Firebase Auth 身份。

### FR-USER-002：用户资料初始化重试

如果 Firebase Auth 注册成功，但 PostgreSQL User 记录创建失败，系统应允许使用相同 UID 重新执行初始化。

具体要求：

1. 相同 UID 不得创建重复的 User 记录。
2. 如果对应 User 记录已经存在，应返回已有记录，不得覆盖已有个人资料。
3. 如果 username 已被其他用户占用，应拒绝初始化，并返回用户名冲突结果。
4. 初始化操作应支持安全重试。
5. 初始化失败不得导致已有用户资料被意外修改。

### FR-USER-003：个人资料查询

已登录用户可以查询自己的完整个人资料。

查询结果应包含：

- `id`
- `username`
- `nickname`
- `avatarUrl`
- `motto`
- `intro`
- `createdAt`

用户只能通过自己的 Firebase Auth UID 获取对应的个人资料。

### FR-USER-004：个人资料修改

用户可以修改自己的个人资料。

允许修改的字段：

- `nickname`
- `avatarUrl`
- `motto`
- `intro`

字段修改权限如下：

| 字段      | 是否允许修改 |
| --------- | ------------ |
| id        | 不允许       |
| username  | 不允许       |
| nickname  | 允许         |
| avatarUrl | 允许         |
| motto     | 允许         |
| intro     | 允许         |
| createdAt | 不允许       |

修改操作必须验证当前 Firebase Auth 身份。用户只能修改自己的资料，不允许通过传入其他用户 ID 修改他人的个人资料。

### FR-USER-005：用户名唯一性

系统必须保证所有用户的 `username` 全局唯一。

用户名采用区分大小写的比较规则。

例如：

| 用户名           | 是否允许同时存在 |
| ---------------- | ---------------- |
| Wayfolio         | 允许             |
| wayfolio         | 允许             |
| WAYFOLIO         | 允许             |
| Wayfolio（重复） | 不允许           |

用户名创建后不允许修改。

数据库必须通过唯一约束保证用户名唯一性，不能仅依赖前端检查。

### FR-USER-006：公开用户资料查询

系统允许用户查询其他用户的公开个人资料。

公开资料包含以下字段：

- `username`
- `nickname`
- `avatarUrl`
- `motto`
- `intro`

公开查询不得返回不属于公开范围的内部数据或认证信息。

第一版支持根据用户 ID 查询指定用户的公开资料，不要求实现用户搜索功能。

### FR-USER-007：用户身份关联

User 模块为其他业务模块提供统一的用户 ID。

例如：

- `Adventure.ownerId`：Adventure 当前所有者。
- `Adventure.creatorId`：Adventure 最初创建者。

其他业务模块引用的 User 必须真实存在。

用户 ID 创建后保持稳定，不允许通过个人资料修改操作变更。

---

## 3. 非功能需求（Non-functional Requirements）

### NFR-USER-001：身份安全

所有个人资料修改操作必须验证 Firebase Auth 身份。不得信任客户端自行提交的用户身份标识。

### NFR-USER-002：身份一致性

Firebase Auth UID 必须与 PostgreSQL User 表中的 `id` 保持一致。

### NFR-USER-003：并发安全

用户名唯一性必须由 PostgreSQL 唯一约束保证。

当多个用户同时尝试创建相同用户名时，最多只能有一个请求成功。

### NFR-USER-004：初始化幂等性

相同 Firebase Auth UID 的用户初始化请求应支持安全重试。

重复请求不得创建重复记录，也不得覆盖已有用户资料。

### NFR-USER-005：数据安全

PostgreSQL User 表不保存用户密码和邮箱。

用户认证信息由 Firebase Authentication 管理。

### NFR-USER-006：数据隔离

用户只能查询和修改自己的完整个人资料。

其他用户只能通过公开资料查询接口访问允许公开的字段。

### NFR-USER-007：数据完整性

其他业务模块引用的 User 必须真实存在。User ID 应保持稳定，避免影响 Adventure 等业务数据的关联关系。

---

## 4. 数据约束（Data Constraints）

### 4.1 字段约束

| 字段      | 数据类型     | 约束                         |
| --------- | ------------ | ---------------------------- |
| id        | varchar(128) | 主键，对应 Firebase Auth UID |
| username  | varchar(50)  | 非空、唯一、区分大小写       |
| nickname  | varchar(50)  | 非空，允许重复               |
| avatarUrl | String       | 可空                         |
| motto     | String       | 可空                         |
| intro     | String       | 可空                         |
| createdAt | Timestamp    | 非空，由数据库自动生成       |

### 4.2 具体约束规则

1. `id` 必须与经过认证的 Firebase Auth UID 一致。
2. `username` 必须唯一，区分大小写。
3. `username` 不允许为空或仅包含空白字符。
4. `username` 创建后不允许修改。
5. `nickname` 不允许为空或仅包含空白字符。
6. `nickname` 允许重复，创建后可以修改。
7. `avatarUrl`、`motto` 和 `intro` 均允许为空。
8. `avatarUrl` 保存头像图片的资源 URL，不直接保存图片二进制数据。
9. `createdAt` 由数据库自动生成，不允许客户端指定。
10. `id` 和 `createdAt` 不允许通过个人资料修改操作变更。

用户名和昵称的最大长度按照当前 Schema 的 50 个字符执行。

用户名允许使用的字符范围，以及 `motto`、`intro` 的最大长度，暂不额外规定，后续根据前端输入设计和实际产品需要确定。

---

## 5. 业务边界（Scope and Boundaries）

### 5.1 User 模块负责的功能

- 用户资料初始化。
- 当前用户完整资料查询。
- 当前用户个人资料修改。
- 用户名唯一性约束。
- 其他用户公开资料查询。
- 为其他业务模块提供稳定的用户 ID。

### 5.2 User 模块不负责的功能

| 功能                 | 负责方           | 说明                         |
| -------------------- | ---------------- | ---------------------------- |
| 用户注册             | Firebase Auth    | 创建 Firebase 身份           |
| 用户登录             | Firebase Auth    | 验证用户身份                 |
| 用户退出登录         | Firebase Auth    | 结束当前登录状态             |
| 密码管理             | Firebase Auth    | 密码修改及重置               |
| 邮箱验证             | Firebase Auth    | 邮箱认证                     |
| 头像文件上传         | Firebase Storage | 保存头像图片                 |
| 头像 URL 保存        | User             | 保存 Storage 返回的 URL      |
| Adventure 所有权验证 | Adventure        | 判断当前用户是否具有操作权限 |
| 用户搜索             | 暂不实现         | 第一版不提供用户搜索功能     |
| 用户关注与私信       | 暂不实现         | 不属于第一版业务范围         |
| 用户账号注销         | 暂不实现         | 后续统一设计                 |

### 5.3 头像管理

头像图片由 Firebase Storage 保存，User 模块只负责保存和查询头像 URL。

基本流程：

1. 用户在前端选择头像。
2. 前端完成图片裁切。
3. 前端将图片上传至 Firebase Storage。
4. 获取上传后的图片 URL。
5. 调用个人资料修改接口。
6. PostgreSQL 更新 `avatarUrl`。

User 模块不负责图片文件上传和删除。

### 5.4 个人资料公开范围

其他用户可以查看指定用户的以下资料：

- username
- nickname
- avatarUrl
- motto
- intro

第一版不提供用户搜索、关注和私信功能。

### 5.5 账号注销

第一版暂不实现账号注销。

后续需要统一考虑：

- Firebase Auth 账号删除。
- PostgreSQL User 记录处理。
- 用户拥有的 Adventure 如何处理。
- 公开 Adventure 的归属和访问权限。
- 克隆副本与原始 Adventure 的关联关系。

在账号注销规则明确之前，不应直接删除仍被其他业务数据引用的 User 记录。

---

## 6. 接口需求（Interface Requirements）

根据上述功能需求，第一版规划以下四个核心 GraphQL 操作。

| 类型     | 接口名称             | 对应需求         | 功能                 |
| -------- | -------------------- | ---------------- | -------------------- |
| Mutation | InitializeUser       | FR-USER-001、002 | 初始化用户资料       |
| Query    | GetMyProfile         | FR-USER-003      | 查询当前用户完整资料 |
| Mutation | UpdateMyProfile      | FR-USER-004      | 修改当前用户个人资料 |
| Query    | GetPublicUserProfile | FR-USER-006      | 查询其他用户公开资料 |

### 6.1 InitializeUser

在 Firebase Auth 注册成功后创建 PostgreSQL User 记录。

需要支持相同 UID 的安全重试，不得覆盖已有资料。

### 6.2 GetMyProfile

获取当前登录用户的完整个人资料。

用户身份从 Firebase Auth 获取，不由客户端任意指定。

### 6.3 UpdateMyProfile

修改当前用户允许修改的个人资料字段。

不允许修改 `id`、`username` 和 `createdAt`。

### 6.4 GetPublicUserProfile

根据指定用户 ID 获取其公开个人资料。

只返回公开字段，不返回内部关联信息。

### 6.5 用户名可用性检查

第一版不强制要求单独实现用户名可用性查询接口。

如果前端注册页面需要提前检查用户名，可以增加相应 Query。但最终用户名是否可用，仍以数据库唯一约束为准。

---

## 7. 第一版不实现的功能（Out of Scope）

以下功能不纳入第一版 User 模块开发范围：

1. 用户搜索。
2. 用户关注及粉丝系统。
3. 用户之间的私信。
4. 用户账号注销。
5. 修改 username。
6. 在 PostgreSQL 中保存邮箱和密码。
7. 通过 Data Connect 上传头像文件。

上述功能可以根据后续产品需求进行扩展。

---

## 8. 需求总结（Summary）

User 模块以 Firebase Auth 为身份认证基础，以 PostgreSQL 为用户资料存储，负责维护 Wayfolio 的用户个人资料。

第一版重点实现用户资料初始化、初始化安全重试、个人资料查询、个人资料修改和公开资料查询。

User ID 与 Firebase Auth UID 保持一致。用户名全局唯一且区分大小写。用户只能修改自己的个人资料，其他用户只能查询允许公开的信息。

User 模块为 Adventure、Route 等其他业务模块提供稳定的用户身份关联基础。

本模块按照“需求设计—接口设计—接口实现—接口测试”的迭代开发流程推进。
