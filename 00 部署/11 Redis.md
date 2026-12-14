# Redis 安装

1、Redis 是一个缓存数据库，主要是做缓存；

> 什么是缓存？也就是缓冲存储，也可以理解为挡箭牌，对后面的一个保护
>
> 一般放在 mysql/oracle 等数据库前面，对数据库进行一个保护
>
> 用户请求数据时，第一次先请求 redis，redis 里没有，就请求后台 mysql 数据库，返回数据时会存放到 redis 里缓存一份
>
> 当下一次请求同样的数据时，就可以直接请求 redis 拿到数据，防止对数据库的频繁访问，减轻后台数据库的压力

2、Redis 是一种==内存型的 nosql 数据库==，一般是用来缓存加速的，并且能够支持数据持久化存储，可以将数据持久化到硬盘上；

3、Redis 存储数据的方式是以 ==key-value== 形式；

4、Redis 数据类型支持：字符串、列表、哈希等多种类型；



# 1、本地单机部署

## 1. 安装

以 CentOS 系统举例



1、初始化环境：

```shell
# 安装编译插件
yum install -y vim lrzsz gcc gcc-c++ make tar openssl openssl-devel cmake
```



2、编译安装 redis：

```shell
cd /tmp
tar zxf redis-6.2.1.tar.gz
cd redis-6.2.1
make -j2 && make install    		# 2核cpu，-j2指定2核cpu编译快
cp redis.conf /etc/
```



3、检查安装是否正常：

```shell
[root@localhost /tmp/redis-6.2.1]# ls /usr/local/bin/redis-*
/usr/local/bin/redis-benchmark  /usr/local/bin/redis-check-rdb  /usr/local/bin/redis-sentinel
/usr/local/bin/redis-check-aof  /usr/local/bin/redis-cli        /usr/local/bin/redis-server

[root@localhost /tmp/redis-6.2.1]# redis-server -v
Redis server v=6.2.1 sha=00000000:0 malloc=jemalloc-5.1.0 bits=64 build=5da296ad90aa448a
```

> ps：如果要主从/多集群部署，且服务器系统都一样，没必要每台都编译安装。在一台上编译安装后，只需将编译好的二进制文件（/usr/local/bin/redis-*）拷贝到其他服务器即可



## 2. 配置与启动

1、简化 Redis 配置：

```shell
cp /etc/redis.conf /etc/redis.conf.bak
```



2、更改 Redis 配置：

vim  /etc/redis.conf

```shell
bind 0.0.0.0            # 注意公网开放时候,尽量不要监听所有网卡ip，一般就配置自己业务网卡的ip
port 6379				# 端口号
dir /data/redis			# redis存放路径
pidfile "redis.pid"     # 默认pid文件会存放在 dir 路径下
logfile "redis.log"		# 默认log文件会存放在 dir 路径下
daemonize yes           # 以后台进程启动
requirepass redispwd	# 添加密码登录（设置密码）
```



3、启动 Redis

```shell
mkdir -p /data/redis   			# 创建dir目录（与配置文件路径一致，否则启动失败）
redis-server /etc/redis.conf	# 启动redis服务端，携带配置文件

[root@localhost ~]# ss -lntp |grep 6379
LISTEN     0      128    127.0.0.1:6379   *:*  users:(("redis-server",pid=4276,fd=6))
LISTEN     0      128    [::1]:6379    [::]:*  users:(("redis-server",pid=4276,fd=7))

[root@localhost ~]# ps -ef |grep redis
root       4276      1  0 13:24 ?        00:00:00 redis-server 127.0.0.1:6379
root       4688   1426  0 13:24 pts/0    00:00:00 grep --color=auto redis
```



4、Redis 启动的系统参数调整

查看 redis.log 日志，会发现有告警，因此修改如下系统配置，解除告警

```shell
# 调整最大文件打开数(文件句柄)
vim /etc/security/limits.conf
* - nofile 65535        			# 退出终端重新登录生效

# 内核参数修改
vim /etc/sysctl.conf
net.core.somaxconn = 10240          # 调大somaxconn参数
vm.overcommit_memory = 1           	# 这个如果没修改，可能会引起redis的数据丢失，参数很重要

sysctl -p							# 更新系统配置
```



5. 重启 Redis

```shell
pkill redis
redis-server /etc/redis.conf
```

再次查看 redis.log 日志，告警消失

<img src="assets/11-1.png">



6、添加 Redis 的 systemd 服务

```shell
cd /usr/lib/systemd/system
vim redis.service

# 添加如下信息
Description=redis
After=network.target
[Service]
Type=forking
ExecStart=/usr/local/bin/redis-server /etc/redis.conf
[Install]
WantedBy=multi-user.target

systemctl daemon-reload
systemctl start redis
systemctl enable redis
ps -ef |grep redis
```



7、Redis-cli 使用 和 认证登录

```shell
# 客户端工具redis-cli登录

# 本地登录
redis-cli					# 默认127.0.0.1 6379

# 远程ip登录（默认6379端口）
redis-cli -h ip

# 远程ip+端口登录
redis-cli -h ip -p port

# 远程ip+端口登录+输入密码
redis-cli -h ip -p port -a password
>auth redispwd				# 登录redis后做认证

# 本地登录+明文输入密码
redis-cli -a redispwd
```

```shell
[root@redis1 /usr/lib/systemd/system]# redis-cli 
127.0.0.1:6379> auth redispwd
OK
127.0.0.1:6379> keys *
(empty array)
127.0.0.1:6379> exit

[root@redis1 /usr/lib/systemd/system]# redis-cli -a redispwd
127.0.0.1:6379> keys *
(empty array)
127.0.0.1:6379> exit
```



# 2、Docker方式部署

方法一：docker run

~~~bash
docker run -d \
  --name redis \
  --restart always \
  -p 6379:6379 \
  -v /service/redis/data:/data \
  redis:5.0 \
  redis-server \
  --appendonly yes \
  --requirepass 'neewerrds123'
~~~

~~~bash
docker logs --tail=50 redis
docker exec redis redis-cli -a 'neewerrds123' ping
~~~



方法二：docker compose

修改文件权限，并配置 redis.conf 配置文件

~~~bash
mkdir -p /service/redis/{config,data}
cd /service/redis/config
wget -O redis.conf https://raw.githubusercontent.com/redis/redis/7.2/redis.conf
chown -R 999:999 /service/redis/config
chown -R 999:999 /service/redis/data

vim /service/redis/config/redis.config
bind 0.0.0.0
port 6379
requirepass neewer@123
appendonly yes
dir /data
maxmemory 512mb
maxmemory-policy allkeys-lru			# 内存满了自动清理旧token
~~~



编写 docker-compose.yml 文件

```yaml
services:
  redis:
    image: redis:7.2-alpine
    container_name: redis
    ports:
      - 6378:6379
    volumes:
      - ./config/redis.conf:/usr/local/etc/redis/redis.conf
      - ./data:/data
    command: ["redis-server", "/usr/local/etc/redis/redis.conf"]
    restart: always
```



验证

~~~
docker exec -it redis redis-cli -a "密码" ping

redis-cli -h 127.0.0.1 -p 6379 -a "密码"				# 前提是宿主机安装了redis-cli
~~~

# 



# Redis 主从&集群



# 1、redis 主从复制

**Redis 单台服务器时的缺点**

如果持久化，单台数据有丢失风险，读写压力都集中在一台上



**Redis 的主从复制概念**

Redis 的主从就是多台 Redis 数据一致

主服务器可用来写入和读取，从服务器仅用来读取，可以通过读写分离，降低写服务器的压力，解决单点故障问题



## 1. Redis 的主从搭建

规划：

192.168.10.130 主redis

192.168.10.131 从1redis

192.168.10.132 从2redis



首先将 主redis 服务器 编译好的二进制文件（/usr/local/bin/redis-*）拷贝到其他从服务器中

~~~shell
# 远程传输 redis 二进制文件
[root@redis0 /data/redis]# scp /usr/local/bin/redis-* root@192.168.10.131:/usr/local/bin/
[root@redis0 /data/redis]# scp /usr/local/bin/redis-* root@192.168.10.132:/usr/local/bin/

# 验证
[root@redis1 ~]# redis-server -v
Redis server v=6.2.1 sha=00000000:0 malloc=jemalloc-5.1.0 bits=64 build=48616c70e3166ea2

