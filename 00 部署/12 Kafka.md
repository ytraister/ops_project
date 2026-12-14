# Kafka

# 1、Kafka 是什么

Kafka 是一个高性能的消息队列系统，可以理解成业务系统之间的 “消息中转站”



常见场景：

```text
订单系统 -> Kafka -> 库存系统
用户系统 -> Kafka -> 日志分析系统
支付系统 -> Kafka -> 对账系统
```



使用 Kafka 的目的：

- 解耦：系统之间不用直接互相调用；
- 削峰：高峰期先把消息写入 Kafka，消费者慢慢处理；
- 异步：生产者写完消息就可以继续处理别的事情；
- 高吞吐：适合日志、订单、用户行为、监控指标等大量数据；
- 可扩展：可以通过增加 Broker、Partition、Consumer 提高处理能力；



# 2、Kafka 安装方式

常见安装方式有 4 种

| 方式                | 适合场景                   | 特点                           |
| ------------------- | -------------------------- | ------------------------------ |
| 原生安装            | 物理机、虚拟机生产环境     | 可控性强，部署步骤多           |
| Docker Compose      | 开发、测试、小规模内部环境 | 部署快，配置集中               |
| Kubernetes Operator | 云原生生产环境             | 自动化程度高，学习成本高       |
| 云厂商托管 Kafka    | 不想维护底层集群           | 省运维，但成本和平台绑定更明显 |

如果公司 Docker 使用较多，Docker Compose 是很好上手的方式。但生产环境要注意：单机 Compose 不等于高可用



# 3、为什么要部署 Kafka 集群

单机适合学习和小业务，集群适合生产



**1. 高可用**

单机：

```text
Broker 挂了，Kafka 就不可用
```

集群：

```text
3 个 Broker
Topic 设置 3 副本
坏 1 个 Broker，其他 Broker 还能继续服务
```



**2. 数据更可靠**

生产常用组合：

```text
replication.factor=3
min.insync.replicas=2
producer acks=all
```

意思是：消息至少写入 2 个同步副本后，生产者才认为成功



**3. 吞吐更高**

Kafka 的并发能力来自 Partition

```text
一个 Topic 有 9 个分区
3 个 Broker 分摊这些分区
多个 Consumer 并行消费
```



**4. 支持扩容和维护**

集群可以滚动重启：

```text
重启 kafka1 -> 检查正常
重启 kafka2 -> 检查正常
重启 kafka3 -> 检查正常
```

这样对业务影响更小



# 4、旧版 Kafka：ZooKeeper 模式部署

ZooKeeper 模式是老架构：

```text
Producer / Consumer -> Kafka Broker -> ZooKeeper
```

ZooKeeper 负责保存 Kafka 元数据，例如 Broker、Topic、Partition、副本等信息



## 1. 原生方式单机部署

kafka 需要依赖 zookeeper 服务，所以需要先安装 zookeeper



### a. zookeeper 安装与启动

单独搭建 zookeeper （推荐，一般都是集群，所以单独安装比较好）

```shell
[root@client ~]# yum -y install java-1.8.0-openjdk				# 需要jdk环境
[root@client ~]# java -version
openjdk version "1.8.0_412"
OpenJDK Runtime Environment (build 1.8.0_412-b08)
OpenJDK 64-Bit Server VM (build 25.412-b08, mixed mode)

[root@client ~]# ls
anaconda-ks.cfg  zookeeper-3.4.13.tar.gz
[root@client ~]# tar zxf zookeeper-3.4.13.tar.gz 
[root@client ~]# cd zookeeper-3.4.13
[root@client ~/zookeeper-3.4.13]# mkdir data					# 创建data目录存放数据
[root@client ~/zookeeper-3.4.13]# cp conf/zoo_sample.cfg conf/zoo.cfg
```

```shell
[root@client ~/zookeeper-3.4.13]# vim conf/zoo.cfg
...
dataDir=../data				# 修改zk数据存储目录
clientPort=2181				# zk端口号
```

> Kafka 本身也有自带的 zookeeper（一般不推荐，因为大多数会用到集群的方式，所以不推荐使用内置的）



2、zookeeper 启动：

```shell
[root@client ~/zookeeper-3.4.13]# cd bin/
[root@client ~/zookeeper-3.4.13/bin]# ls
README.txt    zkCli.cmd  zkEnv.cmd  zkServer.cmd  zkTxnLogToolkit.cmd
zkCleanup.sh  zkCli.sh   zkEnv.sh   zkServer.sh   zkTxnLogToolkit.sh
[root@client ~/zookeeper-3.4.13/bin]# ./zkServer.sh start			# 启动
[root@client ~/zookeeper-3.4.13/bin]# ./zkServer.sh status			# 查看运行状态
ZooKeeper JMX enabled by default
Using config: /root/zookeeper-3.4.13/bin/../conf/zoo.cfg
Mode: standalone

[root@client ~/zookeeper-3.4.13/bin]# ps -ef |grep zookeeper
root       1805      1  4 10:04 pts/0    00:00:00 java -Dzookeeper.log.dir=. -Dzookeeper.root.logger=INFO,CONSOLE -cp /root/zookeeper-3.4.13/bin/../build/classes:/root/zookeeper-3.4.13/bin/../build/lib/*.jar:/root/zookeeper-3.4.13/bin/../lib/slf4j-log4j12-1.7.25.jar:/root/zookeeper-3.4.13/bin/../lib/slf4j-api-1.7.25.jar:/root/zookeeper-3.4.13/bin/../lib/netty-3.10.6.Final.jar:/root/zookeeper-3.4.13/bin/../lib/log4j-1.2.17.jar:/root/zookeeper-3.4.13/bin/../lib/jline-0.9.94.jar:/root/zookeeper-3.4.13/bin/../lib/audience-annotations-0.5.0.jar:/root/zookeeper-3.4.13/bin/../zookeeper-3.4.13.jar:/root/zookeeper-3.4.13/bin/../src/java/lib/*.jar:/root/zookeeper-3.4.13/bin/../conf: -Dcom.sun.management.jmxremote -Dcom.sun.management.jmxremote.local.only=false org.apache.zookeeper.server.quorum.QuorumPeerMain /root/zookeeper-3.4.13/bin/../conf/zoo.cfg
root       1851   1585  0 10:04 pts/0    00:00:00 grep --color=auto zookeeper

[root@client ~/zookeeper-3.4.13/bin]# netstat -lntp |grep 2181
tcp6       0      0 :::2181                 :::*                    LISTEN      1805/java 
```



### b. 单机安装 kafka

```shell
[root@client ~]# java -version									# 需要jdk环境
openjdk version "1.8.0_412"
OpenJDK Runtime Environment (build 1.8.0_412-b08)
OpenJDK 64-Bit Server VM (build 25.412-b08, mixed mode)

[root@client ~]# ls
anaconda-ks.cfg  kafka_2.12-2.3.0.tgz  zookeeper-3.4.13  zookeeper-3.4.13.tar.gz
[root@client ~]# tar zxf kafka_2.12-2.3.0.tgz
```

```shell
# 几个重要配置文件、二进制文件介绍
[root@client ~]# cd kafka_2.12-2.3.0
[root@client ~/kafka_2.12-2.3.0]# ls config/
...
zookeeper.properties		# 自带zookeeper的配置文件（前面说了不建议使用自带zookeeper，可忽略）
server.properties			# kafka配置文件

[root@client ~/kafka_2.12-2.3.0]# ls bin/
...
kafka-topics.sh					# 创建topic（主题）程序
kafka-console-consumer.sh		# 命令行模拟消费者消费消息数据程序
kafka-console-producer.sh		# 命令行模拟生产者生产消息数据程序
kafka-server-start.sh			# kafka启动程序
kafka-server-stop.sh			# kafka停止程序
```

```shell
[root@client ~/kafka_2.12-2.3.0]# mkdir data						# kafka数据存储目录
[root@client ~/kafka_2.12-2.3.0]# vim config/server.properties 		# 编辑kafka配置文件
broker.id=0						# 集群编号（使用集群时需要每个kafka节点区分该编号，单机模式默认即可）
log.dirs=../data						# 指定kafka数据存放目录
zookeeper.connect=localhost:2181		# 指定zk地址，kafka要将元数据信息存放到zk中
zookeeper.connection.timeout.ms=6000	# 指定zk连接超时时长

[root@client ~/kafka_2.12-2.3.0]# cd bin/
[root@client ~/kafka_2.12-2.3.0/bin]# ./kafka-server-start.sh -daemon ../config/server.properties 			  # -daemon选项表示后台运行

[root@client ~/kafka_2.12-2.3.0/bin]# ps -ef |grep kafka
[root@client ~/kafka_2.12-2.3.0/bin]# netstat -lntp |grep 9092
tcp6       0      0 :::9092                 :::*                    LISTEN      2549/java
```



### c. kafka 主题

1、使用 kafka 自带命令创建两个 Topic（主题）：test-topic、hello					（ps：存储和生产消息都是要发到相应的主题里）

