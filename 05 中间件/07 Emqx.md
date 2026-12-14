# EMQX



# 1、先理解 MQTT 和 QoS

## 1. 什么是 MQTT

一种 **应用层** 的 **发布/订阅（Pub/Sub）**  消息协议，专为 **低带宽、不稳定网络、资源受限设备** 设计

是一种轻量级的发布/订阅消息协议，常用于设备、网关、服务器之间传输小消息。即：物联网消息协议



它由三类角色组成：

- **发布者（Publisher）**：向某个主题发布消息；
- **订阅者（Subscriber）**：订阅主题并接收消息；
- **Broker（消息代理）**：接收消息，再按照主题转发给订阅者。EMQX 就是一个 MQTT Broker；

例如：

```text
传感器 -> 发布 sensors/room1/temperature -> EMQX -> 订阅该主题的业务系统
```

MQTT 的核心特点是发布者和订阅者彼此解耦，不需要直接知道对方的地址；双方只需要连接到 Broker，并约定主题



## 2. 什么是 Topic

Topic（主题）是 MQTT 的消息路由地址，例如：

```text
sensors/room1/temperature
device/10001/status
factory/line1/plc/temperature
```



Topic 通常使用 `/` 分层，并支持通配符：

- `+`：匹配一级，例如 `sensors/+/temperature`
- `#`：匹配多级，例如 `sensors/#`



## 3. 什么是 QoS

QoS（Quality of Service）表示 MQTT 消息的投递服务质量，共有三个级别：

| QoS | 含义 | 特点 | 适用场景 |
|---|---|---|---|
| `0` | 至多一次 | 尽力发送，不保证到达，也不重试 | 高频遥测、实时状态、允许少量丢失的数据 |
| `1` | 至少一次 | 通过确认和重试保证尽量送达，可能重复 | 告警、设备指令、业务事件；消费者要支持幂等 |
| `2` | 恰好一次 | 通过更完整的握手避免重复，可靠性最高，但开销也最大 | 对重复极其敏感且消息量不大的关键操作 |

简单选择原则：

- 能丢、追求低延迟：选 `QoS 0`
- 不能轻易丢、业务可以幂等：优先选 `QoS 1`
- 必须尽量做到不重复且消息量较小：再考虑 `QoS 2`



QoS 只保证 MQTT 传输链路上的服务质量，不等于业务数据永久存储，也不等于端到端事务。是否保留消息，还要结合持久会话、离线消息、持久化和业务侧存储来设计



# 2、EMQX 是什么

一句话：**EMQX = 可自托管的 MQTT 消息代理 + Web 管理控制台**

它 **不是业务应用，也不是业务数据库**。更像设备消息的 “交换中心”：负责接入、路由和转发，业务处理仍由后端完成



EMQX 位于设备与业务系统之间，主要负责：

1. 接收大量 MQTT 客户端连接
2. 按 Topic 将发布消息路由给订阅者
3. 处理 MQTT 连接、会话、QoS、保留消息、共享订阅等协议能力
4. 提供认证、ACL（访问控制列表）、TLS/WSS 等安全能力
5. 通过规则引擎和数据集成，将消息转发到 Kafka、数据库、Webhook 或其他服务
6. 通过 Dashboard 查看客户端、订阅、流量、规则和节点状态



## 1. 主要特性

| 特性 | 说明 |
|---|---|
| 高并发连接 | 面向大量传感器、网关、车辆和移动客户端设计 |
| MQTT 支持 | 支持 MQTT 5.0、3.1.1、3.1 |
| 多种接入方式 | MQTT TCP、MQTT over WebSocket、MQTTS、WSS；还可按场景扩展 QUIC 和其他 IoT 协议 |
| Topic 路由 | 发布者和订阅者解耦，支持层级 Topic 和通配符 |
| QoS 与会话 | 支持不同可靠性等级、持久会话、离线消息等能力 |
| 保留消息 | 新订阅者可以立即获得某个 Topic 最近保留的消息 |
| 共享订阅 | 多个消费者共同处理同一类消息，适合水平扩展业务消费者 |
| 安全控制 | 用户名密码、JWT、证书认证，以及 ACL 授权 |
| 规则引擎 | 对消息进行过滤、转换、路由和投递 |
| 数据集成 | 可对接 Kafka、数据库、云服务、Webhook 等 |
| Dashboard | 可视化查看连接、订阅、指标、规则和集群状态 |
| 集群能力 | 多节点共享会话、订阅和路由信息，支持横向扩展和故障转移 |
| 私有化部署 | 数据和连接元数据可以留在自己的服务器或机房内 |



