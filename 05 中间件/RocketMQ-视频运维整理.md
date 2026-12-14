# RocketMQ 视频内容与运维知识点

> 本文根据两个视频整理：
>
> 1. [20分钟彻底学会 RocketMQ（组件架构+运维部署+实战演示）](https://www.bilibili.com/video/BV165TSzrEnx)
> 2. [消息队列 RocketMQ 是什么？和 Kafka 有什么区别？架构怎么搭建？](https://www.bilibili.com/video/BV1m7421Z7fN)
>
> 本文结合视频内容和 RocketMQ 运维实践进行校正。视频音频没有公开字幕，自动转写会把 RocketMQ、Broker、CommitLog 等词识别错误，本文已按技术语境修正。

# 1、RocketMQ 是什么

RocketMQ 是 Apache 开源的分布式消息中间件，主要用于系统解耦、异步处理、削峰填谷、业务事件传递和消息可靠投递。

典型链路：

```text
Producer -> NameServer 获取路由 -> Broker 保存消息 -> Consumer 消费
```

RocketMQ 适合的业务场景：

```text
订单消息
支付通知
库存扣减
交易事件
异步任务
延迟任务
事务消息
消息重试
死信处理
```

视频用“订单半小时未支付后再处理”作为延迟消息例子：

```text
订单服务 -> RocketMQ -> 延迟一段时间 -> 取消订单/通知商家
```

这类业务是 RocketMQ 和 Kafka 的重要使用差异之一。

# 2、RocketMQ 与 Kafka 的关系

视频的概括是：

```text
RocketMQ 在架构思想上参考了 Kafka
在架构上做了一些减法
在业务功能上做了一些加法
```

这个说法可以帮助入门，但不要理解成 RocketMQ 是 Kafka 的简单复制版。

## 2.1 相似点

RocketMQ 和 Kafka 都有：

```text
Producer
Consumer
Topic
分区/队列
消费组
顺序追加写
副本或主从机制
消费位点
消息堆积
```

## 2.2 主要差异

| 对比项 | RocketMQ | Kafka |
| --- | --- | --- |
| 核心定位 | 业务消息中间件 | 事件流和分布式提交日志 |
| 路由发现 | NameServer | Kafka Controller/Metadata |
| Topic 下单元 | MessageQueue | Partition |
| 消息主体存储 | CommitLog | Partition 日志文件 |
| 消费索引 | ConsumeQueue | Partition offset/index |
| 延迟消息 | 业务能力较完整 | 通常需要额外设计 |
| 事务消息 | 原生业务事务消息 | Producer 事务偏流处理语义 |
| 重试与死信 | 常见能力较完整 | 通常由业务设计重试 Topic/DLQ |
| 生态重点 | Java 和业务系统 | Flink、Spark、Connect、数据管道 |
| 典型场景 | 订单、支付、交易、异步任务 | 日志、埋点、CDC、实时计算 |

结论：

```text
业务消息治理优先考虑 RocketMQ
日志、数据管道、流计算优先考虑 Kafka
最终选择应根据公司现有技术栈、生态、规模和运维能力决定
```

# 3、RocketMQ 核心架构

RocketMQ 主要组件：

```text
Producer
Consumer
NameServer
Broker
Topic
MessageQueue
Consumer Group
CommitLog
ConsumeQueue
```

RocketMQ 5.x 还常见：

```text
Proxy
Controller
DLedger
```

## 3.1 Producer

Producer 负责发送消息。

发送流程：

```text
Producer 连接 NameServer
Producer 获取 Topic 路由
Producer 根据路由选择 Broker 和 MessageQueue
Producer 把消息发送到 Broker
Broker 返回发送结果
```

视频和官方文档都提到，Producer 可以支持同步和异步发送。

常见发送方式：

| 方式 | 特点 | 适合场景 |
| --- | --- | --- |
| 同步发送 | 等待发送结果 | 重要业务消息 |
| 异步发送 | 通过回调处理结果 | 对延迟敏感、可异步处理 |
| 单向发送 | 不等待结果 | 日志、埋点等允许丢失场景 |

生产者运维要检查：

```text
发送结果
超时
重试
NameServer 地址
Broker 地址
Topic 是否存在
消息大小
消息发送流控
```

## 3.2 Consumer

Consumer 负责订阅 Topic 和消费消息。

消费流程：

```text
Consumer 连接 NameServer
Consumer 获取 Topic 路由
Consumer 连接提供 Topic 服务的 Broker
Consumer 拉取或接收消息
Consumer 执行业务逻辑
Consumer 提交消费结果和位点
```

RocketMQ 支持：

```text
Push 风格消费
Pull 消费
集群消费
广播消费
顺序消费
并发消费
```

从实现角度看，很多 RocketMQ Consumer 是客户端主动从 Broker 拉取消息；业务开发通过监听器使用时，体验上类似 Push。

## 3.3 NameServer

NameServer 是 RocketMQ 的 Topic 路由注册中心。

Broker 启动后，会向 NameServer 注册：

```text
Broker 地址
Broker 集群
BrokerName
BrokerId
Topic
MessageQueue
```

Producer 和 Consumer 向 NameServer 查询 Topic 路由。

NameServer 运维特点：

- NameServer 通常是无状态的。
- 多个 NameServer 之间通常不互相同步。
- Broker 会向多个 NameServer 注册。
- 每个 NameServer 可以保存完整路由视图。
- NameServer 不保存消息主体。

因此生产环境通常配置多个 NameServer：

```text
192.168.2.91:9876;192.168.2.92:9876;192.168.2.93:9876
```

NameServer 全部不可用时，已有连接可能暂时继续工作，但路由刷新、客户端新连接和 Topic 变更会受影响。

## 3.4 Broker

Broker 是 RocketMQ 的核心服务实例，负责：

```text
接收消息
消息落盘
提供消息读取
维护 Topic 和 MessageQueue
处理消费位点
处理重试消息
处理死信消息
主从复制
刷盘
存储文件清理
```

Broker 是有状态组件，运维重点明显高于 NameServer：

```text
磁盘空间
磁盘 I/O
JVM 内存
GC
刷盘延迟
主从同步
消息堆积
文件保留
Broker 注册状态
```

## 3.5 Topic 和 MessageQueue

Topic 用来对消息进行分类：

```text
order-topic
payment-topic
stock-topic
user-topic
```

一个 Topic 下可以有多个 MessageQueue：

```text
order-topic
  queue-0
  queue-1
  queue-2
  queue-3
```

MessageQueue 可以类比 Kafka Partition，但不要认为两者所有行为完全相同。

多个 MessageQueue 的作用：

```text
提高并发
分散消息写入
支持消费者负载均衡
提供局部顺序范围
```

队列太少：

```text
消费者并发受限
单队列吞吐成为瓶颈
```

队列太多：

```text
元数据和文件数量增加
调度和管理复杂
消费者分配更复杂
```

## 3.6 CommitLog 和 ConsumeQueue

这是视频重点讲到的 RocketMQ 存储模型。

简化理解：

```text
CommitLog：保存消息主体，按 Broker 统一顺序写入
ConsumeQueue：保存 Topic/Queue 的消费索引
Index：按 Key 等条件查询消息的索引
```

消息写入后：

```text
消息主体 -> CommitLog
消息偏移和索引 -> ConsumeQueue
```

消费者先通过 ConsumeQueue 找到消息位置，再从 CommitLog 读取消息主体。

RocketMQ 采用统一 CommitLog 的设计，减少同时写多个 Topic/Partition 文件时的随机写问题，在多 Topic 场景下有利于提高顺序写效率。

运维关注：

```text
commitlog 目录大小
consumequeue 目录是否异常
index 文件是否异常
磁盘剩余空间
文件清理是否正常
磁盘 I/O 延迟
```

# 4、RocketMQ 消息模型

## 4.1 普通消息

普通消息是最常见的消息类型：

```text
Producer -> Topic/MessageQueue -> Consumer
```

消息通常会分散到多个 MessageQueue，以实现负载均衡。

## 4.2 顺序消息

顺序消息只保证指定范围内的顺序，通常不是全局顺序。

例如同一个订单：

```text
订单创建 -> 支付成功 -> 发货 -> 完成
```

实现思路：

```text
生产者按照 orderId 选择同一个 MessageQueue
消费者按顺序消费该 MessageQueue
```

视频中的说法是让生产者和消费者只处理同一个队列。

运维注意：

- 顺序消息会牺牲一部分并发。
- 不能为了扩容消费者而随意破坏队列亲和性。
- 一个异常消息可能阻塞该队列后续消息。
- 全局顺序通常成本很高，业务上应尽量做局部顺序。

## 4.3 集群消费

集群消费是常见默认模式：

```text
同一 Consumer Group 内的多个消费者共同分担消息
一条消息通常由组内一个实例处理
```

适合：

```text
库存扣减
订单处理
发货任务
短信发送
异步计算
```

一个 Consumer Group 的并发能力受 MessageQueue 数量限制。消费者实例明显多于队列数时，多出来的实例可能无法获得有效队列分配。

## 4.4 广播消费

广播消费下，同一个 Consumer Group 中的每个消费者实例都会收到消息。

适合：

```text
配置刷新
本地缓存失效
节点通知
小流量广播
```

不适合：

```text
订单扣库存
支付扣款
只允许执行一次的任务
```

因为每个实例都会执行一次，业务侧要特别谨慎。

## 4.5 延迟消息和定时消息

延迟消息表示消息写入 Broker 后，等待指定时间再让消费者消费。

常见场景：

```text
订单超时取消
支付超时关闭
优惠券到期提醒
任务延迟重试
工单超时处理
```

运维关注：

```text
延迟消息数量
延迟队列堆积
Broker 时间是否准确
延迟等级是否符合预期
延迟消息存储空间
```

大规模定时任务要评估 RocketMQ 版本、定时消息能力和业务调度方案，不能只依赖一个延迟等级解决所有定时需求。

## 4.6 批量消息

批量消息一次发送多条消息，可以减少网络调用和协议开销。

视频提到的约束：

```text
批量消息整体大小有限制
不能和延迟消息混用
不能和事务消息混用
消费者仍需处理每条消息
```

生产环境要根据实际 RocketMQ 版本确认消息大小限制，不要把视频中的数值直接当成所有版本的永久规则。

## 4.7 Tag 过滤

Tag 是 Topic 下的轻量级消息分类标签。

例如：

```text
Topic: user-topic
Tag: VIP
Tag: NORMAL
Tag: NEW
```

消费者可以只订阅指定 Tag：

```text
VIP || NEW
```

好处：

```text
减少消费者无关消息处理
降低业务侧过滤成本
一个 Topic 下保留相关事件分类
```

不要把 Tag 当成复杂查询系统。复杂过滤应考虑拆分 Topic、业务索引或独立数据处理链路。

## 4.8 事务消息

RocketMQ 事务消息解决的是：

```text
本地事务执行
与消息发送
之间的最终一致性
```

典型流程：

```text
1. Producer 发送半消息
2. Broker 暂存半消息，暂时不让消费者看到
3. Broker 返回半消息发送结果
4. Producer 执行本地事务
5. 本地事务成功 -> Commit
6. 本地事务失败 -> Rollback
7. Commit/Rollback 结果未知 -> Broker 回查 Producer
8. Broker 根据回查结果决定提交或回滚
```

视频特别强调了一个重要边界：

```text
事务消息只能控制 Producer 本地事务和消息发送的一致性
不能保证 Consumer 一定处理成功
```

消费者仍然需要：

```text
消费重试
幂等
死信
人工补偿
业务对账
```

运维关注：

```text
半消息是否堆积
事务回查是否失败
Producer 是否在线
本地事务状态是否可查询
Commit/Rollback 是否超时
```

## 4.9 重试消息和死信队列

消费者处理失败时，RocketMQ 可以重试投递。

常见失败原因：

```text
数据库临时不可用
下游接口超时
网络异常
业务服务重启
数据暂时不满足处理条件
```

如果多次重试仍失败，消息会进入死信队列。

运维流程：

```text
监控重试消息
定位消费者异常
修复业务或依赖
确认消息是否可重新投递
处理死信
记录补偿结果
```

不能用无限重试掩盖脏数据或代码错误，否则会形成堆积和重试风暴。

# 5、RocketMQ 集群和高可用

## 5.1 NameServer 集群

NameServer 适合部署多个实例：

```text
namesrv1
namesrv2
namesrv3
```

特点：

```text
节点相互独立
Broker 向多个 NameServer 注册
客户端配置多个地址
不保存消息主体
```

NameServer 多节点解决的是路由发现可用性，不等于 Broker 消息数据已经复制。

## 5.2 多 Master 集群

多 Master 模式：

```text
Broker-A Master
Broker-B Master
Broker-C Master
```

优点：

```text
无单个 Broker 进程故障点
不同 Topic/Queue 可分散到不同 Broker
整体吞吐可以横向扩展
```

缺点：

```text
某个 Queue 所在 Broker 故障时仍可能不可用
传统多 Master 不能自动将故障 Master 数据切换到新 Master
需要业务重试、重新路由或人工恢复
```

视频和官方旧版部署文档都强调，多 Master 不等于完整的自动故障转移。

## 5.3 Master-Slave

传统 RocketMQ 主从关系由以下参数确定：

```properties
相同 brokerName
Master: brokerId=0
Slave: brokerId>0
```

示例：

```text
broker-a master: brokerName=broker-a, brokerId=0
broker-a slave:  brokerName=broker-a, brokerId=1
```

常见角色：

| 配置 | 含义 |
| --- | --- |
| ASYNC_MASTER | 异步复制 Master |
| SYNC_MASTER | 同步复制 Master |
| SLAVE | 从节点 |

视频中的“复制副本”可以理解成主从或复制机制，但运维上要看具体部署模式，不要只看节点数量。

## 5.4 异步复制和同步复制

异步复制：

```text
Master 先响应
Slave 异步追赶
```

优点：

```text
延迟低
吞吐高
```

风险：

```text
Master 突然损坏时，Slave 可能落后
极端情况下可能丢失尚未同步的数据
```

同步复制：

```text
数据满足同步条件后再确认
```

优点：

```text
数据可靠性更高
```

代价：

```text
发送延迟增加
吞吐下降
对网络和磁盘要求更高
```

## 5.5 DLedger、Controller 与自动故障转移

视频里提到 RocketMQ 没有 Kafka 那样的中心协调节点，运维上需要补充：

- RocketMQ 传统 NameServer 主要负责路由发现，不负责像 ZooKeeper/KRaft 那样管理所有一致性状态。
- RocketMQ 可以使用 DLedger 等基于 Raft 的复制日志机制实现自动选主。
- 较新的部署还可以使用 Controller 相关能力进行主从角色管理和故障转移。
- DLedger/Controller 的配置、版本和部署要求不能和普通 Master-Slave 混为一谈。

DLedger 模式的基本概念：

```text
多个节点组成复制组
选举 Leader
Follower 复制日志
Leader 故障后重新选举
```

生产使用时重点确认：

```text
节点数量
多数派
复制延迟
故障切换策略
数据目录
客户端重连
版本兼容
回滚方案
```

## 5.6 高可用判断方法

看到以下配置时，不要直接下结论：

```text
3 个 NameServer
3 个 Broker
多个 Topic
```

真正要继续确认：

```text
Topic 的 MessageQueue 分布
Queue 所在 Broker
是否有 Master/Slave
是否启用同步复制
是否启用 DLedger/Controller
副本是否落在不同宿主机
故障后客户端是否能重新路由
```

# 6、单机部署

单机 RocketMQ 适合：

```text
学习
开发
测试
低风险业务
```

单机架构：

```text
1 个 NameServer
1 个 Broker
可选 Proxy
```

单机风险：

```text
NameServer 故障影响新路由
Broker 故障导致服务不可用
磁盘损坏可能造成消息丢失
宿主机故障导致整体不可用
```

## 6.1 原生启动

```bash
# 启动 NameServer
nohup sh bin/mqnamesrv > /data/rocketmq/logs/namesrv.out 2>&1 &

# 启动 Broker
nohup sh bin/mqbroker -n 192.168.2.90:9876 \
  -c conf/broker.conf \
  > /data/rocketmq/logs/broker.out 2>&1 &
```

检查：

```bash
jps
tail -n 200 /data/rocketmq/logs/namesrv.out
tail -n 200 /data/rocketmq/logs/broker.out
sh bin/mqadmin clusterList -n 192.168.2.90:9876
```

## 6.2 Broker 配置起点

```properties
brokerClusterName=DefaultCluster
brokerName=broker-a
brokerId=0
brokerIP1=192.168.2.90
namesrvAddr=192.168.2.90:9876

storePathRootDir=/data/rocketmq/store
storePathCommitLog=/data/rocketmq/store/commitlog
storePathConsumeQueue=/data/rocketmq/store/consumequeue
storePathIndex=/data/rocketmq/store/index

autoCreateTopicEnable=false
autoCreateSubscriptionGroup=false

flushDiskType=ASYNC_FLUSH
brokerRole=ASYNC_MASTER
```

关键配置：

| 配置 | 作用 |
| --- | --- |
| brokerIP1 | 客户端访问 Broker 的地址 |
| namesrvAddr | NameServer 地址 |
| storePathRootDir | 数据根目录 |
| flushDiskType | 刷盘策略 |
| brokerRole | 主从角色 |
| autoCreateTopicEnable | 是否自动创建 Topic |

`brokerIP1` 类似 Kafka 的 `advertised.listeners`，配置错时客户端可能能连 NameServer，但拿到 Broker 地址后无法继续连接。

## 6.3 Docker Compose 思路

```yaml
services:
  namesrv:
    image: apache/rocketmq:5.3.2
    container_name: rmqnamesrv
    hostname: namesrv
    ports:
      - "9876:9876"
    volumes:
      - ./data/namesrv/logs:/home/rocketmq/logs
    command: sh mqnamesrv
    restart: always

  broker:
    image: apache/rocketmq:5.3.2
    container_name: rmqbroker
    hostname: broker
    depends_on:
      - namesrv
    ports:
      - "10909:10909"
      - "10911:10911"
      - "10912:10912"
    environment:
      NAMESRV_ADDR: namesrv:9876
    volumes:
      - ./broker.conf:/home/rocketmq/rocketmq-5.3.2/conf/broker.conf
      - ./data/broker/logs:/home/rocketmq/logs
      - ./data/broker/store:/home/rocketmq/store
    command: sh mqbroker -c /home/rocketmq/rocketmq-5.3.2/conf/broker.conf
    restart: always
```

启动：

```bash
docker compose up -d
docker compose ps
docker logs --tail=200 rmqnamesrv
docker logs --tail=200 rmqbroker
```

Docker 注意：

```text
数据目录必须挂载
brokerIP1 要写客户端可访问地址
容器内地址和宿主机地址要区分
不要用 latest
不要把 NameServer/Broker 管理端口暴露到公网
```

# 7、集群部署规划

## 7.1 三节点示例

```text
192.168.2.91：namesrv1 + broker-a master
192.168.2.92：namesrv2 + broker-a slave
192.168.2.93：namesrv3 + broker-b master
```

更完整的两主两从示例：

```text
192.168.2.91：namesrv1 + broker-a master
192.168.2.92：namesrv2 + broker-a slave
192.168.2.93：namesrv3 + broker-b master
192.168.2.94：namesrv4 + broker-b slave
```

生产环境要尽量把主从放在不同宿主机、不同故障域。

## 7.2 常见端口

| 端口 | 用途 |
| --- | --- |
| 9876 | NameServer |
| 10911 | Broker 客户端通信 |
| 10909 | Broker VIP 通道 |
| 10912 | Broker HA/同步相关端口 |
| 8080/8081 | Proxy，按版本和配置确定 |

防火墙原则：

```text
9876：客户端和 Broker 可访问
10909/10911/10912：业务网、Broker、Proxy 按需访问
Proxy 端口：只对业务客户端开放
管理端口：只对运维网开放
```

## 7.3 部署顺序

推荐顺序：

```text
1. 规划主机名、IP、磁盘和端口
2. 安装相同版本的 JDK 和 RocketMQ
3. 配置 NameServer 地址
4. 启动多个 NameServer
5. 配置并启动 Master Broker
6. 配置并启动 Slave 或 DLedger 节点
7. 检查 clusterList
8. 创建 Topic
9. 检查 Topic 路由
10. 启动业务 Producer/Consumer
11. 做发送、消费和故障切换演练
```

# 8、常用 mqadmin 命令

## 8.1 集群和 Broker

```bash
mqadmin clusterList -n 192.168.2.91:9876

mqadmin brokerStatus \
  -n 192.168.2.91:9876 \
  -b 192.168.2.91:10911

mqadmin getBrokerConfig \
  -n 192.168.2.91:9876 \
  -b 192.168.2.91:10911
```

## 8.2 Topic

```bash
mqadmin topicList -n 192.168.2.91:9876

mqadmin topicRoute \
  -n 192.168.2.91:9876 \
  -t order-topic

mqadmin updateTopic \
  -n 192.168.2.91:9876 \
  -c ProdCluster \
  -t order-topic \
  -r 8 \
  -w 8
```

生产环境建议：

```text
关闭 autoCreateTopicEnable
Topic 上线前人工创建
记录 Topic 负责人
记录读写队列数
记录消息保留策略
```

## 8.3 Consumer Group

```bash
mqadmin consumerProgress \
  -n 192.168.2.91:9876 \
  -g order-consumer-group

mqadmin consumerConnection \
  -n 192.168.2.91:9876 \
  -g order-consumer-group

mqadmin consumerStatus \
  -n 192.168.2.91:9876 \
  -g order-consumer-group \
  -s
```

## 8.4 消息查询

```bash
mqadmin queryMsgById \
  -n 192.168.2.91:9876 \
  -i MESSAGE_ID

mqadmin queryMsgByKey \
  -n 192.168.2.91:9876 \
  -t order-topic \
  -k ORDER_ID
```

# 9、RocketMQ 日常巡检

## 9.1 进程和注册状态

```bash
jps
ps -ef | grep mqnamesrv
ps -ef | grep mqbroker
mqadmin clusterList -n 192.168.2.91:9876
```

检查：

```text
NameServer 进程是否存在
Broker 是否注册
Master/Slave 角色是否正确
Broker 地址是否可达
Topic 是否有路由
```

## 9.2 消费堆积

堆积排查：

```text
Consumer Group 是否在线
消费者实例数是否减少
消费线程是否阻塞
下游数据库是否变慢
HTTP 接口是否超时
是否有异常消息反复重试
MessageQueue 是否太少
Broker 磁盘 I/O 是否异常
```

处理方式：

```text
扩容消费者
提高消费线程
优化下游依赖
隔离异常消息
调整队列数量
进行历史补偿消费
```

注意：

- 消费者数量不能无限增加，实际并发受 MessageQueue 数量限制。
- 顺序消息不能简单扩容，否则可能破坏顺序。
- 重试消息异常增长时，要先修复根因。

## 9.3 磁盘和存储

```bash
df -h
du -sh /data/rocketmq/store/*
iostat -x 1
```

关注：

```text
commitlog 大小
consumequeue 大小
index 大小
磁盘使用率
磁盘等待时间
文件清理是否正常
```

常见配置：

```properties
fileReservedTime=72
deleteWhen=04
diskMaxUsedSpaceRatio=75
```

说明：

- `fileReservedTime` 控制文件保留时间。
- `deleteWhen` 控制清理时间点。
- `diskMaxUsedSpaceRatio` 与磁盘保护相关。
- 消费者必须在消息过期前消费完成。

不要手工删除 `commitlog`、`consumequeue` 或 `index` 文件。

## 9.4 JVM 和 GC

```bash
jps
jstat -gcutil <pid> 1000 10
top
free -h
```

常见风险：

```text
堆内存过大导致宿主机不足
堆内存过小导致频繁 GC
长时间 Full GC
容器内存限制小于 JVM 配置
Broker 启动脚本默认内存不适合小机器
```

视频特别提到，RocketMQ 默认启动脚本可能按较大内存配置，小机器部署时要调整 `runserver.sh`、`runbroker.sh` 或对应启动参数。

# 10、RocketMQ 故障排查

## 10.1 客户端连接不上

排查：

```text
NameServer 地址是否正确
9876 是否放通
Broker 是否注册
brokerIP1 是否可达
10911 是否放通
Docker 端口映射是否正确
客户端拿到的 Broker 地址是否正确
```

命令：

```bash
mqadmin clusterList -n 192.168.2.91:9876
mqadmin topicRoute -n 192.168.2.91:9876 -t order-topic
telnet 192.168.2.91 9876
telnet 192.168.2.91 10911
```

## 10.2 No route info of this topic

常见原因：

```text
Topic 没创建
Broker 没注册
NameServer 地址错误
Topic 创建到了其他集群
autoCreateTopicEnable=false 但没有提前创建
```

处理：

```bash
mqadmin clusterList -n 192.168.2.91:9876
mqadmin topicList -n 192.168.2.91:9876
mqadmin topicRoute -n 192.168.2.91:9876 -t order-topic
```

## 10.3 Broker 启动失败

常见原因：

```text
JDK 版本不兼容
JVM 内存过大
端口被占用
数据目录无权限
磁盘已满
NameServer 地址错误
brokerIP1 错误
配置文件语法错误
```

排查：

```bash
tail -n 200 ~/logs/rocketmqlogs/broker.log
netstat -lntp | grep -E '9876|10909|10911|10912'
df -h
ls -ld /data/rocketmq/store
```

## 10.4 Broker 磁盘快满

风险：

```text
消息写入变慢
发送超时
Broker 触发磁盘保护
消息无法继续写入
消费者读取异常
```

处理：

```text
确认消息堆积
确认文件清理
扩容磁盘
调整保留时间
修复消费者
迁移 Topic 或 Broker
```

不要直接删除存储文件来“释放空间”。

## 10.5 主从同步异常

排查：

```text
Master 和 Slave 的 brokerName 是否一致
brokerId 是否正确
10912 是否可达
Slave 是否在线
磁盘 I/O 是否异常
复制延迟是否增长
```

如果是 DLedger/Controller：

```text
检查复制组节点
检查多数派
检查 Leader
检查选举日志
检查节点间网络
```

## 10.6 消息重复消费

常见原因：

```text
Consumer 处理成功但确认前宕机
网络超时
消费者重启
消息重试
消费位点恢复
人工补偿重复投递
```

解决：

```text
使用业务唯一键
消息处理表去重
接口幂等
处理成功后再返回成功
失败时让 RocketMQ 重试
```

## 10.7 死信消息增加

处理：

```text
查看消费者日志
定位异常类型
确认是否脏数据
确认下游依赖
修复后重新投递
记录补偿结果
```

# 11、RocketMQ 可靠性与数据安全

## 11.1 Producer 侧

```text
检查发送结果
设置合理超时
设置有限重试
失败消息进入补偿机制
核心业务使用事务消息或本地消息表
```

## 11.2 Broker 侧

```text
使用可靠磁盘
数据目录独立挂载
规划 Master/Slave 或 DLedger
核心业务评估同步复制
核心业务评估同步刷盘
监控磁盘、I/O、JVM 和复制延迟
```

## 11.3 Consumer 侧

```text
业务处理成功后再确认
消费逻辑幂等
失败时重试
多次失败进入死信
建立补偿和对账流程
```

## 11.4 备份内容

迁移或升级前至少记录：

```text
RocketMQ 版本
镜像版本
NameServer 地址
Broker 配置
集群列表
Topic 列表
Topic 路由
Consumer Group
消费进度
ACL 配置
延迟消息和死信情况
```

命令示例：

```bash
mqadmin clusterList -n 192.168.2.91:9876 > cluster.txt
mqadmin topicList -n 192.168.2.91:9876 > topics.txt
mqadmin topicRoute -n 192.168.2.91:9876 -t order-topic > order-topic.route.txt
mqadmin consumerProgress -n 192.168.2.91:9876 -g order-consumer-group > consumer-progress.txt
```

# 12、视频内容重点总结

## 12.1 第一个视频重点

```text
RocketMQ 组件包括 Topic、Queue、Producer、Consumer、Consumer Group、NameServer、Broker
Topic 下有多个 MessageQueue
消息主体保存在 CommitLog
ConsumeQueue 保存消费索引
NameServer 类似路由注册中心
Broker 是消息存储和读写核心
支持同步、异步、单向发送
支持顺序消息
支持集群消费和广播消费
支持延迟消息
支持批量消息
支持 Tag 过滤
支持事务消息
```

## 12.2 第二个视频重点

```text
RocketMQ 借鉴了 Kafka 的部分设计思想
NameServer 比通用协调服务更轻量
MessageQueue 类似 Kafka Partition
RocketMQ 使用 CommitLog 统一顺序写消息主体
RocketMQ 支持 Tag 过滤
RocketMQ 支持业务事务消息
RocketMQ 支持延迟消息
RocketMQ 支持重试和死信
集群高可用要区分多 Master、Master-Slave、DLedger/Controller
```

## 12.3 视频观点需要校正的地方

### 1. RocketMQ 不是 Kafka 的简单模仿

两者有相似概念，但存储、路由、消费、生态和业务功能都不同。

### 2. NameServer 不等于 ZooKeeper/KRaft

NameServer 主要负责路由注册和发现，不是一个通用强一致元数据协调系统。

### 3. 多 Broker 不等于消息高可用

如果某个 MessageQueue 只位于一个 Broker，Broker 故障仍然可能影响该队列。必须确认主从、副本或自动故障转移方案。

### 4. CommitLog 不等于所有数据都只存一个文件

RocketMQ 的消息主体主要写入 CommitLog，但同时还有 ConsumeQueue、Index、Checkpoint 等索引和状态文件，不能只关注 CommitLog。

### 5. 事务消息不保证消费者处理成功

事务消息保证的是生产者本地事务和消息提交之间的最终一致性，消费者仍然可能失败、重试和重复消费。

# 13、RocketMQ 与 RabbitMQ/Kafka 的运维选择

## 13.1 选择 RocketMQ

```text
订单、支付、交易
延迟消息
事务消息
顺序消息
业务重试和死信
Java 微服务生态
```

## 13.2 选择 Kafka

```text
日志采集
用户行为埋点
CDC
实时数仓
Flink/Spark 流处理
长时间保留和按位点回放
超大吞吐
```

## 13.3 选择 RabbitMQ

```text
复杂路由
工作队列
低延迟业务消息
Exchange/Binding 灵活分发
Ack/Nack/TTL/DLX
中小规模业务异步任务
```

# 14、复习总结

RocketMQ 运维最重要的是：

```text
NameServer 管路由
Broker 管消息存储和读写
Topic 做业务分类
MessageQueue 决定并发和局部顺序
CommitLog 保存消息主体
ConsumeQueue 保存消费索引
Consumer Group 决定消费协作关系
brokerIP1 决定客户端能否真正访问 Broker
单机不等于高可用
多 NameServer 不等于 Broker 数据复制
多 Broker 不等于单个队列高可用
重复消费必须由业务幂等解决
消费堆积要从消费者、下游、队列数和 Broker 资源一起排查
死信消息必须有处理和补偿流程
```

参考资料：

- [Apache RocketMQ What is RocketMQ](https://rocketmq.apache.org/docs/4.x/introduction/02whatis/)
- [Apache RocketMQ Deployment Method](https://rocketmq.apache.org/docs/4.x/deployment/01deploy/)
- [Apache RocketMQ DLedger](https://rocketmq.apache.org/docs/4.x/bestPractice/02dledger/)
- [Apache RocketMQ Transaction Message](https://rocketmq.apache.org/docs/featureBehavior/04transactionmessage/)
- [Apache RocketMQ Sending Retry and Throttling](https://rocketmq.apache.org/docs/featureBehavior/05sendretrypolicy/)
