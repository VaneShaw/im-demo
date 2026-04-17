SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

CREATE DATABASE IF NOT EXISTS `stitch_wechat_clone_im`
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_0900_ai_ci;

USE `stitch_wechat_clone_im`;

DROP TABLE IF EXISTS `profile_menu_entry`;
DROP TABLE IF EXISTS `client_status_config`;
DROP TABLE IF EXISTS `discover_hero_card`;
DROP TABLE IF EXISTS `discover_module`;
DROP TABLE IF EXISTS `user_presence`;
DROP TABLE IF EXISTS `media_asset`;
DROP TABLE IF EXISTS `conversation_message`;
DROP TABLE IF EXISTS `conversation_member`;
DROP TABLE IF EXISTS `conversation`;
DROP TABLE IF EXISTS `contact_relation`;
DROP TABLE IF EXISTS `user_profile`;

CREATE TABLE `user_profile` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '内部主键',
  `user_id` VARCHAR(64) NOT NULL COMMENT '外部用户 ID，如 u_10001',
  `display_name` VARCHAR(128) NOT NULL COMMENT '显示昵称',
  `wechat_id` VARCHAR(64) NOT NULL COMMENT '微信号/唯一账号标识',
  `avatar_url` VARCHAR(512) DEFAULT NULL COMMENT '头像 URL',
  `avatar_text` VARCHAR(16) DEFAULT NULL COMMENT '文本头像占位',
  `qr_code_url` VARCHAR(512) DEFAULT NULL COMMENT '个人二维码 URL',
  `profile_status` VARCHAR(64) DEFAULT NULL COMMENT '个性签名或状态文案',
  `gender` TINYINT UNSIGNED DEFAULT 0 COMMENT '0未知 1男 2女',
  `region` VARCHAR(128) DEFAULT NULL COMMENT '地区',
  `is_active` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '是否有效',
  `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_profile_user_id` (`user_id`),
  UNIQUE KEY `uk_user_profile_wechat_id` (`wechat_id`),
  KEY `idx_user_profile_active_updated` (`is_active`, `updated_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='用户资料表';

CREATE TABLE `contact_relation` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '内部主键',
  `owner_user_id` VARCHAR(64) NOT NULL COMMENT '通讯录拥有者',
  `contact_user_id` VARCHAR(64) NOT NULL COMMENT '联系人用户 ID',
  `alias_name` VARCHAR(128) DEFAULT NULL COMMENT '备注名',
  `relation_status` VARCHAR(16) NOT NULL COMMENT 'active/deleted/blocked/pending',
  `source` VARCHAR(32) DEFAULT NULL COMMENT '添加来源',
  `is_starred` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '是否星标',
  `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_contact_owner_contact` (`owner_user_id`, `contact_user_id`),
  KEY `idx_contact_owner_alias` (`owner_user_id`, `alias_name`),
  KEY `idx_contact_owner_status` (`owner_user_id`, `relation_status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='联系人关系表';

CREATE TABLE `conversation` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '内部主键',
  `conversation_id` VARCHAR(64) NOT NULL COMMENT '会话 ID，如 c_1001',
  `type` VARCHAR(16) NOT NULL COMMENT 'single/group/system',
  `title` VARCHAR(128) NOT NULL COMMENT '会话标题',
  `avatar_url` VARCHAR(512) DEFAULT NULL COMMENT '会话头像 URL',
  `avatar_text` VARCHAR(16) DEFAULT NULL COMMENT '会话文本头像',
  `owner_user_id` VARCHAR(64) DEFAULT NULL COMMENT '创建者',
  `member_count` INT UNSIGNED NOT NULL DEFAULT 1 COMMENT '成员数',
  `max_seq` BIGINT UNSIGNED NOT NULL DEFAULT 0 COMMENT '当前会话最大消息序列号',
  `last_message_id` VARCHAR(64) DEFAULT NULL COMMENT '最后一条消息 ID',
  `last_message_seq` BIGINT UNSIGNED DEFAULT NULL COMMENT '最后一条消息 seq',
  `last_message_preview` VARCHAR(256) DEFAULT NULL COMMENT '最后一条消息摘要',
  `last_message_sender_name` VARCHAR(128) DEFAULT NULL COMMENT '群聊最后一条消息发送人',
  `last_message_at` DATETIME(3) DEFAULT NULL COMMENT '最后一条消息时间',
  `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_conversation_conversation_id` (`conversation_id`),
  KEY `idx_conversation_type_updated` (`type`, `updated_at`),
  KEY `idx_conversation_last_message_at` (`last_message_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='会话表';

CREATE TABLE `conversation_member` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '内部主键',
  `conversation_id` VARCHAR(64) NOT NULL COMMENT '会话 ID',
  `user_id` VARCHAR(64) NOT NULL COMMENT '成员用户 ID',
  `role` VARCHAR(16) NOT NULL DEFAULT 'member' COMMENT 'owner/admin/member',
  `display_name_override` VARCHAR(128) DEFAULT NULL COMMENT '用户在该会话中的显示名覆盖',
  `is_pinned` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '是否置顶',
  `is_muted` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '是否免打扰',
  `show_read_receipt` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '是否展示已读回执',
  `mute_until` DATETIME(3) DEFAULT NULL COMMENT '免打扰截止时间',
  `unread_count` INT UNSIGNED NOT NULL DEFAULT 0 COMMENT '未读数缓存',
  `last_read_message_seq` BIGINT UNSIGNED NOT NULL DEFAULT 0 COMMENT '最后已读 seq',
  `joined_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_conversation_member_user` (`conversation_id`, `user_id`),
  KEY `idx_conversation_member_user_updated` (`user_id`, `updated_at`),
  KEY `idx_conversation_member_user_pin` (`user_id`, `is_pinned`, `updated_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='会话成员表';

CREATE TABLE `conversation_message` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '内部主键',
  `message_id` VARCHAR(64) NOT NULL COMMENT '消息 ID，如 m_10001',
  `client_msg_id` VARCHAR(64) NOT NULL COMMENT '客户端幂等 ID',
  `conversation_id` VARCHAR(64) NOT NULL COMMENT '会话 ID',
  `seq` BIGINT UNSIGNED NOT NULL COMMENT '会话内递增序号',
  `sender_user_id` VARCHAR(64) NOT NULL COMMENT '发送人 ID',
  `message_type` VARCHAR(16) NOT NULL COMMENT 'text/image/voice/system',
  `content_json` JSON NOT NULL COMMENT '消息体',
  `send_status` VARCHAR(16) NOT NULL DEFAULT 'sent' COMMENT 'sending/sent/failed',
  `sent_at` DATETIME(3) NOT NULL COMMENT '发送时间',
  `edited_at` DATETIME(3) DEFAULT NULL COMMENT '编辑时间',
  `recalled_at` DATETIME(3) DEFAULT NULL COMMENT '撤回时间',
  `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_conversation_message_id` (`message_id`),
  UNIQUE KEY `uk_conversation_client_msg` (`conversation_id`, `client_msg_id`),
  UNIQUE KEY `uk_conversation_seq` (`conversation_id`, `seq`),
  KEY `idx_message_conversation_sent_at` (`conversation_id`, `sent_at`),
  KEY `idx_message_sender_sent_at` (`sender_user_id`, `sent_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='会话消息表';

CREATE TABLE `media_asset` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '内部主键',
  `media_id` VARCHAR(64) NOT NULL COMMENT '媒体 ID，如 media_1001',
  `owner_user_id` VARCHAR(64) NOT NULL COMMENT '上传用户 ID',
  `conversation_id` VARCHAR(64) NOT NULL COMMENT '所属会话 ID',
  `media_type` VARCHAR(16) NOT NULL COMMENT 'image/voice',
  `file_name` VARCHAR(256) NOT NULL COMMENT '原始文件名',
  `object_key` VARCHAR(512) NOT NULL COMMENT '对象存储 key',
  `url` VARCHAR(512) NOT NULL COMMENT 'CDN 访问地址',
  `content_type` VARCHAR(128) NOT NULL COMMENT '文件 MIME 类型',
  `size` BIGINT UNSIGNED NOT NULL COMMENT '文件大小，单位字节',
  `width` INT UNSIGNED DEFAULT NULL COMMENT '图片宽度',
  `height` INT UNSIGNED DEFAULT NULL COMMENT '图片高度',
  `duration_ms` INT UNSIGNED DEFAULT NULL COMMENT '语音时长，单位毫秒',
  `md5` VARCHAR(64) DEFAULT NULL COMMENT '文件摘要',
  `upload_status` VARCHAR(16) NOT NULL DEFAULT 'pending' COMMENT 'pending/uploaded/expired',
  `completed_at` DATETIME(3) DEFAULT NULL COMMENT '上传完成时间',
  `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_media_asset_media_id` (`media_id`),
  UNIQUE KEY `uk_media_asset_object_key` (`object_key`),
  KEY `idx_media_asset_conversation_type` (`conversation_id`, `media_type`, `created_at`),
  KEY `idx_media_asset_owner_status` (`owner_user_id`, `upload_status`, `updated_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='媒体资源表';

CREATE TABLE `user_presence` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '内部主键',
  `user_id` VARCHAR(64) NOT NULL COMMENT '用户 ID',
  `status` VARCHAR(16) NOT NULL COMMENT 'online/offline/busy',
  `device_type` VARCHAR(16) DEFAULT NULL COMMENT 'ios/android/web/desktop',
  `last_active_at` DATETIME(3) NOT NULL COMMENT '最后活跃时间',
  `heartbeat_at` DATETIME(3) DEFAULT NULL COMMENT '最后心跳时间',
  `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_presence_user_id` (`user_id`),
  KEY `idx_presence_status_active` (`status`, `last_active_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='在线状态表';

CREATE TABLE `discover_module` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '内部主键',
  `module_key` VARCHAR(64) NOT NULL COMMENT '入口 key',
  `client_platform` VARCHAR(16) NOT NULL DEFAULT 'all' COMMENT 'all/ios/android/web',
  `title` VARCHAR(64) NOT NULL COMMENT '入口标题',
  `icon` VARCHAR(64) NOT NULL COMMENT '图标 key',
  `badge_type` VARCHAR(32) DEFAULT NULL COMMENT 'dot/count/avatar_stack',
  `badge_count` INT UNSIGNED DEFAULT NULL COMMENT '数字角标',
  `ext_json` JSON DEFAULT NULL COMMENT '扩展字段，如头像叠层',
  `target_type` VARCHAR(32) NOT NULL COMMENT 'route/web/mini_program/native',
  `target_value` VARCHAR(512) NOT NULL COMMENT '目标值',
  `visible` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '是否展示',
  `sort` INT NOT NULL DEFAULT 0 COMMENT '排序',
  `updated_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_discover_module_platform_key` (`client_platform`, `module_key`),
  KEY `idx_discover_module_visible_sort` (`client_platform`, `visible`, `sort`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='发现页入口配置表';

CREATE TABLE `discover_hero_card` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '内部主键',
  `card_id` VARCHAR(64) NOT NULL COMMENT '卡片 ID',
  `client_platform` VARCHAR(16) NOT NULL DEFAULT 'all' COMMENT 'all/ios/android/web',
  `title` VARCHAR(128) NOT NULL COMMENT '标题',
  `subtitle` VARCHAR(256) DEFAULT NULL COMMENT '副标题',
  `image_url` VARCHAR(512) NOT NULL COMMENT '主图 URL',
  `button_text` VARCHAR(32) NOT NULL COMMENT '按钮文案',
  `target_type` VARCHAR(32) NOT NULL COMMENT 'route/web/mini_program/native',
  `target_value` VARCHAR(512) NOT NULL COMMENT '目标值',
  `start_at` DATETIME(3) DEFAULT NULL COMMENT '开始时间',
  `end_at` DATETIME(3) DEFAULT NULL COMMENT '结束时间',
  `status` VARCHAR(16) NOT NULL DEFAULT 'active' COMMENT 'draft/active/inactive',
  `updated_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_discover_hero_card` (`card_id`),
  KEY `idx_discover_hero_platform_status` (`client_platform`, `status`, `start_at`, `end_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='发现页 Hero 卡片配置表';

CREATE TABLE `profile_menu_entry` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '内部主键',
  `entry_key` VARCHAR(64) NOT NULL COMMENT '菜单 key',
  `client_platform` VARCHAR(16) NOT NULL DEFAULT 'all' COMMENT 'all/ios/android/web',
  `group_key` VARCHAR(32) NOT NULL COMMENT 'service/feature/settings',
  `title` VARCHAR(64) NOT NULL COMMENT '菜单标题',
  `icon` VARCHAR(64) NOT NULL COMMENT '图标 key',
  `icon_color` VARCHAR(16) DEFAULT NULL COMMENT '图标颜色',
  `target_type` VARCHAR(32) NOT NULL COMMENT 'route/web/mini_program/native',
  `target_value` VARCHAR(512) NOT NULL COMMENT '目标值',
  `visible` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '是否可见',
  `sort` INT NOT NULL DEFAULT 0 COMMENT '排序',
  `updated_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_profile_menu_platform_entry` (`client_platform`, `entry_key`),
  KEY `idx_profile_menu_visible_sort` (`client_platform`, `visible`, `group_key`, `sort`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='我的页菜单配置表';

CREATE TABLE `client_status_config` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '内部主键',
  `client_platform` VARCHAR(16) NOT NULL COMMENT 'ios/android/web',
  `encrypted` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '是否展示加密标识',
  `encrypted_label` VARCHAR(64) NOT NULL COMMENT '状态卡文案',
  `current_version` VARCHAR(32) NOT NULL COMMENT '当前版本文案',
  `updated_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_client_status_platform` (`client_platform`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='客户端状态卡配置表';

SET FOREIGN_KEY_CHECKS = 1;
