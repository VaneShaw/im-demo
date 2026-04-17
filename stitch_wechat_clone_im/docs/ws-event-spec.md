# WebSocket 事件契约

## 1. 文档目标

本文档用于固定 IM P0 阶段的 WebSocket 连接方式、事件包络、事件字段、顺序规则和异常处理规则。

适用范围：

- 聊天列表页实时摘要更新
- 聊天详情页实时消息更新
- 已读回执更新
- 在线状态更新
- 断线重连与历史补拉

REST 契约以 `openapi.yaml` 为准，本文档只定义 WebSocket 部分。

---

## 2. 连接约定

### 2.1 地址格式

- 开发环境：`ws://localhost:8080/ws?token=<access_token>`
- 测试环境：`wss://staging-api.example.com/ws?token=<access_token>`
- 生产环境：`wss://api.example.com/ws?token=<access_token>`

### 2.2 鉴权规则

- WebSocket 使用与 REST 相同的 access token
- token 语义与 `Authorization: Bearer <token>` 一致
- 服务端在握手阶段校验 token
- token 失效时拒绝建连，建议关闭码使用 `4401`
- 用户被封禁或无权限时建议关闭码使用 `4403`

### 2.3 连接范围

- 一个客户端维持单一 IM WebSocket 连接
- 连接建立后服务端默认推送当前用户所属会话的实时事件
- 前端不做二次订阅协议，P0 使用“当前用户全量订阅”模式

---

## 3. 事件包络

所有服务端事件统一使用以下包络：

```json
{
  "event": "message.new",
  "trace_id": "trace_ws_001",
  "ts": "2026-04-17T10:47:00+08:00",
  "data": {}
}
```

字段说明：

| 字段 | 类型 | 必填 | 说明 |
| --- | --- | --- | --- |
| `event` | string | 是 | 事件类型 |
| `trace_id` | string | 是 | 服务端链路追踪 ID |
| `ts` | string(date-time) | 是 | 服务端产生事件时间 |
| `data` | object | 是 | 事件体 |

约束：

- `ts` 统一使用 ISO8601，必须带时区偏移
- 客户端必须先按 `event` 分发，再解析 `data`
- 未识别的 `event` 必须忽略，不得导致连接中断

---

## 4. 心跳与重连

### 4.1 心跳

客户端每 30 秒发送一次：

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

规则：

- 连续 60 秒未收到服务端 `pong`，客户端判定连接失效
- 连续 2 个心跳周期未收到客户端 `ping`，服务端可主动断开
- 客户端重连使用指数退避：`1s -> 2s -> 4s -> 8s -> 最大 30s`

### 4.2 重连后补偿

- 重连成功后前端先拉一次 `GET /conversations`
- 如果当前会话页打开，再拉一次 `GET /conversations/{conversationId}/messages`
- 如果发现 `message.seq` 不连续，必须触发历史补拉，不依赖 WS 自动补洞

---

## 5. 事件清单

P0 事件模型固定支持以下事件：

- `message.new`
- `message.ack`
- `message.read`
- `conversation.updated`
- `presence.changed`
- `pong`

联调阶段说明：

- M1 主链路必测：`message.new`、`message.ack`、`conversation.updated`、`presence.changed`、`pong`
- M2 扩展补测：`message.read`

---

## 6. 事件定义

## 6.1 `message.new`

用途：

- 推送新消息到聊天详情页
- 更新聊天列表最新摘要

事件体：

```json
{
  "event": "message.new",
  "trace_id": "trace_ws_001",
  "ts": "2026-04-17T10:47:00+08:00",
  "data": {
    "conversation_id": "c_1001",
    "message": {
      "message_id": "m_10100",
      "client_msg_id": "client_remote_001",
      "seq": 221,
      "conversation_id": "c_1001",
      "sender_user_id": "u_2001",
      "message_type": "text",
      "content": {
        "text": {
          "text": "到时见。"
        }
      },
      "sent_at": "2026-04-17T10:47:10+08:00",
      "send_status": "sent"
    }
  }
}
```

字段约束：

| 字段 | 类型 | 必填 | 说明 |
| --- | --- | --- | --- |
| `data.conversation_id` | string | 是 | 会话 ID |
| `data.message` | object | 是 | 消息对象 |

规则：

- `data.message` 结构必须与 `GET /conversations/{conversationId}/messages` 的单条消息结构完全一致
- 客户端以 `message_id` 为主去重，以 `client_msg_id` 为 optimistic 匹配补充
- `seq` 必须在会话内严格递增

---

## 6.2 `message.ack`

用途：

- 确认客户端本地 optimistic message 已成功入库

事件体：

```json
{
  "event": "message.ack",
  "trace_id": "trace_ws_002",
  "ts": "2026-04-17T10:47:00+08:00",
  "data": {
    "conversation_id": "c_1001",
    "client_msg_id": "client_5b2c6b5e_001",
    "message_id": "m_10099",
    "seq": 220
  }
}
```

字段约束：

| 字段 | 类型 | 必填 | 说明 |
| --- | --- | --- | --- |
| `data.conversation_id` | string | 是 | 会话 ID |
| `data.client_msg_id` | string | 是 | 客户端生成的幂等 ID |
| `data.message_id` | string | 是 | 服务端正式消息 ID |
| `data.seq` | integer | 是 | 服务端分配的会话内序号 |

