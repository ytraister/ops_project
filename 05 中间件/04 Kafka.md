# Kafka

# 1、消息队列系统简介

## 1. 消息队列相关概念

- 消息（Message）：网络中的两台计算机或者两个通讯设备之间传递的数据就是消息，如：文本、音频、视频等；

- 队列（Queue）：==一种特殊的线性表==（理解：有一定顺序的元素排列，如：排队）

  特殊之处在于它只允许在首部删除元素（队首取出数据），在尾部添加元素（队尾添加数据）

  类似羽毛球筒，在一头放，另一头取

- 消息队列（MQ）：==保存消息的队列==，是消息在传输过程中的容器。主要提供生产和消费接口供外部调用，进行数据的存储和获取



## 2. 消息队列（MQ）分类

主要分为两类：==点对点==、==发布/订阅==

**共同点：**消息生产者（Producer）生产消息发送到队列中，然后消息消费者（Consumer）从队列中读取并消费消息

**不同点：**

1）点对点：

组成：消息队列（Queue）、发送者（Sender）、接收者（Receiver）

一个生产者生产的消息只能有一个消费者，消息一旦被消费，消息就不在消息队列中了。如：打电话

即：发送到消息队列的消息能且只能被一个接收者接收



2）发布/订阅：

组成：消息队列（Queue）、发布者（Publisher）、订阅者（Subscriber）、主题（Topic）需要有 ==讨论的主题== 

比如这堂课讲的什么主题、这份报纸讲的什么新闻主题

每个消息可以有多个消费者，彼此互不影响，即发布到消息队列的消息能被多个接收者（订阅者）接收

如：发布一条微博，关注我的人都能看到，很多订阅了同一个公众号，公众号内容一更新，很多人都能收到



## 3. 常见的消息队列

- ActiveMQ：历史悠久，支持性较好，性能相对不高；
- RabbitMQ：可靠性高、安全；
- ==Kafka==：分布式、高性能、高吞吐量、跨语言；
- RocketMQ：阿里开源的消息中间件，纯 java 实现；



# 2、Kafka 是什么

Kafka 是一个高性能的消息队列系统，可以理解成业务系统之间的 **消息中转站**

主要用于处理活跃的数据，如：登录、浏览、点击、分享等用户行为产生的数据



典型流程：

```text
生产者写消息 -> Kafka 保存消息 -> 消费者读取消息
```

常见业务链路：

```text
订单系统 -> Kafka -> 库存系统
订单系统 -> Kafka -> 发货系统
支付系统 -> Kafka -> 对账系统
日志采集 -> Kafka -> 日志分析系统
业务系统 -> Kafka -> 数据仓库
```

Kafka 的主要价值：

```text
系统解耦
异步处理
削峰填谷
高吞吐写入
日志和事件收集
多系统订阅同一份事件数据
```

一句话解释：Kafka 不替代数据库，它主要保存业务事件和日志消息



# 3、Kafka 存什么数据

Kafka 存的通常是 **事件消息**、**日志数据**、**状态变更记录**，不是完整业务数据库

订单最终状态在数据库，Kafka 里保存订单创建、支付、取消等事件



**订单系统常见 Topic**

~~~
order-created-topic       订单创建事件
order-paid-topic          订单支付成功事件
order-cancelled-topic     订单取消事件
stock-deduct-topic        库存扣减事件
delivery-created-topic    发货创建事件
order-status-topic        订单状态变更事件
~~~



**一条订单消息示例**

```json
{
  "orderId": "O202609050001",
  "userId": "U1001",
  "amount": 199.00,
  "status": "PAID",
  "eventTime": "2026-09-05 15:30:00"
}
# 这条消息表达的是：订单 O202609050001 已支付成功，请下游系统处理后续动作
```

下游系统可能包括：

```text
库存系统：扣减库存
发货系统：创建发货单
积分系统：增加用户积分
数据系统：统计销售额
对账系统：生成对账记录
```



