# 微信风格 IM 设计稿后端技术方案

## 1. 文档目标

本文档基于当前设计稿中的 5 个页面输出后端技术方案，目标是定义支撑 `聊天列表`、`聊天详情`、`通讯录`、`发现`、`我的` 五类页面所需的后端能力、领域模型、API 契约和实时消息机制。

页面范围：

- 聊天列表
- 聊天详情
- 通讯录
- 发现
- 我的

说明：

- 本文档聚焦首期可落地实现，不把朋友圈、扫一扫、摇一摇、视频号、小程序等完整业务域纳入首期强依赖。
- 发现页在 P0 仅作为配置驱动入口页处理。

---

## 2. 业务范围定义

## 2.1 P0 必须支撑的能力

- 用户身份识别与鉴权
- 会话列表查询
- 会话详情查询
- 历史消息分页
- 文本消息发送
- 已读状态上报
- 在线状态展示
- 联系人列表与搜索
- 发现页入口配置与运营卡片配置
- 我的页资料与菜单配置
- WebSocket 实时推送

## 2.2 P1 扩展能力

- 图片消息
- 语音消息
- 消息撤回
- 草稿同步
- 群会话管理
- 新朋友申请
- 朋友圈、扫一扫、视频号等独立业务域

---

## 3. 后端总体架构

建议按领域拆分服务：

- `gateway`：统一鉴权、路由、限流
- `auth-service`：登录态、token、设备绑定
- `user-service`：用户资料、头像、昵称
- `contact-service`：联系人关系、通讯录分组、搜索
- `conversation-service`：会话、成员、会话摘要
- `message-service`：消息写入、历史查询、发送回执
- `presence-service`：在线状态、最近活跃时间
- `discover-service`：发现页入口配置、运营卡片
- `profile-service`：我的页资料、菜单配置、客户端状态
- `media-service`：图片/语音上传下载，P1
- `push-service`：离线推送，P1

实时链路：

- API：REST
- 实时消息：WebSocket
- 内部异步事件：MQ/Kafka/RabbitMQ 均可

---

## 4. 页面到后端能力映射

| 页面 | 核心后端能力 | 服务归属 |
| --- | --- | --- |
| 聊天列表 | 会话摘要、未读数、最后一条消息、在线状态 | conversation-service / message-service / presence-service |
| 聊天详情 | 历史消息、发送消息、已读上报、实时收发 | message-service / conversation-service |
| 通讯录 | 联系人列表、索引分组、搜索、快捷入口配置 | contact-service |
| 发现 | 入口配置、角标、运营卡片 | discover-service |
| 我的 | 个人资料、二维码、功能入口配置、客户端状态信息 | user-service / profile-service |

---

## 5. 核心领域模型

## 5.1 用户

```text
User
- user_id
- display_name
- avatar_url
- profile_status
- gender
- region
- created_at
- updated_at
```

## 5.2 联系人关系

```text
ContactRelation
- owner_user_id
- contact_user_id
- alias_name
- relation_status
- source
- is_starred
- created_at
- updated_at
```

说明：

- `owner_user_id + contact_user_id` 唯一
- `relation_status` 支持 `active / deleted / blocked / pending`

## 5.3 会话

```text
Conversation
- conversation_id
- type (single/group/system)
- title
- avatar_url
- owner_user_id
- last_message_id
- last_message_at
- created_at
- updated_at
```

## 5.4 会话成员

```text
ConversationMember
- conversation_id
- user_id
- role
- join_at
- mute_until
- is_pinned
- unread_count
- last_read_message_seq
```

## 5.5 消息

```text
Message
- message_id
- conversation_id
- client_msg_id
- seq
- sender_user_id
- message_type
- content_json
- send_status
- sent_at
- edited_at
- recalled_at
```

说明：

- `seq` 为会话内递增序号，保证顺序
- `client_msg_id` 用于客户端幂等去重
- `content_json` 按消息类型存不同结构

## 5.6 在线状态

```text
Presence
- user_id
- status (online/offline/busy)
- last_active_at
- device_type
```

## 5.7 发现页配置

```text
DiscoverModule
- module_key
- title
- icon
- badge_type
- badge_count
- ext_json
- target_type
- target_value
- visible
- sort
- updated_at
```