```shell
[root@client ~]# cd kafka_2.12-2.3.0/bin/
# 创建主题：test-topic
[root@client bin]# ./kafka-topics.sh --create --zookeeper localhost:2181 --replication-factor 1 --partitions 3 --topic test-topic

# 创建主题：hello
[root@client bin]# ./kafka-topics.sh --create --zookeeper localhost:2181 --replication-factor 1 --partitions 2 --topic hello

# 解释：
# --create						# 创建主题topic
# --zookeeper localhost:2181	# 主题topic信息存储在zk中，需要指定zk服务的地址
# --replication-factor 1		# 主题topic信息的副本数，有多个节点时可以指定多个副本数
# --partitions 3				# 主题topic有多少个分区
# --topic test-topic			# 指定主题topic名字
```

```shell
# 查看主题topic列表，需指定zk地址
[root@client bin]# ./kafka-topics.sh --list --zookeeper localhost:2181
hello
test-topic

# 查看某个具体的主题topic消息
[root@client bin]# ./kafka-topics.sh --describe --zookeeper localhost:2181 --topic test-topic
Topic:test-topic        PartitionCount:3        ReplicationFactor:1     Configs:
        Topic: test-topic       Partition: 0    Leader: 0       Replicas: 0     Isr: 0
        Topic: test-topic       Partition: 1    Leader: 0       Replicas: 0     Isr: 0
        Topic: test-topic       Partition: 2    Leader: 0       Replicas: 0     Isr: 0
```



2、修改topic，只能增加partition个数，不能减少，且不能修改副本数

```shell
# 修改主题topic信息，增加到5个分区
[root@client bin]# ./kafka-topics.sh --alter --zookeeper localhost:2181 --topic hello --partitions 5
Adding partitions succeeded!

# 修改后再查看，增加到了5个分区
[root@client bin]# ./kafka-topics.sh --describe --zookeeper localhost:2181 --topic hello
OpenJDK 64-Bit Server VM warning: If the number of processors is expected to increase from one, then you should configure the number of parallel GC threads appropriately using -XX:ParallelGCThreads=N
Topic:hello     PartitionCount:5        ReplicationFactor:1     Configs:
        Topic: hello    Partition: 0    Leader: 0       Replicas: 0     Isr: 0
        Topic: hello    Partition: 1    Leader: 0       Replicas: 0     Isr: 0
        Topic: hello    Partition: 2    Leader: 0       Replicas: 0     Isr: 0
        Topic: hello    Partition: 3    Leader: 0       Replicas: 0     Isr: 0
        Topic: hello    Partition: 4    Leader: 0       Replicas: 0     Isr: 0
```



3、删除主题

```shell
# 删除主题hello，出现报错：提示被“标记为待删除”
[root@client bin]# ./kafka-topics.sh --delete --zookeeper localhost:2181 --topic hello
Topic hello is marked for deletion.
Note: This will have no impact if delete.topic.enable is not set to true.

# 需要在配置文件中添加启用删除主题功能
[root@client bin]# vim ../config/server.properties
delete.topic.enable=true					# 新增

# 重启kafka
[root@client bin]# ./kafka-server-stop.sh
[root@client bin]# ./kafka-server-start.sh -daemon ../config/server.properties

# 再次删除
[root@client bin]# ./kafka-topics.sh --delete --zookeeper localhost:2181 --topic hello
Error while executing topic command : Topics in [] does not exist
ERROR java.lang.IllegalArgumentException: Topics in [] does not exist
at ... TopicCommand$.kafka$admin$TopicCommand$$ensureTopicExists(TopicCommand.scala:435)
at kafka.admin.TopicCommand$ZookeeperTopicService.deleteTopic(TopicCommand.scala:396)
at kafka.admin.TopicCommand$.main(TopicCommand.scala:68)
at kafka.admin.TopicCommand.main(TopicCommand.scala)
 (kafka.admin.TopicCommand$)
 
# 删除后再查看主题topic列表
[root@client bin]# ./kafka-topics.sh --list --zookeeper localhost:2181
test-topic
```



### d. 生产和消费信息的测试

分别开启两个终端，一个模拟生产者、一个模拟消费者



1、使用 kafka 自带生产者命令生产消息

```shell
[root@client ~]# cd kafka_2.12-2.3.0/bin/
# 生产者生产消息（可多开窗口，模拟生产者）
# 生产者生产消息是往 topic 里发送消息的，需要指明 kafka 地址和topci名称
# 先成为阻塞状态，后续手动输入消息，就是生产消息，生产下面3条消息

[root@client /bin]# ./kafka-console-producer.sh --broker-list localhost:9092 --topic test-topic
>test1
>test2
>test3
```



2、使用 kafka 自带消费者命令消费消息

```shell
[root@client ~]# cd kafka_2.12-2.3.0/bin/
# 消费者消费消息（可多开窗口，模拟消费者）
# 消费者消费消息，也是从指定topic里取出的，也需要指明 kafka 地址和 topic 名称
# 加 --from-beginning 是从头开始接收，不加就从当前状态开始接收

[root@client ~/kafka_2.12-2.3.0/bin]# ./kafka-console-consumer.sh --bootstrap-server localhost:9092 --topic test-topic --from-beginning
test1
test2
test3
```



3、查看 kafka 存放的消息在不同分区

```shell
# 消息数据存放在 kafka 的data目录，有几个分区就分布存储在各个分区
[root@client ~]# ls kafka_2.12-2.3.0/data/
__consumer_offsets-1  __consumer_offsets-2  __consumer_offsets-3
...
test-topic-0		  test-topic-1			test-topic-2		# 已创建的主题，有3个分区

[root@client ~]# ls kafka_2.12-2.3.0/data/test-topic-*
kafka_2.12-2.3.0/data/test-topic-0:
00000000000000000000.index  00000000000000000000.log  00000000000000000000.timeindex  leader-epoch-checkpoint

kafka_2.12-2.3.0/data/test-topic-1:
00000000000000000000.index  00000000000000000000.log  00000000000000000000.timeindex  leader-epoch-checkpoint

kafka_2.12-2.3.0/data/test-topic-2:
00000000000000000000.index  00000000000000000000.log  00000000000000000000.timeindex  leader-epoch-checkpoint

[root@client ~]# cat kafka_2.12-2.3.0/data/test-topic-0/00000000000000000000.log 
=с��MfX��MfX���������������
test2
[root@client ~]# cat kafka_2.12-2.3.0/data/test-topic-1/00000000000000000000.log 
=�J��Mf`��Mf`���������������
test3
[root@client ~]# cat kafka_2.12-2.3.0/data/test-topic-2/00000000000000000000.log 
=(      )�MfT�MfT��������������
test1
```



4、查看 kafka 中相关元数据信息存放在 zookeeper 中

```shell
[root@client ~]# cd zookeeper-3.4.13/bin/				# 进入zk的二进制程序目录 
[root@client ~/zookeeper-3.4.13/bin]# ./zkCli.sh		# 使用zk客户端命令登录zk
Connecting to localhost:2181
...
Welcome to ZooKeeper!
JLine support is enabled

[zk: localhost:2181(CONNECTED) 0] ls /					# 查看 / 节点下有哪些数据
[cluster, controller_epoch, controller, brokers, zookeeper, admin, isr_change_notification, consumers, log_dir_event_notification, latest_producer_id_block, config]
[zk: localhost:2181(CONNECTED) 1] ls /brokers			# 查看brokers下的数据
[ids, topics, seqid]
[zk: localhost:2181(CONNECTED) 2] ls /brokers/ids		# 查看当前brokers的节点编号
[0]
[zk: localhost:2181(CONNECTED) 3] ls /brokers/topics	# 查看主题topic的名称
[test-topic, __consumer_offsets]
[zk: localhost:2181(CONNECTED) 4] ls /brokers/topics/test-topic	  # 查看主题下的分区
[partitions]
[zk: localhost:2181(CONNECTED) 5] get /brokers/topics/test-topic  # 查看主题topic下的相关信息
{"version":1,"partitions":{"2":[0],"1":[0],"0":[0]}}			  # 可看到有3个分区：0 1 2
cZxid = 0x20
ctime = Tue Nov 04 10:55:28 CST 2025
mZxid = 0x20
mtime = Tue Nov 04 10:55:28 CST 2025
pZxid = 0x21
cversion = 1
dataVersion = 0
aclVersion = 0
ephemeralOwner = 0x0
dataLength = 52
numChildren = 1
[zk: localhost:2181(CONNECTED) 6] ls /brokers/topics/test-topic/partitions
[0, 1, 2]
```



## 2. 原生方式集群部署

准备工作，服务器规划：

192.168.10.90	zk1（2181）	kafka1（9092）

192.168.10.91	zk2（2181）	kafka2（9092）

192.168.10.92	zk3（2181）	kafka3（9092）



### a. zookeeper 安装与启动

192.168.10.90:2181、192.168.10.91:2181、192.168.10.92:2181 三台服务器各自操作如下==（只需要修改 myid ）==



1、搭建 zookeeper 