# 远程传输 redis.conf 配置文件
[root@redis0 /data/redis]# scp /etc/redis.conf root@192.168.10.131:/etc/
[root@redis0 /data/redis]# scp /etc/redis.conf root@192.168.10.132:/etc/
[root@redis1 ~]# mkdir -p /data/redis
[root@redis2 ~]# mkdir -p /data/redis
~~~



然后进行修改配置

- 主 redis 配置：

vim /etc/redis.conf

~~~shell
# 除了默认配置外，需要确定一下下面的配置
bind 0.0.0.0
port 6379
dir "/data/redis"
requirepass "redispwd"
pidfile "redis.pid"
logfile "redis.log"
daemonize yes

masterauth "redispwd"			# ps:主redis配置文件也需要添加此配置
# 因为是高可用模式，主也有可能宕机，当它宕机后，即使再恢复后也是作为从角色
# 为了防止作为从角色时候，连接主时候认证不了，需要提前加上连接主服务器的认证密码
~~~



- 从 redis 配置：

vim /etc/redis.conf

~~~shell
# 除了默认配置外，需要确定一下下面的配置
bind 0.0.0.0
port 6379
dir "/data/redis"
requirepass "redispwd"					# 从redis自己的密码，一般也和主设置的相同
pidfile "redis.pid"
logfile "redis.log"
daemonize yes
                                        # 注意：从redis需要增加下面这两项：
slaveof 192.168.10.130 6379             # 指定主redis的ip和端口        
masterauth "redispwd"                   # 指定主redis的密码
~~~



最后主从 redis 的启动

~~~shell
[root@redis0 ~]# redis-server /etc/redis.conf
[root@redis1 ~]# redis-server /etc/redis.conf
[root@redis2 ~]# redis-server /etc/redis.conf
~~~



## 2. 查看主从状态信息

在 主redis 上登录查看：  （192.168.10.130）

~~~shell
[root@redis0 ~]# redis-cli -a redispwd
127.0.0.1:6379> info Replication
# Replication
role:master
connected_slaves:2
slave0:ip=192.168.10.131,port=6379,state=online,offset=70,lag=1
slave1:ip=192.168.10.132,port=6379,state=online,offset=70,lag=0
master_failover_state:no-failover
master_replid:c8819f9776d97e6268934d265412fd84e3130e53
master_replid2:0000000000000000000000000000000000000000
master_repl_offset:70
second_repl_offset:-1
repl_backlog_active:1
repl_backlog_size:1048576
repl_backlog_first_byte_offset:1
repl_backlog_histlen:70
~~~



在 从1redis 上登录查看：（192.168.10.131）

~~~shell
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> info Replication
# Replication
role:slave
master_host:192.168.10.130
master_port:6379
master_link_status:up
...
~~~



在 从2redis 上登录查看：（192.168.10.132）

~~~shell
[root@redis2 ~]# redis-cli -a redispwd
127.0.0.1:6379> info Replication
# Replication
role:slave
master_host:192.168.10.130
master_port:6379
master_link_status:up
...
~~~



# 2、redis 哨兵实现主从自动切换

主从自动切换：

Redis 主从配置后，当主挂掉后，业务会有异常

Redis 提供 ==Sentinel（哨兵） 工具== 实现主从自动切换，实现 redis 的高可用



启动 和 观察 Sentinel（哨兵） ：

~~~shell
redis-sentinel /etc/sentinel.conf
~~~

当主库挂掉后，从库自动提升为主库。主库恢复后，会自动转为从库，预防来回切换

> ps：要求主从都需要设置 masterauth 连接主 redis 的密码



## 1. 哨兵高可用模式解释

**1主 2从 3哨兵**

为了防止 哨兵 的单节点故障，一般哨兵也做成高可用形式，即：多个哨兵同时监控redis的状态，当其中一个哨兵故障时候，其他哨兵也能继续监控。为了方便哨兵的选举，一般哨兵也是设置成奇数个。一般3个哨兵就没问题

> 注意：一般哨兵的部署尽量不要 和 redis 部署在同一台，防止这一台机器挂了后，redis 和 哨兵 同时挂掉，
>
> 当然，多台机器，多个哨兵的时候也不影响，一台哨兵挂了，还有其它哨兵



## 2. 哨兵高可用模式搭建

规划：

192.168.10.130 主redis + 哨兵1

192.168.10.131 从1redis + 哨兵2

192.168.10.132 从2redis + 哨兵3



1、先搭建 redis 的主从（参考前面的主从创建）

~~~shell
# 在主redis上登录查看：	（192.168.10.130）
127.0.0.1:6379> info Replication
# Replication
role:master
connected_slaves:2
slave0:ip=192.168.10.131,port=6379,state=online,offset=70,lag=1
slave1:ip=192.168.10.132,port=6379,state=online,offset=70,lag=0
...

# 在从1redis上登录查看：（192.168.10.131）
127.0.0.1:6379> info Replication
# Replication
role:slave
master_host:192.168.10.130
master_port:6379
...

# 在从2redis上登录查看：（192.168.10.132）
127.0.0.1:6379> info Replication
# Replication
role:slave
master_host:192.168.10.130
master_port:6379
...
~~~



2、配置 3哨兵

vim /etc/sentinel.conf

~~~shell
# 3个哨兵机器配置都一样
bind 0.0.0.0
daemonize yes
port 26379
dir "/tmp"
logfile "sentinel.log"
sentinel monitor testmaster 192.168.10.130 6379 2
sentinel auth-pass testmaster redispwd
sentinel down-after-milliseconds testmaster 5000
sentinel failover-timeout testmaster 18000
~~~

> 配置文件说明：
>
> - port 26379  哨兵的一个端口；
> - testmaster 是随便起的一个名字，连接的主库 redis 的是：192.168.10.130，2是代表有2个哨兵认为master有问题才会切换；
> - redispwd 是连接主库 redis 的密码；
> - 5000 是5秒没响应认为主库挂了、18000 是从库提升为主库的超时时间 18s（可适当调大）；



3、启动 3哨兵

~~~shell
# 3台都是指定配置文件启动
[root@redis0 ~]# redis-sentinel /etc/sentinel.conf

# 3台查看进程
[root@redis0 ~]# ps -ef |grep sentinel
root      98707      1  0 01:18 ?     00:00:00 redis-sentinel 0.0.0.0:26379 [sentinel]
~~~

<img src="assets\11-1.png">



4、验证哨兵实现的高可用 redis

~~~shell
# 1、停止主redis服务
[root@redis0 ~]# systemctl stop redis			# 192.168.10.130机器停止主redis

# 2、查看其他两个从redis，其中一个已经提升为主
# 查看从1redis 192.168.10.131
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> info Replication
# Replication
role:slave
master_host:192.168.10.132
master_port:6379
...

# 查看从2redis 192.168.10.132
[root@redis2 ~]# redis-cli -a redispwd
127.0.0.1:6379> info Replication
# Replication
role:master
connected_slaves:1
slave0:ip=192.168.10.131,port=6379,state=online,offset=39359,lag=0
...

# 3、当主redis恢复，自动作为从服务器，指向新的主redis
[root@redis0 /data/redis]# systemctl start redis
[root@redis0 /data/redis]# redis-cli -a redispwd
127.0.0.1:6379> info Replication
# Replication
role:slave
master_host:192.168.10.132
master_port:6379

# 查看原主redis的配置文件，也进行了修改，重新指定的新的主redis
[root@redis0 /data/redis]# tail -2 /etc/redis.conf
save 60 10000
replicaof 192.168.10.132 6379
~~~



5、验证哨兵的高可用性

~~~shell
# 1、在原主(192.168.10.130)那台机器上，杀死一个哨兵，模拟一个哨兵服务挂掉
[root@redis0 /data/redis]# ps -ef |grep sentinel
root      98778      1  0 01:30 ?    00:00:05 redis-sentinel 0.0.0.0:26379 [sentinel]
[root@redis0 /data/redis]# kill 98778
[root@redis0 /data/redis]# ps -ef |grep sentinel

# 2、新主redis服务停止：（192.168.10.132）
[root@redis2 ~]# ps -ef |grep redis
root       2174      1  0 01:06 ?    00:00:11 redis-server 0.0.0.0:6379
root       2212      1  0 01:31 ?    00:00:06 redis-sentinel 0.0.0.0:26379 [sentinel]
[root@redis2 ~]# kill 2174
[root@redis2 ~]# ps -ef |grep redis
root       2212      1  0 01:31 ?    00:00:06 redis-sentinel 0.0.0.0:26379 [sentinel]