```text
DiscoverHeroCard
- card_id
- title
- subtitle
- image_url
- button_text
- target_type
- target_value
- start_at
- end_at
- status
```

## 5.8 我的页菜单配置

```text
ProfileMenuEntry
- entry_key
- group_key
- title
- icon
- icon_color
- target_type
- target_value
- visible
- sort
- updated_at
```

```text
ClientStatusConfig
- client_platform
- latest_version
- current_label
- encrypted_label
- updated_at
```

---

## 6. API 设计

统一约定：

- Base Path：`/api/v1`
- 认证方式：`Authorization: Bearer <token>`
- 响应格式：

```json
{
  "code": 0,
  "message": "ok",
  "data": {}
}
```

## 6.1 通用字段约定

- 所有时间字段统一使用 ISO8601，包含时区偏移
- 所有主键字段统一使用字符串 ID，不暴露自增主键
- 分页统一返回 `next_cursor`，无下一页时返回 `null`
- 枚举字段统一返回稳定英文值，不直接返回中文
- 布尔字段统一使用 `true / false`

推荐 ID 前缀：

- 用户：`u_`
- 会话：`c_`
- 消息：`m_`
- 菜单项：`menu_`

## 6.2 统一错误码建议

| code | 含义 | 场景 |
| --- | --- | --- |
| 0 | 成功 | 通用 |
| 40001 | 参数错误 | 必填参数缺失、格式非法 |
| 40003 | 无权限 | 非会话成员访问会话消息 |
| 40004 | 资源不存在 | 会话、消息、联系人不存在 |
| 40009 | 幂等冲突 | `client_msg_id` 冲突且请求体不一致 |
| 40029 | 频率受限 | 发消息过快、搜索过于频繁 |
| 40101 | token 无效 | 登录态失效 |
| 40301 | 被禁止访问 | 黑名单、封禁态 |
| 50001 | 服务内部错误 | 未知异常 |
| 50002 | 消息持久化失败 | 消息入库或序列分配失败 |
| 50003 | 配置获取失败 | Discover / Me 配置服务失败 |

---

## 7. 聊天列表接口

## 7.1 获取会话列表

`GET /api/v1/conversations`

请求参数：

- `cursor`：分页游标
- `page_size`：默认 20
- `keyword`：可选，搜索关键词

响应示例：

```json
{
  "code": 0,
  "message": "ok",
  "data": {
    "items": [
      {
        "conversation_id": "c_1001",
        "type": "single",
        "title": "Marcus Thorne",
        "avatar_url": "https://cdn.example.com/avatar/a.png",
        "last_message_preview": "建筑方案已经准备好供您审阅。",
        "last_message_sender_name": null,
        "last_message_at": "2026-04-17T10:42:00+08:00",
        "unread_count": 2,
        "is_pinned": false,
        "is_muted": false,
        "presence_status": "online"
      }
    ],
    "next_cursor": "opaque_cursor"
  }
}
```

## 7.2 会话搜索

`GET /api/v1/conversations/search`

请求参数：

- `keyword`

说明：

- P0 也可以直接复用列表接口的 `keyword` 参数，不强制拆独立接口。

## 7.3 会话未读摘要

`GET /api/v1/conversations/unread-summary`

返回：

- 总未读数
- 未读会话数

### 7.4 会话列表字段约束

- `last_message_preview` 最大建议返回 100 个字符
- `unread_count` 在列表接口中可做截断显示策略，例如大于 99 仍返回真实值，由客户端决定显示 `99+`
- `presence_status` 首期只建议返回 `online / offline`
- `title` 对单聊优先返回备注名，对群聊返回群名称

---

## 8. 聊天详情接口

## 8.1 获取会话基础信息

`GET /api/v1/conversations/{conversationId}`

返回：

- 会话标题
- 类型
- 成员数
- 在线状态
- 会话设置

## 8.2 拉取历史消息

`GET /api/v1/conversations/{conversationId}/messages`

请求参数：

- `cursor`
- `page_size`
- `direction=before`

响应示例：

