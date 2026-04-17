# 微信风格 IM 设计稿前端技术方案

## 1. 文档目标

本文档基于当前设计稿中的 5 个页面输出 Flutter 客户端技术方案，目标是让前端团队可以按统一的页面边界、模块划分、状态流和接口契约完成首版实现。

当前设计稿页面范围：

- 聊天列表页
- 聊天详情页
- 通讯录页
- 发现页
- 我的页

说明：

- 本文档聚焦移动端前端实现，默认客户端技术栈为 Flutter。
- 本文档会区分 `P0 必做` 与 `P1 可扩展`，避免把设计稿中的入口页误解为首期必须实现完整业务域。

---

## 2. 页面范围与目标

| 页面 | 设计稿目录 | 页面目标 | P0 是否必做 |
| --- | --- | --- | --- |
| 聊天列表 | `_3` | 展示最近会话、未读数、搜索入口、进入会话详情 | 是 |
| 聊天详情 | `_2` | 展示消息流、输入框、语音/表情/扩展入口、发送消息 | 是 |
| 通讯录 | `_4` | 展示联系人分组、快捷入口、索引定位、联系人检索 | 是 |
| 发现 | `_1` | 展示发现入口列表、今日卡片、底部导航切换 | 是 |
| 我的 | `_5` | 展示用户信息、个人功能入口、设置入口、客户端状态信息 | 是 |

P0 范围说明：

- `发现` 页首期只实现入口展示与卡片配置，不要求实现朋友圈、扫一扫、摇一摇、视频号、小程序等完整业务。
- `通讯录` 页首期只实现联系人列表、检索、分组索引和快捷入口，不要求首期实现添加好友全流程。
- `聊天详情` 页首期只要求文本消息；图片、语音、表情、扩展面板可按阶段补齐。
- `我的` 页首期只实现个人信息展示与入口聚合，不要求服务、收藏、卡包、表情等子功能全部完成。

---

## 3. 视觉与设计系统落地约束

根据设计稿和设计说明，前端实现需要严格遵循以下规则：

### 3.1 色彩与表面层级

- 主色：`#006d33`
- 高亮绿：`#07c160`
- 主背景：`surface = #f9f9f9`
- 次级背景：`surface-container-low = #f3f3f3`
- 高层级浅灰：`surface-container-highest = #e2e2e2`

实现要求：

- 禁止使用传统 1px 分割线作为主要分隔方式。
- 页面区块分层优先通过背景色和留白体现。
- 顶部导航需支持毛玻璃效果：`surface 85% + blur 20px`。

### 3.2 字体

- 标题：`Plus Jakarta Sans`
- 正文与标签：`Inter`

Flutter 建议：

- 使用 `google_fonts` 或静态字体资源落地。
- 设计系统中统一定义 `headline / title / body / label` 语义文本样式，不在页面内散落硬编码字号。

### 3.3 组件风格

- 聊天气泡不使用阴影和边框。
- Incoming bubble：浅灰底，左下角小圆角
- Outgoing bubble：绿色底，右下角小圆角
- 搜索框：胶囊样式，无边框
- 底部导航：选中项浅底高亮，不做重阴影

---

## 4. 客户端技术栈建议

## 4.1 基础栈

- Flutter 3.24+
- Dart 3.x
- `go_router`：页面路由
- `flutter_riverpod` 或项目现有依赖注入方案：状态管理
- `dio`：HTTP 请求
- `web_socket_channel`：IM 长连接
- `freezed` + `json_serializable`：数据模型
- `intl`：时间格式化
- `cached_network_image`：头像与图片缓存

## 4.2 本地能力

- 本地缓存：`drift` 或 `isar`
- 图片选择：`image_picker`
- 语音录制：`record`
- 音频播放：`just_audio`

说明：

- 如果项目已存在分层结构，可复用现有 `presentation / application / domain / data` 分层，不强制改造为新的状态管理框架。

---

## 5. 前端模块划分

建议按业务域拆分：

