# 开发开工冻结基线 V1

生效日期：`2026-04-17`

## 1. 文档目标

本文档用于把当前设计稿、前端方案、后端方案、OpenAPI、WS 事件规范和联调清单收敛成一份可执行的开工基线。

目标只有两个：

- 让前后端可以按同一版本开始开发
- 把联调前必须补齐的 blocker 与可后移事项明确分开

本文档是建议冻结版。在原有文档未同步回写前，如出现冲突，按本文档执行。

---

## 2. 当前结论

当前项目状态不是“信息不足无法开工”，而是“可以分阶段开工，但还不能直接进入全量联调”。

可立即开工的部分：

- 前端设计系统、导航壳、页面骨架、公共组件、路由、mock 接入
- 后端基础库表、会话列表、会话详情、历史消息、文本消息发送、已读上报、WS 基础链路
- Discover / Me 配置接口与页面渲染

联调前必须统一的部分：

- `P0` 与 `P1` 的边界
- 通讯录接口口径
- `message.ack` 事件字段
- 固定联调种子数据
- 前端任务编号与排期口径

---

## 3. 优先级与裁决规则

在原文档完成统一前，裁决顺序固定如下：

1. 范围、阶段、里程碑冲突：以本文档为准
2. REST 字段与响应结构冲突：以 `docs/openapi.yaml` 为准
3. WebSocket 字段与事件语义冲突：以 `docs/ws-event-spec.md` 为准，但本文档列出的补充修正优先
4. 数据库表结构与索引：以 `docs/schema.sql` 为准
5. 页面交互与前端展示行为：以 `docs/frontend-tech-spec.md` 为准，但本文档冻结的阶段边界优先

---

## 4. 冻结范围

## 4.1 M1 首条联调主链路

M1 是本次开工的真实 `P0`。目标是先打通一条稳定的文字 IM 主链路，不把所有扩展能力一次性压进首轮联调。

M1 必做：

- 固定 token 启动与当前用户注入
- 聊天列表
- 聊天详情
- 历史消息分页
- 文本消息发送
- 已读上报
- WebSocket 建连、心跳、重连
- `message.new`
- `message.ack`
- `conversation.updated`
- `presence.changed`
- 通讯录列表与搜索
- 发现页配置渲染
- 我的页资料、菜单、状态卡片渲染

M1 明确不要求完成：

- 图片消息发送
- 语音消息发送
- 媒体真实对象存储联调
- `message.read` 展示链路
- 联系人详情
- 设置页、发现子页面、我的页子功能
- 登录、刷新 token、设备管理完整流程

说明：

- 消息模型仍然保留 `text / image / voice / system` 四类结构，避免后续二次改模型。
- 但首轮联调通过标准只要求“文本消息完整打通”。

## 4.2 M2 聊天扩展链路

M2 在 M1 稳定后接入：

- 图片上传初始化与完成确认
- 语音上传初始化与完成确认
- 图片消息发送
- 语音消息发送
- `message.read`
- `show_read_receipt=true/false` 两种行为验证

## 4.3 M3 补充能力

M3 可后排：

- 联系人详情
- 设置页
- Discover 子功能跳转
- Profile 子功能跳转
- 登录与 refresh token 正式流程
- 消息撤回、草稿、引用、转发

---

## 5. 契约冻结

## 5.1 鉴权与用户上下文

M1 不阻塞于正式登录接口。

冻结口径：

- 前端通过 `flutter run --dart-define` 注入 `APP_DATA_SOURCE=remote`
- 前端通过 `flutter run --dart-define` 注入 `APP_ACCESS_TOKEN=mock_token_u_10001` 与 `APP_CURRENT_USER_ID=u_10001`
- REST 与 WS 统一使用同一 access token
- token 失效统一返回 `40101`
- login / refresh token API 不纳入 M1 联调范围

## 5.2 通讯录接口

通讯录只保留以下接口为当前基线：

- `GET /api/v1/contacts`
- `GET /api/v1/contacts/search`

冻结口径：

- `quick_actions`
- `groups`
- `index_list`

均由 `GET /api/v1/contacts` 一次返回。

当前基线不使用以下接口：