```json
{
  "code": 0,
  "message": "ok",
  "data": {
    "items": [
      {
        "message_id": "m_10001",
        "client_msg_id": "client_abc_001",
        "seq": 209,
        "conversation_id": "c_1001",
        "sender_user_id": "u_2001",
        "message_type": "text",
        "content": {
          "text": "我们下午 2 点还要见面确定调色板吗？"
        },
        "sent_at": "2026-04-17T10:45:00+08:00",
        "send_status": "sent"
      }
    ],
    "next_cursor": "opaque_cursor"
  }
}
```

## 8.3 发送文本消息

`POST /api/v1/messages/text`

请求体：

```json
{
  "client_msg_id": "uuid",
  "conversation_id": "c_1001",
  "text": "到时见。"
}
```

响应体：

```json
{
  "code": 0,
  "message": "ok",
  "data": {
    "message_id": "m_10099",
    "seq": 220,
    "sent_at": "2026-04-17T10:47:00+08:00"
  }
}
```

字段约束：

- `client_msg_id` 必填，长度建议 64 以内
- `text` 首期建议最大 4000 字符
- 服务端需做敏感词、空白内容和超长校验
- 接口成功返回即表示消息已入库，不要求对端已收到

## 8.4 标记会话已读

`POST /api/v1/conversations/{conversationId}/read`

请求体：

```json
{
  "last_read_seq": 220
}
```

说明：

- 按 `seq` 上报，比按 message_id 更适合服务端计算未读游标。

## 8.5 P1 媒体消息接口

- `POST /api/v1/media/upload-init`
- `PUT /upload/presigned-url`
- `POST /api/v1/media/upload-complete`
- `POST /api/v1/messages/image`
- `POST /api/v1/messages/voice`

## 8.6 消息内容体约定

```json
{
  "text": {
    "text": "到时见。"
  },
  "image": {
    "media_id": "media_1001",
    "url": "https://cdn.example.com/im/1.jpg",
    "width": 1080,
    "height": 1440,
    "size": 245312
  },
  "voice": {
    "media_id": "media_2001",
    "url": "https://cdn.example.com/im/1.m4a",
    "duration_ms": 8200,
    "size": 87321
  }
}
```

---

## 9. 通讯录接口

## 9.1 获取联系人列表

`GET /api/v1/contacts`

请求参数：

- `keyword`
- `group_by_initial=true`

响应示例：

```json
{
  "code": 0,
  "message": "ok",
  "data": {
    "quick_actions": [
      { "key": "new_friends", "title": "新的朋友", "icon": "person_add" },
      { "key": "groups", "title": "群聊", "icon": "group" },
      { "key": "tags", "title": "标签", "icon": "label" },
      { "key": "official_accounts", "title": "公众号", "icon": "verified" }
    ],
    "groups": [
      {
        "initial": "A",
        "contacts": [
          {
            "user_id": "u_1001",
            "display_name": "Alex Rivera",
            "avatar_url": "https://cdn.example.com/avatar/1.png"
          }
        ]
      }
    ],
    "index_list": ["A", "B", "C", "D", "#"]
  }
}
```

## 9.2 搜索联系人

`GET /api/v1/contacts/search`

请求参数：

- `keyword`

说明：

- 如果通讯录总量较小，可直接前端本地搜索。
- 如果未来用户联系人量较大，保留远端搜索能力。

---

## 10. 发现页接口

## 10.1 获取发现页入口

`GET /api/v1/discover/modules`

响应内容：

- 入口列表
- 角标类型
- 右侧头像叠层
- 跳转目标
- 可见性与排序

说明：

- 设计稿中的 `朋友圈`、`扫一扫`、`摇一摇`、`看一看`、`搜一搜`、`附近的人`、`视频号`、`小程序` 均视作配置项
- 服务端只负责返回入口及元数据，不要求首期提供所有子业务服务

## 10.2 获取今日发现卡片

`GET /api/v1/discover/hero-card`

返回：

- 标题
- 图片
- 文案
- 按钮文案
- 跳转信息

---

## 11. 我的页接口

## 11.1 获取当前用户资料

`GET /api/v1/me/profile`

响应示例：

```json
{
  "code": 0,
  "message": "ok",
  "data": {
    "user_id": "u_10001",
    "display_name": "Stitch 设计师",
    "wechat_id": "Stitch_001",
    "avatar_url": "https://cdn.example.com/avatar/me.png",
    "qr_code_url": "https://cdn.example.com/qrcode/me.png"
  }
}
```

