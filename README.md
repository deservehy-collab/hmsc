# 黑马商城（hmall）微服务

> 基于 Spring Cloud Alibaba 的电商微服务实践项目：把单体版黑马商城拆分为商品、购物车、用户、交易、支付与网关服务，覆盖服务注册发现、OpenFeign 远程调用、Nacos 配置中心、网关统一鉴权与动态路由、Seata 分布式事务、RabbitMQ 延迟消息等微服务核心能力。

![Spring Boot](https://img.shields.io/badge/Spring%20Boot-2.7.12-6DB33F?logo=springboot&logoColor=white)
![JDK](https://img.shields.io/badge/JDK-11-007396?logo=openjdk&logoColor=white)
![Spring Cloud](https://img.shields.io/badge/Spring%20Cloud-2021.0.3-6DB33F)
![Spring Cloud Alibaba](https://img.shields.io/badge/Spring%20Cloud%20Alibaba-2021.0.4.0-1677FF)
![Nacos](https://img.shields.io/badge/Nacos-%E6%B3%A8%E5%86%8C%E4%B8%8E%E9%85%8D%E7%BD%AE-1B9AAA)
![Seata](https://img.shields.io/badge/Seata-1.4.2-FF6A00)
![RabbitMQ](https://img.shields.io/badge/RabbitMQ-%E5%BB%B6%E8%BF%9F%E6%B6%88%E6%81%AF-FF6600?logo=rabbitmq&logoColor=white)
![MySQL](https://img.shields.io/badge/MySQL-8.0-4479A1?logo=mysql&logoColor=white)
![用途](https://img.shields.io/badge/%E7%94%A8%E9%80%94-%E5%AD%A6%E4%B9%A0%E4%BA%A4%E6%B5%81-blue)

本项目为学习实践项目，业务与课程源自**黑马程序员《黑马商城》微服务课程**，仅用于学习交流。

---

## 目录

- [项目背景](#项目背景)
- [功能特性](#功能特性)
- [架构设计](#架构设计)
- [项目结构](#项目结构)
- [环境要求](#环境要求)
- [快速开始](#快速开始)
- [端口一览](#端口一览)
- [接口概览](#接口概览)
- [配置说明](#配置说明)
- [已知说明](#已知说明)
- [致谢与声明](#致谢与声明)

---

## 项目背景

课程前半程先以单体架构（`hm-service`）跑通登录、商品、购物车、下单、支付全流程；后续按业务边界拆分为微服务，逐步引入注册中心、远程调用、网关、配置中心、分布式事务与消息队列。仓库同时保留单体版与拆分版，便于对照两种架构的差异。

## 功能特性

### 商品服务 item-service

- 商品分页查询、按 id 批量查询、单条查询、新增、修改、上下架、删除
- 批量扣减库存：`executeBatch` 批量执行 `updateStock`，库存不足直接抛业务异常
- 通过 `hm-api` 暴露 Feign 接口，供购物车、交易服务远程调用
- Elasticsearch 学习用例：索引创建、文档增删改查、批量导入、条件查询与聚合（见 `src/test`，未接入线上搜索）

### 购物车服务 cart-service

- 添加购物车：先 Feign 调用商品服务校验商品存在并同步最新价格，再按「用户 + 商品」累加数量
- 购物车数量上限 10 件，由 Nacos 配置 `cart-service.yaml` 的 `hm.cart.maxAmount` 控制
- 查询我的购物车、删除单条、按商品 id 批量删除（下单后清空）
- 通过 `bootstrap.yaml` 订阅 `shared-jdbc`、`shared-log`、`shared-swagger`、`shared-seata` 共享配置
- 已引入 Sentinel 依赖并开启 `feign.sentinel.enabled`，配合 Feign fallback 做降级
- Tomcat 线程数 / 最大连接数 / 排队数参数演示

### 用户服务 user-service

- 用户名 + 密码登录，BCrypt 校验，禁用状态校验，登录成功签发 JWT
- 余额扣减：校验支付密码与余额，余额不足抛异常（供支付服务调用）
- 收货地址：按 id 查询、查询我的地址列表

### 交易服务 trade-service

- 创建订单：Feign 查询商品并按实时价格计算总价 → 保存订单与详情 → 清空购物车对应商品 → 扣减库存
- 下单链路使用 Seata AT 模式（`@GlobalTransactional`），库存扣减失败时整体回滚
- 下单成功后向 `trade.delay.direct` 发送 **10 秒延迟消息**，用于检测支付状态
- 延迟队列消费者 `OrderDelayMessageListener`：已支付则更新订单状态，未支付则取消订单并恢复库存
- 支付成功监听 `PayStatusListener`：消费 `pay.success` 消息，将订单标记为已支付
- 订单状态更新带 `status = 1` 条件，重复消费不会重复修改

### 支付服务 pay-service

- 申请支付单：按业务订单号做幂等处理，区分「已支付」「已关闭」「支付渠道变化」等场景
- 余额支付：校验支付单状态 → 调用用户服务扣减余额 → 乐观锁更新支付单状态 → 发送支付成功消息
- 支付成功消息发送失败只记录日志，不阻断支付主流程
- 支付单查询：我的支付单列表、按业务订单号查询

### 网关 hm-gateway

- Spring Cloud Gateway 作为统一入口，按路径转发到各微服务
- `AuthGlobalFilter` 全局过滤器：读取 `authorization` 请求头，JWT 校验失败返回 401，成功把用户 id 写入 `user-info` 请求头
- 白名单路径（登录、商品、搜索等）直接放行
- `DynamicRouteLoader` 监听 Nacos 中 `gateway-routes.json`，路由变更实时刷新，无需重启

### 公共模块

- `hm-common`：统一响应 `R`、分页 `PageDTO` / `PageQuery`、异常体系与全局异常处理、`UserContext` + `UserInfoInterceptor`（读取网关透传的用户信息）、Bean 转换工具等
- `hm-api`：Feign 客户端（item / cart / user / trade / pay）、DTO、OkHttp 连接池配置、Sentinel fallback 实现

### 前端页面

- `frontend/hmall-portal`：用户端商城
- `frontend/hmall-admin`：商家管理端
- `frontend/hm-refresh-admin`：后台管理端
- Nginx 将各页面的 `/api` 请求反代到网关 `localhost:8080`

## 架构设计

| 能力 | 实现 |
| --- | --- |
| 服务注册与发现 | Nacos Discovery，各服务注册到 `127.0.0.1:8848` |
| 远程调用 | OpenFeign + OkHttp 连接池，接口统一定义在 `hm-api` |
| 负载均衡 | Spring Cloud LoadBalancer（`lb://` 协议） |
| 配置中心 | Nacos Config + `bootstrap.yaml` 共享配置 |
| 网关鉴权 | JWT + 全局过滤器，用户信息通过请求头透传 |
| 动态路由 | 监听 Nacos 配置，运行时增删路由 |
| 分布式事务 | Seata AT 模式，下单链路全局事务，各库 `undo_log` 表 |
| 消息驱动 | RabbitMQ 延迟消息（订单超时检测）+ 支付成功通知 |
| 服务降级 | Sentinel + Feign fallback |
| 接口文档 | Knife4j / Swagger |

## 项目结构

```
hmall/
├── pom.xml                    # 聚合工程，统一依赖版本
├── hm-common/                 # 公共工具、异常、拦截器、分页
├── hm-api/                    # Feign 客户端、DTO、fallback
├── hm-service/                # 拆分前的单体服务（端口 8083，用于对照）
├── item-service/              # 商品服务
├── cart-service/              # 购物车服务
├── user-service/              # 用户服务
├── trade-service/             # 交易服务
├── pay-service/               # 支付服务
├── hm-gateway/                # 网关
├── frontend/                  # 三套前端静态页面（Nginx 部署）
├── sql/                       # 数据库初始化脚本
├── nacos-configs/             # Nacos 配置（共享配置 + 动态路由）
├── deploy/
│   ├── nginx/nginx.conf       # 前端 + 反向代理配置
│   └── seata/application.yml  # Seata Server 配置
└── README.md
```

## 环境要求

| 组件 | 版本 / 说明 |
| --- | --- |
| JDK | 11 |
| Maven | 3.6+ |
| MySQL | 8.0 |
| Nacos | 2.x（与 Spring Cloud Alibaba 2021.0.4.0 匹配） |
| RabbitMQ | 3.8.17，需启用延迟消息插件 `rabbitmq_delayed_message_exchange` |
| Seata | 1.4.2（与 Spring Cloud Alibaba 2021.0.4.0 配套） |
| Nginx | 部署前端静态页面 |
| Elasticsearch | 7.12.1（可选，仅商品服务测试用例使用） |

## 快速开始

### 1. 初始化数据库

```bash
# 微服务版：创建 hmall、hm-item、hm-cart、hm-user、hm-trade、hm-pay、seata 共 7 个库
mysql -uroot -p < sql/hmall_microservice_init.sql

# 单体版（hm-service 使用）：只创建 hmall 库
mysql -uroot -p < sql/hmall_init.sql
```

微服务版脚本已包含各业务库的数据与 Seata 的 `undo_log` 表；`seata` 库供 Seata Server 存储全局事务数据。

### 2. 启动 Nacos 并导入配置

1. 创建 `nacos` 库并导入根目录 `nacos.sql`
2. 以单机模式启动 Nacos（默认 `8848`）
3. 在 Nacos 控制台「配置管理」中，按 `nacos-configs/` 下的文件名逐个新建配置：

| Data ID | Group | 格式 |
| --- | --- | --- |
| `shared-jdbc.yaml` | DEFAULT_GROUP | YAML |
| `shared-log.yaml` | DEFAULT_GROUP | YAML |
| `shared-swagger.yaml` | DEFAULT_GROUP | YAML |
| `shared-seata.yaml` | DEFAULT_GROUP | YAML |
| `cart-service.yaml` | DEFAULT_GROUP | YAML |
| `gateway-routes.json` | DEFAULT_GROUP | JSON |

`shared-jdbc.yaml` 中的数据库地址默认 `127.0.0.1:3306`，密码取 `${hm.db.pw:123}`，可在本机 `application-local.yaml` 中覆盖。

### 3. 启动 RabbitMQ

- 启动 RabbitMQ 3.8.17
- 启用延迟消息插件（将 `rabbitmq_delayed_message_exchange-3.8.17.8f537ac.ez` 放入插件目录后执行 `rabbitmq-plugins enable rabbitmq_delayed_message_exchange`）
- 创建虚拟主机 `/hmall` 与用户 `hmall`，默认密码 `123`（与各服务配置一致）

### 4. 启动 Seata Server

- 使用仓库内 `deploy/seata/application.yml`（已把数据库密码改为占位说明，按需修改）
- 存储模式为 db，需要 `seata` 库；注册中心为 Nacos，服务名 `seata-server`
- 启动后可在 Nacos 服务列表看到 `seata-server`

### 5. 本地配置（不入库）

各服务的数据库密码通过 `${hm.db.pw}` 注入，本地值放在**每个服务**的 `src/main/resources/application-local.yaml`：

```yaml
hm:
  db:
    host: 127.0.0.1
    pw: 你的MySQL密码
```

该文件已被 `.gitignore` 忽略，不会提交到仓库。

### 6. 启动微服务

按依赖顺序启动：

1. `ItemApplication`（8081）
2. `CartApplication`（8082）
3. `UserApplication`（8084）
4. `TradeApplication`（8085）
5. `PayApplication`（8086）
6. `GatewayApplication`（8080）

单体版 `HMallApplication`（8083）与拆分版二选一启动。

### 7. 启动前端

将 `frontend/` 放到 Nginx 的 `html` 目录，使用 `deploy/nginx/nginx.conf` 启动：

- 用户端：<http://localhost:18080>
- 商家端：<http://localhost:18081>
- 后台端：<http://localhost:18082>

各页面的 `/api` 请求会反代到网关 `http://localhost:8080`。

## 端口一览

| 服务 | 端口 |
| --- | --- |
| hm-gateway | 8080 |
| item-service | 8081 |
| cart-service | 8082 |
| hm-service（单体） | 8083 |
| user-service | 8084 |
| trade-service | 8085 |
| pay-service | 8086 |
| Seata Server | 7099 |
| Nacos | 8848 |
| Sentinel 控制台 | 8090（cart-service 配置） |
| 前端（Nginx） | 18080 / 18081 / 18082 |

## 接口概览

| 服务 | 方法 | 路径 | 说明 |
| --- | --- | --- | --- |
| 商品 | GET | `/items/page` | 分页查询商品 |
| 商品 | GET | `/items?ids=1,2` | 按 id 批量查询 |
| 商品 | PUT | `/items/stock/deduct` | 批量扣减库存 |
| 购物车 | POST | `/carts` | 添加购物车 |
| 购物车 | GET | `/carts` | 查询我的购物车 |
| 购物车 | DELETE | `/carts` | 按商品 id 批量删除 |
| 用户 | POST | `/users/login` | 登录并返回 JWT |
| 用户 | PUT | `/users/money/deduct` | 扣减余额 |
| 用户 | GET | `/addresses` | 查询我的收货地址 |
| 交易 | POST | `/orders` | 创建订单 |
| 交易 | GET | `/orders/{id}` | 查询订单 |
| 支付 | POST | `/pay-orders` | 申请支付单（幂等） |
| 支付 | POST | `/pay-orders/{id}` | 余额支付 |
| 支付 | GET | `/pay-orders/biz/{id}` | 按业务订单号查支付单 |
| 网关 | - | `/items/**`、`/carts/**`、`/users/**`、`/orders/**`、`/pay-orders/**` | 统一入口，路由由 Nacos 动态下发 |

## 配置说明

- **密码与密钥**：数据库密码只存在于本地 `application-local.yaml`；RabbitMQ 用户名 / 密码、JWT 密钥库 `hmall.jks` 口令（`hmall123`）为课程默认值，生产环境需自行替换。
- **共享配置**：`bootstrap.yaml` 通过 `shared-configs` 拉取 Nacos 公共配置，修改公共配置后服务重启或动态刷新即可生效。
- **动态路由**：修改 Nacos 中 `gateway-routes.json` 后，网关会监听并重新加载路由，无需重启。
- **服务降级**：`hm-api` 中为商品、支付客户端提供了 fallback，Sentinel 开启后远程调用异常时走降级逻辑。

## 已知说明

- `item-service` 中的 Elasticsearch 代码目前只存在于测试用例，线上搜索接口尚未接入 ES。
- `hm-service` 是拆分前的单体版本，与微服务版本共存，用于对比学习，不参与网关路由。
- 部分课程原始配置文件中的中文注释存在编码乱码，功能不受影响。

## 致谢与声明

- 业务与课程内容源自**黑马程序员《黑马商城》**微服务课程。
- 本项目仅用于个人学习与交流，请勿用于商业用途。