# 3、其他两个从redis查看主从状态（192.168.10.130 和 192.168.10.131）
# 192.168.10.130（原主）查看，可以查看到自己是从，又重新选出了一个新主131机器
[root@redis0 /data/redis]# redis-cli -a redispwd
127.0.0.1:6379> info Replication
# Replication
role:slave
master_host:192.168.10.131
master_port:6379

# 192.168.10.131（原从1）查看，可以查看到自己变成了主
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> info Replication
# Replication
role:master
connected_slaves:1
slave0:ip=192.168.10.130,port=6379,state=online,offset=157087,lag=1
~~~

通过这个案例，可以看到当其中一个哨兵挂掉后，其他哨兵照样可以监控 redis，实现 redis 的高可用性

多哨兵模式也是为了加强哨兵服务的健壮性



# 3、redis cluster 集群搭建

**Redis 主从模式 和 cluster 分片集群区别**

- redis 主从模式，使所有 Redis 数据一致，但是 key 过多了会影响性能；

- cluster 分片集群，可以将数据分散到多个 Redis 节点，数据分片存储，能够提高 redis 的吞吐量；



**Redis Cluster 集群特点**

- 数据分片

- 多个入口

- 故障自动切换



**Redis Cluster 集群搭建架构**

==Redis 集群至少需要三主三从；==

三从是保证主有问题时能够切换；

其不需要哨兵模式，本身自带高可用切换；

<img src="assets\11-2.png">



redis 集群搭建成功后，会有 16384 个卡槽，这16384 个卡槽，各自分布在 redis 集群中进行存储（一般平均分）

每存储一个字符串值/哈希值等等，redis 对 16384 个数进行取余，计算出编号的值，并存储到某个卡槽，而这个卡槽对应到相应的某个节点上；

比如：存储字符串 k1=v1，将该字符串进行取余，计算出编号1，并存储到某个卡槽，刚好该卡槽处在主节点位置中进行存储；

> ps：数据会进行分布式存储，每个节点存储不同的数据



## 1. Redis 集群搭建

### a. 集群规划

目录：/data/cluster

三主：192.168.10.130:7000                     	192.168.10.131:7001                          192.168.10.132:7002

三从：192.168.10.130:8000(7002的从)      192.168.10.131:8001(7000的从)       192.168.10.132:8002(7001的从)

> ps：这样设计是为了避免主从都在同一个节点，防止同一个节点挂了后，主从都挂掉，就没法进行主从切换，导致数据丢失；
>
> 
>
> 对于前面已经做了哨兵模式的练习，需要把 redis 的配置都清理一遍，再重新规划设计：
>
> 1、删除所有 redis 的数据：flushall 命令；
>
> 2、关闭哨兵、删除哨兵：ps -ef |grep sentinel、kill -9 <哨兵进程>、rm -rf /etc/sentinel.conf 命令；
>
> 3、停止 redis 服务，重新编辑 redis 配置文件，重启 redis 服务；



### b. 修改 redis 配置

vim /data/cluster/7000/redis.conf	（6台redis配置都一样，端口、路径、密码都进行修改即可）

> ps：各自目录下创建配置文件: 7000 7001  7002  8000  8001  8002

~~~bash
cluster-enabled yes
port 7000
dir "/data/cluster/7000"
logfile "redis.log"
pidfile "redis.pid"
daemonize yes
bind 0.0.0.0
requirepass redispwd
masterauth redispwd
...
~~~



### c.  先搭建3主集群

1、先启动 3个主redis：192.168.10.130:7000、192.168.10.131:7001、192.168.10.132:7002

~~~shell
# 10.130：
[root@redis0 /data/cluster]# redis-server /data/cluster/7000/redis.conf
[root@redis0 /data/cluster]# ps -ef |grep redis
root       7395      1  2 10:23 ?        00:00:00 redis-server 0.0.0.0:7000 [cluster]
root       7401   1576  0 10:23 pts/0    00:00:00 grep --color=auto redis

# 10.131：
[root@redis1 /data/cluster]# redis-server /data/cluster/7001/redis.conf
[root@redis1 /data/cluster]# ps -ef |grep redis
root       1699      1  3 10:23 ?        00:00:00 redis-server 0.0.0.0:7001 [cluster]
root       1705   1577  0 10:23 pts/0    00:00:00 grep --color=auto redis

# 10.132：
[root@redis2 /data/cluster]# redis-server /data/cluster/7002/redis.conf
[root@redis2 /data/cluster]# ps -ef |grep redis
root       1704      1  0 10:24 ?        00:00:00 redis-server 0.0.0.0:7002 [cluster]
root       1710   1581  0 10:24 pts/0    00:00:00 grep --color=auto redis
~~~



2、创建 3主集群，在任何一个节点上操作都可以

~~~shell
[root@redis0 ~]# redis-cli -a redispwd --cluster create 192.168.10.130:7000 192.168.10.131:7001 192.168.10.132:7002
>>> Performing hash slots allocation on 3 nodes...
Master[0] -> Slots 0 - 5460
Master[1] -> Slots 5461 - 10922
Master[2] -> Slots 10923 - 16383
M: 964771d581fa929db961b0412af173c19c2f0ba2 192.168.10.130:7000
   slots:[0-5460] (5461 slots) master
M: 45c2384f4af680feb8739b833d2cd5e1bd8ae564 192.168.10.131:7001
   slots:[5461-10922] (5462 slots) master
M: 99498d8e77e29db7945848fe2add7f79020e9623 192.168.10.132:7002
   slots:[10923-16383] (5461 slots) master
Can I set the above configuration? (type 'yes' to accept): yes			# 输入yes
>>> Nodes configuration updated
>>> Assign a different config epoch to each node
>>> Sending CLUSTER MEET messages to join the cluster
Waiting for the cluster to join
...
>>> Performing Cluster Check (using node 192.168.10.130:7000)
M: 964771d581fa929db961b0412af173c19c2f0ba2 192.168.10.130:7000
   slots:[0-5460] (5461 slots) master
M: 99498d8e77e29db7945848fe2add7f79020e9623 192.168.10.132:7002
   slots:[10923-16383] (5461 slots) master
M: 45c2384f4af680feb8739b833d2cd5e1bd8ae564 192.168.10.131:7001
   slots:[5461-10922] (5462 slots) master
[OK] All nodes agree about slots configuration.
>>> Check for open slots...
>>> Check slots coverage...
[OK] All 16384 slots covered.
~~~



3、查看3主集群：  在任何一个节点上操作都行，下面以 7000 端口这个 redis 为例查看集群信息

~~~shell
[root@redis0 ~]# redis-cli -a redispwd -p 7000 cluster info
cluster_state:ok
cluster_slots_assigned:16384
cluster_slots_ok:16384
cluster_slots_pfail:0
cluster_slots_fail:0
cluster_known_nodes:3
cluster_size:3
cluster_current_epoch:3
cluster_my_epoch:1
cluster_stats_messages_ping_sent:71
cluster_stats_messages_pong_sent:72
cluster_stats_messages_sent:143
cluster_stats_messages_ping_received:70
cluster_stats_messages_pong_received:71
cluster_stats_messages_meet_received:2
cluster_stats_messages_received:143
~~~

~~~shell
[root@redis0 ~]# redis-cli -a redispwd -p 7000 cluster nodes
99498... 192.168.10.132:7002@17002 master - 0 1762138514076 3 connected 10923-16383
45c23... 192.168.10.131:7001@17001 master - 0 1762138513000 2 connected 5461-10922
96477... 192.168.10.130:7000@17000 myself,master - 0 1762138512000 1 connected 0-5460
# 注意卡槽的分配，几乎进行了平均分配
~~~



4、集群操作：在集群中写入数据   在任何一个节点作为入口都可以，下面以 130:7000 端口的 redis 为例写入数据

~~~shell
# 集群操作需要加-c参数
# redis-cli -p 7000 -a redispwd            # 不加-c参数，表示不是以集群方式写入，无法写入    
# redis-cli -p 7000 -a redispwd -c         # 增加-c参数，表示是以集群方式写入，可以写入

# 不加 -c 参数，表示不是以集群方式写入，无法写入
[root@redis0 ~]# redis-cli -p 7000 -a redispwd
127.0.0.1:7000> keys *
(empty array)
127.0.0.1:7000> set k1 v1
(error) MOVED 12706 192.168.10.132:7002