## 11.2 获取我的页菜单配置

`GET /api/v1/me/menu`

响应示例：

```json
{
  "code": 0,
  "message": "ok",
  "data": {
    "groups": [
      {
        "group_key": "service",
        "items": [
          {
            "key": "service",
            "title": "服务",
            "icon": "payments",
            "icon_color": "#006d33",
            "target_type": "route",
            "target_value": "/service",
            "visible": true,
            "sort": 10
          }
        ]
      },
      {
        "group_key": "feature",
        "items": [
          {
            "key": "favorites",
            "title": "收藏",
            "icon": "favorite",
            "icon_color": "#ffb4aa",
            "target_type": "route",
            "target_value": "/favorites",
            "visible": true,
            "sort": 20
          }
        ]
      }
    ]
  }
}
```

## 11.3 获取客户端状态卡片

`GET /api/v1/me/client-status`

响应示例：

```json
{
  "code": 0,
  "message": "ok",
  "data": {
    "encrypted": true,
    "encrypted_label": "Encrypted Sanctuary",
    "current_version": "v8.0.45"
  }
}
```

### 11.4 我的页配置规则补充

- `menu` 接口应按 `groups -> items` 分组返回，减少客户端二次整理
- `icon` 建议返回稳定 key，不直接返回图片 URL，便于客户端做本地图标映射
- `client-status` 可由配置中心返回，若服务不可用应允许网关或 profile-service 返回兜底默认值

---

## 12. WebSocket 设计

连接方式：

- `wss://api.example.com/ws?token=xxx`

客户端订阅范围：

- 当前用户所有会话事件
- 当前用户在线状态事件

事件定义建议：

### 12.1 事件包络

```json
{
  "event": "message.new",
  "trace_id": "trace_xxx",
  "ts": "2026-04-17T10:47:00+08:00",
  "data": {}
}
```

规则：

- `event` 表示事件类型
- `trace_id` 便于问题排查
- `ts` 表示服务端事件产生时间
- 客户端收到后按 `event` 分派，不依赖字段猜测

### 12.2 新消息

```json
{
  "event": "message.new",
  "data": {
    "conversation_id": "c_1001",
    "message": {
      "message_id": "m_10099",
      "client_msg_id": "uuid",
      "seq": 220,
      "sender_user_id": "u_10001",
      "message_type": "text",
      "content": {
        "text": "到时见。"
      },
      "sent_at": "2026-04-17T10:47:00+08:00"
    }
  }
}
```

### 12.3 消息确认

```json
{
  "event": "message.ack",
  "data": {
    "conversation_id": "c_1001",
    "client_msg_id": "uuid",
    "message_id": "m_10099",
    "seq": 220
  }
}
```

- 联调基线中，`message.ack` 必须携带 `conversation_id`，便于客户端按 `(conversation_id, client_msg_id)` 稳定匹配本地 optimistic message

### 12.4 已读更新

```json
{
  "event": "message.read",
  "data": {
    "conversation_id": "c_1001",
    "user_id": "u_3001",
    "last_read_seq": 220
  }
}
```

### 12.5 会话摘要更新

```json
{
  "event": "conversation.updated",
  "data": {
    "conversation_id": "c_1001",
    "last_message_preview": "到时见。",
    "last_message_at": "2026-04-17T10:47:00+08:00",
    "unread_count": 0
  }
}
```

### 12.6 在线状态更新

```json
{
  "event": "presence.changed",
  "data": {
    "user_id": "u_2001",
    "status": "online",
    "last_active_at": "2026-04-17T10:47:00+08:00"
  }
}
```

### 12.7 重连与补偿建议

- 客户端重连后先拉取一次会话列表增量，再拉当前会话历史补偿
- WebSocket 不承担全量追历史职责，只承担实时事件分发
- 如果客户端发现 `seq` 不连续，应主动触发历史补拉

---

## 13. 数据库设计建议

关系型数据库建议：

- MySQL 或 PostgreSQL

缓存层建议：

- Redis

对象存储建议：

- OSS / S3 / COS

### 13.1 核心索引

- `message(conversation_id, seq desc)`
- `conversation_member(user_id, updated_at desc)`
- `contact_relation(owner_user_id, alias_name)`
- `discover_module(visible, sort)`
- `profile_menu_entry(visible, sort)`

