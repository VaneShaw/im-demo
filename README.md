# VS-IM

一个面向微信风格 IM 场景的前后端联调示例仓库。这个仓库把三类内容放在一起维护：

- 设计稿冻结基线和接口文档
- Flutter 客户端
- Spring Boot 后端

当前项目的目标不是一次性做完完整聊天系统，而是先把 M1 范围的主链路打稳，保证前后端可以基于统一文档和固定种子数据持续联调。

## 当前状态

M1 主链路已打通：

- 会话列表
- 聊天详情
- 文本发送
- 已读上报
- WebSocket 实时消息
- WebSocket 断线重连后的恢复
- 前端发送失败保留与手动重试

当前仍在后续阶段中的能力：

- 前端消息分页 / 下拉刷新 UI 接入
- 图片 / 语音上传与远端发送
- 发起会话、群管理、消息撤回等 M2+ 能力
- 后端正式 migration 与更稳妥的 ID 生成方案

## 仓库结构

```text
VS-IM/
  README.md
  backend/                  Spring Boot 后端
  flutter/                  Flutter 客户端
  stitch_wechat_clone_im/   设计稿、OpenAPI、联调文档、Mock 数据
```

建议阅读顺序：

1. `stitch_wechat_clone_im/docs/openapi.yaml`
2. `stitch_wechat_clone_im/docs/integration-checklist.md`
3. `backend/README.md`
4. `flutter/README.md`

## 目录说明

### `stitch_wechat_clone_im`

设计与联调基线目录，主要内容包括：

- `docs/openapi.yaml`：当前接口契约
- `docs/ws-event-spec.md`：WebSocket 事件说明
- `docs/integration-checklist.md`：前后端联调清单
- `docs/frontend-tech-spec.md`：前端技术方案
- `docs/backend-tech-spec.md`：后端技术方案
- `docs/mocks/`：固定 mock 数据样例

这个目录是当前项目的“需求与契约源”，前后端实现都以这里为基线。

### `backend`

Java / Spring Boot 后端，当前聚焦 M1 聊天主链路：

- 固定 token 鉴权
- 会话列表、会话详情、历史消息
- 文本发送、已读上报
- 通讯录、发现、我的页面所需基础接口
- WebSocket 建连、心跳和实时事件分发

详细说明见 [backend/README.md](./backend/README.md)。

### `flutter`

Flutter 客户端，支持两种运行方式：

- 本地 mock / 本地持久化模式
- 真实后端 remote 联调模式

当前 remote 模式已经覆盖 M1 文本 IM 主链路，并补上了发送失败重试的前端闭环。

详细说明见 [flutter/README.md](./flutter/README.md)。

## 快速开始

### 1. 启动后端

推荐先用本地 H2 profile 跑通联调，不依赖 MySQL：

```bash
cd backend
mvn spring-boot:run -Dspring-boot.run.profiles=local
```

健康检查：

```bash
curl http://127.0.0.1:8080/healthz
```

### 2. 启动 Flutter 前端

进入前端目录：

```bash
cd flutter
flutter pub get
```

本地 mock 模式：

```bash
flutter run
```

M1 真实后端联调模式：

```bash
flutter run \
  --dart-define=APP_DATA_SOURCE=remote \
  --dart-define=APP_API_BASE_URL=http://127.0.0.1:8080/api/v1 \
  --dart-define=APP_WS_URL=ws://127.0.0.1:8080/ws \
  --dart-define=APP_ACCESS_TOKEN=mock_token_u_10001 \
  --dart-define=APP_CURRENT_USER_ID=u_10001
```

## 推荐联调路径

建议按下面顺序回归：

1. 会话列表
2. 聊天详情历史消息
3. 发文本
4. 已读上报
5. WebSocket 新消息
6. WebSocket 断线恢复
7. 发送失败与手动重试

## 固定测试账号

当前默认使用固定 mock token：

- `mock_token_u_10001`
- `mock_token_u_2001`

其中 `u_10001` 作为主联调用户，`u_2001` 常用于对端发消息和实时事件验证。

## 当前建议

如果这个仓库要继续演进，优先级建议是：

1. 前端补齐消息分页和会话刷新
2. 后端补齐图片 / 语音发送接口
3. 媒体上传能力落地
4. 后端引入 migration 和正式持久化策略
5. 再进入群会话、会话创建、消息管理等 M2 能力
