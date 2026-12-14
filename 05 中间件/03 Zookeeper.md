# ZooKeeper



# 1、ZooKeeper 是什么

ZooKeeper 是一个分布式协调服务

它本身不是消息队列，也不负责保存业务消息。它主要帮助分布式系统做协调，例如：

- 节点注册
- 服务发现
- 主节点选举
- 配置管理
- 状态同步
- 集群成员管理



可以简单理解成：

多个服务节点需要一起工作时，ZooKeeper 帮它们保存一些集群状态，并协调谁在线、谁是主节点、配置是什么



例如一个分布式系统里有 3 个服务节点：

```text
server-1
server-2
server-3
```

这些节点需要知道：

```text
哪些节点还活着
谁是主节点
配置有没有变化
某个节点下线后谁来接替
```

ZooKeeper 就是用来辅助处理这些协调类问题的



# 2、ZooKeeper 和 Kafka 的关系

在旧版 Kafka 中，ZooKeeper 主要用于 Kafka 的集群协调和元数据管理



需要先记住一句话：

Kafka 负责消息的生产、存储和消费。ZooKeeper 负责旧版 Kafka 的元数据管理和集群协调



Kafka 真正保存业务消息，消息数据存储在 Kafka Broker 的磁盘日志目录中

ZooKeeper 不保存 Kafka 的业务消息，它保存的是 Kafka 集群运行所需的元数据信息



旧版 Kafka 中，ZooKeeper 主要负责：

- Broker 注册：记录有哪些 Kafka Broker 在线；
- Topic 元数据：记录 Topic、Partition、Replica 等信息；
- Controller 选举：辅助 Kafka 选出集群 Controller；
- 集群协调：感知 Broker 上下线；
- 状态管理：保存旧版 Kafka 的部分集群状态；



旧版 Kafka 集群可以理解成：

- Kafka Broker：负责收发消息、保存消息；
- ZooKeeper：负责元数据管理、节点协调、Controller 选举；



例如 3 节点 Kafka + 3 节点 ZooKeeper：

```text
zookeeper-1、zookeeper-2、zookeeper-3：负责集群协调和元数据
kafka-1、kafka-2、kafka-3：负责真正收发消息和保存消息
```

Kafka 连接 ZooKeeper 的配置通常类似：

```properties
KAFKA_ZOOKEEPER_CONNECT=zookeeper-1:2181,zookeeper-2:2181,zookeeper-3:2181
```

这表示 Kafka Broker 会连接这 3 个 ZooKeeper 节点，从 ZooKeeper 中获取和维护旧版 Kafka 所需的集群元数据信息



需要记住：

- Kafka 消息数据存储在 Kafka Broker 的磁盘日志目录；
- ZooKeeper 存的是元数据，不存业务消息；
- Kafka 4.x 已经不再支持 ZooKeeper，改为 KRaft 模式；
- 所以学习 Kafka 运维时，ZooKeeper 了解作用即可，不需要一开始深入研究 Zab 协议、Watcher 机制等底层细节



ps：关于 Zookeeper及 Kafka 的安装部署见 Kafka 安装部署文章



# 3、ZooKeeper 出问题会影响什么

ZooKeeper 不保存 Kafka 的业务消息，所以 ZooKeeper 故障不等于 Kafka 历史消息立刻丢失



但在旧版 Kafka 中，如果 ZooKeeper 异常，可能影响：

- Broker 注册异常
- Controller 选举异常
- Topic 创建、删除、变更异常
- Broker 上下线状态感知异常
- Kafka 集群管理能力异常



如果 ZooKeeper 集群不可用，Kafka 的管理类操作会明显受影响，严重时也会影响集群稳定性



# 4、ZooKeeper 的 Leader 和 Follower

ZooKeeper 集群内部也有角色

- Leader：负责处理写请求，并协调数据同步；
- Follower：接收读请求，也会参与投票和同步数据；



例如 3 个 ZooKeeper 节点：

```text
zookeeper-1
zookeeper-2
zookeeper-3
```

正常情况下会选出 1 个 Leader，另外 2 个是 Follower

查看角色：

```bash
echo stat | nc 127.0.0.1 2181
```

输出中重点看：

```text
Mode: leader
Mode: follower
```



# 5、myid 和 server.x 配置

ZooKeeper 集群中，每个节点都要有一个唯一 ID，这个 ID 就是 `myid`



在 Docker 中通常配置为：

```yaml
ZOO_MY_ID: 1
```

三个节点一般分别配置：

```text
zookeeper-1 -> ZOO_MY_ID=1
zookeeper-2 -> ZOO_MY_ID=2
zookeeper-3 -> ZOO_MY_ID=3
```

同时还要配置集群成员：

```yaml
ZOO_SERVERS: server.1=zookeeper-1:2888:3888;2181 server.2=zookeeper-2:2888:3888;2181 server.3=zookeeper-3:2888:3888;2181
```



含义：

```text
server.1 对应 myid=1 的节点
server.2 对应 myid=2 的节点
server.3 对应 myid=3 的节点
```

如果 `ZOO_MY_ID` 和 `server.x` 对不上，ZooKeeper 集群可能无法正常组成集群



# 6、2181、2888、3888 端口分别是什么