### 13.2 顺序保证

- 每个会话维护独立递增 `seq`
- 以 `seq` 作为消息排序和已读游标基准
- 客户端与服务端通过 `(conversation_id, client_msg_id)` 做幂等

### 13.3 DDL 草案

```sql
CREATE TABLE conversation (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  conversation_id VARCHAR(64) NOT NULL UNIQUE,
  type VARCHAR(16) NOT NULL,
  title VARCHAR(128) NOT NULL,
  avatar_url VARCHAR(512) NULL,
  last_message_id VARCHAR(64) NULL,
  last_message_at DATETIME(3) NULL,
  created_at DATETIME(3) NOT NULL,
  updated_at DATETIME(3) NOT NULL
);

CREATE TABLE conversation_member (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  conversation_id VARCHAR(64) NOT NULL,
  user_id VARCHAR(64) NOT NULL,
  role VARCHAR(16) NOT NULL DEFAULT 'member',
  is_pinned TINYINT(1) NOT NULL DEFAULT 0,
  mute_until DATETIME(3) NULL,
  last_read_message_seq BIGINT NOT NULL DEFAULT 0,
  unread_count INT NOT NULL DEFAULT 0,
  join_at DATETIME(3) NOT NULL,
  updated_at DATETIME(3) NOT NULL,
  UNIQUE KEY uk_conversation_user (conversation_id, user_id),
  KEY idx_member_user_updated (user_id, updated_at)
);

CREATE TABLE message (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  message_id VARCHAR(64) NOT NULL UNIQUE,
  client_msg_id VARCHAR(64) NOT NULL,
  conversation_id VARCHAR(64) NOT NULL,
  seq BIGINT NOT NULL,
  sender_user_id VARCHAR(64) NOT NULL,
  message_type VARCHAR(16) NOT NULL,
  content_json JSON NOT NULL,
  send_status VARCHAR(16) NOT NULL DEFAULT 'sent',
  sent_at DATETIME(3) NOT NULL,
  created_at DATETIME(3) NOT NULL,
  updated_at DATETIME(3) NOT NULL,
  UNIQUE KEY uk_conversation_client_msg (conversation_id, client_msg_id),
  UNIQUE KEY uk_conversation_seq (conversation_id, seq),
  KEY idx_conversation_seq_desc (conversation_id, seq DESC)
);

CREATE TABLE contact_relation (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  owner_user_id VARCHAR(64) NOT NULL,
  contact_user_id VARCHAR(64) NOT NULL,
  alias_name VARCHAR(128) NULL,
  relation_status VARCHAR(16) NOT NULL,
  is_starred TINYINT(1) NOT NULL DEFAULT 0,
  created_at DATETIME(3) NOT NULL,
  updated_at DATETIME(3) NOT NULL,
  UNIQUE KEY uk_owner_contact (owner_user_id, contact_user_id),
  KEY idx_owner_alias (owner_user_id, alias_name)
);
```

---

## 14. 关键业务规则

### 14.1 会话列表摘要规则

- 文本消息：直接截断文本
- 图片消息：展示 `[图片]`
- 语音消息：展示 `[语音]`
- 群聊：摘要支持 `发送人 + 消息摘要`

### 14.2 未读规则

- 用户未读游标来源于 `conversation_member.last_read_message_seq`
- 会话未读数 = 当前会话最大 `seq - last_read_message_seq`

### 14.3 消息幂等

- 客户端每次发送都生成 `client_msg_id`
- 服务端收到重复 `client_msg_id` 时直接返回已存在消息

### 14.4 在线状态

- 在线状态不要求强一致
- 可通过心跳或最近活跃时间近似表达
- 首期支持 `online / offline`

### 14.5 我的页配置规则

- 菜单分组和排序由服务端返回
- 不同客户端平台可返回不同入口可见性
- `服务 / 收藏 / 卡包 / 表情 / 设置` 首期可以只有跳转目标，不要求其子域已全部实现

### 14.6 关键事务流程

#### 文本消息发送

1. 校验用户是否为会话成员
2. 检查 `client_msg_id` 是否已存在
3. 分配会话内 `seq`
4. 写入 `message`
5. 更新 `conversation.last_message_id / last_message_at`
6. 更新各成员未读数与发送者自身已读游标
7. 投递 `message.new` 与 `conversation.updated` 事件

