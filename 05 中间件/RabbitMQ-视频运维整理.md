# RabbitMQ 视频内容与运维知识点

> 本文根据视频 [RabbitMQ是什么、架构是怎么样的](https://www.bilibili.com/video/BV1oCwEeVEe4) 的音频转写内容整理，并结合 RabbitMQ 运维实践进行校正。
>
> 视频时长约 6 分 38 秒。视频中的个别技术词经过语音识别后存在错词，本文已按 RabbitMQ 技术语境修正。

# 1、RabbitMQ 是什么

RabbitMQ 是一个开源消息代理，默认使用 AMQP 协议，负责接收生产者发送的消息，根据路由规则把消息投递到队列，再由消费者读取和确认。

典型链路：

```text
Producer -> Exchange -> Binding -> Queue -> Consumer
```

RabbitMQ 的主要价值：

```text
系统解耦
异步处理
削峰填谷
任务分发
消息路由
失败重试
死信处理
延迟投递
多订阅者广播
```

## 1.1 视频开头的业务例子

视频用两个服务举例：

```text
服务 A：接收请求并转发
服务 B：执行计算或算法任务
```

如果服务 B 的 GPU 或计算资源有限，无法同时处理大量请求，就可以在 A 和 B 之间增加 RabbitMQ：

```text
客户端 -> 服务 A -> RabbitMQ -> 服务 B
```

这样可以带来几个效果：

- 服务 A 不需要一直同步等待服务 B。
- 服务 B 可以按照自身处理能力消费消息。
- 高峰请求先在队列中排队，保护服务 B。
- 可以按消息类型、路由键或优先级把任务分发到不同队列。
- 会员用户、普通用户等不同等级请求可以使用不同的队列或优先级策略。

要注意：RabbitMQ 不是无限容量的缓存。消息长期堆积会消耗内存、磁盘、索引和文件描述符，必须配置容量和告警



# 2、RabbitMQ 核心概念

## 2.1 Message

Message 是生产者发送的业务数据，可以是：

```text
JSON
文本
二进制
事件通知
异步任务
```

消息通常包含：

```text
消息体
消息属性
Headers
Delivery Mode
Routing Key
Correlation ID
业务 ID
```

运维排查消息时，最好能根据业务 ID、消息 ID 或 Correlation ID 关联生产者日志、Broker 日志和消费者日志。

## 2.2 Producer

Producer 是消息生产者，负责把消息发布到 Exchange。

生产者通常不应该直接把消息发送到 Queue，而是发送到 Exchange，由 Exchange 根据 Binding 和 Routing Key 决定投递到哪些 Queue。

生产者运维关注：

```text
连接是否稳定
Channel 是否频繁创建和关闭
Publisher Confirm 是否开启
消息是否持久化
发送失败是否重试
消息是否被 Exchange 接收
消息是否发生 unroutable
```

## 2.3 Consumer

Consumer 是消息消费者，从 Queue 获取消息并执行业务逻辑。

消费者处理消息的基本过程：

```text
获取消息
执行业务逻辑
业务成功 -> Ack
临时失败 -> Nack/Requeue 或延迟重试
确定失败 -> Reject/DLX
```

消费者运维关注：

```text
消费者是否在线
消费速率
未确认消息数
消费异常
Ack 是否及时
是否频繁重连
是否发生重复消费
是否出现消费堆积
```

## 2.4 Connection 和 Channel

RabbitMQ 客户端通常使用：

```text
一个 Connection
多个 Channel
```

Connection 是 TCP 连接，Channel 是 Connection 上的轻量级逻辑通道。

不要为每条消息创建一个 TCP Connection。连接数过多可能造成：

```text
文件描述符耗尽
连接建立开销变大
Broker 内存增加
网络和心跳压力变大
```

## 2.5 Queue

Queue 是消息暂存和消费的地方。

视频把 Queue 类比成一个先进先出的链表，消息进入队尾，消费者从队首取出。这个比喻便于入门，但 RabbitMQ 实际内部还涉及持久化、索引、分页、确认状态和队列类型等机制。

Queue 的常见属性：

| 属性 | 含义 |
| --- | --- |
| durable | Broker 重启后队列定义是否保留 |
| exclusive | 是否只允许声明它的连接使用 |
| auto-delete | 最后一个消费者取消后是否删除 |
| queue type | `classic` 或 `quorum` 等 |
| arguments | TTL、最大长度、优先级、死信等配置 |

重要区别：

- durable 队列只表示队列定义持久化。
- 要尽量保证消息重启后仍存在，消息本身也要设置 persistent。
- durable 队列不代表消息已经复制到其他节点。
- 普通 Classic Queue 在集群中默认不等于复制队列。

## 2.6 Exchange

Exchange 接收生产者消息，根据 Exchange 类型、Routing Key、Headers 和 Binding 把消息路由到 Queue。

Exchange 本身通常不负责长期保存消息。消息最终要进入 Queue，消费者才能读取。

常见 Exchange 类型：

| 类型 | 路由规则 | 常见场景 |
| --- | --- | --- |
| direct | Routing Key 精确匹配 | 指定任务路由 |
| topic | Routing Key 按通配符匹配 | 事件订阅 |
| fanout | 广播到所有绑定队列 | 配置刷新、通知 |
| headers | 按消息头匹配 | 特殊路由 |

Topic Exchange 通配符：

```text
*：匹配一个单词
#：匹配零个或多个单词
```

例如：

```text
order.created
order.paid
order.cancelled
```

绑定：

```text
order.*      匹配 order.created、order.paid
order.#      匹配 order.created.detail 等更多层级
```

## 2.7 Binding

Binding 是 Exchange 和 Queue 之间的路由关系。

```text
Exchange + Routing Key + Queue = 一条绑定规则
```

示例：

```text
order-exchange -- order.created --> order-created-queue
order-exchange -- order.paid    --> payment-queue
```

排查“消息发送成功但消费者收不到”时，要检查：

```text
Exchange 是否存在
Queue 是否存在
Binding 是否存在
Routing Key 是否一致
是否发生 unroutable
```

## 2.8 Virtual Host

Virtual Host 用来隔离 RabbitMQ 资源。

```text
/       默认 vhost
app     业务 vhost
test    测试 vhost
```

不同 vhost 中的 Exchange、Queue、Binding 和权限相互隔离。

生产环境建议按业务域或环境规划 vhost，不要所有系统都使用默认 `/`。



# 3、RabbitMQ 的核心消息模型

## 3.1 点对点任务队列

多个消费者共同监听一个 Queue：

```text
Producer -> Exchange -> Queue -> Consumer 1
                              -> Consumer 2
                              -> Consumer 3
```

同一条消息通常只交给其中一个消费者处理，适合：

```text
图片处理
订单异步任务
短信发送
报表生成
文件转码
```

## 3.2 发布订阅

生产者发送一条消息，Exchange 将消息路由到多个 Queue：

```text
Producer -> Exchange -> Queue A -> Consumer A
                    -> Queue B -> Consumer B
                    -> Queue C -> Consumer C
```

每个业务系统拥有自己的 Queue，互相不会因为某个消费者慢而直接共用消费进度。

适合：

```text
订单事件通知库存
订单事件通知积分
订单事件通知数据仓库
配置更新广播
```

## 3.3 优先级消息

RabbitMQ 支持优先级队列。生产者可以给消息设置优先级，消费者优先处理高优先级消息。

视频的例子：

```text
会员请求 -> 高优先级
普通请求 -> 普通优先级
```

运维注意：

- 优先级队列不能替代容量规划。
- 大量优先级会增加队列管理成本。
- 高优先级消息持续不断时，低优先级消息可能长期得不到处理。
- 应配合限流、配额、超时和公平调度。
- 高优先级也不一定能打断已经被消费者取走的低优先级消息。

## 3.4 死信队列

死信消息通常来自：

```text
消息被拒绝且不重新入队
消息 TTL 过期
队列长度超过限制
消费者多次处理失败
```

生产环境要监控死信队列，并明确：

```text
谁负责处理
如何查看失败原因
是否修复后重新投递
是否需要人工补偿
是否保留原始消息
```

# 4、消息可靠性

RabbitMQ 的可靠投递要同时看生产者、Broker 和消费者三段。

```text
生产者 Confirm
    + durable Exchange/Queue
    + persistent Message
    + Broker 磁盘和复制
    + 消费者手动 Ack
    + 重试和死信
    + 业务幂等
```

## 4.1 生产者确认

生产者应使用 Publisher Confirm，区分：

```text
消息是否到达 Broker
消息是否被 Exchange 接收
消息是否成功路由到 Queue
```

Confirm 成功也不代表业务处理成功，只代表 Broker 端完成相应接收确认。

## 4.2 持久化

要尽量避免 Broker 重启造成消息丢失：

```text
Exchange 设置 durable
Queue 设置 durable
Message 设置 persistent
Broker 数据目录使用可靠磁盘
```

持久化会增加磁盘 I/O 和延迟，核心业务要压测后选择。

## 4.3 消费者 Ack

推荐手动 Ack：

```text
业务处理成功 -> basic.ack
临时依赖异常 -> basic.nack + requeue
确定无法处理 -> reject 或进入死信
```

不要在业务实际失败时误返回 Ack，否则 RabbitMQ 会认为消息已经成功消费。

## 4.4 重复消费与幂等

以下情况可能造成重复消费：

```text
业务已经成功，但 Ack 之前消费者宕机
网络超时，Broker 不知道消费者是否处理成功
消费者重连
消息重新入队
人工重新投递死信
```

业务必须幂等：

```text
order_id 唯一约束
message_id 去重表
支付流水唯一键
重复请求直接返回已处理结果
```

# 5、RabbitMQ 集群模型

视频重点比较了普通集群、镜像队列和仲裁队列。这里需要区分历史版本和当前版本。

## 5.1 普通 RabbitMQ 集群

RabbitMQ 集群节点通常共享：

```text
用户
Virtual Host
Exchange
Queue 定义
Binding
权限
集群元数据
```

但普通集群不代表每个节点都保存所有 Queue 的消息数据。

如果某个 Classic Queue 只位于节点 A：

```text
客户端连接节点 A -> 可以直接操作该 Queue
客户端连接节点 B -> 节点 B 需要转发到节点 A
节点 A 宕机 -> 该 Queue 可能不可用
```

因此：

```text
RabbitMQ 集群 != 所有队列自动复制
```

## 5.2 普通集群的优点和风险

优点：

```text
部署结构相对简单
不同 Queue 可以分散到不同节点
整体吞吐可以横向扩展
```

风险：

```text
单个 Queue 可能仍然单点
某个节点故障会影响其上的 Queue
跨节点转发增加网络开销
客户端需要支持故障重连
```

## 5.3 历史镜像队列

早期 RabbitMQ 可以通过镜像队列将一个 Queue 的数据复制到多个节点：

```text
主队列 -> 从队列
```

主节点负责主要读写，从节点同步消息。主节点故障后，可以由从节点接替。

视频讲到的主要特点：

- 镜像队列能提高队列级高可用。
- 多个副本会增加网络和磁盘同步压力。
- 副本越多，复制流量越大。
- 本质上是用吞吐和延迟换取高可用。

重要版本校正：

```text
RabbitMQ 4.0 已移除 Classic Mirrored Queues
```

新环境不要再按旧教程使用 `ha-mode`、`ha-sync-mode` 配置镜像队列。旧版本迁移时应评估 Quorum Queue 或 Stream。

## 5.4 Quorum Queue

Quorum Queue 是基于 Raft 的持久化复制队列，适合需要复制、高可用和数据安全的队列场景。

```text
Leader -> Follower
```

消息需要在多数副本形成一致后，才能提供相应的确认和可用性保障。

例如三个副本：

```text
节点 1：Leader
节点 2：Follower
节点 3：Follower
```

多数派通常是 2 个节点。一个节点故障时，剩余两个节点仍可能继续工作。

注意：

- Quorum Queue 不是所有场景的默认替代品。
- 它适合需要复制和数据安全的长期队列。
- 需要更多磁盘、网络和内存。
- 消息大量堆积时，复制队列会放大存储压力。
- 生产要根据消息量、延迟、磁盘和故障目标压测。

声明 Quorum Queue：

```json
{
  "x-queue-type": "quorum"
}
```

队列类型在声明时确定，不能简单通过普通 Policy 动态修改。

## 5.5 生产集群节点数

RabbitMQ 生产集群通常建议：

```text
3 节点
5 节点
```

不建议把两个节点作为正式高可用集群，原因是两节点无法在任意一台故障时稳定形成多数派。

部署原则：

```text
奇数节点
独立主机
稳定 hostname
稳定 nodename
独立数据目录
可靠网络
集群端口只对集群节点开放
```

# 6、单机部署

单机适合：

```text
学习
开发
测试
低风险内部任务
```

单机不具备：

```text
节点级高可用
磁盘故障保护
宿主机故障保护
队列副本保护
```

## 6.1 原生安装示例

```bash
sudo apt update
sudo apt install rabbitmq-server
sudo systemctl enable --now rabbitmq-server
```

启用管理和 Prometheus 插件：

```bash
sudo rabbitmq-plugins enable rabbitmq_management rabbitmq_prometheus
```

检查：

```bash
sudo rabbitmq-diagnostics -q ping
sudo rabbitmq-diagnostics check_running
sudo rabbitmqctl status
```

创建业务用户和 vhost：

```bash
sudo rabbitmqctl add_user appuser '请替换为强密码'
sudo rabbitmqctl add_vhost app
sudo rabbitmqctl set_permissions -p app appuser '.*' '.*' '.*'
```

生产环境不要继续使用默认 `guest` 用户承载业务。

## 6.2 Docker 单机示例

```yaml
services:
  rabbitmq:
    image: rabbitmq:4-management
    container_name: rabbitmq
    hostname: rabbitmq
    ports:
      - "5672:5672"
      - "15672:15672"
    volumes:
      - ./rabbitmq_data:/var/lib/rabbitmq
    environment:
      RABBITMQ_DEFAULT_USER: appuser
      RABBITMQ_DEFAULT_PASS: 请替换为强密码
    restart: always
```

启动：

```bash
docker compose up -d
docker compose ps
docker logs --tail=200 rabbitmq
```

管理页面：

```text
http://服务器IP:15672
```

管理端口不要直接暴露到公网。

# 7、RabbitMQ 集群部署准备

假设三台机器：

```text
rmq1  192.168.2.91
rmq2  192.168.2.92
rmq3  192.168.2.93
```

## 7.1 主机名和解析

三台机器都配置：

```text
192.168.2.91 rmq1
192.168.2.92 rmq2
192.168.2.93 rmq3
```

确认：

```bash
hostname
getent hosts rmq1
getent hosts rmq2
getent hosts rmq3
```

RabbitMQ 节点名通常类似：

```text
rabbit@rmq1
rabbit@rmq2
rabbit@rmq3
```

节点名变化可能导致节点被识别成新节点。

## 7.2 Erlang Cookie

RabbitMQ 节点之间依赖 Erlang Cookie 进行认证。所有节点的 Cookie 必须一致。

```bash
sudo install -o rabbitmq -g rabbitmq -m 400 \
  /path/to/.erlang.cookie \
  /var/lib/rabbitmq/.erlang.cookie
```

检查权限：

```bash
sudo ls -l /var/lib/rabbitmq/.erlang.cookie
```

不要把真实 Cookie、密码提交到 Git 仓库或公开文档。

## 7.3 集群端口

| 端口 | 用途 |
| --- | --- |
| 5672 | AMQP 明文 |
| 5671 | AMQPS/TLS |
| 15672 | Management UI/API |
| 15692 | Prometheus 指标 |
| 4369 | EPMD |
| 25672 | Erlang 节点通信 |

集群节点之间至少要放通：

```text
4369
25672
```

业务客户端通常访问：

```text
5672 或 5671
```

运维管理端访问：

```text
15672
15692
```

# 8、RabbitMQ 日常运维

## 8.1 集群状态

```bash
sudo rabbitmq-diagnostics cluster_status
sudo rabbitmq-diagnostics check_running
sudo rabbitmq-diagnostics check_local_alarms
sudo rabbitmqctl cluster_status
```

## 8.2 用户、vhost 和权限

```bash
sudo rabbitmqctl list_users
sudo rabbitmqctl list_vhosts
sudo rabbitmqctl list_permissions -p app
```

## 8.3 Exchange、Queue 和 Binding

```bash
sudo rabbitmqctl list_exchanges name type durable
sudo rabbitmqctl list_queues -p app name type durable messages messages_ready messages_unacknowledged consumers
sudo rabbitmqctl list_bindings -p app
```

重点字段：

```text
messages：队列中总消息数
messages_ready：等待投递的消息
messages_unacknowledged：已经投递但未确认的消息
consumers：消费者数量
```

判断方式：

```text
messages_ready 持续增长 -> 消费速度小于生产速度
messages_unacknowledged 很高 -> 消费者取走但处理慢或没有 Ack
consumers=0 -> 没有消费者在线
```

## 8.4 连接和 Channel

```bash
sudo rabbitmqctl list_connections name user peer_host peer_port state channels
sudo rabbitmqctl list_channels connection pid consumer_count messages_unacknowledged
```

连接数突然增加，常见原因：

```text
客户端连接泄漏
频繁重连
每条消息创建连接
网络抖动
健康检查方式错误
```

## 8.5 消费堆积

排查顺序：

```text
1. 消费者是否在线
2. messages_ready 是否持续增长
3. messages_unacknowledged 是否异常
4. 消费者日志是否有异常
5. 下游数据库/HTTP 接口是否变慢
6. prefetch 是否过大或过小
7. 是否有毒消息反复重试
8. Broker 内存和磁盘是否触发告警
```

处理方式：

```text
扩容消费者
优化业务处理
降低单条消息处理时间
调整 prefetch
隔离异常消息
进入死信队列
增加队列副本或拆分业务
```

不要只看容器 CPU。RabbitMQ 堆积经常与下游慢、未 Ack、磁盘 I/O 或内存水位有关。

## 8.6 内存和磁盘告警

```bash
sudo rabbitmq-diagnostics check_local_alarms
df -h
free -h
sudo rabbitmqctl status
```

RabbitMQ 在磁盘空间不足或内存达到水位时可能触发 Flow Control 或发布阻塞。

风险：

```text
生产者发送变慢
Publisher Confirm 延迟升高
消费者处理变慢
连接被阻塞
消息持续堆积
```

处理：

```text
清理无关日志
扩容磁盘
降低消息堆积
修复消费者
检查大消息
检查连接泄漏
评估内存水位和磁盘阈值
```

不能直接删除 RabbitMQ 数据目录。

# 9、RabbitMQ 排障

## 9.1 客户端连接失败

检查：

```bash
nc -vz 192.168.2.91 5672
nc -vz 192.168.2.91 15672
sudo rabbitmq-diagnostics ping
```

常见原因：

```text
IP 或端口错误
防火墙未放通
vhost 错误
用户名密码错误
用户没有权限
TLS 配置不匹配
集群节点名解析失败
```

## 9.2 消息发送成功但消费不到

检查：

```text
Exchange 是否正确
Routing Key 是否正确
Binding 是否正确
Queue 是否存在
消费者是否订阅了正确 vhost
消息是否被发送到其他 Queue
是否发生 unroutable
```

## 9.3 消费者一直重复收到消息

重点检查：

```text
业务处理成功后是否 Ack
Ack 是否抛出异常
消费者是否频繁断线
是否使用 requeue=true
是否因为下游超时造成重试
```

业务侧必须幂等，不能假设 RabbitMQ 只投递一次。

## 9.4 集群节点加入失败

检查：

```text
hostname 是否稳定
节点之间能否互相解析
Erlang Cookie 是否一致
4369 和 25672 是否放通
RabbitMQ/Erlang 版本是否兼容
目标节点是否已有旧集群数据
```

节点已经加入过其他集群时，不能直接重复加入。清空节点属于高风险操作，必须确认节点上没有需要保留的数据。

## 9.5 节点宕机后队列不可用

先判断队列类型：

```text
Classic Queue：可能只在单节点，故障后不可用
Quorum Queue：需要多数副本在线
Stream：按 Stream 副本和集群配置判断
```

RabbitMQ 集群节点在线，不代表所有队列数据都自动高可用。

# 10、备份、恢复与变更

## 10.1 需要备份什么

建议备份：

```text
用户和权限
vhost
Exchange
Queue 定义
Binding
Policy
参数配置
TLS 证书
业务侧消息补偿数据
```

RabbitMQ 的配置备份和消息数据备份是两件事。不能只备份 definitions 就认为消息已经备份。

导出定义：

```bash
rabbitmqadmin -H 192.168.2.91 -u appuser -p '密码' \
  -V app export rabbitmq-definitions.json
```

恢复前要确认：

```text
RabbitMQ 大版本
队列类型
插件
vhost
用户权限
消息是否允许重复投递
```

## 10.2 高风险变更

```text
删除 Queue
删除 Exchange
修改 Binding
调整 Queue 类型
修改 Quorum 副本成员
修改内存水位
修改磁盘阈值
升级 RabbitMQ/Erlang
清理数据目录
```

变更前必须：

```text
确认业务负责人
备份 definitions
确认堆积情况
确认回滚方式
安排变更窗口
观察消息流量和消费状态
```

# 11、视频内容重点总结

视频讲到的核心知识可以归纳为：

```text
Queue 负责保存待消费消息
Exchange 负责路由消息
Binding 定义 Exchange 到 Queue 的关系
Broker 是 RabbitMQ 服务实例
RabbitMQ 集群可以共享元数据
普通集群不代表消息数据自动复制
历史镜像队列可以提供队列级复制
当前版本优先评估 Quorum Queue
副本越多，网络和磁盘同步压力越大
```

运维上最重要的判断：

```text
看见 RabbitMQ 集群，不要直接认为高可用
要看具体 Queue 类型和副本
看见消息发送成功，不要直接认为业务处理成功
要看消费者 Ack 和业务幂等
看见消息堆积，不要只扩消费者
要先判断下游慢、未 Ack、毒消息还是资源告警
```

参考资料：

- [RabbitMQ Clustering Guide](https://www.rabbitmq.com/docs/clustering)
- [RabbitMQ Quorum Queues](https://www.rabbitmq.com/docs/quorum-queues)
- [RabbitMQ Exchanges](https://www.rabbitmq.com/docs/exchanges)
- [RabbitMQ Reliability Guide](https://www.rabbitmq.com/docs/reliability)