```shell
[root@k1 ~]# yum -y install java-1.8.0-openjdk				# 需要jdk环境
[root@k1 ~]# java -version
openjdk version "1.8.0_412"
OpenJDK Runtime Environment (build 1.8.0_412-b08)
OpenJDK 64-Bit Server VM (build 25.412-b08, mixed mode)

[root@k1 ~]# ls
anaconda-ks.cfg  zookeeper-3.4.13.tar.gz
[root@k1 ~]# tar zxf zookeeper-3.4.13.tar.gz 
[root@k1 ~]# cd zookeeper-3.4.13
[root@k1 ~/zookeeper-3.4.13]# mkdir data					# 创建data目录存放数据
[root@k1 ~/zookeeper-3.4.13]# cp conf/zoo_sample.cfg conf/zoo.cfg
```

```shell
[root@k1 ~/zookeeper-3.4.13]# vim conf/zoo.cfg
...
dataDir=../data					  # 修改zk数据存储目录
clientPort=2181					  # zk端口号
server.1=192.168.10.90:2888:3888 # 指定多台zk服务器，2888指的是leader通信端口、3888指的是选举端口
server.2=192.168.10.91:2888:3888
server.3=192.168.10.92:2888:3888
# 指定多台zk服务器格式：
# server是固定格式，1或2或3：是多个zk时候各个zk的编号，随意指定的3个编号
# 要想分清哪个对应哪个编号，会专门在各自节点数据存储目录添加一个myid文件，将对应数字编号写入myid文件即可

# 分配编号（对应，10.91编号为2、 10.92编号为3）
[root@k1 ~/zookeeper-3.4.13]# echo 1 > ./data/myid
[root@k1 ~/zookeeper-3.4.13]# cat ./data/myid 
1
```



2、zookeeper 启动（分别启动三台）：

```shell
# 记得防火墙要开放2181、2888、3888端口（或直接关闭防火墙）
[root@k1 ~/zookeeper-3.4.13]# cd bin/
[root@k1 ~/zookeeper-3.4.13/bin]# ls
README.txt    zkCli.cmd  zkEnv.cmd  zkServer.cmd  zkTxnLogToolkit.cmd
zkCleanup.sh  zkCli.sh   zkEnv.sh   zkServer.sh   zkTxnLogToolkit.sh
[root@k1 ~/zookeeper-3.4.13/bin]# ./zkServer.sh start			# 启动
[root@k1 ~/zookeeper-3.4.13/bin]# ./zkServer.sh status			# 查看运行状态
ZooKeeper JMX enabled by default
Using config: /root/zookeeper-3.4.13/bin/../conf/zoo.cfg
Mode: leader													# 其他两台为follower

[root@k1 ~/zookeeper-3.4.13/bin]# netstat -lntp |grep 2181
tcp6       0      0 :::2181                 :::*                    LISTEN      1805/java 
```



### b. 集群安装 kafka

192.168.10.90:9092、192.168.10.91:9092、192.168.10.92:9092 三台服务器各自操作如下==（需要修改 broker.id、listeners 即可）==

```shell
[root@k1 ~]# java -version									# 需要jdk环境
openjdk version "1.8.0_412"
OpenJDK Runtime Environment (build 1.8.0_412-b08)
OpenJDK 64-Bit Server VM (build 25.412-b08, mixed mode)

[root@k1 ~]# ls
anaconda-ks.cfg  kafka_2.12-2.3.0.tgz  zookeeper-3.4.13  zookeeper-3.4.13.tar.gz
[root@k1 ~]# tar zxf kafka_2.12-2.3.0.tgz
```

```shell
# 几个重要配置文件、二进制文件介绍
[root@k1 ~]# cd kafka_2.12-2.3.0
[root@k1 ~/kafka_2.12-2.3.0]# ls config/
...
zookeeper.properties		# 自带zookeeper的配置文件（前面说了不建议使用自带zookeeper，可忽略）
server.properties			# kafka配置文件

[root@k1 ~/kafka_2.12-2.3.0]# ls bin/
...
kafka-topics.sh					# 创建topic（主题）程序
kafka-console-consumer.sh		# 命令行模拟消费者消费消息数据程序
kafka-console-producer.sh		# 命令行模拟生产者生产消息数据程序
kafka-server-start.sh			# kafka启动程序
kafka-server-stop.sh			# kafka停止程序
```

```shell
[root@k1 ~/kafka_2.12-2.3.0]# mkdir data						# kafka数据存储目录
[root@k1 ~/kafka_2.12-2.3.0]# vim config/server.properties 		# 编辑kafka配置文件
broker.id=1										# 集群编号（各自节点的id号），必须唯一值
listeners=PLAINTEXT://192.168.10.90:9092		# 指定本机各自节点的地址和端口
log.dirs=../data								# 指定kafka数据存放目录
zookeeper.connect=192.168.10.90:2181,192.168.10.91:2181,192.168.10.92:2181  # 指定zk地址
zookeeper.connection.timeout.ms=600000			# 指定zk连接超时时长
delete.topic.enable=true						# 开启删除topic功能

[root@k1 ~/kafka_2.12-2.3.0]# cd bin/
[root@k1 ~/kafka_2.12-2.3.0/bin]# ./kafka-server-start.sh -daemon ../config/server.properties 					  # -daemon选项表示后台运行

[root@k1 ~/kafka_2.12-2.3.0/bin]# ps -ef |grep kafka
[root@k1 ~/kafka_2.12-2.3.0/bin]# netstat -lntp |grep 9092
tcp6       0      0 :::9092                 :::*                    LISTEN      2549/java
```



### c. kafka 主题

1、使用 kafka 自带命令创建两个 Topic（主题）：test-topic、hello （ps：存储和生产消息都是要发到相应的主题里）

```shell
[root@k1 ~]# cd kafka_2.12-2.3.0/bin/

# 创建主题：test-topic
[root@k1 bin]# ./kafka-topics.sh --create --zookeeper 192.168.10.90:2181,192.168.10.91:2181,192.168.10.92:2181 --replication-factor 3 --partitions 3 --topic test-topic

# 创建主题：hello
[root@k1 bin]# ./kafka-topics.sh --create --zookeeper 192.168.10.90:2181,192.168.10.91:2181,192.168.10.92:2181 --replication-factor 3 --partitions 2 --topic hello

# 解释：
# --create						# 创建主题topic
# --zookeeper localhost:2181	# 主题topic信息存储在zk中，需要指定zk服务的地址
# --replication-factor 3		# 主题topic信息的副本数，有多个节点时可以指定多个副本数
# --partitions 3				# 主题topic有多少个分区
# --topic test-topic			# 指定主题topic名字
```

```shell
# 查看主题topic列表，需指定zk地址
[root@k1 bin]# ./kafka-topics.sh --list --zookeeper 192.168.10.90:2181,192.168.10.91:2181,192.168.10.92:2181
hello
test-topic

# 查看某个具体的主题topic消息
[root@k1 bin]# ./kafka-topics.sh --describe --zookeeper 192.168.10.90:2181,192.168.10.91:2181,192.168.10.92:2181 --topic test-topic
Topic:test-topic        PartitionCount:3        ReplicationFactor:3     Configs:
        Topic: test-topic       Partition: 0    Leader: 3       Replicas: 3,1,2 Isr: 3,1,2
        Topic: test-topic       Partition: 1    Leader: 1       Replicas: 1,2,3 Isr: 1,2,3
        Topic: test-topic       Partition: 2    Leader: 2       Replicas: 2,3,1 Isr: 2,3,1
```



2、修改topic，只能增加partition个数，不能减少，且不能修改副本数

```shell
# 修改主题topic信息，增加到5个分区
[root@k1 bin]# ./kafka-topics.sh --alter --zookeeper 192.168.10.90:2181,192.168.10.91:2181,192.168.10.92:2181 --topic hello --partitions 5
Adding partitions succeeded!

# 修改后再查看，增加到了5个分区
[root@k1 bin]# ./kafka-topics.sh --describe --zookeeper 192.168.10.90:2181,192.168.10.91:2181,192.168.10.92:2181 --topic hello
Topic:hello     PartitionCount:5        ReplicationFactor:3     Configs:
        Topic: hello    Partition: 0    Leader: 1       Replicas: 1,2,3 Isr: 1,2,3
        Topic: hello    Partition: 1    Leader: 2       Replicas: 2,3,1 Isr: 2,3,1
        Topic: hello    Partition: 2    Leader: 3       Replicas: 3,1,2 Isr: 3,1,2
        Topic: hello    Partition: 3    Leader: 1       Replicas: 1,3,2 Isr: 1,3,2
        Topic: hello    Partition: 4    Leader: 2       Replicas: 2,1,3 Isr: 2,1,3
```



3、删除主题

```shell
[root@k1 bin]# ./kafka-topics.sh --delete --zookeeper 192.168.10.90:2181,192.168.10.91:2181,192.168.10.92:2181 --topic hello
Topic hello is marked for deletion.
Note: This will have no impact if delete.topic.enable is not set to true.
 
# 删除后再查看主题topic列表
[root@k1 bin]# ./kafka-topics.sh --list --zookeeper 192.168.10.90:2181,192.168.10.91:2181,192.168.10.92:2181
test-topic
```