#### 已读上报

1. 校验用户与会话关系
2. 比较 `last_read_seq` 与当前已读游标，只允许单调递增
3. 更新 `conversation_member.last_read_message_seq`
4. 回刷 `unread_count`
5. 广播 `message.read` 或 `conversation.updated`

---

## 15. 安全与权限

- 所有接口必须校验 token
- 只能访问当前用户所在会话和联系人数据
- 消息发送必须校验是否为会话成员
- Discover 配置接口可按用户灰度返回不同入口

媒体相关：

- 文件上传只允许白名单格式
- 使用预签名 URL，避免业务服务直接承载大文件流量

---

## 16. 可观测性与风控

日志与指标建议：

- API 请求耗时
- WebSocket 在线连接数
- 消息发送成功率
- 消息入库延迟
- 未读数计算异常
- Discover 配置命中率

风控建议：

- 消息发送频控
- 联系人搜索限流
- 发现页配置变更审计

---

## 17. 非功能要求

- 聊天列表首屏接口 P95 < 300ms
- 历史消息分页接口 P95 < 400ms
- 文本消息发送确认 P95 < 500ms
- 我的页资料接口 P95 < 200ms
- WebSocket 断线可自动重连
- 会话未读数最终一致

---

## 18. 后端实施里程碑

### P0

- 鉴权
- 会话列表
- 历史消息
- 文本消息发送
- 已读上报
- 联系人列表
- 发现页配置
- 我的页资料与菜单配置
- WebSocket 实时推送

### P1

- 图片/语音消息
- 新朋友申请
- 联系人详情
- 会话设置
- 离线推送
- 个人信息编辑与二维码页

### P2

- 群管理
- 草稿同步
- 已读回执细化
- 撤回/转发/引用回复
- 发现子业务域逐步拆分

---

## 19. 结论

从当前设计稿出发，后端首期真正要打稳的是 `会话 + 消息 + 联系人 + 配置化页面` 五块能力。其中，`发现` 和 `我的` 都适合做成配置驱动页面，聊天域则必须从一开始就把 `会话摘要`、`消息顺序`、`幂等发送`、`已读游标` 和 `WebSocket 事件模型` 设计清楚，否则后续扩展图片、语音、群聊和个人中心能力时改动成本会很高。

---

## 附录 A. OpenAPI 草案摘要

### A.1 接口总表

| 方法 | 路径 | 认证 | 用途 |
| --- | --- | --- | --- |
| `GET` | `/api/v1/conversations` | 是 | 会话列表 |
| `GET` | `/api/v1/conversations/unread-summary` | 是 | 未读摘要 |
| `GET` | `/api/v1/conversations/{conversationId}` | 是 | 会话基础信息 |
| `GET` | `/api/v1/conversations/{conversationId}/messages` | 是 | 历史消息 |
| `POST` | `/api/v1/messages/text` | 是 | 发送文本消息 |
| `POST` | `/api/v1/conversations/{conversationId}/read` | 是 | 上报已读 |
| `GET` | `/api/v1/contacts` | 是 | 通讯录 |
| `GET` | `/api/v1/contacts/search` | 是 | 联系人搜索 |
| `GET` | `/api/v1/discover/modules` | 是 | 发现入口配置 |
| `GET` | `/api/v1/discover/hero-card` | 是 | 今日发现卡片 |
| `GET` | `/api/v1/me/profile` | 是 | 我的资料 |
| `GET` | `/api/v1/me/menu` | 是 | 我的页菜单 |
| `GET` | `/api/v1/me/client-status` | 是 | 状态卡片 |

### A.2 请求头约定

```http
Authorization: Bearer <token>
X-Client-Platform: ios|android|web
X-App-Version: 8.0.45
X-Trace-Id: <uuid>
Content-Type: application/json
```

### A.3 关键接口字段约束补充

#### `GET /api/v1/conversations`

- `page_size`：1~50
- `cursor`：不透明字符串
- `keyword`：最大 50 字符

#### `GET /api/v1/conversations/{conversationId}/messages`

- `page_size`：默认 30，最大 100
- `direction`：首期固定 `before`
- `cursor`：建议编码为 `seq + sent_at`