# 增加 -c 参数，表示是以集群方式写入，可以写入
[root@redis0 ~]# redis-cli -p 7000 -a redispwd -c
127.0.0.1:7000> set k1 v1
-> Redirected to slot [12706] located at 192.168.10.132:7002
# 可以看到该key,k1是存放到132:7002的redis

192.168.10.132:7002> set k2 v2
-> Redirected to slot [449] located at 192.168.10.130:7000
# 可以看到该key,k2是存放在130:7000的redis

# 可以看出数据是分布存储
192.168.10.130:7000> keys *				# 在130:7000的redis可以看到只存储了k2,4
1) "k2"									# 分布式存储是按槽位分配数据,不是按节点分配
192.168.10.130:7000> get k2
"v2"

# 在132:7002redis上可以查看存储的另一个k1
[root@redis2 ~]# redis-cli -p 7002 -a redispwd -c
127.0.0.1:7002> keys *
1) "k1"
127.0.0.1:7002> get k1
"v1"
~~~



### d. 再搭建3从集群

实现 redis 的高可用！！！



1、先启动 3个从redis：192.168.10.130:8000、192.168.10.131:8001、192.168.10.132:8002

~~~shell
# 10.130：
[root@redis0 ~]# redis-server /data/cluster/8000/redis.conf
[root@redis0 ~]# ps -ef |grep redis
root       7395      1  0 10:23 ?        00:00:41 redis-server 0.0.0.0:7000 [cluster]
root       7457      1  0 12:55 ?        00:00:00 redis-server 0.0.0.0:8000 [cluster]
root       7463   1576  0 12:55 pts/0    00:00:00 grep --color=auto redis

# 10.131：
[root@redis1 ~]# redis-server /data/cluster/8001/redis.conf
[root@redis1 ~]# ps -ef |grep redis
root       1699      1  0 10:23 ?        00:00:40 redis-server 0.0.0.0:7001 [cluster]
root       1766      1  3 12:55 ?        00:00:00 redis-server 0.0.0.0:8001 [cluster]

# 10.132：
[root@redis2 ~]# redis-server /data/cluster/8002/redis.conf
[root@redis2 ~]# ps -ef |grep redis
root       1704      1  0 10:24 ?        00:00:40 redis-server 0.0.0.0:7002 [cluster]
root       1753      1  1 12:56 ?        00:00:00 redis-server 0.0.0.0:8002 [cluster]
root       1759   1581  0 12:56 pts/0    00:00:00 grep --color=auto redis
~~~



2、分别给 3个主节点 添加从库



别忘了 主从 的规划：

三主：192.168.10.130:7000                     	192.168.10.131:7001                          192.168.10.132:7002

三从：192.168.10.130:8000(7002的从)      192.168.10.131:8001(7000的从)       192.168.10.132:8002(7001的从)

> 注意：上面设计是为了避免主从都在同一个节点，防止同一个节点挂了后，主从都挂掉，就没法进行主从切换，导致数据丢失



查看集群的各个节点状态，和对应的 master-id

~~~shell
[root@redis0 ~]# redis-cli -a redispwd -p 7000 cluster nodes
99498... 192.168.10.132:7002@17002 master - 0 1762145994169 3 connected 10923-16383
45c23... 192.168.10.131:7001@17001 master - 0 1762145995174 2 connected 5461-10922
96477... 192.168.10.130:7000@17000 myself,master - 0 1762145994000 1 connected 0-5460
~~~



给 3主 分别加入 从节点 操作

> ps：在任何一节操作即可，下面以在 130:7000的redis 为例操作

~~~shell
# 注意：
# 如下命令后两个ip顺序不能颠倒，分别对应的一组主从ip顺序为: 从redis的ip:从端口 主redis的ip:主端口
# 否则加入不成功。而且主从不是在同一台设备上！！！
# 格式如下：
redis-cli -a redispwd --cluster add-node --cluster-slave --cluster-master-id <主redis的master-id> <从redis的ip:从端口> <主redis的ip:主端口>
~~~

~~~shell
# 10.131:8001 的从节点加入到 130:7000 的主节点
[root@redis0 ~]# redis-cli -a redispwd --cluster add-node --cluster-slave --cluster-master-id 964771d581fa929db961b0412af173c19c2f0ba2 192.168.10.131:8001 192.168.10.130:7000
>>> Adding node 192.168.10.131:8001 to cluster 192.168.10.130:7000
>>> Performing Cluster Check (using node 192.168.10.130:7000)
M: 964771d581fa929db961b0412af173c19c2f0ba2 192.168.10.130:7000
   slots:[0-5460] (5461 slots) master
M: 99498d8e77e29db7945848fe2add7f79020e9623 192.168.10.132:7002
   slots:[10923-16383] (5461 slots) master
M: 45c2384f4af680feb8739b833d2cd5e1bd8ae564 192.168.10.131:7001
   slots:[5461-10922] (5462 slots) master
[OK] All nodes agree about slots configuration.
>>> Check for open slots...
>>> Check slots coverage...
[OK] All 16384 slots covered.
>>> Send CLUSTER MEET to node 192.168.10.131:8001 to make it join the cluster.
Waiting for the cluster to join
.
>>> Configure node as replica of 192.168.10.130:7000.
[OK] New node added correctly.

# 10.132:8002 的从节点加入到 131:7001 的主节点
[root@redis0 ~]# redis-cli -a redispwd --cluster add-node --cluster-slave --cluster-master-id 45c2384f4af680feb8739b833d2cd5e1bd8ae564 192.168.10.132:8002 192.168.10.131:7001
>>> Adding node 192.168.10.132:8002 to cluster 192.168.10.131:7001
>>> Performing Cluster Check (using node 192.168.10.131:7001)
M: 45c2384f4af680feb8739b833d2cd5e1bd8ae564 192.168.10.131:7001
   slots:[5461-10922] (5462 slots) master
M: 964771d581fa929db961b0412af173c19c2f0ba2 192.168.10.130:7000
   slots:[0-5460] (5461 slots) master
   1 additional replica(s)
S: 60769173b134b80e9cda5259862991a8a48e1cc7 192.168.10.131:8001
   slots: (0 slots) slave
   replicates 964771d581fa929db961b0412af173c19c2f0ba2
M: 99498d8e77e29db7945848fe2add7f79020e9623 192.168.10.132:7002
   slots:[10923-16383] (5461 slots) master
[OK] All nodes agree about slots configuration.
>>> Check for open slots...
>>> Check slots coverage...
[OK] All 16384 slots covered.
>>> Send CLUSTER MEET to node 192.168.10.132:8002 to make it join the cluster.
Waiting for the cluster to join

>>> Configure node as replica of 192.168.10.131:7001.
[OK] New node added correctly.

# 10.130:8000 的从节点加入到 132:7002 的主节点
[root@redis0 ~]# redis-cli -a redispwd --cluster add-node --cluster-slave --cluster-master-id 99498d8e77e29db7945848fe2add7f79020e9623 192.168.10.130:8000 192.168.10.132:7002
>>> Adding node 192.168.10.130:8000 to cluster 192.168.10.132:7002
>>> Performing Cluster Check (using node 192.168.10.132:7002)
M: 99498d8e77e29db7945848fe2add7f79020e9623 192.168.10.132:7002
   slots:[10923-16383] (5461 slots) master
M: 45c2384f4af680feb8739b833d2cd5e1bd8ae564 192.168.10.131:7001
   slots:[5461-10922] (5462 slots) master
   1 additional replica(s)
M: 964771d581fa929db961b0412af173c19c2f0ba2 192.168.10.130:7000
   slots:[0-5460] (5461 slots) master
   1 additional replica(s)
S: ec26856e50b5779a25f5623ea0a88babb2ae206e 192.168.10.132:8002
   slots: (0 slots) slave
   replicates 45c2384f4af680feb8739b833d2cd5e1bd8ae564
S: 60769173b134b80e9cda5259862991a8a48e1cc7 192.168.10.131:8001
   slots: (0 slots) slave
   replicates 964771d581fa929db961b0412af173c19c2f0ba2
[OK] All nodes agree about slots configuration.
>>> Check for open slots...
>>> Check slots coverage...
[OK] All 16384 slots covered.
>>> Send CLUSTER MEET to node 192.168.10.130:8000 to make it join the cluster.
Waiting for the cluster to join

>>> Configure node as replica of 192.168.10.132:7002.
[OK] New node added correctly.
~~~