### d. 生产和消费信息的测试

分别在两个实例中开启终端，一个模拟生产者、一个模拟消费者



1、使用 kafka 自带生产者命令生产消息

```shell
[root@k1 ~]# cd kafka_2.12-2.3.0/bin/
# 生产者生产消息（可多开窗口，模拟生产者）
# 生产者生产消息是往 topic 里发送消息的，需要指明 kafka 地址和topci名称
# 先成为阻塞状态，后续手动输入消息，就是生产消息，生产下面3条消息

[root@k1 /bin]# ./kafka-console-producer.sh --broker-list 192.168.10.90:9092,192.168.10.91:9092,192.168.10.92:9092 --topic test-topic
>test1
>test2
>test3
```



2、使用 kafka 自带消费者命令消费消息

```shell
[root@k1 ~]# cd kafka_2.12-2.3.0/bin/
# 消费者消费消息（可多开窗口，模拟消费者）
# 消费者消费消息，也是从指定topic里取出的，也需要指明 kafka 地址和 topic 名称
# 加 --from-beginning 是从头开始接收，不加就从当前状态开始接收

[root@client ~/kafka_2.12-2.3.0/bin]# ./kafka-console-consumer.sh --bootstrap-server 192.168.10.90:9092,192.168.10.91:9092,192.168.10.92:9092 --topic test-topic --from-beginning
test1
test2
test3
```



3、查看 kafka 存放的消息在不同分区

```shell
# 消息数据存放在 kafka 的data目录，有几个分区就分布存储在各个分区
[root@k1 ~]# ls kafka_2.12-2.3.0/data/
__consumer_offsets-1  __consumer_offsets-2  __consumer_offsets-3
...
test-topic-0		  test-topic-1			test-topic-2		# 已创建的主题，有3个分区

[root@k1 ~]# ls kafka_2.12-2.3.0/data/test-topic-*
[root@k1 ~]# cat kafka_2.12-2.3.0/data/test-topic-0/00000000000000000000.log 
[root@k1 ~]# cat kafka_2.12-2.3.0/data/test-topic-1/00000000000000000000.log 
[root@k1 ~]# cat kafka_2.12-2.3.0/data/test-topic-2/00000000000000000000.log 
```



4、查看 kafka 中相关元数据信息存放在 zookeeper 中

```shell
[root@k1 ~]# cd zookeeper-3.4.13/bin/				# 进入zk的二进制程序目录 
[root@k1 ~/zookeeper-3.4.13/bin]# ./zkCli.sh		# 使用zk客户端命令登录zk
Connecting to localhost:2181
...
Welcome to ZooKeeper!
JLine support is enabled
[zk: localhost:2181(CONNECTED) 0] ls /				  # 查看 / 节点下有哪些数据
[cluster, controller_epoch, controller, brokers, zookeeper, admin, isr_change_notification, consumers, log_dir_event_notification, latest_producer_id_block, config]
[zk: localhost:2181(CONNECTED) 1] ls /brokers		  # 查看brokers下的数据
[ids, topics, seqid]
[zk: localhost:2181(CONNECTED) 2] ls /brokers/ids	  # 查看当前brokers的节点编号，有3个broker
[1, 2, 3]
[zk: localhost:2181(CONNECTED) 3] ls /brokers/topics  # 查看主题topic的名称
[test-topic, __consumer_offsets]
[zk: localhost:2181(CONNECTED) 4] ls /brokers/topics/test-topic	  # 查看主题下的分区
[partitions]
[zk: localhost:2181(CONNECTED) 5] get /brokers/topics/test-topic  # 查看主题topic下的相关信息
{"version":1,"partitions":{"2":[2,3,1],"1":[1,2,3],"0":[3,1,2]}}  # 可看到有3分区、3节点
cZxid = 0x100000040
ctime = Tue Nov 04 16:17:40 CST 2025
mZxid = 0x100000040
mtime = Tue Nov 04 16:17:40 CST 2025
pZxid = 0x100000042
cversion = 1
dataVersion = 0
aclVersion = 0
ephemeralOwner = 0x0
dataLength = 64
numChildren = 1
[zk: localhost:2181(CONNECTED) 6] ls /brokers/topics/test-topic/partitions
[0, 1, 2]
```



## 3. Docker方式单机部署

适合学习、测试、小规模内部服务

目录：

```bash
mkdir -p /service/kafka-zk
cd /service/kafka-zk
mkdir -p zk_data kafka_log
```



`docker-compose.yml`：

```yaml
services:
  zookeeper:
    image: wurstmeister/zookeeper
    container_name: zookeeper
    environment:
      TZ: Asia/Shanghai
    ports:
      - "2181:2181"
    volumes:
      - ./zk_data:/opt/zookeeper-3.4.13/data
      - /usr/share/zoneinfo/Asia/Shanghai:/etc/localtime:ro
    restart: always

  kafka:
    image: wurstmeister/kafka
    container_name: kafka
    depends_on:
      - zookeeper
    ports:
      - "9092:9092"
    environment:
      KAFKA_BROKER_ID: 1
      KAFKA_ZOOKEEPER_CONNECT: zookeeper:2181
      KAFKA_LISTENERS: PLAINTEXT://:9092
      KAFKA_ADVERTISED_LISTENERS: PLAINTEXT://192.168.2.168:9092
      KAFKA_LOG_DIRS: /kafka/logs
      KAFKA_HEAP_OPTS: "-Xms512m -Xmx512m"
      KAFKA_AUTO_CREATE_TOPICS_ENABLE: "false"
      KAFKA_DELETE_TOPIC_ENABLE: "true"
      TZ: Asia/Shanghai
    volumes:
      - ./kafka_log:/kafka/logs
      - /usr/share/zoneinfo/Asia/Shanghai:/etc/localtime:ro
    restart: always
```

启动：

```bash
docker compose up -d
docker compose ps
```

创建 Topic：

```bash
docker exec -it kafka /opt/kafka/bin/kafka-topics.sh \
  --bootstrap-server 192.168.2.168:9092 \
  --create \
  --topic test-topic \
  --partitions 3 \
  --replication-factor 1
```

生产消息：

```bash
# 新开终端 1：启动消费者
docker exec -it kafka /opt/kafka/bin/kafka-console-producer.sh \
  --bootstrap-server 192.168.2.168:9092 \
  --topic test-topic
```

消费消息：

```bash
# 新开终端 2：启动生产者
docker exec -it kafka /opt/kafka/bin/kafka-console-consumer.sh \
  --bootstrap-server 192.168.2.168:9092 \
  --topic test-topic \
  --from-beginning
```

然后在生产者窗口里直接输入消息（每输入一行按一次回车），消费者窗口就应该能看到消息



说明：

- `192.168.2.168` 改成宿主机 IP
- 单机只有 1 个 Broker，所以 `replication-factor` 只能是 `1`
- `KAFKA_ADVERTISED_LISTENERS` 必须写客户端能访问的地址



## 4. Docker三节点方式集群部署

### a. 基本部署方案

各开三个 Zookeeper、Kafka 容器（Zookeeper一般不需要暴漏端口，仅Kafka连接）

~~~bash
cd /opt/zk_kafka
mkdir -p zk_data/{1,2,3} kafka_log/{1,2,3}
~~~