# 4、Kafka 架构

<img src="assets/4-1.png">



**组成**

- Broker：kafka 集群中包含多个 kafka 服务节点（==每个kafka服务节点就称为broker==，即：k8s中的node节点）；

- Topic：主题，用来存储不同类别的消息。==存储消息时，需要指定存储到哪个主题下==（如：发帖子，发哪种类型）；

- Partition：分区，每个 Topic 包含一个或多个 Partition，在创建 Topic 时指定包含的分区数量（目的是为了进行 ==分布式存储==）；

- Replication：副本，每个 Partition 分区可以有多个副本，分布在不同的 Broker上，会选出一个副本作为 Leader

  所有的 读写请求都会通过 Leader 完成，Follower 只负责备份数据；

  所有 Follower 会自动从 Leader 中复制数据，当 Leader 宕机，会从 Follower 中选出新 Leader，==实现故障转移==；

- Leader：负责读写的副本；

- Follower：同步 Leader 数据的副本；

- ISR：同步正常的副本集合；

- Message：消息，是通信数据的基本单位，每个消息都属于一个 Partition，==消息都是放在分区里的==；

- Producer：消息的生产者，向 kafka 的一个 topic 发布消息，发布消息时，需要指定发布到哪个 topic 主题里；

- Consumer：消息的消费者，==订阅 Topic 并读取其发布的消息==，消费或订阅哪个 topic 主题里的消息，可订阅多个主题的消息；

- Consumer Group：消费者组，每个消费者属于一个特定的消费者组，多个消费者可以属于同一个消费者组；

- Zookeeper：协调 kafka 的正常运行，==kafka 将元数据信息保存在 zookeeper 中==，但发送给 Topic 本身的消息不存在 zk 中，而是存储在磁盘中。元数据信息包括：kafka有多少个节点、有哪些主题、主题叫什么、有哪些分区等；

- KRaft：是 Kafka 新版元数据管理模式，Kafka 4.x 开始只支持 KRaft，不再支持 ZooKeeper；



**专有名词**

| 概念           | 含义                       | 例子                           |
| -------------- | -------------------------- | ------------------------------ |
| Broker         | Kafka 服务节点             | 一个 Kafka 容器就是一个 Broker |
| Topic          | 消息主题                   | `order-topic`、`login-topic`   |
| Partition      | Topic 的分区               | 一个 Topic 可以有多个分区      |
| Replica        | 分区副本                   | 一个分区可以复制到多个 Broker  |
| Leader         | 负责读写的副本             | 生产消费主要访问 Leader        |
| Follower       | 跟随 Leader 同步数据的副本 | Leader 故障后可接替            |
| ISR            | 同步正常的副本集合         | ISR 变少说明有副本异常         |
| Producer       | 生产者                     | 往 Kafka 写消息                |
| Consumer       | 消费者                     | 从 Kafka 读消息                |
| Consumer Group | 消费者组                   | 多个消费者一起消费一个 Topic   |
| Offset         | 消费位置/偏移量            | 表示消费者读到哪里了           |



消息是怎么流转的：

1. Producer 发送消息到 Topic；
2. Kafka 把消息写入某个 Partition；
3. Partition 的 Leader 副本接收写入；
4. Follower 副本从 Leader 同步数据；
5. Consumer 从 Partition 拉取消息；
6. Consumer 处理完成后提交 offset；



# 5、Kafka 安装方式

常见安装方式有 4 种

| 方式                | 适合场景                   | 特点                           |
| ------------------- | -------------------------- | ------------------------------ |
| 原生安装            | 物理机、虚拟机生产环境     | 可控性强，部署步骤多           |
| Docker Compose      | 开发、测试、小规模内部环境 | 部署快，配置集中               |
| Kubernetes Operator | 云原生生产环境             | 自动化程度高，学习成本高       |
| 云厂商托管 Kafka    | 不想维护底层集群           | 省运维，但成本和平台绑定更明显 |