~~~shell
# 加入从节点后查看节点状态和各自角色：  (在任何一个节点操作即可，下面以130:7000redis为例)
[root@redis0 ~]# redis-cli -a redispwd -p 7000 cluster nodes
60769... 192.168.10.131:8001@18001 slave 96477... 0 1762150534627 1 connected
9aac3... 192.168.10.130:8000@18000 slave 99498... 0 1762150532000 3 connected
45c23... 192.168.10.131:7001@17001 master - 0 1762150534000 2 connected 5461-10922
99498... 192.168.10.132:7002@17002 master - 0 1762150533623 3 connected 10923-16383
ec268... 192.168.10.132:8002@18002 slave 45c23... 0 1762150533000 2 connected
96477... 192.168.10.130:7000@17000 myself,master - 0 1762150531000 1 connected 0-5460
~~~



## 2. 高可用故障切换

验证 Cluster集群 主从的高可用切换

> ps：在任何一节操作即可，下面以 130:7000 的 redis 为例操作



1、停止其中 130:7000 的主库redis，查看 131:8001 的从库 是否能提升为主库

~~~shell
[root@redis0 ~]# ps -ef |grep redis
root       7395      1  0 10:23 ?        00:01:05 redis-server 0.0.0.0:7000 [cluster]
root       7457      1  0 12:55 ?        00:00:21 redis-server 0.0.0.0:8000 [cluster]
root       7499   1576  0 14:23 pts/0    00:00:00 grep --color=auto redis
[root@redis0 ~]# kill 7395
[root@redis0 ~]# ps -ef |grep redis
root       7457      1  0 12:55 ?        00:00:21 redis-server 0.0.0.0:8000 [cluster]
root       7501   1576  0 14:23 pts/0    00:00:00 grep --color=auto redis
~~~



2、以130:8000 的redis作为入口，查看节点状态和角色信息，原主130:7000 宕机，对应的原从131:8001 提升为了新主

~~~shell
[root@redis0 ~]# redis-cli -a redispwd -p 8000 cluster nodes
ec268... 192.168.10.132:8002@18002 slave 45c23... 0 1762151099550 2 connected
60769... 192.168.10.131:8001@18001 master - 0 1762151100552 4 connected 0-5460
# 原从131:8001提升为了新主
9aac3... 192.168.10.130:8000@18000 myself,slave 99498... 0 1762151097000 3 connected
99498... 192.168.10.132:7002@17002 master - 0 1762151098545 3 connected 10923-16383
45c23... 192.168.10.131:7001@17001 master - 0 1762151099000 2 connected 5461-10922
96477... 192.168.10.130:7000@17000 master,fail - 1762151012136 1762151009000 1 disconnected # 原主宕机
~~~



3、当原主 130:7000 redis恢复后，原主自动作为从角色

~~~shell
[root@redis0 ~]# redis-server /data/cluster/7000/redis.conf
[root@redis0 ~]# ps -ef |grep redis
root       7457      1  0 12:55 ?        00:00:25 redis-server 0.0.0.0:8000 [cluster]
root       7504      1  3 14:30 ?        00:00:00 redis-server 0.0.0.0:7000 [cluster]
root       7510   1576  0 14:30 pts/0    00:00:00 grep --color=auto redis
~~~

~~~shell
[root@redis0 ~]# redis-cli -a redispwd -p 7000 cluster nodes
99498... 192.168.10.132:7002@17002 master - 0 1762151439811 3 connected 10923-16383
96477... 192.168.10.130:7000@17000 myself,slave 60769... 0 1762151436000 4 connected
# 原主变成从角色
9aac3... 192.168.10.130:8000@18000 slave 99498... 0 1762151439000 3 connected
45c23... 192.168.10.131:7001@17001 master - 0 1762151437801 2 connected 5461-10922
ec268... 192.168.10.132:8002@18002 slave 45c23... 0 1762151438000 2 connected
60769... 192.168.10.131:8001@18001 master - 0 1762151440000 4 connected 0-5460
~~~



4、如果还是习惯于让原来主库作为作为主库，可以用下面命令，手动提升为主库

从库手动提升为主库的方法： `cluster failover`

~~~shell
# 登录 原主库现从库redis:130:7000
[root@redis0 ~]# redis-cli -a redispwd -p 7000
127.0.0.1:7000> info Replication
# Replication
role:slave
master_host:192.168.10.131
master_port:8001
master_link_status:up
...

127.0.0.1:7000> cluster failover
OK

127.0.0.1:7000> info Replication
# Replication
role:master
connected_slaves:1
slave0:ip=192.168.10.131,port=8001,state=online,offset=1484,lag=1
...

[root@redis0 ~]# redis-cli -a redispwd -p 7000 cluster nodes
99498... 192.168.10.132:7002@17002 master - 0 1762151690459 3 connected 10923-16383
96477... 192.168.10.130:7000@17000 myself,master - 0 1762151687000 5 connected 0-5460
# 恢复主状态
9aac3... 192.168.10.130:8000@18000 slave 99498... 0 1762151689000 3 connected
45c23... 192.168.10.131:7001@17001 master - 0 1762151688000 2 connected 5461-10922
ec268... 192.168.10.132:8002@18002 slave 45c23... 0 1762151688451 2 connected
60769... 192.168.10.131:8001@18001 slave 96477... 0 1762151690000 5 connected
# 继续变成从状态
~~~



# 4、redis cluster 集群节点增删

## 1. 新增集群节点

1、首先搭建 3主3从（见前面，略）



2、创建新节点（10.133）主、从redis。拷贝 redis 的二进制启动文件到新节点、修改 redis 配置文件

~~~shell
[root@redis0 ~]# scp /usr/local/bin/redis-* root@192.168.10.133:/usr/local/bin/
The authenticity of host '192.168.10.133 (192.168.10.133)' can't be established.
ECDSA key fingerprint is SHA256:bcIew+Y3fFzdTNf5W8/HKyQNPQvFHNBLAmE6yanTZ+w.
ECDSA key fingerprint is MD5:d4:cc:c1:f6:f9:e0:0a:6d:5c:f7:b2:5c:c9:3c:73:60.
Are you sure you want to continue connecting (yes/no)? yes
Warning: Permanently added '192.168.10.133' (ECDSA) to the list of known hosts.

[root@redis3 ~]# redis-server -v
Redis server v=6.2.1 sha=00000000:0 malloc=jemalloc-5.1.0 bits=64 build=48616c70e3166ea2
[root@redis3 ~]# mkdir /data/cluster/7003 -p
[root@redis3 ~]# mkdir /data/cluster/7004 -p
~~~



vim /data/cluster/7003/redis.conf、/data/cluster/7004/redis.conf（端口、路径、密码都进行修改即可）

~~~shell
cluster-enabled yes
port 7000
dir "/data/cluster/7000"
logfile "redis.log"
pidfile "redis.pid"
daemonize yes
bind 0.0.0.0
requirepass redispwd
masterauth redispwd
...
~~~



启动两个新增准备作为主从的redis：

~~~shell
[root@redis3 ~]# redis-server /data/cluster/7003/redis.conf
[root@redis3 ~]# redis-server /data/cluster/7004/redis.conf
[root@redis3 ~]# ps -ef |grep redis
root       2046      1  0 14:55 ?        00:00:00 redis-server 0.0.0.0:7003 [cluster]
root       2052      1  0 14:55 ?        00:00:00 redis-server 0.0.0.0:7004 [cluster]
root       2058   1980  0 14:55 pts/0    00:00:00 grep --color=auto redis
~~~



3、在 redis集群 中加入一个 ==新的主节点==（在任意一台集群的节点操作即可，此处在 130:7000 的节点操作)

语法：`redis-cli -a redispwd --cluster add-node <新节点ip:新节点端口> <集群任意主节点ip:集群任意主节点对应端口>`

~~~shell
# 在130:7000节点操作，加入新主节点，133:7003
[root@redis0 ~]# redis-cli -a redispwd --cluster add-node 192.168.10.133:7003 192.168.10.130:7000
>>> Adding node 192.168.10.133:7003 to cluster 192.168.10.130:7000
>>> Performing Cluster Check (using node 192.168.10.130:7000)
M: 964771d581fa929db961b0412af173c19c2f0ba2 192.168.10.130:7000
   slots:[0-5460] (5461 slots) master
   1 additional replica(s)