~~~yaml
[root@localhost /opt/zk_kafka]# cat docker-compose.yaml 
services:
  zookeeper1:
    image: zookeeper:3.8
    container_name: zookeeper-1
    hostname: zookeeper-1
    environment:
      ZOO_MY_ID: 1
      ZOO_SERVERS: server.1=zookeeper-1:2888:3888;2181 server.2=zookeeper-2:2888:3888;2181 server.3=zookeeper-3:2888:3888;2181
      TZ: Asia/Shanghai
    volumes:
      - ./zk_data/1:/data
    networks:
      - kafka_cluster
    restart: always

  zookeeper2:
    image: zookeeper:3.8
    container_name: zookeeper-2
    hostname: zookeeper-2
    environment:
      ZOO_MY_ID: 2
      ZOO_SERVERS: server.1=zookeeper-1:2888:3888;2181 server.2=zookeeper-2:2888:3888;2181 server.3=zookeeper-3:2888:3888;2181
      TZ: Asia/Shanghai
    volumes:
      - ./zk_data/2:/data
    networks:
      - kafka_cluster
    restart: always

  zookeeper3:
    image: zookeeper:3.8
    container_name: zookeeper-3
    hostname: zookeeper-3
    environment:
      ZOO_MY_ID: 3
      ZOO_SERVERS: server.1=zookeeper-1:2888:3888;2181 server.2=zookeeper-2:2888:3888;2181 server.3=zookeeper-3:2888:3888;2181
      TZ: Asia/Shanghai
    volumes:
      - ./zk_data/3:/data
    networks:
      - kafka_cluster
    restart: always

  kafka1:
    image: wurstmeister/kafka
    container_name: kafka-1
    hostname: kafka-1
    depends_on:
      - zookeeper1
      - zookeeper2
      - zookeeper3
    ports:
      - "9092:9092"
    environment:
      KAFKA_BROKER_ID: 1
      KAFKA_ZOOKEEPER_CONNECT: zookeeper-1:2181,zookeeper-2:2181,zookeeper-3:2181
      
      # Kafka 在容器里监听什么地址
      KAFKA_LISTENERS: PLAINTEXT://:9092
      
      # Kafka 告诉客户端该连什么地址
      KAFKA_ADVERTISED_LISTENERS: PLAINTEXT://kafka-1:9092
      
      # 用什么网络协议（PLAINTEXT：明文，不加密。生产一般用SASL_SSL或SSL）
      KAFKA_INTER_BROKER_LISTENER_NAME: PLAINTEXT
      
      KAFKA_LOG_DIRS: /kafka/logs
      
      # 每个新建的Topic默认在几个Broker上存备份（3表示存3份，能坏2台不丢数据）
      KAFKA_DEFAULT_REPLICATION_FACTOR: 3
      
      # 消费者进度记录存几份备份（3表示存3份，防止进度丢失导致重复消费）
      KAFKA_OFFSETS_TOPIC_REPLICATION_FACTOR: 3
      
      # 事务状态记录存几份备份（3表示存3份，保证事务一致性不丢失）
      KAFKA_TRANSACTION_STATE_LOG_REPLICATION_FACTOR: 3
      
      # 事务写入时至少要2个副本同步完成才算成功（坏1台还能继续干活）
      KAFKA_TRANSACTION_STATE_LOG_MIN_ISR: 2
      
      # 普通消息写入时至少要2个副本同步完成才算成功（坏1台也不丢数据）
      KAFKA_MIN_INSYNC_REPLICAS: 2
      
      KAFKA_AUTO_CREATE_TOPICS_ENABLE: "false"
      KAFKA_DELETE_TOPIC_ENABLE: "true"
      KAFKA_HEAP_OPTS: "-Xms1g -Xmx1g"
      TZ: Asia/Shanghai
    volumes:
      - ./kafka_log/1:/kafka/logs
    networks:
      - kafka_cluster
    restart: always

  kafka2:
    image: wurstmeister/kafka
    container_name: kafka-2
    hostname: kafka-2
    depends_on:
      - zookeeper1
      - zookeeper2
      - zookeeper3
    ports:
      - "9093:9092"
    environment:
      KAFKA_BROKER_ID: 2
      KAFKA_ZOOKEEPER_CONNECT: zookeeper-1:2181,zookeeper-2:2181,zookeeper-3:2181
      KAFKA_LISTENERS: PLAINTEXT://:9092
      KAFKA_ADVERTISED_LISTENERS: PLAINTEXT://kafka-2:9092
      KAFKA_INTER_BROKER_LISTENER_NAME: PLAINTEXT
      KAFKA_LOG_DIRS: /kafka/logs
      KAFKA_DEFAULT_REPLICATION_FACTOR: 3
      KAFKA_OFFSETS_TOPIC_REPLICATION_FACTOR: 3
      KAFKA_TRANSACTION_STATE_LOG_REPLICATION_FACTOR: 3
      KAFKA_TRANSACTION_STATE_LOG_MIN_ISR: 2
      KAFKA_MIN_INSYNC_REPLICAS: 2
      KAFKA_AUTO_CREATE_TOPICS_ENABLE: "false"
      KAFKA_DELETE_TOPIC_ENABLE: "true"
      KAFKA_HEAP_OPTS: "-Xms1g -Xmx1g"
      TZ: Asia/Shanghai
    volumes:
      - ./kafka_log/2:/kafka/logs
    networks:
      - kafka_cluster
    restart: always

  kafka3:
    image: wurstmeister/kafka
    container_name: kafka-3
    hostname: kafka-3
    depends_on:
      - zookeeper1
      - zookeeper2
      - zookeeper3
    ports:
      - "9094:9092"
    environment:
      KAFKA_BROKER_ID: 3
      KAFKA_ZOOKEEPER_CONNECT: zookeeper-1:2181,zookeeper-2:2181,zookeeper-3:2181
      KAFKA_LISTENERS: PLAINTEXT://:9092
      KAFKA_ADVERTISED_LISTENERS: PLAINTEXT://kafka-3:9092
      KAFKA_INTER_BROKER_LISTENER_NAME: PLAINTEXT
      KAFKA_LOG_DIRS: /kafka/logs
      KAFKA_DEFAULT_REPLICATION_FACTOR: 3
      KAFKA_OFFSETS_TOPIC_REPLICATION_FACTOR: 3
      KAFKA_TRANSACTION_STATE_LOG_REPLICATION_FACTOR: 3
      KAFKA_TRANSACTION_STATE_LOG_MIN_ISR: 2
      KAFKA_MIN_INSYNC_REPLICAS: 2
      KAFKA_AUTO_CREATE_TOPICS_ENABLE: "false"
      KAFKA_DELETE_TOPIC_ENABLE: "true"
      KAFKA_HEAP_OPTS: "-Xms1g -Xmx1g"
      TZ: Asia/Shanghai
    volumes:
      - ./kafka_log/3:/kafka/logs
    networks:
      - kafka_cluster
    restart: always

networks:
  kafka_cluster:
    driver: bridge
~~~

~~~bash
docker compose up -d
docker compose ps
~~~

~~~bash
# 验证 ZooKeeper 集群
[root@localhost /opt/zk_kafka]# docker exec -it zookeeper-1 zkServer.sh status
ZooKeeper JMX enabled by default
Using config: /conf/zoo.cfg
Client port found: 2181. Client address: localhost. Client SSL: false.
Mode: follower

[root@localhost /opt/zk_kafka]# docker exec -it zookeeper-2 zkServer.sh status
ZooKeeper JMX enabled by default
Using config: /conf/zoo.cfg
Client port found: 2181. Client address: localhost. Client SSL: false.
Mode: follower

[root@localhost /opt/zk_kafka]# docker exec -it zookeeper-3 zkServer.sh status
ZooKeeper JMX enabled by default
Using config: /conf/zoo.cfg
Client port found: 2181. Client address: localhost. Client SSL: false.
Mode: leader

# 验证 Kafka 是否已经往 ZooKeeper 写了 broker 元数据
# 查看有没有返回3节点[1, 2, 3]
[root@localhost /opt/zk_kafka]# docker exec -it zookeeper-1 zkCli.sh -server localhost:2181 ls /brokers/ids
~~~



### b. 执行常见任务

生产 和 消费 信息的测试

~~~bash
# 1、创建 3 副本 Topic
docker exec -it kafka-1 kafka-topics.sh --create \
  --topic test-topic \
  --partitions 3 \
  --replication-factor 3 \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092
~~~

~~~bash
# 2、查看所有 Topic
docker exec -it kafka-1 kafka-topics.sh --list \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092
~~~

~~~bash
# 3、查看 Topic 详情
docker exec -it kafka-1 kafka-topics.sh --describe \
  --topic test-topic \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092
~~~

~~~bash
# 4、生产消息（交互模式）
docker exec -it kafka-1 kafka-console-producer.sh \
  --topic test-topic \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092
~~~

~~~bash
# 5、消费消息
docker exec -it kafka-1 kafka-console-consumer.sh \
  --topic test-topic \
  --from-beginning \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092
~~~

~~~bash
# 6、消费消息（指定消费者组）
docker exec -it kafka-1 kafka-console-consumer.sh \
  --topic test-topic \
  --group my-group \
  --from-beginning \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092
~~~

~~~bash
# 7、查看消费者组列表
docker exec -it kafka-1 kafka-consumer-groups.sh --list \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092
~~~

~~~bash
# 8、查看指定消费者组消费进度
docker exec -it kafka-1 kafka-consumer-groups.sh --describe \
  --group my-group \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092
~~~



### c. 双监听方案

**容器内可访问 + 宿主机内网服务可访问 **的方案

`INTERNAL`：给 Docker 网络里的容器互相访问；

`EXTERNAL`：给宿主机上的服务、局域网内其他机器访问（用 **内网 IP** 就行，不需要公网 IP）；

~~~yaml
# 修改已有的 docker-compose.yaml 文件
kafka1:
  ports:
    - "19092:19092"
  environment:
    KAFKA_BROKER_ID: 1
    KAFKA_ZOOKEEPER_CONNECT: zookeeper-1:2181,zookeeper-2:2181,zookeeper-3:2181
    KAFKA_LISTENERS: INTERNAL://0.0.0.0:9092,EXTERNAL://0.0.0.0:19092
    KAFKA_ADVERTISED_LISTENERS: INTERNAL://kafka-1:9092,EXTERNAL://192.168.2.168:19092
    KAFKA_LISTENER_SECURITY_PROTOCOL_MAP: INTERNAL:PLAINTEXT,EXTERNAL:PLAINTEXT
    KAFKA_INTER_BROKER_LISTENER_NAME: INTERNAL
  	...

