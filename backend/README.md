# VS-IM Backend

`backend/` 是当前 VS-IM 项目的 Spring Boot 后端实现，基于 `stitch_wechat_clone_im/docs` 中冻结的 OpenAPI、WebSocket 事件和联调清单落地。

项目目标是先把 M1 范围的 IM 主链路打稳，而不是直接扩到完整业务系统。

## 当前范围

已实现：

- 固定 token 鉴权
- 会话列表、会话未读摘要、会话详情、历史消息
- 文本发送
- 已读上报
- 通讯录、发现、我的页面基础接口
- WebSocket 建连
- `ping/pong`
- `message.ack`
- `message.new`
- `conversation.updated`
- `presence.changed`

当前实现特征：

- 数据口径对齐 `stitch_wechat_clone_im/docs/openapi.yaml`
- 事件模型对齐 `stitch_wechat_clone_im/docs/ws-event-spec.md`
- 种子数据覆盖 M1 联调主会话和典型消息样例
- 支持用不同 mock token 模拟不同用户联调

## 技术栈

- Java 17
- Spring Boot 3.4.2
- Spring WebSocket
- Spring Data JPA
- MySQL
- H2 (`MODE=MySQL`)

## 运行模式

### 1. 本地联调模式

推荐优先使用 `local` profile，本机联调不依赖 MySQL：

```bash
mvn spring-boot:run -Dspring-boot.run.profiles=local
```

这个模式会：

- 使用内存 H2 数据库
- 自动注入种子数据
- 适合 Flutter 前后端本机快速联调

### 2. MySQL 模式

如果需要接近正式环境的运行方式，可以直接启动默认 profile：

```bash
mvn spring-boot:run
```

默认连接本地 MySQL，也可以通过环境变量覆盖：

```bash
export DB_URL=jdbc:mysql://127.0.0.1:3306/stitch_wechat_clone_im?useSSL=false&allowPublicKeyRetrieval=true&characterEncoding=utf8&serverTimezone=Asia/Shanghai
export DB_USERNAME=root
export DB_PASSWORD=root
export APP_SEED_ENABLED=true
```

说明：

- `APP_SEED_ENABLED=true` 时，会在库为空时注入基线数据
- 如果接入真实数据，可关闭种子初始化

## 健康检查

```bash
curl http://127.0.0.1:8080/healthz
```

返回：

```json
{"code":0,"message":"ok","data":{"status":"ok"}}
```

## 测试

```bash
mvn test
```

测试默认使用 `test` profile + H2，不依赖本地 MySQL。

## 认证方式

REST：

```http
Authorization: Bearer mock_token_u_10001
```

WebSocket：

```text
ws://localhost:8080/ws?token=mock_token_u_10001
```

常用测试 token：

- `mock_token_u_10001`
- `mock_token_u_2001`

## 已实现接口

### 健康检查

- `GET /healthz`

### 聊天域

- `GET /api/v1/conversations`
- `GET /api/v1/conversations/unread-summary`
- `GET /api/v1/conversations/{conversationId}`
- `GET /api/v1/conversations/{conversationId}/messages`
- `POST /api/v1/conversations/{conversationId}/read`
- `POST /api/v1/messages/text`

### 其他页面基础接口

- `GET /api/v1/contacts`
- `GET /api/v1/contacts/search`
- `GET /api/v1/discover/modules`
- `GET /api/v1/discover/hero-card`
- `GET /api/v1/me/profile`
- `GET /api/v1/me/menu`
- `GET /api/v1/me/client-status`

## 联调建议

M1 建议按下面顺序验证：

1. `GET /healthz`
2. 会话列表
3. 会话详情
4. 历史消息
5. 文本发送
6. 已读上报
7. WebSocket 实时消息

如果只做本机联调，优先使用 H2 `local` profile，可以最快复现主链路。

## 当前已知限制

- 消息 ID / `seq` 仍以当前单进程实现为主，正式环境还需要更稳妥的持久化方案
- 图片 / 语音发送接口还未进入当前后端范围
- 运行态 migration 体系尚未正式引入
- `JpaImStore` 目前聚合逻辑偏重，后续需要拆领域 service

## 下一步建议

1. 引入正式 migration，替代运行时 `ddl-auto`
2. 把消息 ID 和序列分配切到更安全的数据库方案
3. 拆分 `conversation / message / contact / profile` service
4. 进入 M2：媒体上传初始化、图片消息、语音消息发送