如果公司 Docker 使用较多，Docker Compose 是很好上手的方式。但生产环境要注意：单机 Compose 不等于高可用

**ps：详细见 Kafka 的安装部署文档**



# 6、Kafka 问答

## 1. Topic 为什么要分区

Topic 分区是为了提升并发能力和扩展能力

一个 Topic 如果只有 1 个分区，同一时刻主要由一个分区 Leader 处理读写，吞吐能力有限。分成多个 Partition 后，消息可以分散到不同 Broker 上，多个消费者也可以并行消费



## 2. 副本为什么不能超过 Broker 数

副本是为了把同一个分区的数据复制到不同 Broker 上，提高可靠性

如果集群只有 3 个 Broker，某个分区最多只能有 3 个有效副本，因为每个副本需要放在不同 Broker 上。否则多个副本放在同一台 Broker 上，没有容灾意义



## 3. Topic、Partition、Replica 的关系

Topic 是消息主题，Partition 是 Topic 的分区，Replica 是分区副本。分区提升并发，副本提升可靠性



## 4. Leader 和 Follower 的关系

每个分区都有一个 Leader，其他副本是 Follower。Leader：负责客户端读写。Follower：从 Leader 同步数据

正常情况下，生产者写 broker-1，消费者也从 broker-1 读。broker-2 和 broker-3 负责同步数据

如果 broker-1 宕机，Kafka 会从同步正常的 Follower 里选一个新的 Leader



## 5. ISR 变少代表什么

ISR 是当前和 Leader 保持同步的副本集合

如果 ISR 变少，说明有些 Follower 已经跟不上 Leader 了，常见原因有：

- Broker 宕机
- 网络不稳定
- 磁盘 IO 太慢
- JVM GC 卡顿
- Broker 负载太高
- Follower 同步延迟

~~~bash
# 查看 Topic 详情
docker exec -it kafka-1 /opt/kafka/bin/kafka-topics.sh \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092 \
  --describe \
  --topic order-topic
  
# 重点看
Replicas: 1,2,3
Isr: 1,2,3

# 如果变成
Replicas: 1,2,3
Isr: 1,2

# 则说明 broker-3 的副本已经不再被认为是同步正常的副本
~~~



## 6. Consumer Group 如何分配分区

同一个 Consumer Group 里的多个消费者，会共同消费同一个 Topic 的多个分区

规则是：一个分区在同一个消费者组内，同一时间只能被一个消费者消费。一个消费者可以消费多个分区



查看消费组：

```bash
kafka-consumer-groups --bootstrap-server kafka-1:9092 --list
```



## 7. Offset 丢失会带来什么影响

Offset 是消费者消费到哪里的位置记录。可理解成：这个消费组已经消费到第几条消息了

如果 Offset 丢失，消费者重启后就不知道该从哪里继续消费，可能出现两种情况：

- 从最早位置开始消费：导致大量重复消费；
- 从最新位置开始消费：导致中间消息被跳过，产生漏消费；



比如订单系统中：消费者原来已经消费到 offset=5000。offset 丢失后从 offset=0 开始

可能导致订单重复扣库存、重复发优惠券、重复生成发货单

如果从最新位置开始，offset 丢失后从 offset=8000 开始，那么 5001 到 7999 的消息可能就漏处理了

所以业务侧要做 ==幂等==，运维侧迁移或恢复 Kafka 前要备份和确认 Consumer Group offset



补充：消费者处理完消息后，如果还没提交 offset 就宕机，重启后可能再次消费同一条消息。解决方式是业务侧做幂等



## 8. 什么是 Consumer Lag

Consumer Lag 表示消费者落后了多少消息：

```text
LAG = LOG-END-OFFSET - CURRENT-OFFSET
```

Lag 持续增长，说明消费速度跟不上生产速度。常见原因：

- 消费者服务异常
- 消费者数量不足
- Topic 分区数太少
- 业务处理逻辑太慢
- 下游数据库或接口响应慢



查看消费延迟：