kafka2:
  ports:
    - "29092:29092"
  environment:
    KAFKA_BROKER_ID: 2
    KAFKA_ZOOKEEPER_CONNECT: zookeeper-1:2181,zookeeper-2:2181,zookeeper-3:2181
    KAFKA_LISTENERS: INTERNAL://0.0.0.0:9092,EXTERNAL://0.0.0.0:29092
    KAFKA_ADVERTISED_LISTENERS: INTERNAL://kafka-2:9092,EXTERNAL://192.168.2.168:29092
    KAFKA_LISTENER_SECURITY_PROTOCOL_MAP: INTERNAL:PLAINTEXT,EXTERNAL:PLAINTEXT
    KAFKA_INTER_BROKER_LISTENER_NAME: INTERNAL
  	...
  	
kafka3:
  ports:
    - "39092:39092"
  environment:
    KAFKA_BROKER_ID: 3
    KAFKA_ZOOKEEPER_CONNECT: zookeeper-1:2181,zookeeper-2:2181,zookeeper-3:2181
    KAFKA_LISTENERS: INTERNAL://0.0.0.0:9092,EXTERNAL://0.0.0.0:39092
    KAFKA_ADVERTISED_LISTENERS: INTERNAL://kafka-3:9092,EXTERNAL://192.168.2.168:39092
    KAFKA_LISTENER_SECURITY_PROTOCOL_MAP: INTERNAL:PLAINTEXT,EXTERNAL:PLAINTEXT
    KAFKA_INTER_BROKER_LISTENER_NAME: INTERNAL
    ...
~~~

~~~
容器间访问：用 kafka-1:9092、kafka-2:9092、kafka-3:9092
宿主机上的服务访问：用 192.168.2.168:19092、192.168.2.168:29092、192.168.2.168:39092
~~~



参数解释

~~~bash
# Kafka 去连这 3 个 ZooKeeper。用它们保存 Kafka 元数据
KAFKA_ZOOKEEPER_CONNECT: zookeeper-1:2181,zookeeper-2:2181,zookeeper-3:2181

# 容器内监听 9092 给集群内部通信。监听 19092 给外部访问
# 告知 Kafka 实际监听哪些地址和端口
KAFKA_LISTENERS: INTERNAL://0.0.0.0:9092,EXTERNAL://0.0.0.0:19092

# Kafka 对容器内部客户端公布 kafka-1:9092。对外部客户端公布 192.168.2.168:19092
# Kafka 告诉客户端该连哪些地址和端口
KAFKA_ADVERTISED_LISTENERS: INTERNAL://kafka-1:9092,EXTERNAL://192.168.2.168:19092

# 两个监听器都走明文协议
KAFKA_LISTENER_SECURITY_PROTOCOL_MAP: INTERNAL:PLAINTEXT,EXTERNAL:PLAINTEXT
# 常见协议
#- PLAINTEXT：明文，不加密
#- SSL：SSL 加密
#- SASL_PLAINTEXT：认证但不加密
#- SASL_SSL：既认证又加密
# 现在用的是内网测试/内部集群，PLAINTEXT。如果以后上生产，可能要换成 SASL_SSL 或 SSL

# Broker 之间互相通信时，走 INTERNAL 这个监听器（Broker 之间互相通信时，走 INTERNAL 这个监听器）
KAFKA_INTER_BROKER_LISTENER_NAME: INTERNAL
~~~



# 5、新版 Kafka：KRaft 模式部署

Kafka 4.x 不再使用 ZooKeeper，而是使用 KRaft



KRaft 架构：

```text
Producer / Consumer -> Kafka Broker -> Kafka Controller Quorum
```

简单理解：

```text
ZooKeeper 以前负责的元数据管理
现在由 Kafka Controller 自己负责
```



## 1. KRaft 单机部署

适合学习和测试

目录：

```bash
mkdir -p /opt/kafka-kraft-single
cd /opt/kafka-kraft-single
mkdir -p kafka_data
chown -R 1000:1000 kafka_data
```

生成 Kafka KRaft 集群 ID（CLUSTER_ID）：

~~~bash
docker run --rm apache/kafka:4.3.1 /opt/kafka/bin/kafka-storage.sh random-uuid
~~~



`docker-compose.yml`：

```yaml
services:
  kafka:
    image: apache/kafka:4.3.1
    container_name: kafka
    hostname: kafka
    ports:
      - 9092:9092
    environment:
      KAFKA_NODE_ID: 1
      
      # 这个节点同时是 broker 和 controller（broker：处理消息读写，controller：管理集群元数据）
      KAFKA_PROCESS_ROLES: broker,controller
      
      # 控制器投票节点列表，格式是 id@host:port
      KAFKA_CONTROLLER_QUORUM_VOTERS: 1@kafka:9093
      
      # 实际监听的地址和端口
      KAFKA_LISTENERS: PLAINTEXT://:9092,CONTROLLER://:9093
      
      # 告诉客户端该连什么地址
      KAFKA_ADVERTISED_LISTENERS: PLAINTEXT://192.168.2.168:9092
      
      # 监听器名称对应什么协议（PLAINTEXT为文本协议）
      KAFKA_LISTENER_SECURITY_PROTOCOL_MAP: PLAINTEXT:PLAINTEXT,CONTROLLER:PLAINTEXT
      
      # 哪个 listener 负责 controller 通信
      KAFKA_CONTROLLER_LISTENER_NAMES: CONTROLLER
      
      # Broker 之间互联用哪个 listener
      KAFKA_INTER_BROKER_LISTENER_NAME: PLAINTEXT
      
      # __consumer_offsets 副本数
      KAFKA_OFFSETS_TOPIC_REPLICATION_FACTOR: 1
      
      # 事务状态内部 topic 副本数
      KAFKA_TRANSACTION_STATE_LOG_REPLICATION_FACTOR: 1
      
      # 事务状态 topic 最少同步副本数
      KAFKA_TRANSACTION_STATE_LOG_MIN_ISR: 1
      KAFKA_LOG_DIRS: /var/lib/kafka/data
      KAFKA_HEAP_OPTS: "-Xms512m -Xmx512m"
      CLUSTER_ID: 4L6g3nShT-eMCtK--X86sw		# KRaft 集群 ID（唯一）
      TZ: Asia/Shanghai
    volumes:
      - ./kafka_data:/var/lib/kafka/data
    restart: always
```

启动和测试：

```bash
docker compose up -d

# 创建topic
docker exec -it kafka /opt/kafka/bin/kafka-topics.sh \
  --bootstrap-server 192.168.2.168:9092 \
  --create \
  --topic test-topic \
  --partitions 3 \
  --replication-factor 1

# 查看topic
docker exec -it kafka /opt/kafka/bin/kafka-topics.sh \
  --bootstrap-server 192.168.2.168:9092 \
  --describe \
  --topic test-topic
  
# 生产消息
docker exec -it kafka /opt/kafka/bin/kafka-console-producer.sh \
  --bootstrap-server 192.168.2.168:9092 \
  --topic test-topic
  
# 消费消息
docker exec -it kafka /opt/kafka/bin/kafka-console-consumer.sh \
  --bootstrap-server 192.168.2.168:9092 \
  --topic test-topic \
  --from-beginning
```



## 2. KRaft 三节点集群部署

### a. 基本部署方案

~~~bash
mkdir /opt/kafka-kraft_cluster
cd /opt/kafka-kraft_cluster
mkdir -p kafka_data/{1,2,3}
chown -R 1000:1000 kafka_data/{1,2,3}
~~~

~~~bash
# 生成 Kafka KRaft 集群 ID（CLUSTER_ID）。同一集群里，所有节点 CLUSTER_ID 必须一致。
docker run --rm apache/kafka:4.3.1 /opt/kafka/bin/kafka-storage.sh random-uuid
~~~