```text
lib/
  app/
    router/
    theme/
    core/
  features/
    chat_list/
      presentation/
      application/
      domain/
      data/
    chat_detail/
      presentation/
      application/
      domain/
      data/
    contacts/
      presentation/
      application/
      domain/
      data/
    discover/
      presentation/
      application/
      domain/
      data/
    profile/
      presentation/
      application/
      domain/
      data/
    common/
      widgets/
      models/
      services/
```

公共组件建议抽离：

- `AppTopBar`
- `BottomTabBar`
- `SearchField`
- `Avatar`
- `UnreadBadge`
- `SectionCard`
- `StatusChip`
- `EmptyState`
- `ErrorState`

---

## 6. 路由设计

| 路由 | 页面 | 说明 |
| --- | --- | --- |
| `/tabs/chat` | 聊天列表页 | 底部导航默认页 |
| `/tabs/contacts` | 通讯录页 | 底部导航第二页 |
| `/tabs/discover` | 发现页 | 底部导航第三页 |
| `/tabs/profile` | 我的 | 底部导航第四页 |
| `/chat/:conversationId` | 聊天详情页 | 从聊天列表进入 |
| `/contact/:userId` | 联系人详情 | P1 |
| `/discover/:moduleKey` | 发现子功能路由 | P1 |
| `/profile/settings` | 设置页 | P1 |

---

## 7. 页面技术方案

## 7.1 聊天列表页

### 页面元素

- 顶部导航：标题、搜索按钮、新建按钮
- 搜索框
- 会话列表
- 未读角标
- 群聊标识
- 底部导航栏

### 前端数据结构

```dart
class ConversationSummary {
  String conversationId;
  String title;
  String avatarUrl;
  ConversationType type;
  String lastMessagePreview;
  String? lastMessageSenderName;
  DateTime lastMessageAt;
  int unreadCount;
  bool isMuted;
  bool isPinned;
  bool isOnline;
}
```

### 状态管理

- `init`：首次加载会话列表
- `refreshing`：下拉刷新
- `success`：展示列表
- `empty`：无会话
- `error`：接口失败
- `searching`：本地筛选或远端搜索

### 交互逻辑

- 点击列表项进入聊天详情
- 搜索框输入支持 300ms debounce
- 顶部新建按钮进入“发起会话”页，P0 可先挂占位
- 未读数实时响应 WebSocket 事件

### 依赖接口

- `GET /api/v1/conversations`
- `GET /api/v1/conversations/search`
- WebSocket：`conversation.updated`、`message.new`

### P0 注意点

- 会话列表必须支持本地时间格式化：今天、昨天、周几、月/日
- 群聊列表项需支持 `发送人: 内容摘要`
- 图片消息摘要显示 `[图片]`
- 语音消息摘要显示 `[语音]`

### 推荐组件树

```text
ChatListPage
  AppTopBar
  SearchField
  ConversationList
    ConversationListItem
      Avatar
      ConversationMeta
      UnreadBadge
  BottomTabBar
```

### 状态流转

- 首次进入：`init -> loading -> success | empty | error`
- 下拉刷新：`success -> refreshing -> success | errorToast`
- 收到新消息：`success -> mergePatch -> success`
- 输入搜索：`success -> searching -> success`

### 验收标准

- 首屏进入 1 次请求内可展示会话列表
- 搜索“人名 / 群名 / 摘要”至少命中标题和摘要字段
- 未读数变化后列表项无需整页闪烁重绘
- 点击会话后必须带 `conversationId` 正确跳转到详情页

---

## 7.2 聊天详情页

### 页面元素

- 顶部导航：返回、会话标题、在线状态、更多按钮
- 日期分组条
- 加密提示 chip
- 消息气泡列表
- 底部输入区：语音、文本、表情、扩展

### 前端数据结构

```dart
class ChatMessage {
  String messageId;
  String conversationId;
  String senderId;
  MessageType type;
  String? text;
  String? mediaUrl;
  Duration? voiceDuration;
  DateTime sentAt;
  MessageSendStatus status;
}
```

### 消息类型

- `text`
- `image`
- `voice`
- `system`

### 页面状态