- `GET /api/v1/contacts/index`
- `GET /api/v1/contacts/quick-actions`

前端如果先开工，Repository 层必须按 `/contacts` 单接口返回建模，不应继续按 3 个接口拆分。

## 5.3 消息顺序与分页

冻结口径：

- 会话内顺序唯一键：`conversation_id + seq`
- `sent_at` 只用于展示，不参与纠正排序
- `next_cursor` 对前端始终是不透明字符串
- `GET /conversations/{conversationId}/messages?direction=before` 固定为向更旧消息翻页
- 单页消息数组按 `seq` 升序返回，便于前端直接渲染

说明：

- 服务端内部可以按 `seq desc` 查询，再在返回前重排为升序。
- 前端不得解析 `next_cursor` 内容。

## 5.4 文本发送与幂等

冻结口径：

- `client_msg_id` 为发送必填
- 幂等判断键为 `(conversation_id, client_msg_id)`
- 同一请求重试必须返回同一业务结果
- `POST /messages/text` 成功表示消息已入库，不表示对端已消费
- 本地 optimistic message 匹配键固定为 `(conversation_id, client_msg_id)`

## 5.5 WebSocket 事件

M1 实际使用事件：

- `message.new`
- `message.ack`
- `conversation.updated`
- `presence.changed`
- `pong`

M2 再进入联调：

- `message.read`

冻结口径：

- `message.new.data.message` 必须与历史消息接口中的单条消息结构完全一致
- 前端对已落库消息以 `message_id` 去重
- 前端对本地发送中消息以 `(conversation_id, client_msg_id)` 匹配
- 重连成功后必须走 REST 补偿，不依赖 WS 自动补洞

### `message.ack` 补充修正

当前 `docs/ws-event-spec.md` 中的 `message.ack` 缺少 `conversation_id`，与当前幂等键设计不完全匹配。

冻结要求：

- 在真实 WS 联调前，`message.ack.data` 必须补充 `conversation_id`

建议结构：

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

在此字段补齐前：

- 前端可先按 mock 与 HTTP 成功响应完成本地开发
- 后端不可声明“WS 联调已完成”

## 5.6 错误码

M1 固定使用以下业务码：

- `0`
- `40001`
- `40003`
- `40004`
- `40009`
- `40029`
- `40101`
- `50001`
- `50003`

冻结口径：

- `40003` 用于当前 M1 可见接口的权限不足
- `40301` 保留给封禁/黑名单等场景，但不纳入 M1 联调必测范围

---

## 6. 固定联调种子数据

## 6.1 用户

| 角色 | user_id | 用途 |
| --- | --- | --- |
| 当前登录用户 | `u_10001` | 所有前端默认登录态 |
| 单聊对端 | `u_2001` | 单聊主链路 |
| 群成员 A | `u_3001` | 群聊主链路 |
| 群成员 B | `u_3002` | 群聊主链路 |

## 6.2 会话

| 会话 | conversation_id | 类型 | 用途 | show_read_receipt |
| --- | --- | --- | --- | --- |
| 主单聊 | `c_1001` | `single` | M1 文本发送、历史消息、已读上报、WS 新消息、后续媒体样例 | `false` |
| 静态单聊 | `c_1002` | `single` | 列表排序、搜索、空态兜底 | `false` |
| 主群聊 | `c_1003` | `group` | M2 已读回执、群聊摘要、presence 展示 | `true` |

## 6.3 媒体

| 资源 | media_id | 类型 | 说明 |
| --- | --- | --- | --- |
| 图片样例 | `media_1001` | `image` | 与现有 mock 保持一致，保留给 M2 |
| 语音样例 | `media_2001` | `voice` | 与现有 mock 保持一致，保留给 M2 |

## 6.4 最低消息种子要求

M1 至少保证：

- `c_1001` 有连续文本历史，且最大 `seq >= 215`
- `c_1001` 有 1 条系统消息
- `c_1001` 对 `u_10001` 存在未读场景，可验证已读上报
- `c_1003` 对 `u_10001` 存在 `show_read_receipt=true` 的群聊场景

M2 再保证：

- `c_1001` 或 `c_1003` 至少有 1 条图片历史消息
- `c_1001` 或 `c_1003` 至少有 1 条语音历史消息