~~~yaml
services:
  kafka1:
    image: apache/kafka:4.3.1
    container_name: kafka-1
    hostname: kafka-1
    ports:
      - "19092:19092"
    environment:
      KAFKA_NODE_ID: 1
      
      # 当前节点的角色。(broker：负责消息读写、controller：负责管理集群元数据，比如 Topic、分区、选举)
      KAFKA_PROCESS_ROLES: broker,controller
      
      # KRaft Controller 投票节点列表。表示这 3 个节点组成 Controller 集群
      KAFKA_CONTROLLER_QUORUM_VOTERS: 1@kafka-1:9093,2@kafka-2:9093,3@kafka-3:9093
      
      # Kafka 实际监听哪些端口（容器内部、Controller 之间、宿主机或内网客户端）
      KAFKA_LISTENERS: INTERNAL://:9092,CONTROLLER://:9093,EXTERNAL://:19092
      
      # Kafka 告诉客户端应该连接哪个地址（容器内部访问、宿主机/内网访问）
      KAFKA_ADVERTISED_LISTENERS: INTERNAL://kafka-1:9092,EXTERNAL://192.168.2.168:19092
      
      # 指定每个监听器使用什么协议（PLAINTEXT = 明文通信，不加密）
      KAFKA_LISTENER_SECURITY_PROTOCOL_MAP: INTERNAL:PLAINTEXT,CONTROLLER:PLAINTEXT,EXTERNAL:PLAINTEXT
      
      # 告诉 Kafka：CONTROLLER 这个监听器专门给 KRaft Controller 使用
      KAFKA_CONTROLLER_LISTENER_NAMES: CONTROLLER
      
      # 告诉 Kafka：Broker 和 Broker 之间通信走 INTERNAL
      KAFKA_INTER_BROKER_LISTENER_NAME: INTERNAL
      
      # 消费者 offset 内部 Topic 的副本数是 3
      KAFKA_OFFSETS_TOPIC_REPLICATION_FACTOR: 3
      
      # Kafka 事务状态内部 Topic 的副本数是 3
      KAFKA_TRANSACTION_STATE_LOG_REPLICATION_FACTOR: 3
      
      # 事务状态 Topic 最少需要 2 个同步副本（3 个副本里至少 2 个正常同步，事务相关写入才算安全）
      KAFKA_TRANSACTION_STATE_LOG_MIN_ISR: 2
      KAFKA_LOG_DIRS: /var/lib/kafka/data
      CLUSTER_ID: 4L6g3nShT-eMCtK--X86sw
      TZ: Asia/Shanghai
    volumes:
      - ./kafka_data/1:/var/lib/kafka/data
    restart: always

  kafka2:
    image: apache/kafka:4.3.1
    container_name: kafka-2
    hostname: kafka-2
    ports:
      - "29092:29092"
    environment:
      KAFKA_NODE_ID: 2
      KAFKA_PROCESS_ROLES: broker,controller
      KAFKA_CONTROLLER_QUORUM_VOTERS: 1@kafka-1:9093,2@kafka-2:9093,3@kafka-3:9093
      KAFKA_LISTENERS: INTERNAL://:9092,CONTROLLER://:9093,EXTERNAL://:29092
      KAFKA_ADVERTISED_LISTENERS: INTERNAL://kafka-2:9092,EXTERNAL://192.168.2.168:29092
      KAFKA_LISTENER_SECURITY_PROTOCOL_MAP: INTERNAL:PLAINTEXT,CONTROLLER:PLAINTEXT,EXTERNAL:PLAINTEXT
      KAFKA_CONTROLLER_LISTENER_NAMES: CONTROLLER
      KAFKA_INTER_BROKER_LISTENER_NAME: INTERNAL
      KAFKA_OFFSETS_TOPIC_REPLICATION_FACTOR: 3
      KAFKA_TRANSACTION_STATE_LOG_REPLICATION_FACTOR: 3
      KAFKA_TRANSACTION_STATE_LOG_MIN_ISR: 2
      KAFKA_LOG_DIRS: /var/lib/kafka/data
      CLUSTER_ID: 4L6g3nShT-eMCtK--X86sw
      TZ: Asia/Shanghai
    volumes:
      - ./kafka_data/2:/var/lib/kafka/data
    restart: always

  kafka3:
    image: apache/kafka:4.3.1
    container_name: kafka-3
    hostname: kafka-3
    ports:
      - "39092:39092"
    environment:
      KAFKA_NODE_ID: 3
      KAFKA_PROCESS_ROLES: broker,controller
      KAFKA_CONTROLLER_QUORUM_VOTERS: 1@kafka-1:9093,2@kafka-2:9093,3@kafka-3:9093
      KAFKA_LISTENERS: INTERNAL://:9092,CONTROLLER://:9093,EXTERNAL://:39092
      KAFKA_ADVERTISED_LISTENERS: INTERNAL://kafka-3:9092,EXTERNAL://192.168.2.168:39092
      KAFKA_LISTENER_SECURITY_PROTOCOL_MAP: INTERNAL:PLAINTEXT,CONTROLLER:PLAINTEXT,EXTERNAL:PLAINTEXT
      KAFKA_CONTROLLER_LISTENER_NAMES: CONTROLLER
      KAFKA_INTER_BROKER_LISTENER_NAME: INTERNAL
      KAFKA_OFFSETS_TOPIC_REPLICATION_FACTOR: 3
      KAFKA_TRANSACTION_STATE_LOG_REPLICATION_FACTOR: 3
      KAFKA_TRANSACTION_STATE_LOG_MIN_ISR: 2
      KAFKA_LOG_DIRS: /var/lib/kafka/data
      CLUSTER_ID: 4L6g3nShT-eMCtK--X86sw
      TZ: Asia/Shanghai
    volumes:
      - ./kafka_data/3:/var/lib/kafka/data
    restart: always
~~~

~~~bash
# 一句话解释并记忆环境变量（environment）的意思
- NODE_ID：我是谁
- PROCESS_ROLES：我是 Broker 还是 Controller
- QUORUM_VOTERS：Controller 集群有哪些节点
- LISTENERS：我监听哪些端口
- ADVERTISED_LISTENERS：我告诉别人怎么连我
- INTER_BROKER_LISTENER_NAME：Broker 之间走哪个地址
- LOG_DIRS：数据放哪里
- CLUSTER_ID：这个 KRaft 集群的身份证
~~~



### b. 执行常见任务

生产 和 消费 信息的测试

~~~bash
# 1、创建 Topic
docker exec -it kafka-1 /opt/kafka/bin/kafka-topics.sh \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092 \
  --create \
  --topic test-topic \
  --partitions 3 \
  --replication-factor 3
~~~

~~~bash
# 2、查看 Topic 列表
docker exec -it kafka-1 /opt/kafka/bin/kafka-topics.sh \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092 \
  --list
~~~

~~~bash
# 3、查看 Topic 详情
docker exec -it kafka-1 /opt/kafka/bin/kafka-topics.sh \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092 \
  --describe \
  --topic test-topic
~~~

~~~bash
# 4、启动生产者（交互模式）
docker exec -it kafka-1 /opt/kafka/bin/kafka-console-producer.sh \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092 \
  --topic test-topic
~~~

~~~bash
# 5、启动消费者
docker exec -it kafka-1 /opt/kafka/bin/kafka-console-consumer.sh \
  --bootstrap-server kafka-1:9092,kafka-2:9092,kafka-3:9092 \
  --topic test-topic \
  --from-beginning
~~~



### c. 双监听方案

**容器内可访问 + 宿主机内网服务可访问** 的方案。

新版 Kafka 4.x 使用 **KRaft**，不再依赖 ZooKeeper，所以配置里没有 ”KAFKA_ZOOKEEPER_CONNECT“

取而代之的是：”KAFKA_CONTROLLER_QUORUM_VOTERS“

~~~bash
# 含义是：告诉 Kafka，哪些节点是 KRaft Controller 投票节点
INTERNAL：给 Docker 网络里的 Kafka 容器互相访问；
EXTERNAL：给宿主机上的服务、局域网内其他机器访问，使用 内网 IP 即可，不需要公网 IP；
CONTROLLER：给 KRaft Controller 之间通信使用，不给业务客户端访问；
~~~



~~~yaml
# 修改已有的 docker-compose.yaml 文件

kafka1:
  ports:
    - "19092:19092"
  environment:
    KAFKA_NODE_ID: 1
    KAFKA_PROCESS_ROLES: broker,controller
    KAFKA_CONTROLLER_QUORUM_VOTERS: 1@kafka-1:9093,2@kafka-2:9093,3@kafka-3:9093
    KAFKA_LISTENERS: INTERNAL://0.0.0.0:9092,CONTROLLER://0.0.0.0:9093,EXTERNAL://0.0.0.0:19092
    KAFKA_ADVERTISED_LISTENERS: INTERNAL://kafka-1:9092,EXTERNAL://192.168.2.168:19092
    KAFKA_LISTENER_SECURITY_PROTOCOL_MAP: INTERNAL:PLAINTEXT,CONTROLLER:PLAINTEXT,EXTERNAL:PLAINTEXT
    KAFKA_CONTROLLER_LISTENER_NAMES: CONTROLLER
    KAFKA_INTER_BROKER_LISTENER_NAME: INTERNAL
    ...

kafka2:
  ports:
    - "29092:29092"
  environment:
    KAFKA_NODE_ID: 2
    KAFKA_PROCESS_ROLES: broker,controller
    KAFKA_CONTROLLER_QUORUM_VOTERS: 1@kafka-1:9093,2@kafka-2:9093,3@kafka-3:9093
    KAFKA_LISTENERS: INTERNAL://0.0.0.0:9092,CONTROLLER://0.0.0.0:9093,EXTERNAL://0.0.0.0:29092
    KAFKA_ADVERTISED_LISTENERS: INTERNAL://kafka-2:9092,EXTERNAL://192.168.2.168:29092
    KAFKA_LISTENER_SECURITY_PROTOCOL_MAP: INTERNAL:PLAINTEXT,CONTROLLER:PLAINTEXT,EXTERNAL:PLAINTEXT
    KAFKA_CONTROLLER_LISTENER_NAMES: CONTROLLER
    KAFKA_INTER_BROKER_LISTENER_NAME: INTERNAL
    ...