- `initialLoading`
- `paging`
- `sending`
- `sendFailed`
- `loadFailed`

### 关键交互

- 文本发送：本地插入 optimistic message，接口成功后回填服务端消息 ID
- 图片发送：先上传文件，再发送消息
- 语音发送：先录音 -> 上传 -> 发送消息
- 进入页面后自动上报已读
- 收到 WebSocket 新消息时，如果当前会话打开，则插入消息并滚动到底部

### 列表实现建议

- 使用 `CustomScrollView` 或 `ListView` + 锚定底部策略
- 历史消息分页上拉加载
- 相邻同发送者消息可减少头像重复展示，P1 可做

### 依赖接口

- `GET /api/v1/conversations/{id}`
- `GET /api/v1/conversations/{id}/messages`
- `POST /api/v1/messages/text`
- `POST /api/v1/conversations/{id}/read`
- WebSocket：`message.new`、`message.ack`、`presence.changed`
- M2 扩展：`POST /api/v1/media/upload-init`
- M2 扩展：`POST /api/v1/media/upload-complete`
- M2 扩展：`POST /api/v1/messages/image`
- M2 扩展：`POST /api/v1/messages/voice`
- M2 扩展 WebSocket：`message.read`

### P0 注意点

- 消息发送失败必须保留失败态与重试能力
- 长文本消息要正确换行
- 输入框与系统键盘、底部安全区联动
- 语音和图片入口即使首期未启用，也要保留扩展位

### 推荐组件树

```text
ChatDetailPage
  ChatDetailTopBar
  MessageTimeline
    DateDivider
    ContextWhisperChip
    MessageBubble
      TextMessage | ImageMessage | VoiceMessage | SystemMessage
  ChatComposer
    VoiceAction
    TextInput
    EmojiAction
    MoreAction
```

### 状态流转

- 进入页面：`initialLoading -> success | error`
- 上拉历史：`success -> paging -> success | pageEnd`
- 发送文本：`success -> optimisticInsert -> ackSuccess | sendFailed`
- 当前会话收到 WS 新消息：`success -> appendMessage -> markRead -> success`

### 验收标准

- 文本消息发送后 200ms 内本地出现 optimistic bubble
- 服务端 ack 返回后要把临时消息替换为正式消息，不重复插入
- 拉历史消息时滚动位置稳定，不出现跳闪
- 当前会话收到新消息时自动滚动到底部；用户正在查看历史消息时不强制打断，P1 可加“新消息提示”

---

## 7.3 通讯录页

### 页面元素

- 顶部导航：标题、搜索、新增按钮
- 搜索框
- 快捷入口：新的朋友、群聊、标签、公众号
- 联系人分组列表
- 右侧字母索引条
- 底部导航

### 前端数据结构

```dart
class ContactGroup {
  String initial;
  List<ContactItem> contacts;
}

class ContactItem {
  String userId;
  String displayName;
  String avatarUrl;
  String? avatarText;
  bool isVerified;
}
```

### 状态

- `loading`
- `success`
- `empty`
- `error`
- `searchMode`

### 交互逻辑

- 搜索联系人时进入过滤态
- 点击右侧字母索引滚动到对应分组
- 点击快捷入口进入相应功能页，P0 可先保留占位
- 点击联系人进入联系人详情页，P1

### 依赖接口

- `GET /api/v1/contacts`
- `GET /api/v1/contacts/search`

### P0 注意点

- `quick_actions`、`groups`、`index_list` 均由 `GET /api/v1/contacts` 一次返回
- 联系人列表建议一次拉取并本地分组，通讯录天然适合本地索引
- 字母索引点击后应展示当前字母浮层反馈，P1 可补

### 推荐组件树

```text
ContactsPage
  AppTopBar
  SearchField
  QuickActionSection
    QuickActionItem
  ContactSectionList
    ContactGroupHeader
    ContactListItem
  AlphabetIndexBar
  BottomTabBar
```

### 状态流转

- 首次进入：`loading -> success | empty | error`
- 搜索模式：`success -> searchMode -> success`
- 点击字母索引：`success -> locateSection -> success`