M: 99498d8e77e29db7945848fe2add7f79020e9623 192.168.10.132:7002
   slots:[10923-16383] (5461 slots) master
   1 additional replica(s)
S: 9aac352a32e1b6ec2d37224c6b7c12f72170a04a 192.168.10.130:8000
   slots: (0 slots) slave
   replicates 99498d8e77e29db7945848fe2add7f79020e9623
M: 45c2384f4af680feb8739b833d2cd5e1bd8ae564 192.168.10.131:7001
   slots:[5461-10922] (5462 slots) master
   1 additional replica(s)
S: ec26856e50b5779a25f5623ea0a88babb2ae206e 192.168.10.132:8002
   slots: (0 slots) slave
   replicates 45c2384f4af680feb8739b833d2cd5e1bd8ae564
S: 60769173b134b80e9cda5259862991a8a48e1cc7 192.168.10.131:8001
   slots: (0 slots) slave
   replicates 964771d581fa929db961b0412af173c19c2f0ba2
[OK] All nodes agree about slots configuration.
>>> Check for open slots...
>>> Check slots coverage...
[OK] All 16384 slots covered.
>>> Send CLUSTER MEET to node 19
~~~

~~~shell
# 查看集群节点信息
[root@redis0 ~]# redis-cli -a redispwd -p 7000 cluster nodes
99498... 192.168.10.132:7002@17002 master - 0 1762153325458 3 connected 10923-16383
96477... 192.168.10.130:7000@17000 myself,master - 0 1762153325000 5 connected 0-5460
9aac3... 192.168.10.130:8000@18000 slave 99498... 0 1762153323000 3 connected
45c23... 192.168.10.131:7001@17001 master - 0 1762153326463 2 connected 5461-10922
bd351... 192.168.10.133:7003@17003 master - 0 1762153328531 0 connected	    # 新的主节点
ec268... 192.168.10.132:8002@18002 slave 45c23... 0 1762153326000 2 connected
60769... 192.168.10.131:8001@18001 slave 96477... 0 1762153327474 5 connected
~~~



4、在 redis 集群中加入一个新的 ==从节点==（在任意一台集群的节点操作即可，此处在130:7000节点机器操作，注意后面两个 ip 顺序即可）

~~~shell
# 注意：
# 如下命令后两个ip顺序不能颠倒，分别对应的一组主从ip顺序为：从redis的ip:从端口 主redis的ip:主端口
# 否则加入不成功
# 注意：这里主从都是10.133同一台服务器，实际生产环境还是建议分开两台服务器进行配置才行

[root@redis0 ~]# redis-cli -a redispwd --cluster add-node --cluster-slave --cluster-master-id bd3510cfd591fd4404d399266e04b43ef4c231c5 192.168.10.133:7004 192.168.10.133:7003
>>> Adding node 192.168.10.133:7004 to cluster 192.168.10.133:7003
>>> Performing Cluster Check (using node 192.168.10.133:7003)
M: bd3510cfd591fd4404d399266e04b43ef4c231c5 192.168.10.133:7003
   slots: (0 slots) master
S: ec26856e50b5779a25f5623ea0a88babb2ae206e 192.168.10.132:8002
   slots: (0 slots) slave
   replicates 45c2384f4af680feb8739b833d2cd5e1bd8ae564
M: 45c2384f4af680feb8739b833d2cd5e1bd8ae564 192.168.10.131:7001
   slots:[5461-10922] (5462 slots) master
   1 additional replica(s)
M: 99498d8e77e29db7945848fe2add7f79020e9623 192.168.10.132:7002
   slots:[10923-16383] (5461 slots) master
   1 additional replica(s)
S: 60769173b134b80e9cda5259862991a8a48e1cc7 192.168.10.131:8001
   slots: (0 slots) slave
   replicates 964771d581fa929db961b0412af173c19c2f0ba2
M: 964771d581fa929db961b0412af173c19c2f0ba2 192.168.10.130:7000
   slots:[0-5460] (5461 slots) master
   1 additional replica(s)
S: 9aac352a32e1b6ec2d37224c6b7c12f72170a04a 192.168.10.130:8000
   slots: (0 slots) slave
   replicates 99498d8e77e29db7945848fe2add7f79020e9623
[OK] All nodes agree about slots configuration.
>>> Check for open slots...
>>> Check slots coverage...
[OK] All 16384 slots covered.
>>> Send CLUSTER MEET to node 192.168.10.133:7004 to make it join the cluster.
Waiting for the cluster to join

>>> Configure node as replica of 192.168.10.133:7003.
[OK] New node added correctly.
~~~

~~~shell
# 查看集群节点信息
# 发现新增加主从节点没有问题，原来主节点都分配了槽位，但新主节点没有分配槽位，所以也不会有数据
[root@redis0 ~]# redis-cli -a redispwd -p 7000 cluster nodes
a47b3... 192.168.10.133:7004@17004 slave bd351... 0 1762153657000 0 connected
99498... 192.168.10.132:7002@17002 master - 0 1762153659524 3 connected 10923-16383
96477... 192.168.10.130:7000@17000 myself,master - 0 1762153656000 5 connected 0-5460
9aac3... 192.168.10.130:8000@18000 slave 99498... 0 1762153656000 3 connected
45c23... 192.168.10.131:7001@17001 master - 0 1762153654492 2 connected 5461-10922
bd351... 192.168.10.133:7003@17003 master - 0 1762153656500 0 connected
ec268... 192.168.10.132:8002@18002 slave 45c23... 0 1762153658000 2 connected
60769... 192.168.10.131:8001@18001 slave 96477... 0 1762153658519 5 connected
~~~



## 2. 给主节点分配槽位

1、给新加 ==主 redis 分配槽位== （在集群中任何一个节点操作即可，此处以130:7000节点上操作）

~~~shell
# 注意槽位分配，可以将某个节点槽位分到新节点，也可将所有主节点再做一个平均分配
# 若选择所有主节点再做平均分配，当数据量大的时候，处理速度不会很快
# 所以建议是将某个节点的槽位进行分配到新的节点

# 此处是从130:7000主节点的槽位移动到新主节点一部分
[root@redis0 ~]# redis-cli -a redispwd --cluster reshard 192.168.10.130:7000
>>> Performing Cluster Check (using node 192.168.10.130:7000)
M: 964771d581fa929db961b0412af173c19c2f0ba2 192.168.10.130:7000
   slots:[0-5460] (5461 slots) master
   1 additional replica(s)
S: a47b3d0dd2b8bd72ac3267738165bd65c8ee0d5b 192.168.10.133:7004
   slots: (0 slots) slave
   replicates bd3510cfd591fd4404d399266e04b43ef4c231c5
...
[OK] All nodes agree about slots configuration.
>>> Check for open slots...
>>> Check slots coverage...
[OK] All 16384 slots covered.
How many slots do you want to move (from 1 to 16384)? 2000		# 要分配出去多少个槽位
# 接收的redis的id节点，让133:7003接收
What is the receiving node ID? bd3510cfd591fd4404d399266e04b43ef4c231c5
Please enter all the source node IDs.
Type 'all' to use all the nodes as source nodes for the hash slots # all表示所有节点平分
Type 'done' once you entered all the source nodes IDs.			   # done表示选择结束
# 从哪个节点id移动过去（这里选的是130:7000节点）
Source node #1: 964771d581fa929db961b0412af173c19c2f0ba2
# 也可以选择从多个节点id移动过去,可输入多个节点id
Source node #2: done						# 选择完毕后，输入done让其操作
Ready to move 2000 slots.
  Source nodes:
    M: 964771d581fa929db961b0412af173c19c2f0ba2 192.168.10.130:7000
       slots:[0-5460] (5461 slots) master
       1 additional replica(s)
  Destination node:
    M: bd3510cfd591fd4404d399266e04b43ef4c231c5 192.168.10.133:7003
       slots: (0 slots) master
       1 additional replica(s)
  ...
~~~

~~~shell
# 移动完槽位后，重新查看集群节点和槽位信息：（在任意一个节点操作，此处以130:7000节点操作)
# 发现槽位从130:7000节点分走了2000个槽位给133:7003节点
[root@redis0 ~]# redis-cli -a redispwd -p 7000 cluster nodes
a47b3... 192.168.10.133:7004@17004 slave bd351... 0 1762154483697 7 connected
99498... 192.168.10.132:7002@17002 master - 0 1762154482694 3 connected 10923-16383
96477... 192.168.10.130:7000@17000 myself,master - 0 1762154480000 5 connected 2000-5460 # 130:7000节点的
9aac3... 192.168.10.130:8000@18000 slave 99498... 0 1762154483000 3 connected
45c23... 192.168.10.131:7001@17001 master - 0 1762154481000 2 connected 5461-10922
bd351... 192.168.10.133:7003@17003 master - 0 1762154483000 7 connected 0-1999	  # 133:7003节点有2000槽点
ec268... 192.168.10.132:8002@18002 slave 45c23... 0 1762154482000 2 connected
60769... 192.168.10.131:8001@18001 slave 96477... 0 1762154482000 5 connected
~~~