说明：

- 当前 `docs/integration-checklist.md` 中的 `m_10005 / m_10006` 可继续沿用为图片和语音样例
- 但在 M1 通过标准中不再把图片、语音发送作为必须完成项

---

## 7. 开发顺序

## 7.1 前端

前端建议按以下顺序开工：

1. 主题、字体、颜色 token、导航壳
2. 路由与 tab 容器
3. 公共组件
4. 聊天列表
5. 聊天详情历史消息
6. 文本发送、optimistic message、已读上报
7. WS 连接与增量合并
8. 通讯录
9. 发现
10. 我的
11. 本地缓存与异常兜底
12. M2 图片、语音、已读回执展示

## 7.2 后端

后端建议按以下顺序开工：

1. 库表与基础 seed 数据
2. `/conversations`
3. `/conversations/{conversationId}`
4. `/conversations/{conversationId}/messages`
5. `/messages/text`
6. `/conversations/{conversationId}/read`
7. WS 建连、心跳、`message.new`、`message.ack`、`conversation.updated`、`presence.changed`
8. `/contacts`、`/contacts/search`
9. `/discover/modules`、`/discover/hero-card`
10. `/me/profile`、`/me/menu`、`/me/client-status`
11. M2 媒体上传与发送
12. M2 `message.read`

## 7.3 联调

联调固定顺序：

1. 固定 token 与当前用户注入
2. 聊天列表
3. 聊天详情历史消息
4. 文本发送
5. 已读上报
6. `message.new`
7. `message.ack`
8. `conversation.updated`
9. `presence.changed`
10. 通讯录
11. 发现
12. 我的
13. M2 媒体上传与发送
14. M2 `message.read`

---

## 8. Blocker 清单

## 8.1 不阻塞立即开工

以下事项不阻塞前后端先开发：

- 正式登录接口缺失
- 设置页与联系人详情缺失
- 发现页和我的页子业务未落地
- 图片、语音发送暂未进入 M1
- `message.read` 暂未进入 M1

## 8.2 阻塞真实联调

以下事项必须在真实联调前补齐：

- `message.ack` 增加 `conversation_id`
- 前端文档移除 `/contacts/index` 与 `/contacts/quick-actions` 依赖
- 固定种子数据补成可落库、可回放的一套真实数据
- 明确 `c_1003` 为 `show_read_receipt=true` 场景
- 统一前端任务编号，避免 `FE-02/03` 在不同文档中表示不同任务

## 8.3 阻塞 M2 联调

以下事项只阻塞 M2，不阻塞 M1：

- 对象存储上传地址与鉴权方式
- 图片尺寸与语音时长校验
- `message.read` 广播规则
- `show_read_receipt=true/false` 两种种子样例

---

## 9. M1 通过标准

M1 完成时，至少满足：

- 前端能接入真实 REST 与真实 WS
- 聊天列表、聊天详情、通讯录、发现、我的五个页面稳定打开
- 文本消息发送可走通
- 已读上报后，会话未读数下降正确
- `message.new` 不导致详情页重复消息
- `message.ack` 能稳定替换 optimistic message
- `conversation.updated` 能稳定更新列表摘要
- WS 断线重连后，主会话消息顺序不乱

M1 明确不以以下项目作为通过前提：

- 图片消息发送
- 语音消息发送
- 已读回执展示

---

## 10. 下一步建议

如果这份基线确认采用，建议按以下顺序推进：

1. 先将本文件作为团队对齐基线
2. 回写 `docs/frontend-tech-spec.md` 中的通讯录接口描述
3. 回写 `docs/integration-checklist.md` 中的 M1/M2 通过标准
4. 回写 `docs/ws-event-spec.md` 和 `docs/mocks/websocket-events.json` 中的 `message.ack`
5. 输出一份真实可执行的 seed 数据文件或 SQL 插入脚本

---

## 11. 一句话结论

可以开始开发，但必须按 `M1 文字主链路先闭环、M2 媒体与已读回执后接入` 的方式执行；如果继续把图片、语音、已读回执、通讯录接口拆分一起算进首轮联调，后续扯皮和返工概率会明显升高。