### 验收标准

- 联系人列表按字母稳定分组
- 点击右侧字母时列表跳转到正确分组
- 搜索结果为空时给出空态，不保留旧列表残影
- 快捷入口区域支持接口配置顺序和可见性

---

## 7.4 发现页

### 页面元素

- 顶部导航：搜索、标题、新增
- 入口列表
- 今日发现卡片
- 底部导航

### 页面特征

- 本页更偏配置驱动，不应在客户端写死所有入口数据
- 入口支持图标、标题、角标、跳转目标、是否展示
- 今日卡片支持主图、标题、副标题、按钮

### 前端数据结构

```dart
class DiscoverEntry {
  String key;
  String title;
  String icon;
  String? badgeType;
  int? badgeCount;
  String targetType;
  String targetValue;
  bool visible;
  int sort;
}

class DiscoverHeroCard {
  String title;
  String imageUrl;
  String buttonText;
  String targetType;
  String targetValue;
}
```

### 状态

- `loading`
- `success`
- `error`
- `fallback`：接口失败时回退到本地兜底配置

### 依赖接口

- `GET /api/v1/discover/modules`
- `GET /api/v1/discover/hero-card`

### P0 注意点

- 朋友圈右上角红点、头像叠层等展示字段应由接口返回
- 今日卡片建议支持运营配置，不在客户端写死内容

### 推荐组件树

```text
DiscoverPage
  AppTopBar
  DiscoverEntryList
    DiscoverEntryItem
  DiscoverHeroCard
  BottomTabBar
```

### 状态流转

- 页面初始化：`loading -> success | fallback | error`
- 配置刷新：`success -> refresh -> success`
- 点击入口：`success -> routeDispatch`

### 验收标准

- 发现入口按服务端排序展示
- 入口支持红点、数字角标、头像叠层三类展示扩展
- Hero 卡片图片加载失败时有占位图或纯色兜底
- 接口失败时客户端能回退到默认发现配置，不白屏

---

## 7.5 我的页

### 页面元素

- 顶部导航：标题、相机入口
- 用户信息卡：头像、昵称、微信号、二维码入口
- 功能分组：服务、收藏、朋友圈、卡包、表情、设置
- 状态卡片：加密状态与客户端版本
- 底部导航

### 前端数据结构

```dart
class UserProfileSummary {
  String userId;
  String displayName;
  String wechatId;
  String avatarUrl;
  String? qrCodeUrl;
}

class ProfileMenuGroup {
  String groupKey;
  List<ProfileMenuItem> items;
}

class ProfileMenuItem {
  String key;
  String title;
  String icon;
  String? iconColor;
  String targetType;
  String targetValue;
  bool visible;
  int sort;
}

class ClientStatusCard {
  String label;
  String version;
  bool encrypted;
}
```

### 页面状态

- `loading`
- `success`
- `error`
- `fallback`

### 交互逻辑

- 点击头像区域进入个人信息页，P1
- 点击二维码进入我的二维码页，P1
- 点击服务/收藏/朋友圈/卡包/表情/设置进入对应功能页或占位页
- 顶部相机入口可复用“扫一扫/拍摄”能力，P1

### 依赖接口

- `GET /api/v1/me/profile`
- `GET /api/v1/me/menu`
- `GET /api/v1/me/client-status`

### P0 注意点

- 个人页的入口列表不要写死在客户端，建议支持服务端配置可见性与排序
- 版本号和加密状态卡片应支持接口返回，也支持本地兜底
- “朋友圈”在我的页和发现页会重复出现，但它们属于不同入口位置，前端应以 `target` 区分，不以标题去重

### 推荐组件树

```text
ProfilePage
  AppTopBar
  ProfileHeaderCard
  ProfileMenuGroup
    ProfileMenuItem
  ClientStatusCard
  BottomTabBar
```

### 状态流转

- 页面初始化：`loading -> success | fallback | error`
- 用户资料刷新：`success -> refresh -> success`
- 菜单点击：`success -> routeDispatch`

### 验收标准