#### `POST /api/v1/messages/text`

- `client_msg_id`：必填
- `conversation_id`：必填
- `text`：去掉首尾空格后不能为空

---

## 附录 B. 剩余 DDL 草案

```sql
CREATE TABLE user_profile (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  user_id VARCHAR(64) NOT NULL UNIQUE,
  display_name VARCHAR(128) NOT NULL,
  wechat_id VARCHAR(64) NOT NULL UNIQUE,
  avatar_url VARCHAR(512) NULL,
  qr_code_url VARCHAR(512) NULL,
  profile_status VARCHAR(64) NULL,
  created_at DATETIME(3) NOT NULL,
  updated_at DATETIME(3) NOT NULL
);

CREATE TABLE discover_module (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  module_key VARCHAR(64) NOT NULL UNIQUE,
  title VARCHAR(64) NOT NULL,
  icon VARCHAR(64) NOT NULL,
  badge_type VARCHAR(32) NULL,
  badge_count INT NULL,
  ext_json JSON NULL,
  target_type VARCHAR(32) NOT NULL,
  target_value VARCHAR(512) NOT NULL,
  visible TINYINT(1) NOT NULL DEFAULT 1,
  sort INT NOT NULL DEFAULT 0,
  updated_at DATETIME(3) NOT NULL,
  KEY idx_discover_visible_sort (visible, sort)
);

CREATE TABLE discover_hero_card (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  card_id VARCHAR(64) NOT NULL UNIQUE,
  title VARCHAR(128) NOT NULL,
  subtitle VARCHAR(256) NULL,
  image_url VARCHAR(512) NOT NULL,
  button_text VARCHAR(32) NOT NULL,
  target_type VARCHAR(32) NOT NULL,
  target_value VARCHAR(512) NOT NULL,
  start_at DATETIME(3) NULL,
  end_at DATETIME(3) NULL,
  status VARCHAR(16) NOT NULL,
  updated_at DATETIME(3) NOT NULL
);

CREATE TABLE profile_menu_entry (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  entry_key VARCHAR(64) NOT NULL UNIQUE,
  group_key VARCHAR(32) NOT NULL,
  title VARCHAR(64) NOT NULL,
  icon VARCHAR(64) NOT NULL,
  icon_color VARCHAR(16) NULL,
  target_type VARCHAR(32) NOT NULL,
  target_value VARCHAR(512) NOT NULL,
  visible TINYINT(1) NOT NULL DEFAULT 1,
  sort INT NOT NULL DEFAULT 0,
  updated_at DATETIME(3) NOT NULL,
  KEY idx_profile_menu_visible_sort (visible, sort)
);
```

---

## 附录 C. 鉴权、心跳与限流约束

### C.1 Token 约束

- Access Token 建议有效期 2 小时
- Refresh Token 建议有效期 30 天
- 所有 REST 与 WS 请求统一校验 access token
- token 过期返回 `40101`

### C.2 WebSocket 心跳

建议客户端每 30 秒发送一次：

```json
{
  "event": "ping",
  "ts": "2026-04-17T10:47:00+08:00"
}
```

服务端响应：

```json
{
  "event": "pong",
  "ts": "2026-04-17T10:47:00+08:00"
}
```

约束：

- 连续 2 个周期未收到客户端心跳，可断开连接
- 客户端断开后应指数退避重连

### C.3 限流建议

| 场景 | 限流建议 |
| --- | --- |
| 文本消息发送 | 20 条 / 10 秒 / 用户 |
| 联系人搜索 | 30 次 / 分钟 / 用户 |
| Discover 配置接口 | 60 次 / 分钟 / 用户 |
| WebSocket 建连 | 10 次 / 分钟 / 设备 |

---

## 附录 D. 联调关键 Case

### D.1 聊天域

- 同一 `client_msg_id` 重试发送，两次响应必须一致
- 会话详情消息拉取与 WS `message.new` 结构必须完全兼容
- 已读上报后，会话列表未读数必须下降

### D.2 配置页

- Discover 返回部分入口 `visible=false` 时，前端正确隐藏
- 我的页菜单配置排序变化后，客户端刷新后立即生效
- 客户端状态卡接口失败时，前端可使用本地兜底版本号