2、给新 主从redis 写入数据，验证能正常存放 和 获取数据 

> ps：在集群中任何一个节点操作即可，此处以 133:7003 节点上操作

~~~shell
[root@redis0 ~]# redis-cli -a redispwd -h 192.168.10.133 -p 7003 -c
192.168.10.133:7003> set k1 v1
-> Redirected to slot [12706] located at 192.168.10.132:7002   # 存的key在主节点132:7002
OK
192.168.10.132:7002> set k2 v2
-> Redirected to slot [449] located at 192.168.10.133:7003	  # 存的key在主节点133:7003
OK
192.168.10.133:7003> keys *			# 主节点133:7003只能看到自己的keys
1) "k2"
192.168.10.133:7003> get k1			# 主节点133:7003可以get到其他节点的key
-> Redirected to slot [12706] located at 192.168.10.132:7002
"v1"
192.168.10.132:7003> get k2
"v2"
~~~



## 3. 主从集群高可用切换

1、验证新 主从redis 的高可用切换（集群信息可在任意节点查看，停止 新主redis 在 192.168.10133 上操作）

~~~shell
# 1、停掉新主redis服务，查看新从提升为主
[root@redis3 ~]# ps -ef |grep redis
root       2046      1  0 14:55 ?        00:00:16 redis-server 0.0.0.0:7003 [cluster]
root       2052      1  0 14:55 ?        00:00:12 redis-server 0.0.0.0:7004 [cluster]
root       2104   1980  0 15:42 pts/0    00:00:00 grep --color=auto redis
[root@redis3 ~]# kill 2046
[root@redis3 ~]# ps -ef |grep redis
root       2052      1  0 14:55 ?        00:00:12 redis-server 0.0.0.0:7004 [cluster]
root       2106   1980  0 15:42 pts/0    00:00:00 grep --color=auto redis

# 2、查看集群节点信息，在133:7004上操作，发现新从133:7004提升为新主
[root@redis3 ~]# redis-cli -a redispwd -p 7004 cluster nodes
96477... 192.168.10.130:7000@17000 master - 0 1762155802000 5 connected 2000-5460
99498... 192.168.10.132:7002@17002 master - 0 1762155801631 3 connected 10923-16383
45c23... 192.168.10.131:7001@17001 master - 0 1762155803656 2 connected 5461-10922
ec268... 192.168.10.132:8002@18002 slave 45c23... 0 1762155802000 2 connected
bd351... 192.168.10.133:7003@17003 master,fail - 1762155761456 1762155756000 7 disconnected
9aac3... 192.168.10.130:8000@18000 slave 99498... 0 1762155801000 3 connected
60769... 192.168.10.131:8001@18001 slave 96477... 0 1762155804000 5 connected
a47b3... 192.168.10.133:7004@17004 myself,master - 0 1762155803000 8 connected 0-1999
~~~



2、新主恢复，自动转为从角色（在新主从133上操作）

~~~shell
# 原新主133:7003节点恢复
[root@redis3 ~]# redis-server /data/cluster/7003/redis.conf
[root@redis3 ~]# ps -ef |grep redis
root       2052      1  0 14:55 ?        00:00:14 redis-server 0.0.0.0:7004 [cluster]
root       2109      1  0 15:45 ?        00:00:00 redis-server 0.0.0.0:7003 [cluster]
root       2116   1980  0 15:45 pts/0    00:00:00 grep --color=auto redis

# 查看集群节点信息，发现原新主133:7003自动以从角色运行
[root@redis3 ~]# redis-cli -a redispwd -p 7004 cluster nodes
96477... 192.168.10.130:7000@17000 master - 0 1762155945258 5 connected 2000-5460
99498... 192.168.10.132:7002@17002 master - 0 1762155945759 3 connected 10923-16383
45c23... 192.168.10.131:7001@17001 master - 0 1762155946263 2 connected 5461-10922
ec268... 192.168.10.132:8002@18002 slave 45c23... 0 1762155947275 2 connected
bd351... 192.168.10.133:7003@17003 slave a47b3... 0 1762155946000 8 connected
9aac3... 192.168.10.130:8000@18000 slave 99498... 0 1762155948279 3 connected
60769... 192.168.10.131:8001@18001 slave 96477... 0 1762155947000 5 connected
a47b3... 192.168.10.133:7004@17004 myself,master - 0 1762155946000 8 connected 0-1999
~~~



3、同样的,可以将 原新主的从角色 提升为新主角色（跟前面集群操作一致，使用 `cluster failover` 命令即可）

详细操作见：3.4 高可用故障切换 - 4



## 4. 删除集群节点

删除 ==主节点和从节点==

> ps：删除 新主节点 和 新从节点，集群相关操作可在任意节点上操作。此处在 新主从 133 上操作



1、先移除 从库

> ps：由于没操作上面的 `cluster failover` 命令，新主从角色未切换，所以这里的 从库为 133:7003

~~~shell
# 移除从库格式：
redis-cli -a redispwd --cluster del-node <对应主库的ip:主端口> <对应从库的id>

# 从库移除之前可以有数据，但移除从库后会关闭从库，清空数据
~~~

~~~shell
# 查看集群的节点信息和id
[root@redis3 ~]# redis-cli -a redispwd -p 7004 cluster nodes

# 移除从库133:7003
[root@redis3 ~]# redis-cli -a redispwd --cluster del-node 192.168.10.133:7003 bd351..
>>> Removing node bd3510... from cluster 192.168.10.133:7003
>>> Sending CLUSTER FORGET messages to the cluster...
>>> Sending CLUSTER RESET SOFT to the deleted node.

# 再次查看集群的节点信息和id，会发现7003节点已消失
[root@redis3 ~]# redis-cli -a redispwd -p 7004 cluster nodes
~~~



2、移除 主库 之前，需要移除卡槽，迁移数据（主节点 如果有数据，是删除不掉的）

~~~shell
# 无论之前分配槽位选择的是all还是其他节点id，但移除卡槽操作都要指定分配给哪个主节点进行接收
# 任意一个节点连接集群即可，重新分配槽位，将新主133:7004的槽位移动到130:7000

[root@redis0 ~]# redis-cli -a redispwd --cluster reshard 192.168.10.133:7004
>>> Performing Cluster Check (using node 192.168.10.133:7004)
...
[OK] All nodes agree about slots configuration.
>>> Check for open slots...
>>> Check slots coverage...
[OK] All 16384 slots covered.
How many slots do you want to move (from 1 to 16384)? 2000		# 移除多少个槽位
# 接收的redis的id节点，让130:7000接收
What is the receiving node ID? 964771d581fa929db961b0412af173c19c2f0ba2
Please enter all the source node IDs.
  Type 'all' to use all the nodes as source nodes for the hash slots.
  Type 'done' once you entered all the source nodes IDs.
# 把哪个节点槽位移走（这里选的是133:7004节点）
Source node #1: a47b3d0dd2b8bd72ac3267738165bd65c8ee0d5b
Source node #2: done					# 选择完毕后，输入done让其操作

Ready to move 2000 slots.
  Source nodes:
    M: a47b3d0dd2b8bd72ac3267738165bd65c8ee0d5b 192.168.10.133:7004
       slots:[0-1999] (2000 slots) master
  Destination node:
    M: 964771d581fa929db961b0412af173c19c2f0ba2 192.168.10.130:7000
       slots:[2000-5460] (3461 slots) master
       1 additional replica(s)
  ...
  
