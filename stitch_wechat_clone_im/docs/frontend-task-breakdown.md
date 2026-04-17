# 前端页面任务拆解

## 1. 文档目标

本文档用于把设计稿和前端技术方案拆成可以直接进入排期、分工、联调的开发任务。默认技术栈为 Flutter，目标页面包括：

- 聊天列表
- 聊天详情
- 通讯录
- 发现
- 我的

配套接口 mock 数据位于 `docs/mocks/`，可直接给前端仓储层或本地 mock server 使用。

---

## 2. 建议团队分工

如果是 2 人前端：

- FE-A：聊天域
  - 聊天列表
  - 聊天详情
  - WebSocket 消息合并
- FE-B：配置域与框架壳
  - 底部导航壳
  - 通讯录
  - 发现
  - 我的
  - 主题与基础组件

如果是 3 人前端：

- FE-A：基础设施与导航壳
- FE-B：聊天域
- FE-C：通讯录 / 发现 / 我的

---

## 3. 任务拆分原则

- 先打通 `壳 -> 页面骨架 -> 模型 -> 接口仓储 -> 联调`
- 页面组件与接口接入分离，避免所有工作串在一个 PR 里
- WebSocket 与 HTTP 合并逻辑独立成任务，不混在页面渲染任务中
- 发现页与我的页按“配置驱动页面”实现，不把业务子页一起带入首期

---

## 4. 里程碑

## M1 基础壳可运行

- 主题
- 字体
- 底部导航
- 路由
- 页面占位

## M2 页面可静态展示

- 5 个页面 UI 骨架
- 基础组件抽离
- Mock 数据渲染

## M3 接口接入

- HTTP Repository 接入
- 错误态与空态
- Discover / Me 配置化渲染

## M4 聊天链路打通

- 会话列表
- 聊天详情历史消息
- 文本 / 图片 / 语音消息发送
- 已读上报
- WebSocket 新消息

## M5 联调与回归

- 全链路联调
- 弱网与失败态
- 埋点
- 测试

---

## 5. 任务清单

## FE-01 主题与设计系统

### 目标

把设计稿中的颜色、字体、圆角、导航毛玻璃效果沉淀为全局 token。

### 输出

- `AppTheme`
- `AppColors`
- `AppTypography`
- `AppRadius`
- 顶部导航和底部导航基础样式

### 子任务

- 定义颜色 token
- 接入 `Plus Jakarta Sans` 与 `Inter`
- 封装玻璃态 TopBar
- 封装 BottomTabBar

### 依赖

- 无

### 验收标准

- 颜色和字体不在业务页面硬编码
- 顶部导航支持统一毛玻璃样式
- 底部导航支持 4 tab 选中态

---

## FE-02 路由壳与页面占位

### 目标

搭建 4 tab + 详情页的路由结构。

### 输出

- `/tabs/chat`
- `/tabs/contacts`
- `/tabs/discover`
- `/tabs/profile`
- `/chat/:conversationId`

### 子任务

- 配置路由
- 配置 tab 容器
- 预留设置页与联系人详情页路由

### 依赖

- FE-01

### 验收标准

- 可从 tab 壳切换 4 个页面
- 可从聊天列表跳入详情页

---

## FE-03 基础组件库

### 目标

抽出高频组件，降低 5 个页面重复实现成本。

### 输出

- `AppTopBar`
- `SearchField`
- `Avatar`
- `UnreadBadge`
- `SectionCard`
- `StatusChip`
- `EmptyState`
- `ErrorState`

### 依赖

- FE-01

### 验收标准

- 5 个页面不重复造轮子
- 组件 API 简洁，支持最小必要参数

---

## FE-04 聊天列表页

### 目标

完成聊天列表渲染、搜索、跳转。

### 接口依赖

- `GET /conversations`
- `GET /conversations/unread-summary`

### 子任务

- 定义 `ConversationSummary` 模型
- 接入会话列表接口
- 列表项时间格式化
- 搜索框 debounce
- 空态、错误态、下拉刷新
- 点击会话跳详情

### 依赖

- FE-02
- FE-03

### 验收标准

- 单聊和群聊列表项都能正确展示
- 群聊摘要能显示发送人前缀
- 未读数与置顶状态展示正确

---

## FE-05 聊天详情页 UI 与历史消息

### 目标

完成聊天详情页历史消息渲染，覆盖文本、图片、语音和系统消息。

### 接口依赖

- `GET /conversations/{conversationId}`
- `GET /conversations/{conversationId}/messages`

### 子任务

- 定义 `ChatMessage` 与消息内容模型
- 实现日期分组条
- 实现加密状态 chip
- 实现文本消息左右气泡
- 实现图片消息卡片
- 实现语音消息气泡与时长展示
- 上拉分页历史消息
- 错误态、空态

### 依赖

- FE-02
- FE-03
- FE-04

### 验收标准

- 历史消息能正确按顺序渲染
- 左右气泡样式符合设计稿
- text / image / voice / system 四类消息均可展示
- 分页加载不跳闪

---

## FE-06 消息发送链路（文本 / 图片 / 语音）

### 目标

完成文本、图片、语音消息发送，覆盖上传、ack 替换、失败态与已读上报。

### 接口依赖

