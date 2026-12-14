# EMQX



# 1、EMQX 是什么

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

| 特性         | 说明                                                         |
| ------------ | ------------------------------------------------------------ |
| 高并发连接   | 面向大量传感器、网关、车辆和移动客户端设计                   |
| MQTT 支持    | 支持 MQTT 5.0、3.1.1、3.1                                    |
| 多种接入方式 | MQTT TCP、MQTT over WebSocket、MQTTS、WSS；还可按场景扩展 QUIC 和其他 IoT 协议 |
| Topic 路由   | 发布者和订阅者解耦，支持层级 Topic 和通配符                  |
| QoS 与会话   | 支持不同可靠性等级、持久会话、离线消息等能力                 |
| 保留消息     | 新订阅者可以立即获得某个 Topic 最近保留的消息                |
| 共享订阅     | 多个消费者共同处理同一类消息，适合水平扩展业务消费者         |
| 安全控制     | 用户名密码、JWT、证书认证，以及 ACL 授权                     |
| 规则引擎     | 对消息进行过滤、转换、路由和投递                             |
| 数据集成     | 可对接 Kafka、数据库、云服务、Webhook 等                     |
| Dashboard    | 可视化查看连接、订阅、指标、规则和集群状态                   |
| 集群能力     | 多节点共享会话、订阅和路由信息，支持横向扩展和故障转移       |
| 私有化部署   | 数据和连接元数据可以留在自己的服务器或机房内                 |



## 2. 使用场景

- **智能家居**：传感器上报温湿度，服务端向门锁、灯具下发指令
- **工业物联网**：PLC、仪表、网关周期性上报点位和设备状态
- **车联网**：车辆位置、轨迹、告警和远程控制
- **智慧城市**：摄像头、环境传感器、停车设备等实时数据汇聚
- **边缘计算**：边缘设备先通过 MQTT 接入，再由 EMQX 转发到中心平台或 Kafka
- **内网/合规场景**：设备数据不能出域，或现场网络与公有云连接不稳定时，自建 EMQX 更可控



# 2、单机部署

## 1. 安装

docker-compose.yml 文件

```yaml
services:
  emqx:
    image: emqx/emqx:6.2.2
    container_name: emqx
    restart: unless-stopped
    environment:
      TZ: Asia/Shanghai
      EMQX_NODE_NAME: emqx@emqx.local
      # 生产环境请设置为强随机值，并妥善保存
      EMQX_NODE__COOKIE: change-me-to-a-long-random-cookie
    ports:
      - "1883:1883"   		# MQTT TCP
      - "8083:8083"   		# MQTT over WebSocket
      - "8084:8084"   		# MQTT over WSS
      - "8883:8883"   		# MQTT over TLS
      - "18083:18083" 		# Dashboard
    volumes:
      - ./data:/opt/emqx/data
	  - ./etc:/opt/emqx/etc
      - ./log:/opt/emqx/log
```



挂载 /opt/emqx/etc 下的配置文件，并采用如下目录结构

~~~
cd /opt/emqx
docker create --name temp-emqx emqx/emqx:6.2.2
docker cp temp-emqx:/opt/emqx/etc ./etc
docker rm -f temp-emqx

mkdir -p /opt/emqx/{data,log}
chown -R 1000:1000 etc/
chown -R 1000:1000 data/
chown -R 1000:1000 log/
~~~



启动和查看状态：

```bash
docker compose up -d
docker compose ps
docker compose logs -f emqx
docker exec emqx emqx ctl status
```



Dashboard 地址：http://服务器IP:18083

默认登录信息是：用户名：admin、密码：public



**注意事项**

1. 首次登录后必须修改密码。生产环境不要使用默认密码；
2. 不要将 `1883`、`18083` 直接暴露到公网，建议通过防火墙、安全组、VPN、反向代理和 TLS 控制访问
3. 节点名要固定，否则容器 IP 变化后可能表现得像新安装
4. 正式环境使用 MQTT over TLS 时，要准备证书，并在客户端校验证书
5. 认证和 ACL 要按设备、租户或业务系统划分，不能只依赖网络隔离



## 2. 常用端口

| 端口    | 用途                |
| ------- | ------------------- |
| `1883`  | MQTT TCP            |
| `8083`  | MQTT over WebSocket |
| `8084`  | MQTT over WSS       |
| `8883`  | MQTT over TLS       |
| `18083` | Dashboard           |