规则：

- 前端必须优先用 `conversation_id + client_msg_id` 找到本地发送中的消息并回填 `message_id`、`seq`
- 如果本地不存在对应 `client_msg_id`，前端可忽略该事件
- `POST /messages/text`、`POST /messages/image`、`POST /messages/voice` 成功响应与 `message.ack` 语义一致

---

## 6.3 `message.read`

用途：

- 同步对端已读游标

事件体：

```json
{
  "event": "message.read",
  "trace_id": "trace_ws_003",
  "ts": "2026-04-17T10:47:30+08:00",
  "data": {
    "conversation_id": "c_1001",
    "user_id": "u_2001",
    "last_read_seq": 220
  }
}
```

字段约束：

| 字段 | 类型 | 必填 | 说明 |
| --- | --- | --- | --- |
| `data.conversation_id` | string | 是 | 会话 ID |
| `data.user_id` | string | 是 | 已读用户 ID |
| `data.last_read_seq` | integer | 是 | 用户最新已读序号 |

规则：

- 服务端始终保存真实已读游标
- 若该用户关闭 `show_read_receipt`，服务端仍更新已读游标，但不向其他成员广播 `message.read`
- 群聊和单聊统一使用同一事件结构
- 前端展示已读状态前，必须同时满足“服务端返回该事件”和“页面配置允许展示”

---

## 6.4 `conversation.updated`

用途：

- 更新聊天列表摘要、时间、未读数

事件体：

```json
{
  "event": "conversation.updated",
  "trace_id": "trace_ws_004",
  "ts": "2026-04-17T10:47:30+08:00",
  "data": {
    "conversation_id": "c_1001",
    "last_message_preview": "到时见。",
    "last_message_at": "2026-04-17T10:47:10+08:00",
    "unread_count": 0
  }
}
```

字段约束：

| 字段 | 类型 | 必填 | 说明 |
| --- | --- | --- | --- |
| `data.conversation_id` | string | 是 | 会话 ID |
| `data.last_message_preview` | string | 是 | 最新摘要 |
| `data.last_message_at` | string(date-time) | 是 | 最新消息时间 |
| `data.unread_count` | integer | 是 | 当前用户在该会话的未读数 |

规则：

- `conversation.updated` 是列表补丁，不承担详情页主消息流职责
- 前端不得仅依赖该事件构造消息详情
- 当前会话页打开时，收到 `message.new` 后仍应同时更新列表摘要

---

## 6.5 `presence.changed`

用途：

- 同步联系人在线状态

事件体：

```json
{
  "event": "presence.changed",
  "trace_id": "trace_ws_005",
  "ts": "2026-04-17T10:48:00+08:00",
  "data": {
    "user_id": "u_2001",
    "status": "offline",
    "last_active_at": "2026-04-17T10:47:55+08:00"
  }
}
```

字段约束：

| 字段 | 类型 | 必填 | 说明 |
| --- | --- | --- | --- |
| `data.user_id` | string | 是 | 用户 ID |
| `data.status` | enum | 是 | `online/offline/busy` |
| `data.last_active_at` | string(date-time) | 是 | 最后活跃时间 |

---

## 7. 顺序、去重与兼容规则

### 7.1 顺序规则

- 以 `conversation_id + seq` 作为会话内唯一顺序基准
- `sent_at` 只用于展示，不用于修正排序
- 若同一会话出现 `seq` 回退，前端记录异常日志并触发历史补拉

### 7.2 去重规则

- 已落库消息去重键：`message_id`
- 本地发送中的 optimistic message 匹配键：`conversation_id + client_msg_id`
- 前端必须容忍同一消息既经 HTTP 返回成功，又收到 `message.ack` 或 `message.new`

### 7.3 向后兼容规则

- 新增字段只能追加，不得修改既有字段含义
- 未识别字段前端必须忽略
- 删除字段前必须先完成前端灰度兼容

---

## 8. 断线、踢线与异常处理

建议关闭码：

| 关闭码 | 含义 | 客户端动作 |
| --- | --- | --- |
| `4401` | token 无效或过期 | 终止重连，触发登录态刷新 |
| `4403` | 无权限或封禁 | 终止重连，展示错误 |
| `4409` | 同设备重复连接被替换 | 立即重连一次 |
| `4500` | 服务端内部错误 | 退避重连 |

规则：

- 非 `4401/4403` 关闭都按可恢复错误处理
- 重连成功后必须重新走补偿逻辑
- WS 不是历史同步通道，历史缺口统一走 REST

---

## 9. 联调要求

- 前后端必须使用同一份固定事件样例进行开发
- `docs/mocks/websocket-events.json` 作为本地联调样例源
- 后端改动事件字段前，必须同步更新：
  - `docs/ws-event-spec.md`
  - `docs/mocks/websocket-events.json`
  - 前端事件解析 DTO

---

## 10. P0 验收标准

### 10.1 M1

- `message.new` 与历史消息结构完全一致
- `message.ack` 可稳定替换 optimistic message
- `conversation.updated` 能稳定更新列表摘要与未读数
- WS 断线重连后不产生重复消息

### 10.2 M2

- `message.read` 能正确推动已读状态，但尊重 `show_read_receipt`