- 用户昵称、微信号、头像和二维码入口在 1 个首屏内完整展示
- 菜单分组、排序、图标颜色都来自服务端配置或本地兜底
- 状态卡片即使接口失败也要展示本地版本号
- 点击设置必须能进入设置页或明确占位页

---

## 8. 前端数据流设计

## 8.1 分层原则

- `presentation`：页面、组件、交互响应
- `application`：页面状态编排、分页、搜索、合并 WS 数据
- `domain`：实体、仓储抽象、业务规则
- `data`：API、DTO、缓存、上传、WebSocket

## 8.2 数据源优先级

- 会话列表：本地缓存优先 + 接口增量刷新 + WS 实时补丁
- 聊天详情：接口历史消息 + WS 新消息
- 通讯录：接口全量拉取 + 本地索引
- 发现页：配置接口优先，失败时本地默认配置兜底
- 我的页：用户资料接口 + 菜单配置接口 + 客户端本地版本号合并

## 8.3 WebSocket 合并策略

- 客户端建立单一 IM 连接
- 通过 `conversationId` 分发到具体页面状态
- 收到新消息时：
  - 当前会话打开：插入消息流、上报已读、更新会话摘要
  - 当前会话未打开：只更新会话列表摘要与未读数

### 8.4 Repository 层接口建议

```dart
abstract class ChatListRepository {
  Future<PagedResult<ConversationSummary>> fetchConversations({
    String? cursor,
    int pageSize = 20,
    String? keyword,
  });
}

abstract class ChatDetailRepository {
  Future<ConversationDetail> fetchConversationDetail(String conversationId);
  Future<PagedResult<ChatMessage>> fetchMessages({
    required String conversationId,
    String? cursor,
    int pageSize = 30,
  });
  Future<SendMessageAck> sendText(SendTextCommand command);
  Future<void> markRead(String conversationId, int lastReadSeq);
}

abstract class ContactsRepository {
  Future<ContactsPageData> fetchContacts({String? keyword});
}

abstract class DiscoverRepository {
  Future<List<DiscoverEntry>> fetchEntries();
  Future<DiscoverHeroCard?> fetchHeroCard();
}

abstract class ProfileRepository {
  Future<UserProfileSummary> fetchProfile();
  Future<List<ProfileMenuGroup>> fetchMenu();
  Future<ClientStatusCard> fetchClientStatus();
}
```

### 8.5 DTO 转 ViewModel 规则

- 后端返回的时间字符串统一在 `data` 层转 `DateTime`
- 角标、在线状态、会话摘要等 UI 直出字段在 `application` 层组装，不在组件层拼接
- 菜单配置、发现配置等配置型接口统一转成 `ViewModel` 再进入 UI，避免页面直接判断原始接口字段

---

## 9. 本地缓存与离线策略

### 9.1 必须缓存

- 最近会话列表
- 最近 N 条消息
- 联系人列表
- 发现页入口配置

### 9.2 缓存目标

- 冷启动优先显示缓存内容
- 首屏可离线浏览聊天列表和通讯录
- 网络恢复后自动刷新

### 9.3 媒体缓存

- 头像使用图片缓存
- 聊天图片使用缩略图 + 原图双地址
- 语音消息保存本地播放缓存

---

## 10. 异常与空态规范

每个页面都需要统一处理：

- 加载态 skeleton
- 空态
- 错误态
- 弱网重试

页面建议：

- 聊天列表空态：暂无会话，支持“发起新聊天”
- 聊天详情空态：暂无消息，支持“发送第一条消息”
- 通讯录空态：暂无联系人
- 发现页错误态：展示兜底入口配置

---

## 11. 埋点建议

P0 建议至少埋以下事件：

- `chat_list_view`
- `conversation_click`
- `chat_detail_view`
- `message_send_click`
- `message_send_success`
- `message_send_fail`
- `contact_search`
- `discover_entry_click`
- `profile_view`
- `profile_menu_click`

---

## 12. 测试建议

### 单元测试

- 时间格式化
- 会话摘要组装
- 搜索过滤
- 消息状态机