如果普通 MQTT 客户端只使用 TCP 协议，那么确实只需要提供一个 MQTT 连接端口1883

如果不使用 WebSocket，就不需要开放 `8083/8084`；如果不使用 TLS，就不需要开放 `8883`

18083 用于运维访问管理后台 Dashboard



## 3. MQTT 收发验证

先启动订阅端（可开多个。Dashboard 会看到多个客户端连接）：

```bash
docker run --rm -it --network host \
  eclipse-mosquitto:2 \
  mosquitto_sub -h 127.0.0.1 -p 1883 -t 'demo/#' -v
```

再在另一个终端启动发布端：

```bash
docker run --rm --network host \
  eclipse-mosquitto:2 \
  mosquitto_pub -h 127.0.0.1 -p 1883 -t 'demo/hello' -m 'world'
```

订阅端应收到：

```text
demo/hello world
```



# 3、集群部署

**为什么需要集群**

单节点适合中小规模或对高可用要求不高的场景。出现以下需求时，应考虑集群：

- 连接数和消息吞吐需要横向扩展；
- 单节点故障不能导致所有设备掉线；
- 需要滚动升级和故障转移；
- 需要将客户端连接分散到多个 Broker 节点；

EMQX 集群节点会共享客户端会话、Topic 订阅和路由信息，使客户端可以连接到不同节点并完成消息转发



**生产环境应跨主机部署**

生产集群至少应将 EMQX 节点分布到不同的宿主机；对高可用要求较高的场景，还应分布到不同可用区



推荐拓扑：

~~~
设备 / 网关
    |
    v
负载均衡器（TCP/TLS/WebSocket，支持长连接和健康检查）
    |
    +--> 服务器 A：EMQX Node 1
    |
    +--> 服务器 B：EMQX Node 2
    |
    +--> 服务器 C：EMQX Node 3（关键业务推荐）
~~~

跨主机时，不建议把普通单机 Docker Compose 的 `bridge` 网络直接当作跨主机网络。可以选择：

- 每台服务器运行一个 EMQX 容器，通过内网 DNS 或固定域名完成节点发现；
- 使用 Docker Swarm overlay 网络；
- 使用 Kubernetes/EMQX Operator；
- 使用 EMQX 支持的 DNS、etcd 或 Kubernetes 服务发现方式；



跨主机集群必须满足：

1. 节点名称稳定，例如 `emqx@node1.example.internal`、`emqx@node2.example.internal`；
2. 所有节点使用相同且非默认的 Erlang cookie；
3. 节点之间的集群通信端口、DNS、路由和防火墙规则已放行；
4. 客户端连接的是负载均衡器或稳定域名，而不是某一台节点的固定 IP；
5. 每台宿主机独立部署和持久化数据、日志，避免多个节点共享同一个故障点；

需要注意：某台节点或服务器故障时，已经建立的 TCP 连接通常仍会断开，MQTT 客户端必须具备自动重连能力。负载均衡器和稳定域名负责把重连请求导向健康节点；持久会话、QoS 和业务幂等设计决定重连后的消息行为



## 1. 准备工作

以下示例以两台服务器为例：

```text
192.168.2.101 -> EMQX Node 1
192.168.2.102 -> EMQX Node 2
```

两台服务器各自安装 Docker & Docker Compose，各自只运行一个 EMQX 容器。并通过内网 IP 组成 EMQX 静态集群



两台服务器之间需要互通以下端口：

| 端口    | 方向           | 用途                                        |
| ------- | -------------- | ------------------------------------------- |
| `1883`  | 客户端 -> EMQX | MQTT TCP                                    |
| `8083`  | 客户端 -> EMQX | MQTT over WebSocket                         |
| `8883`  | 客户端 -> EMQX | MQTT over TLS                               |
| `18083` | 运维 -> EMQX   | Dashboard                                   |
| `4370`  | EMQX 节点之间  | Erlang 分布式通信                           |
| `5369`  | EMQX 节点之间  | Docker 环境下的集群 RPC                     |
| `5370`  | EMQX 节点之间  | 部分版本/物理机环境下的集群 RPC（较少用到） |

建议只在两台 EMQX 服务器之间放行 `4370`、`5369`、`5370`，不要对公网开放集群内部通信端口

如果普通 MQTT 客户端只使用 TCP 协议，那么确实只需要提供一个 MQTT 连接端口1883