## 2. 使用场景

- **智能家居**：传感器上报温湿度，服务端向门锁、灯具下发指令
- **工业物联网**：PLC、仪表、网关周期性上报点位和设备状态
- **车联网**：车辆位置、轨迹、告警和远程控制
- **智慧城市**：摄像头、环境传感器、停车设备等实时数据汇聚
- **边缘计算**：边缘设备先通过 MQTT 接入，再由 EMQX 转发到中心平台或 Kafka
- **内网/合规场景**：设备数据不能出域，或现场网络与公有云连接不稳定时，自建 EMQX 更可控



# 3、公司实际场景

测试环境采用单机部署方式、生产环境采用 EMQX 云服务（付费方式：包年包月、sessions连接数额外充值）



## 1. 测试环境

下面是司使用过的单机 Docker Compose 配置

它与部署方案里的通用示例思路一致，但额外挂载了 `etc` 目录，用于管理 `emqx.conf` 和 `acl.conf`



**目录结构**

```bash
/service/emqx/
├── data/
├── log/
├── etc/
│   ├── acl.conf			# 客户端对 Topic 的发布和订阅权限
│   └── emqx.conf			# 节点、监听器、认证、日志等核心配置
└── docker-compose.yml
```



**docker-compose.yml**

```yaml
services:
  emqx:
    image: emqx/emqx:5.4.0
    container_name: neewerhome-emqx
    environment:
      - "EMQX_NODE_NAME=emqx@neewer-emqx"
    ports:
      - "1883:1883"   		# MQTT TCP 端口
      - "8083:8083"   		# MQTT WebSocket 端口
      - "8084:8084"   		# MQTT WSS 端口
      - "8883:8883"   		# MQTT SSL 端口
      - "18083:18083" 		# Dashboard 管理后台端口
    volumes:
      - ./data:/opt/emqx/data
      - ./etc:/opt/emqx/etc
      - ./log:/opt/emqx/log
    restart: always

networks:
  default:
    name: neewerhome-network
    external: true
```

启动前需要确保外部网络已经存在：

```bash
docker network create neewerhome-network
docker compose up -d
docker compose ps
docker logs -f neewerhome-emqx
```



**连接方式**

公司的 Java微服务项目（neewerhome智能家居设备）与 EMQX 消息中间件进行互联

| Java 服务位置                | 连接地址                     | 说明                           |
| ---------------------------- | ---------------------------- | ------------------------------ |
| 与 EMQX 在同一个 Docker 网络 | `tcp://neewerhome-emqx:1883` | 使用容器名和容器端口           |
| Java 在 EMQX 宿主机上        | `tcp://127.0.0.1:1883`       | 使用宿主机回环地址和映射端口   |
| Java 在其他服务器            | `tcp://服务器内网IP:1883`    | 确保网络、防火墙和安全组已放行 |



## 2. 生产环境

EMQX Cloud 是 EMQX 官方提供的托管 MQTT 服务。公司生产环境采用该付费方案



对大多数公司来说，**EMQX Cloud 的生产可靠性通常高于一台服务器上的自建 Docker Compose**，原因不是 MQTT 协议不同，而是它把很多高可用工作交给了服务商：

- 多节点和故障转移；
- 多可用区部署；
- 负载均衡和连接入口；
- 监控、告警、升级和运维；
- 容量扩展和厂商技术支持；
- 明确的可用性 SLA；

但它不是 “绝对不会出问题”，还要考虑：

- 云区域或服务商级故障；
- 网络出口、DNS、VPC 和专线故障；
- 设备端是否支持自动重连；
- 业务数据是否已经通过规则引擎写入 Kafka、数据库或其他持久化系统；
- 是否有跨区域容灾和备份方案；
- 供应商锁定、成本和数据合规要求；