### Widget 测试

- 聊天列表渲染
- 聊天详情消息渲染
- 输入框发送逻辑
- 通讯录分组渲染

### 集成测试

- 从聊天列表进入详情
- 发送文本消息
- 搜索联系人
- 切换底部导航

### 12.4 页面开发任务包

说明：

- 本节用于能力分组，不复用 `docs/frontend-task-breakdown.md` 中的 `FE-*` 排期编号，避免与正式任务拆解混淆

| 任务包 | 主要内容 | 依赖 |
| --- | --- | --- |
| PKG-01 | 主题、字体、颜色 token、导航壳 | 无 |
| PKG-02 | 聊天列表页 + 会话列表接口接入 | PKG-01 |
| PKG-03 | 聊天详情页 + 文本消息发送 + WS 新消息 | PKG-01, PKG-02 |
| PKG-04 | 通讯录页 + 分组索引 + 搜索 | PKG-01 |
| PKG-05 | 发现页 + 配置渲染 | PKG-01 |
| PKG-06 | 我的页 + 用户资料 + 菜单配置 | PKG-01 |
| PKG-07 | 本地缓存与异常兜底 | PKG-02, PKG-03, PKG-04, PKG-05, PKG-06 |
| PKG-08 | 测试、埋点、联调回归 | 全部 |

---

## 13. 前端实施里程碑

### P0

- 底部导航壳
- 聊天列表
- 聊天详情文本消息
- 通讯录列表
- 发现入口配置页
- 我的页
- 基础缓存与错误态

### P1

- 图片消息
- 语音消息
- 联系人详情
- 新的朋友 / 群聊 / 标签页
- 发现入口子功能跳转

### P2

- 消息引用、撤回、转发
- 草稿同步
- 置顶、免打扰、已读回执
- 更完整的离线同步和媒体管理

---

## 14. 结论

从设计稿看，前端首期核心仍然是 `聊天列表 + 聊天详情`，而 `通讯录 / 发现 / 我的` 更多承担导航、聚合和配置化展示能力。实现上建议优先把页面壳、数据模型、WebSocket 合并和缓存策略打稳，再补图片、语音、联系人扩展和个人页子功能。

---

## 附录 A. 接口字段映射

### A.1 会话列表字段映射

| 接口字段 | 前端字段 | 用途 | 备注 |
| --- | --- | --- | --- |
| `conversation_id` | `conversationId` | 跳转、缓存、WS 分发 | 主键 |
| `title` | `title` | 列表标题 | 单聊优先备注名 |
| `avatar_url` | `avatarUrl` | 头像渲染 | 空值时走文本头像 |
| `type` | `type` | 群聊/单聊样式差异 | `single/group/system` |
| `last_message_preview` | `lastMessagePreview` | 摘要文案 | 已是服务端摘要 |
| `last_message_sender_name` | `lastMessageSenderName` | 群聊摘要前缀 | 单聊可为空 |
| `last_message_at` | `lastMessageAt` | 时间展示 | 统一转 `DateTime` |
| `unread_count` | `unreadCount` | 角标展示 | UI 可显示 `99+` |
| `is_pinned` | `isPinned` | 置顶排序 | 影响列表排序 |
| `is_muted` | `isMuted` | 免打扰标识 | 控制 icon |
| `presence_status` | `presenceStatus` | 在线态 | P0 只需 `online/offline` |

### A.2 消息字段映射

| 接口字段 | 前端字段 | 用途 | 备注 |
| --- | --- | --- | --- |
| `message_id` | `messageId` | 消息主键 | ack 后替换临时消息 |
| `client_msg_id` | `clientMsgId` | 幂等与 optimistic 匹配 | 本地发送必带 |
| `seq` | `seq` | 顺序、已读游标 | 必须单调递增 |
| `sender_user_id` | `senderId` | 判断左右气泡 | 当前用户 ID 对比 |
| `message_type` | `type` | 组件分发 | `text/image/voice/system` |
| `content` | `content` | 消息体 | 需在 data 层解析 |
| `sent_at` | `sentAt` | 时间展示 | 转 `DateTime` |
| `send_status` | `status` | 发送态 | `sending/sent/failed` |