如果不使用 WebSocket，就不需要开放 `8083/8084`；如果不使用 TLS，就不需要开放 `8883`

18083 用于运维访问管理后台 Dashboard



在两台服务器上都创建目录：

```bash
mkdir -p /service/emqx/{data,log}
chown -R 1000:1000 /service/emqx/data
chown -R 1000:1000 /service/emqx/log
```

如果需要挂载 `./etc:/opt/emqx/etc`，必须先用同版本临时容器复制默认配置，不能挂载空 `etc`：

```bash
docker create --name temp-emqx emqx/emqx:5.4.0
docker cp temp-emqx:/opt/emqx/etc /service/emqx/
docker rm -f temp-emqx
chown -R 1000:1000 /service/emqx/etc
ls -lh /service/emqx/etc/emqx.conf
```



## 2. docker-compose 编写

**服务器 192.168.2.101 的 `docker-compose.yml`**

~~~bash
services:
  emqx:
    image: emqx/emqx:5.4.0
    container_name: emqx-node-101
    restart: always
    environment:
      - "TZ=Asia/Shanghai"
      - "EMQX_NODE_NAME=emqx@192.168.2.101"
      - "EMQX_NODE__COOKIE=change-me-to-the-same-long-random-cookie"
      - "EMQX_CLUSTER__DISCOVERY_STRATEGY=static"
      - "EMQX_CLUSTER__STATIC__SEEDS=[emqx@192.168.2.101,emqx@192.168.2.102]"
    ports:
      - "1883:1883"
      - "8083:8083"
      - "8084:8084"
      - "8883:8883"
      - "18083:18083"
      - "4370:4370"
      - "5369:5369"
      - "5370:5370"
    volumes:
      - ./data:/opt/emqx/data
      - ./log:/opt/emqx/log
      # 只有 ./etc 已经包含同版本 emqx.conf 时才打开
      # - ./etc:/opt/emqx/etc
~~~



**服务器 192.168.2.102 的 `docker-compose.yml`**

~~~bash
services:
  emqx:
    image: emqx/emqx:5.4.0
    container_name: emqx-node-102
    restart: always
    environment:
      - "TZ=Asia/Shanghai"
      - "EMQX_NODE_NAME=emqx@192.168.2.102"
      - "EMQX_NODE__COOKIE=change-me-to-the-same-long-random-cookie"
      - "EMQX_CLUSTER__DISCOVERY_STRATEGY=static"
      - "EMQX_CLUSTER__STATIC__SEEDS=[emqx@192.168.2.101,emqx@192.168.2.102]"
    ports:
      - "1883:1883"
      - "8083:8083"
      - "8084:8084"
      - "8883:8883"
      - "18083:18083"
      - "4370:4370"
      - "5369:5369"
      - "5370:5370"
    volumes:
      - ./data:/opt/emqx/data
      - ./log:/opt/emqx/log
      # 只有 ./etc 已经包含同版本 emqx.conf 时才打开
      # - ./etc:/opt/emqx/etc
~~~

两台机器的 `EMQX_NODE__COOKIE` 必须完全一致，并且不要使用示例值。生产环境应换成足够长的随机字符串



## 3. 分别启动

~~~
# 在 192.168.2.101 执行
cd /service/emqx
docker compose up -d
docker logs -f emqx-node-101

# 在 192.168.2.102 执行
cd /service/emqx
docker compose up -d
docker logs -f emqx-node-102
~~~

启动后，在任意一台服务器执行：

```bash
docker exec -it emqx-node-101 emqx ctl cluster status
```

正常应看到类似：

```text
Cluster status: #{running_nodes =>['emqx@192.168.2.101','emqx@192.168.2.102'],
                  stopped_nodes => []}
```



## 4. 客户端连接方式

不要让设备只固定连接某一台节点，否则该节点故障时设备都要等客户端重连到另一个地址

推荐在 EMQX 前面加一个四层负载均衡，例如：

```text
设备 / Java 服务
    |
    v
192.168.2.100:1883  或 mqtt.example.com:1883
    |
    +--> 192.168.2.101:1883
    +--> 192.168.2.102:1883
```

如果暂时没有负载均衡，可以在客户端配置多个 Broker 地址：

```text
tcp://192.168.2.101:1883
tcp://192.168.2.102:1883
```

具体是否支持多地址取决于 MQTT 客户端 SDK。Java 项目常用的 Paho、HiveMQ MQTT Client 等通常都有重连或多 Server URI 配置能力