ZooKeeper 常见端口：

```text
2181：客户端连接端口，Kafka 连接 ZooKeeper 用这个端口
2888：Follower 和 Leader 同步数据的端口
3888：Leader 选举端口
```

Kafka 连接 ZooKeeper 时通常使用：

```text
zookeeper-1:2181,zookeeper-2:2181,zookeeper-3:2181
```

ZooKeeper 节点之间通信会使用：

```text
2888
3888
```

所以容器内部网络中，ZooKeeper 节点之间必须能互相访问这些端口



# 7、四字命令：ruok、stat、mntr

ZooKeeper 有一些简单的健康检查命令，通常叫四字命令



常用命令：

| 命令 | 作用 |
| --- | --- |
| ruok | 检查 ZooKeeper 是否存活 |
| stat | 查看状态和角色 |
| mntr | 查看监控指标 |
| conf | 查看配置 |
| srvr | 查看服务信息 |

检查是否存活：

```bash
echo ruok | nc 127.0.0.1 2181
```

正常返回：

```text
imok
```

查看角色：

```bash
echo stat | nc 127.0.0.1 2181
```

重点看：

```text
Mode: leader
Mode: follower
```

如果使用 Docker 官方 `zookeeper:3.8` 镜像，需要配置允许这些命令：

```yaml
ZOO_4LW_COMMANDS_WHITELIST: ruok,stat,mntr,conf,srvr
```



# 8、数据目录和事务日志目录

ZooKeeper 也会保存自己的数据



常见目录：

```text
/data：保存快照数据
/datalog：保存事务日志
```

Docker Compose 中常见挂载方式：

```yaml
volumes:
  - ./zk_data/1:/data
```

表示 ZooKeeper 的数据会保存到宿主机目录：

```text
./zk_data/1
```

注意：

ZooKeeper 里的数据是 Kafka 元数据，不是 Kafka 业务消息。Kafka 的业务消息在 Kafka Broker 的日志目录里

如果 ZooKeeper 数据目录丢失，旧版 Kafka 可能会出现 Topic 元数据、Broker 注册信息、Controller 状态异常等问题



# 9、ZooKeeper 的过半机制

ZooKeeper 集群依赖过半可用



例如 3 节点集群：

```text
zookeeper-1
zookeeper-2
zookeeper-3
```

只要有 2 个节点正常，就能继续工作

如果只剩 1 个节点正常，就不满足过半，集群无法正常对外提供一致性服务

所以 ZooKeeper 通常部署奇数个节点：

```text
3 个节点
5 个节点
7 个节点
```

生产环境常见是 3 个或 5 个



为什么不推荐 2 个节点？

2 节点集群必须 2 个都正常才算过半。坏 1 个就只剩 1/2，不满足过半。所以 2 节点 ZooKeeper 高可用意义不大



# 10、其他消息中间件也用 ZooKeeper？

一般不是

ZooKeeper 并不是所有消息中间件都必须依赖的组件。更多是早期 Kafka 架构中用于集群协调和元数据管理的外部组件



常见消息中间件的情况：

| 消息中间件 | 是否通常依赖 ZooKeeper | 说明 |
| --- | --- | --- |
| Kafka 旧版 | 依赖 | 旧版 Kafka 使用 ZooKeeper 管理元数据和集群协调 |
| Kafka 新版 4.x | 不依赖 | Kafka 4.x 已经移除 ZooKeeper，改为 KRaft 模式 |
| RabbitMQ | 不依赖 | RabbitMQ 有自己的集群和队列管理机制 |
| RocketMQ | 不依赖 | RocketMQ 通常使用 NameServer 做路由发现 |
| ActiveMQ | 不一定 | 常规使用不需要 ZooKeeper，部分高可用架构可能结合其他协调组件 |



# 11、运维需要掌握到什么程度

如果你的主线是 Kafka 运维入门，ZooKeeper 不需要一开始学太深

优先掌握：

```text
ZooKeeper 是分布式协调服务
ZooKeeper 在旧版 Kafka 中负责什么
ZooKeeper 不保存 Kafka 业务消息
Kafka 如何连接 ZooKeeper
ZooKeeper 三个端口分别做什么
myid 和 server.x 如何对应
如何用 ruok、stat、mntr 做基础检查
为什么 ZooKeeper 要部署 3 节点或 5 节点
Kafka 4.x 为什么不再需要 ZooKeeper
```



暂时可以先不深入：

```text
Zab 协议
Watcher 机制
Session 底层实现
事务日志刷盘细节
选举算法源码
```



# 12、总结

ZooKeeper 是分布式协调服务，不是消息队列

对 Kafka 运维来说，ZooKeeper 重点是理解它在旧版 Kafka 中负责元数据管理和集群协调



记住这几句话：

- ZooKeeper 负责分布式系统中的节点协调、配置管理、主节点选举等工作；
- Kafka 负责收发消息和保存消息；
- ZooKeeper 负责旧版 Kafka 的元数据和协调；
- ZooKeeper 不保存 Kafka 的业务消息；
- Kafka 4.x 已经移除 ZooKeeper，改为 KRaft；
- 其他常见消息中间件一般不依赖 ZooKeeper；