### A.3 通讯录字段映射

| 接口字段 | 前端字段 | 用途 |
| --- | --- | --- |
| `initial` | `initial` | 分组标题 |
| `display_name` | `displayName` | 列表主标题 |
| `avatar_url` | `avatarUrl` | 联系人头像 |
| `quick_actions` | `quickActions` | 顶部快捷入口 |
| `index_list` | `indexList` | 右侧字母索引 |

### A.4 发现页与我的页配置字段映射

| 场景 | 接口字段 | 前端字段 | 说明 |
| --- | --- | --- | --- |
| 发现入口 | `target_type` | `targetType` | 路由、H5、小程序等 |
| 发现入口 | `target_value` | `targetValue` | 具体路由或 URL |
| 发现入口 | `badge_type` | `badgeType` | 红点、数字、头像叠层 |
| 我的页菜单 | `group_key` | `groupKey` | 服务 / 功能 / 设置分组 |
| 我的页菜单 | `icon_color` | `iconColor` | icon 染色 |
| 我的页状态卡 | `current_version` | `version` | 版本展示 |

---

## 附录 B. 联调清单

### B.1 通用联调项

- 所有接口确认返回时区完整的时间字符串
- 所有分页接口确认 `next_cursor` 语义一致
- 统一确认空数组与空对象返回格式，不允许字段缺失和类型漂移
- 统一确认错误码、错误文案和 HTTP Status 的关系
- 统一确认 token 失效时的返回码与刷新策略

### B.2 聊天域联调项

- `GET /conversations` 与 WS `conversation.updated` 字段命名一致
- `POST /messages/text` 后端必须原样回传 `client_msg_id`
- `message.new` 与历史消息接口中的消息结构保持一致
- `last_read_seq` 上报后，列表未读数与详情已读态同步更新
- 若 WS 丢事件，客户端补拉历史消息后顺序不乱

### B.3 配置页联调项

- Discover 与 Me 页的配置接口确认 `visible`、`sort`、`target_type` 三个字段稳定
- 图标 key 由后端返回稳定值，前端维护本地图标映射表
- Discover hero card 和 profile status card 在接口失败时允许前端兜底

### B.4 联调阶段 Mock 建议

- 聊天列表：至少准备 1 个单聊、1 个群聊、1 个空态用户
- 聊天详情：至少准备 10 条消息，覆盖 text / image / voice / system
- 通讯录：至少准备 3 个字母分组和 1 个搜索无结果场景
- 发现：准备 1 组正常配置和 1 组部分入口隐藏配置
- 我的：准备 1 组完整菜单和 1 组部分菜单关闭配置

---

## 附录 C. 页面验收 Checklist

### C.1 聊天列表页

- 顶部导航、搜索框、会话列表、底部导航完整展示
- 会话时间格式符合“今天 / 昨天 / 周几 / 月日”
- 群聊摘要前缀显示正确
- 未读角标、免打扰、置顶状态展示正确
- 搜索输入后结果刷新正确

### C.2 聊天详情页

- 顶部标题、在线态、加密 chip 展示正确
- 文本消息左右气泡样式符合设计稿
- optimistic message、ack 替换、失败态可用
- 上拉历史加载不跳闪
- 键盘弹出后输入区域无遮挡

### C.3 通讯录页

- 搜索框、快捷入口、联系人分组、字母索引完整展示
- 点击字母索引能定位对应组
- 搜索空结果与正常结果切换稳定
- 联系人头像、文本头像两种情况都可展示

### C.4 发现页

- 列表入口顺序、图标、角标展示符合接口配置
- Hero 卡片支持图片、标题、按钮
- 页面在配置接口失败时可展示兜底内容
- 底部导航切换后选中态正确

### C.5 我的页

- 用户头像、昵称、微信号、二维码入口展示正确
- 菜单按分组显示，图标颜色和排序正确
- 状态卡片展示加密标识与版本号
- 设置入口可跳转或展示占位页