```bash
kafka-consumer-groups --bootstrap-server kafka-1:9092 \
  --describe \
  --group order-service
```

字段含义：

```text
CURRENT-OFFSET：消费者当前消费到的位置
LOG-END-OFFSET：分区最新消息位置
LAG：积压消息数量
```

示例：

```text
LOG-END-OFFSET=5000
CURRENT-OFFSET=4300
LAG=700
```

说明消费者还落后 700 条消息



## 9. 消费积压怎么排查

先看 Consumer lag，再看消费者是否存活、消费者数量是否足够、分区数是否足够、业务处理是否慢、下游数据库或接口是否慢



## 10. Kafka 磁盘快满了怎么办

先查哪些 Topic 占用大，再检查 retention 配置。日志类 Topic 可以缩短保留时间，必要时扩容磁盘或扩容 Broker



## 11. Kafka 数据会永久保存吗

不会。Kafka 通常按时间或大小保留数据，例如 `log.retention.hours=168` 表示保留 7 天。消费者要在过期前消费完



Kafka 通常按策略清理旧数据：按时间保留、按大小保留

```properties
# 按时间保留
# 表示保留 168 小时，也就是 7 天
log.retention.hours=168

# 按大小保留
# 表示日志达到指定大小后，Kafka 会清理旧数据
log.retention.bytes=107374182400
```



## 12. Kafka 如何尽量避免消息丢失

使用多副本、合理 ISR、可靠生产者配置：

```text
replication.factor=3
min.insync.replicas=2
acks=all
enable.idempotence=true
```



## 13. Docker 部署重点

最容易错的是：

```text
listeners
advertised.listeners
数据目录权限
端口映射
副本数配置
CLUSTER_ID 不一致
```

核心记忆：

```text
LISTENERS = Kafka 实际监听哪些地址和端口
ADVERTISED_LISTENERS = Kafka 告诉客户端应该连接哪些地址和端口
```

容器内外双监听：

```text
INTERNAL：容器内部和 Broker 之间通信
EXTERNAL：宿主机或局域网客户端访问
CONTROLLER：KRaft Controller 通信
```



## 14. 集群比单机好在哪里

单机 Kafka 没有副本保护。Broker 宕机时生产者不能写、消费者不能读

如果数据目录损坏，消息可能丢失。会造成：Topic 消息丢失、消费者 offset 对不上、业务漏处理消息、迁移后无法恢复原状态（单机 Kafka 适合学习、测试、小业务）



集群可以提供高可用、高可靠和横向扩展能力。通过多 Broker、多分区、多副本，可以分摊流量并降低单点故障风险



## 15. 生产环境如何降低数据丢失风险

生产环境建议使用 Kafka 集群

典型配置：

```text
3 个 Broker
Topic replication-factor=3
min.insync.replicas=2
Producer acks=all
Producer enable.idempotence=true
```

含义：一条消息至少写入 2 个同步副本后，生产者才认为写入成功



示例：

```text
order-topic partition-0
Leader: broker1
Replicas: broker1,broker2,broker3
ISR: broker1,broker2,broker3
```

如果 broker1 故障：

```text
Kafka 可以从 broker2 或 broker3 中选出新的 Leader
业务可以继续生产和消费
```



## 16. 生产配置重点

可靠性配置：

```text
replication.factor=3
min.insync.replicas=2
acks=all
enable.idempotence=true
```

Topic 管理：

```text
auto.create.topics.enable=false
delete.topic.enable=true
```

数据保留：

```text
log.retention.hours
log.retention.bytes
log.segment.bytes
```

Docker/KRaft 重点：

```text
KAFKA_NODE_ID
KAFKA_PROCESS_ROLES
KAFKA_CONTROLLER_QUORUM_VOTERS
KAFKA_LISTENERS
KAFKA_ADVERTISED_LISTENERS
KAFKA_LOG_DIRS
CLUSTER_ID
```



# 7、Kafka 常见命令操作