- `POST /media/upload-init`
- `POST /media/upload-complete`
- `POST /messages/text`
- `POST /messages/image`
- `POST /messages/voice`
- `POST /conversations/{conversationId}/read`

### 子任务

- 输入框状态管理
- optimistic message 插入
- 图片选择器接入与图片尺寸读取
- 语音录制权限申请与录音态状态机
- 上传初始化 -> 文件直传 -> 上传完成确认
- ack 回填正式 messageId / seq
- 失败态与重试
- 进入详情页自动已读上报

### 依赖

- FE-05

### 验收标准

- 点击发送后本地立即出现消息
- 图片与语音上传中状态可见，上传完成后可发送
- ack 后不重复插入
- 失败后消息保留且可重试
- 权限拒绝、上传失败、发送失败三类异常都有明确提示

---

## FE-07 WebSocket 实时消息

### 目标

接入 WebSocket 并把实时事件合并到聊天列表与详情页。

### 接口依赖

- `message.new`
- `message.ack`
- `message.read`
- `conversation.updated`
- `presence.changed`

### 子任务

- 建立单一 WS 连接
- 事件分发器
- 会话列表增量 patch
- 当前会话消息流 append
- 在线状态合并

### 依赖

- FE-04
- FE-05
- FE-06

### 验收标准

- 当前会话收到新消息时自动追加
- 非当前会话收到新消息时列表未读数更新
- 重连后不出现重复消息

---

## FE-08 通讯录页

### 目标

完成通讯录列表、分组、搜索、索引定位。

### 接口依赖

- `GET /contacts`
- `GET /contacts/search`

### 子任务

- 定义 `ContactItem` / `ContactGroup`
- 渲染快捷入口
- 渲染分组列表
- 实现字母索引定位
- 搜索模式与无结果空态

### 依赖

- FE-02
- FE-03

### 验收标准

- 右侧字母索引可定位到对应分组
- 搜索结果与默认分组态切换正常

---

## FE-09 发现页

### 目标

完成发现页入口列表与 Hero 卡片配置渲染。

### 接口依赖

- `GET /discover/modules`
- `GET /discover/hero-card`

### 子任务

- 定义发现页配置模型
- 渲染入口列表
- 渲染角标与头像叠层
- 渲染 Hero 卡片
- 接口失败兜底到本地默认配置

### 依赖

- FE-02
- FE-03

### 验收标准

- 接口配置变化后页面展示随之变化
- 失败兜底时页面不白屏

---

## FE-10 我的页

### 目标

完成个人信息页、菜单配置页和状态卡片。

### 接口依赖

- `GET /me/profile`
- `GET /me/menu`
- `GET /me/client-status`

### 子任务

- 渲染头像、昵称、微信号、二维码入口
- 渲染菜单分组
- 渲染状态卡片
- 本地版本号兜底

### 依赖

- FE-02
- FE-03

### 验收标准

- 菜单排序和显隐跟随后端配置
- 状态卡片在接口失败时仍可展示兜底数据

---

## FE-11 本地缓存

### 目标

提升冷启动体验，支持缓存回显。

### 范围

- 会话列表缓存
- 最近消息缓存
- 联系人缓存
- Discover / Me 配置缓存

### 依赖

- FE-04
- FE-05
- FE-08
- FE-09
- FE-10

### 验收标准

- 冷启动能先展示上次缓存
- 网络恢复后自动刷新

---

## FE-12 测试与联调回归

### 目标

完成 P0 交付前的回归与联调收口。

### 子任务

- Widget 测试
- 页面冒烟用例
- 弱网和失败态回归
- 埋点接入
- 联调问题修复

### 依赖

- 全部任务

### 验收标准

- 5 个页面至少通过 1 条集成链路
- 聊天主链路无 blocker

---

## 6. API 依赖矩阵

| 前端任务 | 依赖接口 |
| --- | --- |
| FE-04 | `/conversations`, `/conversations/unread-summary` |
| FE-05 | `/conversations/{id}`, `/conversations/{id}/messages` |
| FE-06 | `/media/upload-init`, `/media/upload-complete`, `/messages/text`, `/messages/image`, `/messages/voice`, `/conversations/{id}/read` |
| FE-07 | `message.new`, `message.ack`, `message.read`, `conversation.updated`, `presence.changed` |
| FE-08 | `/contacts`, `/contacts/search` |
| FE-09 | `/discover/modules`, `/discover/hero-card` |
| FE-10 | `/me/profile`, `/me/menu`, `/me/client-status` |

---

## 7. Definition Of Done

一个前端任务完成，至少满足：

- 页面或模块代码已合入
- 对应接口已接入或有 mock 兜底
- 空态、错误态、加载态完整
- 有最少 1 条验证路径
- 代码结构符合分层约束

---

## 8. 推荐交付顺序

1. `FE-01` + `FE-02` + `FE-03`
2. `FE-04` + `FE-05`
3. `FE-06` + `FE-07`
4. `FE-08` + `FE-09` + `FE-10`
5. `FE-11` + `FE-12`

如果你希望聊天域最先能跑通，优先顺序可调整为：

1. `FE-01`
2. `FE-02`
3. `FE-03`
4. `FE-04`
5. `FE-05`
6. `FE-06`
7. `FE-07`
8. 其余页面
