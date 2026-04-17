# Flutter IM Demo

`flutter/` 是当前 VS-IM 项目的客户端实现，目标是基于固定设计稿和接口契约，把 IM 场景中最核心的页面、状态流和联调闭环先做稳。

项目支持两种运行模式：

- 本地 mock / 本地持久化模式
- 真实后端 remote 联调模式

## 当前状态

当前前端已经完成：

- 聊天列表页
- 聊天详情页
- 文本、图片、语音消息的本地 mock 体验
- remote 模式下的 M1 文本 IM 主链路
- 已读上报
- WebSocket 实时消息
- WebSocket 自动重连
- 发送失败保留与手动重试
- 本地持久化与前端模拟数据恢复

当前 remote 模式仍未进入范围：

- 图片 / 语音上传与远端发送
- 会话列表分页 / 下拉刷新 UI
- 历史消息翻页加载 UI
- 发起会话、群管理、消息撤回、引用回复
- 推送通知、登录与账号体系

## Demo 预览

<p align="center">
  <img src="./docs/images/demo-preview.gif" alt="Flutter IM Demo preview" width="300" />
</p>

## 主要能力

### 本地 mock 模式

- 会话列表、搜索、置顶、未读摘要
- 聊天详情页
- 文本、图片、语音消息
- 本地自动回复和后台新消息模拟
- 语音录制、语音播放、图片选择
- 会话和消息本地持久化

### 真实后端 remote 模式

- 会话列表
- 会话详情
- 历史消息渲染
- 文本发送
- 已读上报
- WebSocket `message.new` / `message.ack` / `conversation.updated` / `presence.changed`
- 连接断开后的自动重连
- 失败文本消息的前端保留与点击重试

说明：

- remote 模式当前仍以 M1 文本链路为主
- 图片 / 语音消息在 remote 模式下只支持渲染，不支持发送

## 技术栈

- Flutter
- Material 3
- `image_picker`
- `record`
- `just_audio`
- `path_provider`

## 项目结构

```text
lib/
  app/
    app.dart
    dependencies/
    router/
    theme/
  core/
    constants/
    network/
  features/
    contacts/
    discover/
    home/
    im/
      application/
      data/
        repositories/
        services/
      domain/
        models/
        repositories/
        services/
      presentation/
        pages/
        widgets/
test/
```

职责划分：

- `presentation`：页面与组件
- `application`：页面交互编排与状态控制
- `domain`：模型、抽象接口、能力边界
- `data`：仓储实现、媒体能力、缓存与网络接入
- `core/network`：HTTP 客户端等基础设施

## 快速开始

### 1. 环境要求

- Flutter SDK 3.11.0 或以上
- Xcode / Android Studio
- 至少一个可运行设备或模拟器

### 2. 安装依赖

```bash
flutter pub get
```

### 3. 查看设备

```bash
flutter devices
```

### 4. 启动项目

本地 mock 模式：

```bash
flutter run
```

指定设备：

```bash
flutter run -d <deviceId>
```

真实后端 M1 联调模式：

```bash
flutter run \
  --dart-define=APP_DATA_SOURCE=remote \
  --dart-define=APP_API_BASE_URL=http://127.0.0.1:8080/api/v1 \
  --dart-define=APP_WS_URL=ws://127.0.0.1:8080/ws \
  --dart-define=APP_ACCESS_TOKEN=mock_token_u_10001 \
  --dart-define=APP_CURRENT_USER_ID=u_10001
```

### 5. 调试用参数

为了提高本机联调效率，当前还支持两个调试参数：

```bash
--dart-define=APP_DEBUG_OPEN_CONVERSATION_ID=c_1001
--dart-define=APP_DEBUG_AUTO_SEND_TEXT=hello_from_debug
```

用途：

- 启动后直接进入指定会话
- 进入会话后自动发送一条探针文本

这两个参数适合回归发送、已读、WebSocket 和失败重试场景。

## 数据源说明

### mock 模式

- 使用本地种子数据
- 会话和消息写入设备本地目录
- 支持前端模拟输入态、自动回复和后台新消息

### remote 模式

- `APP_DATA_SOURCE=remote` 时改走真实 REST / WebSocket
- 当前主链路基于固定 token 联调
- 收到 WS 新消息时，当前会话会自动追加并上报已读
- 发送失败时会保留消息，并允许用户点击失败气泡重试

## 当前已知限制

- 会话列表和历史消息的分页 UI 还未接入
- remote 模式的图片 / 语音发送还未落地
- 冷启动完全依赖远端时，如果后端不可用，会直接进入空态
- 会话创建、群资料、成员管理等入口仍是下一阶段内容

## 建议的后续优先级

1. 补齐会话列表和历史消息分页 / 下拉刷新
2. 接入图片 / 语音上传与远端发送
3. 补偿重连后的消息同步与历史补拉策略
4. 增加撤回、引用回复、转发等消息能力
5. 补齐发起会话、群管理和通知体系

## 开发验证

当前版本已通过：

- `flutter analyze`
- `flutter test`

## 适合场景

这个目录更适合作为“IM 客户端骨架 / 联调前端样板 / 页面与状态流验证工程”继续演进，而不是一个开箱即用的商用聊天客户端。
