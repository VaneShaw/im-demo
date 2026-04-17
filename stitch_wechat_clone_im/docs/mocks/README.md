# Mock 数据说明

本目录提供前端联调前可直接使用的接口 mock 响应数据。

命名约定：

- `*-request.json`：POST 接口请求体样例
- `*-success.json`：成功响应样例
- 其余 `*.json`：GET 接口响应样例或 WebSocket 事件样例

推荐映射关系：

- `conversations.json` -> `GET /api/v1/conversations`
- `conversations-search.json` -> `GET /api/v1/conversations?keyword=...`
- `conversations-unread-summary.json` -> `GET /api/v1/conversations/unread-summary`
- `conversation-detail-c_1001.json` -> `GET /api/v1/conversations/{conversationId}`
- `conversation-messages-c_1001.json` -> `GET /api/v1/conversations/{conversationId}/messages`
- `mark-conversation-read-request.json` -> `POST /api/v1/conversations/{conversationId}/read` 请求体
- `mark-conversation-read-success.json` -> `POST /api/v1/conversations/{conversationId}/read` 响应体
- `send-text-message-request.json` -> `POST /api/v1/messages/text` 请求体
- `send-text-message-success.json` -> `POST /api/v1/messages/text`
- `media-upload-init-image-request.json` -> `POST /api/v1/media/upload-init` 图片上传初始化请求体
- `media-upload-init-image-success.json` -> `POST /api/v1/media/upload-init` 图片上传初始化响应体
- `media-upload-init-voice-request.json` -> `POST /api/v1/media/upload-init` 语音上传初始化请求体
- `media-upload-init-voice-success.json` -> `POST /api/v1/media/upload-init` 语音上传初始化响应体
- `media-upload-complete-image-request.json` -> `POST /api/v1/media/upload-complete` 图片上传完成请求体
- `media-upload-complete-image-success.json` -> `POST /api/v1/media/upload-complete` 图片上传完成响应体
- `media-upload-complete-voice-request.json` -> `POST /api/v1/media/upload-complete` 语音上传完成请求体
- `media-upload-complete-voice-success.json` -> `POST /api/v1/media/upload-complete` 语音上传完成响应体
- `send-image-message-request.json` -> `POST /api/v1/messages/image` 请求体
- `send-image-message-success.json` -> `POST /api/v1/messages/image` 响应体
- `send-voice-message-request.json` -> `POST /api/v1/messages/voice` 请求体
- `send-voice-message-success.json` -> `POST /api/v1/messages/voice` 响应体
- `contacts.json` -> `GET /api/v1/contacts`
- `contacts-search.json` -> `GET /api/v1/contacts/search`
- `discover-modules.json` -> `GET /api/v1/discover/modules`
- `discover-hero-card.json` -> `GET /api/v1/discover/hero-card`
- `me-profile.json` -> `GET /api/v1/me/profile`
- `me-menu.json` -> `GET /api/v1/me/menu`
- `me-client-status.json` -> `GET /api/v1/me/client-status`
- `websocket-events.json` -> WebSocket 事件样例
