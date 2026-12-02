-- 黑马商城 hmall 初始化脚本（按 hm-service 实体类生成，非官方资料包版本）
-- 用法：mysql -uroot -p < hmall_init.sql

CREATE DATABASE IF NOT EXISTS `hmall` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE `hmall`;

-- ----------------------------
-- 商品表
-- ----------------------------
DROP TABLE IF EXISTS `item`;
CREATE TABLE `item` (
  `id`            BIGINT       NOT NULL AUTO_INCREMENT COMMENT '商品id',
  `name`          VARCHAR(255) NOT NULL COMMENT 'SKU名称',
  `price`         INT          NOT NULL DEFAULT 0 COMMENT '价格（分）',
  `stock`         INT          NOT NULL DEFAULT 0 COMMENT '库存数量',
  `image`         VARCHAR(500) DEFAULT NULL COMMENT '商品图片',
  `category`      VARCHAR(100) DEFAULT NULL COMMENT '类目名称',
  `brand`         VARCHAR(100) DEFAULT NULL COMMENT '品牌名称',
  `spec`          VARCHAR(255) DEFAULT NULL COMMENT '规格',
  `sold`          INT          DEFAULT 0 COMMENT '销量',
  `comment_count` INT          DEFAULT 0 COMMENT '评论数',
  `isAD`          TINYINT(1)   DEFAULT 0 COMMENT '是否是推广广告',
  `status`        INT          DEFAULT 1 COMMENT '商品状态 1-正常，2-下架，3-删除',
  `create_time`   DATETIME     DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time`   DATETIME     DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `creater`       BIGINT       DEFAULT NULL COMMENT '创建人',
  `updater`       BIGINT       DEFAULT NULL COMMENT '修改人',
  PRIMARY KEY (`id`),
  KEY `idx_category` (`category`),
  KEY `idx_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='商品表';

-- ----------------------------
-- 用户表
-- ----------------------------
DROP TABLE IF EXISTS `user`;
CREATE TABLE `user` (
  `id`          BIGINT      NOT NULL AUTO_INCREMENT,
  `username`    VARCHAR(50) NOT NULL COMMENT '用户名',
  `password`    VARCHAR(100) NOT NULL COMMENT '密码，加密存储',
  `phone`       VARCHAR(20) DEFAULT NULL COMMENT '注册手机号',
  `create_time` DATETIME    DEFAULT CURRENT_TIMESTAMP,
  `update_time` DATETIME    DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `status`      INT         DEFAULT 1 COMMENT '使用状态（1正常 0冻结）',
  `balance`     INT         DEFAULT 0 COMMENT '账户余额（分）',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_username` (`username`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户表';

-- ----------------------------
-- 收货地址表
-- ----------------------------
DROP TABLE IF EXISTS `address`;
CREATE TABLE `address` (
  `id`         BIGINT      NOT NULL AUTO_INCREMENT,
  `user_id`    BIGINT      DEFAULT NULL COMMENT '用户ID',
  `province`   VARCHAR(20) DEFAULT NULL COMMENT '省',
  `city`       VARCHAR(20) DEFAULT NULL COMMENT '市',
  `town`       VARCHAR(20) DEFAULT NULL COMMENT '县/区',
  `mobile`     VARCHAR(20) DEFAULT NULL COMMENT '手机',
  `street`     VARCHAR(255) DEFAULT NULL COMMENT '详细地址',
  `contact`    VARCHAR(50) DEFAULT NULL COMMENT '联系人',
  `is_default` INT         DEFAULT 0 COMMENT '是否是默认 1默认 0否',
  `notes`      VARCHAR(100) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`id`),
  KEY `idx_user_id` (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='收货地址表';

-- ----------------------------
-- 购物车表
-- ----------------------------
DROP TABLE IF EXISTS `cart`;
CREATE TABLE `cart` (
  `id`          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '购物车条目id',
  `user_id`     BIGINT       NOT NULL COMMENT '用户id',
  `item_id`     BIGINT       NOT NULL COMMENT 'sku商品id',
  `num`         INT          NOT NULL DEFAULT 1 COMMENT '购买数量',
  `name`        VARCHAR(255) DEFAULT NULL COMMENT '商品标题',
  `spec`        VARCHAR(255) DEFAULT NULL COMMENT '商品动态属性键值集',
  `price`       INT          DEFAULT 0 COMMENT '价格,单位：分',
  `image`       VARCHAR(500) DEFAULT NULL COMMENT '商品图片',
  `create_time` DATETIME     DEFAULT CURRENT_TIMESTAMP,
  `update_time` DATETIME     DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_user_id` (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='购物车表';

-- ----------------------------
-- 订单表
-- ----------------------------
DROP TABLE IF EXISTS `order`;
CREATE TABLE `order` (
  `id`           BIGINT   NOT NULL COMMENT '订单id',
  `total_fee`    INT      DEFAULT 0 COMMENT '总金额，单位为分',
  `payment_type` INT      DEFAULT NULL COMMENT '支付类型，1、支付宝，2、微信，3、扣减余额',
  `user_id`      BIGINT   DEFAULT NULL COMMENT '用户id',
  `status`       INT      DEFAULT 1 COMMENT '订单状态',
  `create_time`  DATETIME DEFAULT CURRENT_TIMESTAMP,
  `pay_time`     DATETIME DEFAULT NULL COMMENT '支付时间',
  `consign_time` DATETIME DEFAULT NULL COMMENT '发货时间',
  `end_time`     DATETIME DEFAULT NULL COMMENT '交易完成时间',
  `close_time`   DATETIME DEFAULT NULL COMMENT '交易关闭时间',
  `comment_time` DATETIME DEFAULT NULL COMMENT '评价时间',
  `update_time`  DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_user_id` (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='订单表';

-- ----------------------------
-- 订单详情表
-- ----------------------------
DROP TABLE IF EXISTS `order_detail`;
CREATE TABLE `order_detail` (
  `id`          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '订单详情id',
  `order_id`    BIGINT       NOT NULL COMMENT '订单id',
  `item_id`     BIGINT       NOT NULL COMMENT 'sku商品id',
  `num`         INT          NOT NULL DEFAULT 1 COMMENT '购买数量',
  `name`        VARCHAR(255) DEFAULT NULL COMMENT '商品标题',
  `spec`        VARCHAR(255) DEFAULT NULL COMMENT '商品动态属性键值集',
  `price`       INT          DEFAULT 0 COMMENT '价格,单位：分',
  `image`       VARCHAR(500) DEFAULT NULL COMMENT '商品图片',
  `create_time` DATETIME     DEFAULT CURRENT_TIMESTAMP,
  `update_time` DATETIME     DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_order_id` (`order_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='订单详情表';

-- ----------------------------
-- 订单物流表
-- ----------------------------
DROP TABLE IF EXISTS `order_logistics`;
CREATE TABLE `order_logistics` (
  `order_id`          BIGINT      NOT NULL COMMENT '订单id，与订单表一对一',
  `logistics_number`  VARCHAR(50)  DEFAULT NULL COMMENT '物流单号',
  `logistics_company` VARCHAR(50)  DEFAULT NULL COMMENT '物流公司名称',
  `contact`           VARCHAR(50)  DEFAULT NULL COMMENT '收件人',
  `mobile`            VARCHAR(20)  DEFAULT NULL COMMENT '收件人手机号码',
  `province`          VARCHAR(20)  DEFAULT NULL COMMENT '省',
  `city`              VARCHAR(20)  DEFAULT NULL COMMENT '市',
  `town`              VARCHAR(20)  DEFAULT NULL COMMENT '区',
  `street`            VARCHAR(255) DEFAULT NULL COMMENT '街道',
  `create_time`       DATETIME     DEFAULT CURRENT_TIMESTAMP,
  `update_time`       DATETIME     DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`order_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='订单物流表';

-- ----------------------------
-- 支付订单表
-- ----------------------------
DROP TABLE IF EXISTS `pay_order`;
CREATE TABLE `pay_order` (
  `id`               BIGINT       NOT NULL COMMENT 'id',
  `biz_order_no`     BIGINT       DEFAULT NULL COMMENT '业务订单号',
  `pay_order_no`     BIGINT       DEFAULT NULL COMMENT '支付单号',
  `biz_user_id`      BIGINT       DEFAULT NULL COMMENT '支付用户id',
  `pay_channel_code` VARCHAR(50)  DEFAULT NULL COMMENT '支付渠道编码',
  `amount`           INT          DEFAULT 0 COMMENT '支付金额，单位分',
  `pay_type`         INT          DEFAULT NULL COMMENT '支付类型 1:h5 2:小程序 3:公众号 4:扫码 5:余额支付',
  `status`           INT          DEFAULT 0 COMMENT '支付状态 0:待提交 1:待支付 2:已关闭 3:支付成功',
  `expand_json`      VARCHAR(500) DEFAULT NULL COMMENT '拓展字段',
  `result_code`      VARCHAR(50)  DEFAULT NULL COMMENT '第三方返回业务码',
  `result_msg`       VARCHAR(255) DEFAULT NULL COMMENT '第三方返回提示信息',
  `pay_success_time` DATETIME     DEFAULT NULL COMMENT '支付成功时间',
  `pay_over_time`    DATETIME     DEFAULT NULL COMMENT '支付超时时间',
  `qr_code_url`      VARCHAR(255) DEFAULT NULL COMMENT '支付二维码链接',
  `create_time`      DATETIME     DEFAULT CURRENT_TIMESTAMP,
  `update_time`      DATETIME     DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `creater`          BIGINT       DEFAULT NULL,
  `updater`          BIGINT       DEFAULT NULL,
  `is_delete`        TINYINT(1)   DEFAULT 0 COMMENT '逻辑删除',
  PRIMARY KEY (`id`),
  KEY `idx_biz_order_no` (`biz_order_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='支付订单表';

-- ----------------------------
-- 测试数据
-- ----------------------------
INSERT INTO `user` (`id`, `username`, `password`, `phone`, `status`, `balance`) VALUES
(1, 'jack', '$2a$10$37EisUaynrrWURsd7/29F.x/eW0bTTk7qrPAkOcD1DxdAKjSjiVcS', '13800000001', 1, 1000000);

INSERT INTO `address` (`id`, `user_id`, `province`, `city`, `town`, `mobile`, `street`, `contact`, `is_default`, `notes`) VALUES
(1, 1, '北京市', '北京市', '朝阳区', '13800000001', '三环以内黑马程序员', '杰克', 1, '家');

INSERT INTO `item` (`id`, `name`, `price`, `stock`, `image`, `category`, `brand`, `spec`, `sold`, `comment_count`, `isAD`, `status`, `creater`, `updater`) VALUES
(1001, '小米手机 Redmi K60 8GB+256GB 幽芒', 249900, 999, '', '手机', '小米', '幽芒', 128, 20, 1, 1, 1, 1),
(1002, '华为 MatePad 11 6GB+128GB 曜石灰', 229900, 500, '', '平板', '华为', '曜石灰', 66, 12, 0, 1, 1, 1),
(1003, '联想拯救者 Y9000P i7 16GB+1TB', 899900, 120, '', '笔记本', '联想', '钛晶灰', 35, 8, 1, 1, 1, 1),
(1004, '罗技 MX Master 3S 无线鼠标', 69900, 300, '', '外设', '罗技', '石墨黑', 210, 33, 0, 1, 1, 1),
(1005, 'Keychron K8 Pro 机械键盘', 79900, 260, '', '外设', 'Keychron', '白轴', 158, 21, 0, 1, 1, 1),
(1006, '索尼 WH-1000XM5 头戴式耳机', 239900, 180, '', '耳机', '索尼', '黑色', 92, 15, 0, 1, 1, 1);