以 Docker Compose 集群方式部署为例

~~~bash
# 创建 Topic
docker exec -it kafka-1 /opt/kafka/bin/kafka-topics.sh \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092 \
  --create \
  --topic order-topic \
  --partitions 3 \
  --replication-factor 3

# 查看 Topic 列表
docker exec -it kafka-1 /opt/kafka/bin/kafka-topics.sh \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092 \
  --list

# 查看 Topic 详情
docker exec -it kafka-1 /opt/kafka/bin/kafka-topics.sh \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092 \
  --describe \
  --topic order-topic

# 生产消息（进入交互后输入）
docker exec -it kafka-1 /opt/kafka/bin/kafka-console-producer.sh \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092 \
  --topic order-topic

# 消费消息（新开终端运行接收生产消息）
docker exec -it kafka-1 /opt/kafka/bin/kafka-console-consumer.sh \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092 \
  --topic order-topic

# 查看 Consumer Group
docker exec -it kafka-1 /opt/kafka/bin/kafka-consumer-groups.sh \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092 \
  --list

# 查看 Consumer lag（Consumer Lag 表示消费者落后了多少消息）
# 重点看：CURRENT-OFFSET、LOG-END-OFFSET、LAG
# - CURRENT-OFFSET：消费者当前消费到哪里
# - LOG-END-OFFSET：Kafka 当前最新消息位置
# - LAG：积压消息数量
docker exec -it kafka-1 /opt/kafka/bin/kafka-consumer-groups.sh \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092 \
  --describe \
  --group order-service

# 修改 Topic retention
# 把 order-topic 设置为保留 7 天、最多保留 10GB
docker exec -it kafka-1 /opt/kafka/bin/kafka-configs.sh \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092 \
  --alter \
  --entity-type topics \
  --entity-name order-topic \
  --add-config retention.ms=604800000,retention.bytes=10737418240

# 查看 Kafka 日志
docker compose logs --tail=200 kafka1
docker compose logs --tail=200 kafka1 kafka2 kafka3
docker compose logs -f kafka1

# 检查磁盘空间
df -h
du -sh ./kafka_data/*
docker stats kafka-1 kafka-2 kafka-3		# 查看容器资源
docker system df							# 查看 Docker 磁盘占用
~~~



# 8、Kafka 排错

| 故障           | 常见原因                                      | 排查方向                            |
| -------------- | --------------------------------------------- | ----------------------------------- |
| 客户端连不上   | `advertised.listeners` 配错、端口不通、防火墙 | 看端口、DNS、监听地址               |
| Topic 创建失败 | 副本数超过 Broker 数                          | 看 Broker 数和 `replication-factor` |
| 消费积压       | 消费者慢、分区少、下游慢                      | 看 Consumer lag、消费者日志         |
| ISR 缩水       | Broker 异常、网络抖动、磁盘慢、GC             | 看 Broker 日志、磁盘、网络          |
| 消息丢失       | 副本少、acks 配置低、磁盘损坏                 | 看副本数、ISR、生产者配置           |
| 消息重复       | offset 提交失败、生产者重试                   | 业务做幂等                          |
| Kafka 启动失败 | 数据目录权限、cluster.id 冲突、配置错误       | 看启动日志                          |
| 磁盘满         | retention 太长、消息量大                      | 调整保留策略或扩容                  |



每天重点看：

```text
Kafka 容器或进程是否正常
Broker 是否在线
Topic Leader 是否正常
ISR 是否完整
Consumer lag 是否持续增长
磁盘空间是否充足
Kafka 日志是否有 ERROR
JVM 内存和 GC 是否异常
```



常用命令：

```bash
docker compose ps
docker logs --tail=200 kafka-1
docker stats kafka-1 kafka-2 kafka-3
df -h
du -sh ./kafka_data/*
kafka-topics --bootstrap-server kafka-1:9092 --describe
kafka-consumer-groups --bootstrap-server kafka-1:9092 --all-groups --describe
```