## 5. 验证发布订阅

在 `192.168.2.101` 订阅：

```bash
docker run --rm -it --network host eclipse-mosquitto:2 \
  mosquitto_sub -h 127.0.0.1 -p 1883 -t 'cluster/test' -v
```

在 `192.168.2.102` 发布：

```bash
docker run --rm --network host eclipse-mosquitto:2 \
  mosquitto_pub -h 127.0.0.1 -p 1883 -t 'cluster/test' -m 'hello-from-102'
```

如果订阅端收到：

```text
cluster/test hello-from-102
```

说明跨节点路由正常



## 6. 关于许可证

EMQX 集群部署，官方要求要添加许可证（单机不用于商用的话就不用）

生产集群建议在 **每个 EMQX 节点** 都配置同一份有效 License。不要只在其中一台配置

可选方式有三种：

| 方式              | 适用场景                       | 说明                                         |
| ----------------- | ------------------------------ | -------------------------------------------- |
| Dashboard 配置    | 已启动集群、临时更新           | 操作方便，但需要注意重启后是否被配置文件覆盖 |
| CLI 配置          | 手动更新或自动化脚本           | 使用 `emqx ctl license update`               |
| 配置文件/环境变量 | Docker Compose、生产标准化部署 | 推荐，节点重启后仍然生效                     |

生产环境更推荐把 License 纳入部署配置，但不要把真实 License 明文提交到 Git 仓库



**推荐方式一：环境变量注入**

在 `docker-compose.yml` 中配置：

```yaml
environment:
  - "EMQX_LICENSE__KEY=${EMQX_LICENSE_KEY}"
  - "EMQX_LICENSE__CONNECTION_LOW_WATERMARK=75%"
  - "EMQX_LICENSE__CONNECTION_HIGH_WATERMARK=80%"
```

然后在同目录 `.env` 文件中放：

```env
EMQX_LICENSE_KEY=你的正式LicenseKey
```

注意：

- `.env` 不要提交到 Git；
- 两台服务器的 `.env` 内容要一致；
- 如果同时在 `emqx.conf` 和环境变量中配置，环境变量优先级通常更高；
- License 字符串较长，复制时不要换行、不要多空格；



**推荐方式二：配置文件**

如果已经挂载了 `/opt/emqx/etc`，也可以在两台服务器的 `/service/emqx/etc/emqx.conf` 中都加入：

```hocon
license {
  key = "你的正式LicenseKey"
  connection_low_watermark = "75%"
  connection_high_watermark = "80%"
}
```

优点：

- 配置和 EMQX 主配置放在一起；
- 容器重启后仍然生效；
- 适合有配置管理系统的生产环境；

配置完成后，建议重启容器或使用 Dashboard/CLI 更新 License。可用下面命令查看当前 License 信息：

```bash
docker exec -it emqx-node-101 emqx ctl license info
docker exec -it emqx-node-102 emqx ctl license info
```



**推荐方式三：直接在Dashboard手动输入**

同时访问 EMQX Dashboard，并手动输入相同的 License 即可



# 4、生产集群拓扑推荐

推荐拓扑如下：

```text
设备 / 网关 
    ↓
四层负载均衡器（1883 / 8883 / 8083 / 8084）
    |
    +--> EMQX Node 1
    +--> EMQX Node 2
    +--> EMQX Node 3
              |
              +--> 规则引擎 --> Kafka / 数据库 / Webhook
```



生产部署还要补充：

- 至少两个节点，关键业务通常使用三个节点；
- 节点尽量部署在低延迟、稳定的同一私有网络；
- 使用独立宿主机或故障域，避免多个节点共用同一故障点；
- 负载均衡器要支持长连接和 TCP 健康检查；
- 对外使用 TLS，节点间通信也按安全要求加固；
- 每个节点分别持久化数据和日志；
- 监控在线连接数、消息流入/流出、连接失败、订阅数、规则失败和节点状态；
- 明确扩容、缩容、节点故障、证书更新和版本升级流程；
- 不要把示例中的明文 cookie、默认密码和公网端口直接用于生产；

如果规模进一步扩大，可根据 EMQX 的架构选择 Core/Replicant 角色：Core 节点负责集群数据，Replicant 节点主要承载客户端连接，从而将连接扩展与核心数据职责分离。该模式需要结合版本能力、许可证和压测结果决定