kafka3:
  ports:
    - "39092:39092"
  environment:
    KAFKA_NODE_ID: 3
    KAFKA_PROCESS_ROLES: broker,controller
    KAFKA_CONTROLLER_QUORUM_VOTERS: 1@kafka-1:9093,2@kafka-2:9093,3@kafka-3:9093
    KAFKA_LISTENERS: INTERNAL://0.0.0.0:9092,CONTROLLER://0.0.0.0:9093,EXTERNAL://0.0.0.0:39092
    KAFKA_ADVERTISED_LISTENERS: INTERNAL://kafka-3:9092,EXTERNAL://192.168.2.168:39092
    KAFKA_LISTENER_SECURITY_PROTOCOL_MAP: INTERNAL:PLAINTEXT,CONTROLLER:PLAINTEXT,EXTERNAL:PLAINTEXT
    KAFKA_CONTROLLER_LISTENER_NAMES: CONTROLLER
    KAFKA_INTER_BROKER_LISTENER_NAME: INTERNAL
    ...
~~~

~~~
容器间访问：kafka-1:9092、kafka-2:9092、kafka-3:9092
宿主机上的服务访问：192.168.2.168:19092、192.168.2.168:29092、192.168.2.168:39092
~~~



参数解释：

~~~bash
# 当前 Kafka 节点 ID。KRaft 模式用 KAFKA_NODE_ID，不再用 KAFKA_BROKER_ID
KAFKA_NODE_ID: 1

# 当前节点角色。broker 表示处理消息读写，controller 表示管理集群元数据
KAFKA_PROCESS_ROLES: broker,controller

# KRaft Controller 投票节点列表。三台 Kafka 都要写一样
# 格式：节点ID@主机名:Controller端口
KAFKA_CONTROLLER_QUORUM_VOTERS: 1@kafka-1:9093,2@kafka-2:9093,3@kafka-3:9093

# Kafka 实际监听哪些地址和端口
# INTERNAL 9092：容器内部通信、Broker 之间通信
# CONTROLLER 9093：KRaft Controller 之间通信
# EXTERNAL 19092：宿主机或内网其他服务访问
KAFKA_LISTENERS: INTERNAL://0.0.0.0:9092,CONTROLLER://0.0.0.0:9093,EXTERNAL://0.0.0.0:19092

# Kafka 告诉客户端该连接哪些地址和端口
# 容器内部客户端访问 kafka-1:9092
# 宿主机/内网客户端访问 192.168.2.168:19092
# 注意：这里不要写 CONTROLLER
KAFKA_ADVERTISED_LISTENERS: INTERNAL://kafka-1:9092,EXTERNAL://192.168.2.168:19092

# 每个监听器使用什么协议
KAFKA_LISTENER_SECURITY_PROTOCOL_MAP: INTERNAL:PLAINTEXT,CONTROLLER:PLAINTEXT,EXTERNAL:PLAINTEXT
# 常见协议
#- PLAINTEXT：明文，不加密
#- SSL：SSL 加密
#- SASL_PLAINTEXT：认证但不加密
#- SASL_SSL：既认证又加密
# 现在用的是内网测试/内部集群，PLAINTEXT。如果以后上生产，可能要换成 SASL_SSL 或 SSL

# 指定哪个监听器给 KRaft Controller 使用
KAFKA_CONTROLLER_LISTENER_NAMES: CONTROLLER

# Broker 之间互相通信走 INTERNAL
KAFKA_INTER_BROKER_LISTENER_NAME: INTERNAL
~~~

ps：注意：3 个节点的 `CLUSTER_ID` 必须一致，`KAFKA_NODE_ID` 必须不同



# 6、Docker 部署最容易错的地方

## 1. advertised.listeners

这是 Docker 部署 Kafka 最常见的问题

```text
listeners = Kafka 自己监听什么地址
advertised.listeners = Kafka 告诉客户端连接什么地址
```

如果客户端在 Kafka 容器外面，`advertised.listeners` 必须写客户端能访问的 IP

正确示例：

```text
KAFKA_ADVERTISED_LISTENERS=PLAINTEXT://192.168.2.90:9092
```



## 2. 副本数不能超过 Broker 数

```text
1 个 Broker -> replication-factor 只能是 1
3 个 Broker -> replication-factor 可以是 3
```



## 3. 数据目录必须挂载

Kafka 数据要落到宿主机：

```yaml
volumes:
  - ./kafka_data:/var/lib/kafka/data
```

否则容器删除后数据可能丢失



## 4. 生产环境建议关闭自动创建 Topic

```text
auto.create.topics.enable=false
```

避免业务写错 Topic 名称时 Kafka 自动创建错误 Topic



# 7、Kafka4.x 前的ZooKeeper到KRaft迁移

先记住结论

```text
Kafka 4.x 不支持 ZooKeeper
ZooKeeper 模式不能直接升级到 Kafka 4.x
需要先升级到 Kafka 3.9.x
在 Kafka 3.9.x 完成 ZooKeeper 到 KRaft 迁移
迁移完成后再升级 Kafka 4.x
```



推荐路线：

```text
当前 ZooKeeper Kafka
    ↓
升级到 Kafka 3.9.x，继续使用 ZooKeeper
    ↓
新增 KRaft Controller
    ↓
迁移元数据到 KRaft
    ↓
Broker 切换成 KRaft 模式
    ↓
观察稳定
    ↓
升级到 Kafka 4.x
```



## 1. 迁移前准备

迁移前先备份和导出：

```text
docker-compose.yml
Kafka 数据目录
ZooKeeper 数据目录
Topic 列表
Topic 详情
Consumer Group offset
当前镜像版本
```



常用命令：

```bash
kafka-topics --bootstrap-server 192.168.2.90:9092 --list > topics.txt

kafka-topics --bootstrap-server 192.168.2.90:9092 \
  --describe > topics.describe.txt

kafka-consumer-groups --bootstrap-server 192.168.2.90:9092 \
  --all-groups \
  --describe > consumer-groups.txt
```



迁移前还要确认：

```text
没有 Offline Partition
ISR 基本完整
Consumer lag 可控
磁盘空间充足
业务低峰期操作
测试环境已经演练
```



## 2. 原地迁移简化步骤

适合生产老集群、数据量大、不方便重建集群的场景

步骤：

```text
1. 先把 Kafka 升级到 3.9.x，但仍保留 zookeeper.connect
2. 查询旧集群 cluster.id
3. 新增 3 个 KRaft Controller
4. Controller 开启 zookeeper.metadata.migration.enable=true
5. Broker 也开启 zookeeper.metadata.migration.enable=true
6. 逐台滚动重启 Broker
7. 等待日志显示元数据迁移完成
8. 逐台把 Broker 改成 KRaft 模式，删除 zookeeper.connect
9. Controller 删除 ZooKeeper 迁移配置
10. 观察稳定后下线 ZooKeeper
11. 最后升级 Kafka 4.x
```



关键配置理解：

```properties
# 老模式
broker.id=1
zookeeper.connect=zk1:2181,zk2:2181,zk3:2181

# 迁移期间
zookeeper.metadata.migration.enable=true
controller.quorum.bootstrap.servers=controller1:9093,controller2:9093,controller3:9093

# KRaft 模式
process.roles=broker
node.id=1
controller.quorum.bootstrap.servers=controller1:9093,controller2:9093,controller3:9093
```



注意：

- 旧的 `broker.id=1` 切到 KRaft 后要对应 `node.id=1`；
- KRaft Controller 的 `node.id` 不要和旧 Broker ID 冲突；
- 迁移期间不要随意修改 `metadata.version` 或 `inter.broker.protocol.version`；
- 完成最终迁移后，不能再回退到 ZooKeeper 模式；
- 每重启一台，都要检查 Topic、ISR、lag 和业务日志；



## 3. 新建 KRaft 集群后切换

适合小环境、Topic 少、业务能配合改 Kafka 地址的场景

步骤：

```text
1. 保留旧 ZooKeeper Kafka 不动
2. 新建一套 KRaft Kafka 集群
3. 在新集群创建同名 Topic
4. 对比分区数、副本数、保留时间
5. 如需历史数据，用 MirrorMaker 2 或业务程序同步
6. 测试环境先切到新 Kafka
7. 业务低峰期切换生产者和消费者
8. 观察 lag、日志、业务状态
9. 稳定后下线旧集群
```

优点：

- 不直接改老集群元数据；
- 出问题容易切回旧 Kafka；
- 更适合新手和小规模环境；

缺点：

- 需要业务配合改 `bootstrap.servers`；
- 历史消息是否迁移要提前定；
- 切换期间要考虑重复消费，业务最好做幂等；



## 4. 迁移后验证

验证 Topic：

```bash
kafka-topics --bootstrap-server 192.168.2.91:9092,192.168.2.92:9092,192.168.2.93:9092 \
  --describe
```

验证消费组：

```bash
kafka-consumer-groups --bootstrap-server 192.168.2.91:9092,192.168.2.92:9092,192.168.2.93:9092 \
  --all-groups \
  --describe
```

验证生产消费：

```bash
kafka-console-producer --bootstrap-server 192.168.2.91:9092 \
  --topic ops-test

kafka-console-consumer --bootstrap-server 192.168.2.91:9092 \
  --topic ops-test \
  --from-beginning
```

确认项：

```text
Topic 数量正常
分区和副本正常
ISR 正常
Consumer lag 正常
生产者无大量发送失败
消费者无大量消费失败
Kafka 日志无持续 ERROR
```