# 查看集群节点信息,133:7004的槽位已经转移给130:7000
[root@redis3 ~]# redis-cli -a redispwd -p 7004 cluster nodes
96477...2 192.168.10.130:7000@17000 master - 0 1762158329211 9 connected 0-5460			# 已恢复槽位
99498... 192.168.10.132:7002@17002 master - 0 1762158330216 3 connected 10923-16383
45c23... 192.168.10.131:7001@17001 master - 0 1762158326000 2 connected 5461-10922
ec268... 192.168.10.132:8002@18002 slave 45c23... 0 1762158329000 2 connected
9aac3... 192.168.10.130:8000@18000 slave 99498... 0 1762158330000 3 connected
60769... 192.168.10.131:8001@18001 slave 96477... 0 1762158328000 9 connected
a47b3... 192.168.10.133:7004@17004 myself,master - 0 1762158328000 8 connected			# 已转移槽位出去
~~~



3、再移除 新主库（我这里是 10.133:7004 主库）

~~~shell
# 集群移除主节点的格式：
redis-cli -a redispwd --cluster del-node <随便一个其他主节点:主端口>  <要移除新主节点的id>
~~~

~~~shell
# 这里在 130:7000 节点中操作
[root@redis0 ~]# redis-cli -a redispwd --cluster del-node 192.168.10.130:7000 a47b3d0dd2b8bd72ac3267738165bd65c8ee0d5b
>>> Removing node a47b3d0dd2b8bd72ac3267738165bd65c8ee0d5b from cluster 192.168.10.130:7000
>>> Sending CLUSTER FORGET messages to the cluster...
>>> Sending CLUSTER RESET SOFT to the deleted node.
~~~

~~~shell
# 在130:7000节点查看现在集群状态：发现 新主新从节点都已经移除出去
[root@redis0 ~]# redis-cli -a redispwd -p 7000 cluster nodes
99498... 192.168.10.132:7002@17002 master - 0 1762158812000 3 connected 10923-16383
96477... 192.168.10.130:7000@17000 myself,master - 0 1762158813000 9 connected 0-5460
9aac3... 192.168.10.130:8000@18000 slave 99498... 0 1762158813000 3 connected
45c23... 192.168.10.131:7001@17001 master - 0 1762158814010 2 connected 5461-10922
ec268... 192.168.10.132:8002@18002 slave 45c23... 0 1762158813002 2 connected
60769... 192.168.10.131:8001@18001 slave 96477... 0 1762158815014 9 connected
~~~



# 5、删除所有集群

删除 Redis 集群是一个**不可逆的操作**，这会清除所有节点上的数据以及集群配置信息

在执行之前，**请务必确保已经备份了重要数据**

~~~bash
# 1、依次登录到每一个 Redis 节点
redis-cli -a <密码> -p 7000

# 2、清空数据
127.0.0.1:7000> FLUSHALL

# 3、重置集群状态
127.0.0.1:7000> CLUSTER RESET HARD
~~~



# 6、迁移

参考：https://www.zhifeiya.cn/post/2025/3/21/c033064c5d204b23b4bf54a84bcf4ccc



## 1. 为什么数据迁移

常见迁移需求包括：

1. 服务器硬件升级（比如：从机械盘换SSD）；
2. 跨机房/跨地域迁移（比如：业务扩展需要）；
3. Redis版本升级（比如：从3.x升级到7.x）；
4. 数据合并/拆分（比如：业务调整导致）；
5. 云服务迁移（比如：自建Redis 迁移到 云Redis）；



## 2. Redis 迁移方法

### a. RDB/AOF文件迁移

~~~shell
# 源Redis执行（生产环境建议在从库操作）
redis-cli -h 127.0.0.1 -p 6379 save  		# 同步生成RDB文件
# 或者
redis-cli -h 127.0.0.1 -p 6379 bgsave 		# 后台生成RDB

# 查看RDB文件路径
redis-cli -h 127.0.0.1 -p 6379 config get dir
> 1) "dir"
> 2) "/var/lib/redis"

# 传输文件到目标服务器
scp /var/lib/redis/dump.rdb user@new_server:/data/redis/

# 目标服务器配置（redis.conf）
daemonize yes
dir /data/redis
dbfilename dump.rdb

# 重启目标Redis
systemctl restart redis-server
~~~

注意事项：

- 停机时间 = 生成RDB时间 + 传输时间；
- 确保目标 Redis版本 >= 源版本；
- 大数据集建议使用 bgsave 避免阻塞；
- 迁移后验证 key 数量：`redis-cli dbsize`；



### b. 主从复制迁移

~~~bash
# 确保主从的 /etc/redis.conf 如下配置信息需一直
masterauth "redispwd"
requirepass "redispwd"

# 且保证防火墙关闭/开启6379端口
~~~

~~~shell
# 目标Redis作为从库配置（目标服务器执行）
redis-cli -h <new_host> -p 6380 replicaof <old_host> 6379

# 查看同步状态（目标服务器）
redis-cli -h <new_host> -p 6380 info replication
# 输出应包含：
# role:slave
# master_host:old_host
# master_port:6379
# master_sync_in_progress:0
# master_sync_left_bytes:0

# 完成同步后解除主从关系
redis-cli -h <new_host> -p 6380 replicaof no one
~~~

注意事项：

- 使用 `redis-cli --rdb` 可获取实时RDB快照；
- 增量同步时注意 repl-backlog-size 配置；
- 网络不稳定时考虑中间代理层；



### c. 集群迁移

~~~shell
# 查看已有集群状态（假设在7000端口集群查看）
redis-cli -a redispwd -p 7000 cluster nodes

# 添加新节点到集群
# 新节点的配置（redis.conf）需要跟原集群配置一致
redis-cli --cluster add-node <new_node:7000> <任意existing_node:端口>

# 查看当前每个 Master 的槽位分布情况，避免迁移后导致槽位分布不均
redis-cli -a redispwd -p 7000 cluster nodes

# 方案一（手动分片）：重新分片（迁移数据）
redis-cli --cluster reshard <任意existing_node:端口> \
    --cluster-from all \
    --cluster-to <new_node_id> \
    --cluster-slots 4096 \
    --cluster-yes

# 方案二（自动分片）：自动平衡集群
redis-cli --cluster rebalance <任意existing_node:端口> \
    --cluster-use-empty-masters
    
# 移除旧节点
redis-cli --cluster del-node <任意existing_node:端口> <node_id_to_remove>
~~~

注意事项：

- 每个节点至少预留10%内存用于迁移缓冲区；
- 迁移过程中监控 `cluster_state` 状态；



### d. redis-shake 工具

阿里云开源工具

~~~shell
# shake.conf 配置文件示例
source.type: cluster
source.address: 192.168.10.100:7000;192.168.10.101:7001
target.type: standalone
target.address: 10.0.0.200:6379
key_whitelist: "user:*|order:*"  		# 只迁移特定前缀的key
parallel: 32                     		# 并发线程数
rewrite: true                   		# 覆盖目标已存在key
~~~

启动命令

~~~shell
./redis-shake.linux -type=sync -conf=shake.conf
~~~

注意事项：

- 调整 batch_size 参数（默认50）；
- 使用多个 redis-shake 实例并行迁移；
- 开启 TLS 加密传输；



### e. 阿里云 DTS

云服务商工具

虽然各云厂商的实现细节不同，但核心流程类似：

1. 创建双向同步任务；
2. 配置 白名单/黑名单；
3. 数据校验阶段；
4. 切换流量；
5. 同步追平后断开；



## 3. 迁移方案的选择矩阵

| 场景特征         | 推荐方案        | 预期耗时 | 风险等级 |
| ---------------- | --------------- | -------- | -------- |
| 小数据集停机迁移 | RDB文件迁移     | 分钟级   | ★☆☆☆☆    |
| 跨版本升级       | 主从复制        | 小时级   | ★★☆☆☆    |
| 集群扩容         | Cluster Reshard | 天级     | ★★★☆☆    |
| 混合云迁移       | redis-shake     | 小时级   | ★★★★☆    |
| 生产环境无缝切换 | 云服务DTS+双写  | 天级     | ★★☆☆☆    |



## 4. 迁移后操作

1、数据校验：使用 redis-full-check 工具

~~~shell
./redis-full-check -s "source_host:6379" -t "target_host:6380" -p 16
~~~



2、性能基准测试：

~~~shell
redis-benchmark -h target_host -p 6380 -c 100 -n 100000
~~~



3、监控预警配置：

~~~yaml
# Prometheus配置示例
- job_name: 'redis'
  static_configs:
  - targets: ['target_host:9121']
~~~



## 5. 总结

1. **事前**：容量规划 + 兼容检查 + 备份回滚方案；
2. **事中**：灰度迁移 + 实时监控 + 熔断机制；
3. **事后**：数据校验 + 性能测试 + 观察期；