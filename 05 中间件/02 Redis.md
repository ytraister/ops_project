# Redis

1、Redis 是一个缓存数据库，主要是做缓存；

>什么是缓存？也就是缓冲存储，也可以理解为挡箭牌，对后面的一个保护
>
>一般放在 mysql/oracle 等数据库前面，对数据库进行一个保护
>
>用户请求数据时，第一次先请求 redis，redis 里没有，就请求后台 mysql 数据库，返回数据时会存放到 redis 里缓存一份
>
>当下一次请求同样的数据时，就可以直接请求 redis 拿到数据，防止对数据库的频繁访问，减轻后台数据库的压力

2、Redis 是一种 ==内存型的 nosql 数据库==，一般是用来缓存加速的，并且能够支持数据持久化存储，可以将数据持久化到硬盘上；

3、Redis 存储数据的方式是以 ==key-value== 形式；

4、Redis 数据类型支持：字符串、列表、哈希等多种类型；



# 1、Redis 常用数据类型

Redis 常用数据类型：

字符串、列表、集合、hash哈希、发布和订阅



## 1. 字符串

~~~shell
>set name aaa				# 增加key并赋值
>keys *                     # 显示所有的key
>get name                   # 获取key的值
>set name bbb               # 重新给key赋值
>del name                   # 删除key
~~~



大小写问题：命令不区分大小写，但是 key 区分大小写

~~~shell
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> set name ccc
OK
127.0.0.1:6379> set Name xxx
OK
127.0.0.1:6379> get name
"ccc"
127.0.0.1:6379> get Name
"xxx"
127.0.0.1:6379> GET name
"ccc"
127.0.0.1:6379> GET Name
"xxx"
~~~



非交互式操作 Redis

~~~shell
[root@redis1 ~]# redis-cli -a redispwd set name abc888
OK

[root@redis1 ~]# redis-cli -a redispwd get name
"abc888"

[root@redis1 ~]# redis-cli -a redispwd del name
(integer) 1
~~~



使用 Shell 批量写入数据并获取

~~~shell
for i in $(seq -w 10);do redis-cli -a redispwd set name${i} test${i}; redis-cli -a redispwd get name${i}; done 2>/dev/null
~~~



## 2. 列表

列表特点：列表是有顺序的、可写入重复的数据



**列表右添加 rpush **
如：['s1','s2','s3',...]

~~~shell
127.0.0.1:6379> rpush names s1			# 依次在列表右侧逐步添加数据，起初列表可以为空
(integer) 1
127.0.0.1:6379> rpush names s2
(integer) 2
127.0.0.1:6379> rpush names s3
(integer) 3
127.0.0.1:6379> rpush names s4
(integer) 4
127.0.0.1:6379> rpush names s1			# 列表中添加一个重复的数据
(integer) 5
127.0.0.1:6379> lrange names 0 -1		# -1表示最后一个数，该命令列出所有的列表值
1) "s1"
2) "s2"
3) "s3"
4) "s4"
5) "s1"
127.0.0.1:6379> llen names				# 列出列表的长度
(integer) 5
~~~

> ps：Redis 列表的读取说明（`lrange names 0 -1`）：
>
> - 0代表第一个值，1代表第二个值等，2代表第三个值，...
> - -1代表最后一个值，-2代表倒数二个值...



**列表左添加 lpush**
如：['...','b3','b2','b1']

~~~shell
127.0.0.1:6379> lpush names2 b1			# 依次在列表左侧逐步添加数据，起初列表可以为空
(integer) 1
127.0.0.1:6379> lpush names2 b2
(integer) 2
127.0.0.1:6379> lpush names2 b3
(integer) 3
127.0.0.1:6379> lpush names2 b4
(integer) 4
127.0.0.1:6379> lpush names2 b1
(integer) 5
127.0.0.1:6379> lrange names2 0 -1
1) "b1"
2) "b4"
3) "b3"
4) "b2"
5) "b1"
127.0.0.1:6379> lrange names2 0 1
1) "b1"
2) "b4"
127.0.0.1:6379> llen names2
(integer) 5
~~~



**列表元素的删除**

~~~shell
# 移除列表中的其中一个值
# 因为列表中元素是可以重复的,需要指定移除几个元素,1,2,3...
127.0.0.1:6379> lrem names 1 s1			# 1表示一个元素，这里只删除了1个s1元素
(integer) 1
127.0.0.1:6379> lrange names 0 -1
1) "s2"
2) "s3"
3) "s4"
4) "s1"

# 移除列表中所有重复的值
127.0.0.1:6379> lrem names2 0 b1		# 0是代表移除所有个指定的元素
(integer) 2
127.0.0.1:6379> 
127.0.0.1:6379> lrange names2 0 -1
1) "b4"
2) "b3"
3) "b2"

# 列表弹出元素
127.0.0.1:6379> lpop names				# 左弹出（删除1个左元素）
"s2"
127.0.0.1:6379> rpop names2				# 右弹出（删除1个右元素）
"b2"
127.0.0.1:6379> lrange names 0 -1
1) "s3"
2) "s4"
3) "s1"
~~~



## 3. 集合

集合特点：无顺序的、不重复的



**集合的操作**

~~~shell
127.0.0.1:6379> sadd jh j1		# 创建集合并添加元素，集合事先可以没有元素
(integer) 1
127.0.0.1:6379> sadd jh j2
(integer) 1
127.0.0.1:6379> sadd jh j3
(integer) 1
127.0.0.1:6379> sadd jh j4
(integer) 1
127.0.0.1:6379> sadd jh j1		# 集合中添加一个重复的元素，会添加失败，因为集合不允许元素重复
(integer) 0
127.0.0.1:6379> smembers jh		# 列出集合中的所有元素
1) "j4"
2) "j3"
3) "j2"
4) "j1"
~~~



**集合的删除**

~~~shell
127.0.0.1:6379> srem jh j1			# 删除集合中的元素j1
(integer) 1
127.0.0.1:6379> spop jh				# 集合随机弹出一个元素
"j4"
127.0.0.1:6379> smembers jh
1) "j2"
2) "j3"
~~~



**判断元素是否在集合里**

~~~shell
127.0.0.1:6379> sismember jh j1		# 0代表不在，1代表在
(integer) 0
~~~



## 4. 哈希

**Hash写入**

~~~~shell
# 创建一个hash名字haxi,在名字里面插入值（值都是以k-v形式的，可以多插入几对值）
127.0.0.1:6379> hset haxi name ha
(integer) 1
127.0.0.1:6379> hset haxi location bj
(integer) 1
127.0.0.1:6379> hset haxi age 18
(integer) 1
127.0.0.1:6379> hset haxi sex man
(integer) 1
~~~~



**Hash获取**

~~~shell
127.0.0.1:6379> hgetall haxi		# 获取全部
1) "name"
2) "ha"
3) "location"
4) "bj"
5) "age"
6) "18"
7) "sex"
8) "man"
127.0.0.1:6379> hget haxi name		# 获取hash名字里的单个key的值
"ha"
~~~



**Hash删除**

~~~shell
127.0.0.1:6379> hdel haxi age		# 删除hash名字的单个key
(integer) 1
127.0.0.1:6379> del haxi			# 删除整个hash
(integer) 1
127.0.0.1:6379> hgetall haxi
(empty array)
~~~



**Hash批量添加**

~~~shell
127.0.0.1:6379> hmset haxi name hx666 age 20 location bj sex man
OK
127.0.0.1:6379> hgetall haxi
1) "name"
2) "hx666"
3) "age"
4) "20"
5) "location"
6) "bj"
7) "sex"
8) "man"
~~~



## 5. 发布订阅

~~~shell
127.0.0.1:6379> subscribe fabu					 # 订阅一个频道，可以开多个窗口都订阅这个频道
Reading messages... (press Ctrl-C to quit)
1) "subscribe"
2) "fabu"
3) (integer) 1

# 另开一个窗口，往这个订阅频道里发送数据，这样订阅频道的窗口都能收到该数据
127.0.0.1:6379> publish fabu "name shi, age 20, sex man"
(integer) 1

# 返回到订阅的终端窗口，可发现如下：
127.0.0.1:6379> subscribe fabu
Reading messages... (press Ctrl-C to quit)
1) "subscribe"
2) "fabu"
3) (integer) 1
1) "message"
2) "fabu"
3) "name shi, age 20, sex man"
~~~

<img src="assets\2-1.png" width="50%">



# 2、Redis 库切换

1、配置文件查看 Redis 有多少个库？

~~~shell
# 默认是16个
[root@redis1 ~]# grep databases /etc/redis.conf
databases 16
~~~



2、Redis 数据库的切换

~~~shell
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> select 0
OK
127.0.0.1:6379> select 1
OK
127.0.0.1:6379[1]> select 2					# 会显示当前所在的库为[1]
OK
127.0.0.1:6379[2]> select 16				# 切换不成功 库是从0开始 1-15
(error) ERR DB index is out of range
~~~



3、不同的库数据是独立的

~~~shell
127.0.0.1:6379> select 0				# 默认也是0库，默认操作的都是0库
OK
127.0.0.1:6379> set name s1
OK
127.0.0.1:6379> get name
"s1"
127.0.0.1:6379> select 2
OK
127.0.0.1:6379[2]> set name s2
OK
127.0.0.1:6379[2]> get name
"s2"
~~~



# 3、Redis 运维监控命令

1、查看 key

~~~shell
# 随机获取一个key
127.0.0.1:6379> randomkey			
"names"
127.0.0.1:6379> randomkey
"names2"

# 查看所有key，注意阻塞,如果key量特别大时候，容易卡死阻塞，上千万上百万时候容易阻塞
127.0.0.1:6379> keys *				
 1) "name02"
 2) "name10"
 3) "name06"
 4) "jh"
 5) "Name"
 6) "name08"
 7) "haxi"
 8) "name04"
 9) "name07"
10) "name"
11) "name01"
12) "names2"
13) "name09"
14) "name05"
15) "names"
16) "name03"

# 建议使用此查询方法,每次获取11个key，可以循环获取，直到获取所有key
# 从编号0开始，中间会有一个编号提示（类似索引编号)
# 按编号提示依次循环获取，直到编号为0即表示获取完所有的key
127.0.0.1:6379> scan 0
1) "13"
2)  1) "name02"
    2) "name"
    3) "jh"
    4) "Name"
    5) "name01"
    6) "haxi"
    7) "name04"
    8) "name07"
    9) "name05"
   10) "name08"
127.0.0.1:6379> scan 13
1) "0"
2) 1) "names2"
   2) "name09"
   3) "name10"
   4) "name06"
   5) "names"
   6) "name03"
~~~



使用 Shell 批量写入数据并获取

~~~shell
for i in $(seq -w 50);do redis-cli -a redispwd set name${i} test${i}; redis-cli -a redispwd get name${i}; done 2>/dev/null
~~~



2、监控命令

~~~shell
# 监控Redis状态
[root@redis1 ~]# redis-cli -a redispwd --stat
------- data ------ --------------------- load -------------------- - child -
keys       mem      clients blocked requests            connections          
57         857.83K  1       0       339 (+0)            134         
57         857.83K  1       0       340 (+1)            134         
57         857.83K  1       0       341 (+1)            134         
57         857.83K  1       0       342 (+1)            134
~~~

- keys：显示多少个key（把所有数据库的 key 都加起来）；
- mem：内存占用多少；
- clients：客户端有多少；
- requests：redis的requests请求数是多少；
- connections：connections是多少连接；



~~~shell
# 监控数据操作
[root@redis1 ~]# redis-cli -a redispwd monitor
OK
1761899745.962292 [0 127.0.0.1:56438] "COMMAND"
1761899772.745413 [0 127.0.0.1:56438] "RANDOMKEY"
1761899773.925540 [0 127.0.0.1:56438] "RANDOMKEY"
1761899780.901513 [0 127.0.0.1:56438] "SCAN" "0"

# 交互式阻塞状态，当有对数据进行操作时会记录
# 另开一个终端窗口，执行查询命令后，可在 monitor 监控看到如下信息
# 操作的命令，如：增加、删除数据等都会监控到
~~~



3、高级监控

~~~shell
# 监控系统
[root@redis1 ~]# redis-cli -a redispwd info
Server: 							# 服务器信息
Clients:                            # 客户端信息
Memory:                             # Redis内存占用
   used_memory                      # 数据占用内存
   used_memory_rss                  # 实际使用内存
   mem_fragmentation_ratio          # 内存碎片化
   maxmemory                        # 最大内存限制
Persistence:                        # 持久化存储信息
   rdb_*
   aof_enabled:0                    # 默认aof是关闭的
Stats:                              # 状态信息，是监控重点
Replication:                        # 主从状态监控和哨兵信息
   role:master
   connected_slaves:0
CPU:                                # sys、user占用
Cluster:                            # Redis集群信息
Keyspace:                           # 键的分布信息，key的分布的库和过期时间等信息
~~~



4、单独查看某块内容

~~~shell
redis-cli -a redispwd info Server
redis-cli -a redispwd info Clients
redis-cli -a redispwd info Memory
redis-cli -a redispwd info Persistence
redis-cli -a redispwd info Stats
redis-cli -a redispwd info Replication
redis-cli -a redispwd info CPU
redis-cli -a redispwd info Cluster
redis-cli -a redispwd info Keyspace

[root@redis1 ~]# redis-cli -a redispwd info Cluster
# Cluster
cluster_enabled:0
~~~



# 4、Redis 配置动态更新和写入

1、Redis 更新配置的两种方式

- 重启更新，需要修改配置文件，然后重启；
- 实时更新，不需要重启；



重启更新密码：

~~~shell
vim /etc/redis.conf
requirepass redispwd666
~~~



动态更新密码：

~~~shell
>config get requirepass
>config set requirepass redispwd
>config rewrite                         # 运行时配置写入配置文件
~~~

> 如果是Docker方式运行的redis，需要在宿主机上修改redis.conf配置文件。然后执行如下命令进行重载才会更新：
> docker compose up -d --force-recreate redis



2、大部分配置都能通过 config 命令进行更改，然后写入配置文件（使用比较方便)

例如：修改 redis 最大连接数

~~~shell
# 查看redis允许的最大连接数
127.0.0.1:6379> config get maxclients		# 默认最大客户端数为10000
1) "maxclients"
2) "10000"

# 修改 redis 最大连接数
127.0.0.1:6379> config set maxclients 20000
OK
127.0.0.1:6379> config get maxclients
1) "maxclients"
2) "20000"
~~~



# 5、多用户管理

老版本没有用户名，只有密码

Redis6 已经有用户名，==默认用户名 default==



1、列出所有用户，默认只有 default 超级用户，并查看 default 用户相关信息

~~~shell
[root@redis1 ~]# redis-cli -a redispwd

# 列出所有用户，默认用户是default
127.0.0.1:6379> acl list
1) "user default on #9cd9ab402f41... ~* &* +@all"

# 查看default用户的相关信息， default对所有key，所有命令均有权限（最高权限，是默认用户）
127.0.0.1:6379> acl getuser default
 1) "flags"
 2) 1) "on"
    2) "allkeys"							# 所有的key都有权限
    3) "allchannels"
    4) "allcommands"
 3) "passwords"
 4) 1) "9cd9ab402f41..."
 5) "commands"
 6) "+@all"									# 所有的命令都有权限
 7) "keys"
 8) 1) "*"
 9) "channels"
10) 1) "*"
~~~



2、查看所有的权限

~~~shell
127.0.0.1:6379> acl cat
 1) "keyspace"
 2) "read"
 3) "write"
 4) "set"
 5) "sortedset"
 6) "list"
 7) "hash"
 8) "string"
 9) "bitmap"
10) "hyperloglog"
11) "geo"
12) "stream"
13) "pubsub"
14) "admin"
15) "fast"
16) "slow"
17) "blocking"
18) "dangerous"
19) "connection"
20) "transaction"
21) "scripting"
~~~



3、创建用户并给用户授权

案例：创建 test 用户只给一个 get 命令权限（读权限），并且只能 get 是 name 开头的 key: name*

使用 default 默认用户登录 redis：

~~~shell
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> set name1 n1
OK
127.0.0.1:6379> set name2 n2
OK
127.0.0.1:6379> set name3 n3
OK
127.0.0.1:6379> set k1 v1
OK
127.0.0.1:6379> set k2 v2
OK
# 创建test用户，密码：testpwd   赋给get命令的权限，只对name开头的有get权限
127.0.0.1:6379> acl setuser test on >testpwd ~name* +get
OK
# 给test用户增加read权限，设置只对name开头的key有read权限
127.0.0.1:6379> acl setuser test on >testpwd ~name* +@read
OK
127.0.0.1:6379> acl getuser test				# 查看test用户的相关信息
 1) "flags"
 2) 1) "on"
    2) "allchannels"
 3) "passwords"
 4) 1) "a85b6a20813c31..."
 5) "commands"
 6) "-@all +@read"
 7) "keys"
 8) 1) "name*"
 9) "channels"
10) 1) "*"
~~~



使用 test 用户登录测试：

~~~shell
# 方法一，在 redis-cli 内进行用户认证
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> auth test testpwd
OK
127.0.0.1:6379> get name1
"n1"
127.0.0.1:6379> get name2
"n2"
127.0.0.1:6379> get k1
error NOPERM this user has no permissions to access one of the keys used as arguments

# 方法二，使用连接字符串（URI格式）
[root@redis1 ~]# redis-cli -u redis://test:testpwd@127.0.0.1:6379
127.0.0.1:6379> get name1
"n1"
127.0.0.1:6379> get name2
"n2"
127.0.0.1:6379> get k2
error NOPERM this user has no permissions to access one of the keys used as arguments
~~~



# 





# Redis 进阶

# 1、慢日志

若有人反馈 reids 慢，如何进行排查？

1、查看系统资源是否异常：内存占用、磁盘占用、磁盘 IO 读写、CPU等；

2、查看慢日志情况（比如 redis 数据较大，被执行了 `keys *` 命令，一直在查询的情况）；所以 `keys *` 命令慎用，用 `scan -0` 即可



## 1. 查看慢日志的默认配置

```shell
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> config get slow*			# 查看慢日志的配置
1) "slowlog-max-len"
2) "128"									# 最多记录128个
3) "slowlog-log-slower-than"
4) "10000"									# 默认超过10毫秒就会记录
```



## 2. 模拟慢日志

模拟数据量大的情形，并用 `keys *` 命令进行演示



1、修改慢日志的时间是1毫秒，查询超过1毫秒就为慢日志

```shell
# 设置慢日志的时间是1毫秒，查询超过1毫秒就为慢日志
127.0.0.1:6379> config set slowlog-log-slower-than 1000
OK
127.0.0.1:6379> config get slow*		# 查看慢日志的配置
1) "slowlog-max-len"
2) "128"
3) "slowlog-log-slower-than"
4) "1000"								# 1毫秒为慢日志,若看不出效果则改为0.1毫秒
```



2、使用 Shell 批量写入数据并获取，多写入些数据，方便查询数据大的时候产生慢日志

```shell
for i in $(seq -w 100000);do redis-cli -a redispwd set name${i} test${i}; redis-cli -a redispwd get name${i}; done 2>/dev/null
```



3、产生慢日志

另开终端，进行查询操作，模拟慢日志查询

```shell
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> keys *				# 查询一次，当操作时间大于1毫秒，就会产生一条慢日志
...
127.0.0.1:6379> keys *
...
127.0.0.1:6379> keys *
# 可以多查询几次，多获取几条慢日志
```



4、查询慢日志

```shell
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> slowlog get				# 默认获取最近10条
 1) 1) (integer) 11
    2) (integer) 1761980020
    3) (integer) 857
    4) 1) "COMMAND"
    5) "127.0.0.1:39478"
    6) ""
 2) 1) (integer) 10
    2) (integer) 1761979991
    3) (integer) 107
    4) 1) "set"
       2) "name002421"
       3) "test002421"
    5) "127.0.0.1:38512"
    6) ""
 3) 1) (integer) 9
    2) (integer) 1761979990
    3) (integer) 112
    4) 1) "get"
       2) "name002277"
    5) "127.0.0.1:37938"
    6) ""
 4) 1) (integer) 8
    2) (integer) 1761979990
    3) (integer) 152
    4) 1) "set"
       2) "name002260"
       3) "test002260"
    5) "127.0.0.1:37868"
    6) ""
 5) 1) (integer) 7
    2) (integer) 1761979989
    3) (integer) 107
    4) 1) "get"
       2) "name002141"
    5) "127.0.0.1:37394"
    6) ""
 6) 1) (integer) 6
    2) (integer) 1761979987
    3) (integer) 3791
    4) 1) "keys"
       2) "*"
    5) "127.0.0.1:44598"
    6) ""
 7) 1) (integer) 5
    2) (integer) 1761979986
    3) (integer) 3329
    4) 1) "keys"
       2) "*"
    5) "127.0.0.1:44598"
    6) ""
 8) 1) (integer) 4
    2) (integer) 1761979985
    3) (integer) 3325
    4) 1) "keys"
       2) "*"
    5) "127.0.0.1:44598"
    6) ""
 9) 1) (integer) 3
    2) (integer) 1761979983
    3) (integer) 3259
    4) 1) "keys"
       2) "*"
    5) "127.0.0.1:44598"
    6) ""
10) 1) (integer) 2
    2) (integer) 1761979981
    3) (integer) 3481
    4) 1) "keys"
       2) "*"
    5) "127.0.0.1:44598"
    6) ""

127.0.0.1:6379> slowlog get 5       # 获取5条
 1) 1) (integer) 11
    2) (integer) 1761980020
...

127.0.0.1:6379> slowlog len			# 慢日志量，查看慢日志的条数
(integer) 12

127.0.0.1:6379> slowlog reset		# 清空慢日志
OK

127.0.0.1:6379> slowlog len
(integer) 0
```



5、Slowlog 各字段解释

```shell
[root@redis1 ~]# redis-cli -a redispwd
Warning: Using a password with '-a' or '-u' option on the command line interface may not be safe.
127.0.0.1:6379> slowlog get			# 默认获取最近10条
 1) 1) (integer) 11					# 慢日志的id，从0开始，目前是第11个id
    2) (integer) 1761980020			# 时间戳（慢日志产生的时间点）
    3) (integer) 857				# 慢日志运行的时间8.57毫秒
    4) 1) "COMMAND"			# 产生慢日志的命令（一般是当数据量太多时候，运行keys *命令会比较慢）
    5) "127.0.0.1:39478"
    6) ""

# 时间戳（慢日志产生的时间点）可以通过 `date -d @1761980020` 命令，获取慢日志产生的时间
[root@redis1 ~]# date -d @1761980020
Sat Nov  1 14:53:40 CST 2025
```



# 2、key 的有效期

给 Redis 的 key 设置有效期，==1表示永久，-2代表Redis回收了（key 已经自动删除)==

```shell
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> set name test1			# 默认设置的key是永久有效的
OK
127.0.0.1:6379> get name
"test1"
127.0.0.1:6379> ttl name				# 查看key的状态（生命周期，-1表示永久有效）
(integer) -1

127.0.0.1:6379> expire name 20			# 方法1: 给key设置有效期，单位:秒，设置有效期是20s   
(integer) 1
127.0.0.1:6379> ttl name				# key的生命周期在慢慢减少
(integer) 9
127.0.0.1:6379> ttl name
(integer) 6
127.0.0.1:6379> ttl name
(integer) 2
127.0.0.1:6379> get name
(nil)

127.0.0.1:6379> set name2 test02 EX 20		# 方法2: 再创建key时候直接给key设置有效期:20s
OK
127.0.0.1:6379> ttl name2
(integer) 13
127.0.0.1:6379> get name2
"test02"
127.0.0.1:6379> get name2
(nil)
```



# 3、禁用危险命令

Redis 危险的命令有哪些？

```shell
> FLUSHALL			 # 会清空Redis所有数据
> FLUSHDB            # 会清除当前DB所有数据
> KEYS *             # 在键过多的时候使用会阻塞业务请求，比如有上千万数据时候，该命令会阻塞卡住
```



1、Redis 禁用危险命令的配置

禁用命令，需要修改 redis 的配置文件，然后重启 redis（只能修改配置文件，不能动态配置）

vim /etc/redis.conf

```shell
rename-command FLUSHALL ""
rename-command FLUSHDB ""
rename-command KEYS ""
```



2、测试命令是否失效

```shell
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> keys *
(error) ERR unknown command `keys`, with args beginning with: `*`, 		# 报错，运行不了

127.0.0.1:6379> flushall
(error) ERR unknown command `flushall`, with args beginning with: 
127.0.0.1:6379> 
```



# 4、自带压测工具介绍

```shell
[root@redis1 ~]# redis-benchmark --help
Usage: redis-benchmark [-h <host>] [-p <port>] [-c <clients>] [-n <requests>] [-k <boolean>]

 -h <hostname>      Server hostname (default 127.0.0.1)
 -c <clients>       Number of parallel connections (default 50)		# 默认的并发是50个
 -n <requests>      Total number of requests (default 100000)       # 默认有10万个请求
 
# 压测工具，基本对 redis 里的每一个命令都会进行测试一遍
# 用默认的并发50个，一共10万个请求对redis进行压测
[root@redis1 ~]# redis-benchmark -a redispwd
...
====== PING_INLINE ======                           # 测试PING     
  100000 requests completed in 2.00 seconds			# 一共处理了10万个PING请求，在2秒中完成
  50 parallel clients								# 50个并发
  3 bytes payload									# 每个请求数据量是3个字节
  keep alive: 1
  host configuration "save": 3600 1 300 100 60 10000
  host configuration "appendonly": no
  multi-thread: no

Latency by percentile distribution:
0.000% <= 0.335 milliseconds (cumulative count 23)
50.000% <= 0.679 milliseconds (cumulative count 50595)
75.000% <= 0.831 milliseconds (cumulative count 76175)
87.500% <= 0.911 milliseconds (cumulative count 88337)
...
100.000% <= 3.935 milliseconds (cumulative count 100000) 	# 测试PING延时

Cumulative distribution of latencies:
0.000% <= 0.103 milliseconds (cumulative count 0)
5.477% <= 0.407 milliseconds (cumulative count 5477)
20.763% <= 0.503 milliseconds (cumulative count 20763)
38.256% <= 0.607 milliseconds (cumulative count 38256)
...
100.000% <= 4.103 milliseconds (cumulative count 100000)

Summary:												# 测试每一个命令，最终给一个结果
  throughput summary: 49950.05 requests per second
  latency summary (msec):
          avg       min       p50       p95       p99       max
        0.692     0.328     0.679     0.991     1.407     3.935

...

====== SET ======								# 测试SET命令 
  100000 requests completed in 2.37 seconds		# 一共执行了10万次SET操作，在2.37秒中完成
  50 parallel clients							# 50个并发
  3 bytes payload								# 每个请求数据量是3个字节
  keep alive: 1
  host configuration "save": 3600 1 300 100 60 10000
  host configuration "appendonly": no
  multi-thread: no

Latency by percentile distribution:
0.000% <= 0.343 milliseconds (cumulative count 98)
50.000% <= 0.687 milliseconds (cumulative count 50091)
75.000% <= 0.839 milliseconds (cumulative count 75549)
87.500% <= 0.919 milliseconds (cumulative count 87762)
...
100.000% <= 337.151 milliseconds (cumulative count 100000)

Cumulative distribution of latencies:
0.000% <= 0.103 milliseconds (cumulative count 0)
5.026% <= 0.407 milliseconds (cumulative count 5026)
19.749% <= 0.503 milliseconds (cumulative count 19749)
36.695% <= 0.607 milliseconds (cumulative count 36695)
52.832% <= 0.703 milliseconds (cumulative count 52832)
...
100.000% <= 337.151 milliseconds (cumulative count 100000)

Summary:
  throughput summary: 42140.75 requests per second
  latency summary (msec):
          avg       min       p50       p95       p99       max
        0.876     0.336     0.687     1.007     1.575   337.151

# 将测试的结果输出到一个log文件
[root@redis1 ~]# redis-benchmark -a redispwd | tee /tmp/a.log

# 用默认的并发50个，一共10个请求对redis进行压测
[root@redis1 ~]# redis-benchmark -a redispwd -n 10
```



# 5、两种持久化方式存储

Redis 持久化存储的两种方式

- **RDB方式**：RDB 存储是 Redis 实现的一种存储机制（默认开启）；
- **AOF方式**：AOF 存储是直接把操作命令记录下来，保存到一个文件，类似 mysql 的 binlog 日志（默认关闭）；



## 1. Redis 的 RDB 持久化存储

Redis 默认是开启了 RDB 快照方式，提供持久化存储的功能

如果只让 Redis 做缓存的服务，不需要持久化时候，也可以关闭所有存储功能

```shell
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> config get dir				# 查看存储设置的路径
1) "dir"
2) "/data/redis"
127.0.0.1:6379> config get dbfilename		# 查看rdb存储的文件名，默认是dump.rdb文件
1) "dbfilename"
2) "dump.rdb"								# 该文件可以保证redis的数据不丢失

[root@redis1 ~]# ls /data/redis/
dump.rdb  redis.log  redis.pid

[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> config get save				# 查看rdb默认的存储机制配置
1) "save"
2) "3600 1 300 100 60 10000"
# 解读存储机制配置：
# 3600s(1个小时) 1(key的一个变化)、300s(5分钟) 100(key的变化)、60s(1分钟) 10000(key的变化)
# 即：key的变化越快，保存的就越频繁。 
# 60s中key变化了10000个，那么1分钟就会给你存上、1小时才变化1个key，就1小时给你存一次
# 更新得越频繁，保存得越频繁。另外，关闭redis服务器会立马触发rdb存储
```

```shell
# 验证 rdb 持久化存储
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> flushall
OK
127.0.0.1:6379> keys *
(empty array)

# 登录redis先设置一些数据
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> set k1 v1
OK
127.0.0.1:6379> set k2 v2
OK
127.0.0.1:6379> set k3 v3
OK
127.0.0.1:6379> keys *
1) "k2"
2) "k1"
3) "k3"
127.0.0.1:6379> quit

# 删除 rdb 持久化存储文件
[root@redis1 ~]# ls /data/redis/
dump.rdb  redis.log  redis.pid
[root@redis1 ~]# systemctl stop redis		# 停止redis，将持久化存储文件模拟删除
[root@redis1 ~]# mv /data/redis/dump.rdb /data/redis/dump.rdb.bak
[root@redis1 ~]# ls /data/redis/
dump.rdb.bak  redis.log
[root@redis1 ~]# systemctl start redis		# 再重新启动redis
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> keys *						# 发现持久化数据文件删除后，数据丢失
(empty array)
127.0.0.1:6379> quit

# 恢复数据
[root@redis1 ~]# systemctl stop redis
[root@redis1 ~]# mv /data/redis/dump.rdb.bak /data/redis/dump.rdb
mv: overwrite ‘/data/redis/dump.rdb’? y
[root@redis1 ~]# systemctl start redis
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> keys *
1) "k1"
2) "k2"
3) "k3"
127.0.0.1:6379> quit
```



案例：关闭 rdb 持久化

```shell
# 先删除rdb快照文件，否则即使关闭持久化，还会通过快照给还原过来
[root@redis1 ~]# systemctl stop redis
[root@redis1 ~]# rm -f /data/redis/dump.rdb
[root@redis1 ~]# vim /etc/redis.conf
save ""					# 添加，关闭持久化
#save 3600 1			# 注释如下3条配置
#save 300 100
#save 60 10000

# 重启redis
[root@redis1 ~]# systemctl restart redis
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> config get save				# 查看rdb持久化配置为空
1) "save"
2) ""
127.0.0.1:6379> set k11 v11					# 增加几个key的数据
OK
127.0.0.1:6379> set k12 v12
OK
127.0.0.1:6379> keys *						# 查看key
1) "k11"
2) "k12"
127.0.0.1:6379> quit

# 再次重启redis
[root@redis1 ~]# systemctl restart redis
[root@redis1 ~]# redis-cli -a redispwd		# 重新登录redis，发现重启后数据丢失
127.0.0.1:6379> keys *
(empty array)
```



## 2. Redis 的 AOF 持久化存储

AOF 存储默认是关闭的；

AOF 存储是把命令直接写入到文件中，文件会不断扩大；



1、开启 AOF 前先关闭 RDB（一般建议关闭，持久化存储用其中一种就行)，也能同时配置，同时配置时 AOF 优先

```shell
[root@redis1 ~]# vim /etc/redis.conf
save ""					# 添加，关闭持久化
#save 3600 1			# 注释如下3条配置
#save 300 100
#save 60 10000
```



2、开启 AOF 存储方式

```shell
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> config get append*				# 查看AOF状态，默认是关闭的
1) "appendonly"
2) "no"
3) "appendfilename"
4) "appendonly.aof"
5) "appendfsync"
6) "everysec"
127.0.0.1:6379> config set appendonly yes		# 开启AOF存储
OK
127.0.0.1:6379> config rewrite					# 写入配置文件
```

```shell
[root@redis1 ~]# grep appendonly /etc/redis.conf			# 查看redis配置文件
appendonly yes
appendfilename "appendonly.aof"

[root@redis1 ~]# ll /data/redis/appendonly.aof 				# 查看AOF文件的路径及大小
-rw-r--r-- 1 root root 118 Nov  1 16:17 /data/redis/appendonly.aof
```



3、AOF 存储是把命令直接写入到文件中（文件会不断扩大）

```shell
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> keys *
1) "k1"
2) "k3"
3) "k2"
127.0.0.1:6379> flushall
OK
127.0.0.1:6379> set a1 b1					# 登录redis写入测试数据
OK
127.0.0.1:6379> set a2 b2
OK
127.0.0.1:6379> keys *
1) "a2"
2) "a1"

[root@redis1 ~]# tail -12 /data/redis/appendonly.aof 		# 查看AOF文件记录的命令
set
$2
a1
$2
b1
*3
$3
set
$2
a2
$2
b2

[root@redis1 ~]# systemctl restart redis	# 重启redis
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> keys *						# 重新登录redis，数据还在，数据持久化没问题
1) "a2"
2) "a1"
127.0.0.1:6379> get a1
"b1"

[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> set k1 v1
OK
127.0.0.1:6379> set k2 v2
OK
127.0.0.1:6379> set k3 v3
OK
127.0.0.1:6379> set k4 v4
OK
127.0.0.1:6379> set k5 v5
OK
127.0.0.1:6379> set k6 v6
OK

[root@redis1 ~]# ll /data/redis/appendonly.aof 		# 当数据增大时，文件也是一直在增大的
-rw-r--r-- 1 root root 414 Nov  1 16:23 /data/redis/appendonly.aof
```



4、AOF 文件的重写

当 AOF 文件增大到一定程度，可以对它进行重写，重写 AOF 文件可以减小 AOF 文件的大小，数据不会减少



==重写方式有两种：手动重写 和 自动重写==

**手动重写：**

```shell
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> bgrewriteaof						# 手动重写AOF文件，重写后AOF文件会减小
Background append only file rewriting started

# 对比 aof 文件前后大小
[root@redis1 ~]# ll /data/redis/appendonly.aof 
-rw-r--r-- 1 root root 414 Nov  1 16:23 /data/redis/appendonly.aof
[root@redis1 ~]# ll /data/redis/appendonly.aof 
-rw-r--r-- 1 root root 153 Nov  1 16:29 /data/redis/appendonly.aof
```



**自动重写：**

```shell
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> config get *aof*		# 查看自动重写AOF文件的条件，重写后AOF文件会减小
 1) "aof-rewrite-incremental-fsync"
 2) "yes"
 3) "aof-load-truncated"
 4) "yes"
 5) "aof-use-rdb-preamble"
 6) "yes"
 7) "aof_rewrite_cpulist"
 8) ""
 9) "auto-aof-rewrite-percentage"
10) "100"								# 当达到100%增量的时候会触发AOF重写
11) "auto-aof-rewrite-min-size"
12) "67108864"							# AOF文件 >67M 时候触发AOF重写
13) "replicaof"
14) ""
```

演示：

```shell
[root@redis1 ~]# ll /data/redis/appendonly.aof 		# 先查看一下AOF文件的大小
-rw-r--r-- 1 root root 153 Nov  1 16:29 /data/redis/appendonly.aof

[root@redis1 ~]# redis-benchmark -a redispwd	# 使用压测工具触发写入数据，使AOF文件增大  

# 不断查看AOF文件的大小，发现逐渐增大，当>67M后，会变小，说明达到触发条件后，进行了自动重写
[root@redis1 ~]# ls -lh /data/redis/appendonly.aof
-rw-r--r-- 1 root root 62M Nov  1 16:35 /data/redis/appendonly.aof

[root@redis1 ~]# redis-benchmark -a redispwd		# 继续压测

[root@redis1 ~]# ls -lh /data/redis/appendonly.aof
-rw-r--r-- 1 root root 64M Nov  1 16:36 /data/redis/appendonly.aof
[root@redis1 ~]# ls -lh /data/redis/appendonly.aof
-rw-r--r-- 1 root root 66M Nov  1 16:36 /data/redis/appendonly.aof

# >67M后，会变小，说明进行了自动重写
[root@redis1 ~]# ls -lh /data/redis/appendonly.aof
-rw-r--r-- 1 root root 1.6M Nov  1 16:36 /data/redis/appendonly.aof
```



注意：自动触发重写在业务高峰期压力大，有可能会影响业务，可选择在压力小的时候脚本运行 `BGREWRITEAOF`



# 6、RDB 工具分析 key 的大小

**什么是Redis的大key？（BigKey）**

==BigKey（大key）==指的是 redis 中一些 key value 值很大，这些 key 在序列化与反序列化过程中花费的时间很大！

redis 存储数据的时候，当某个 key 的值比较大（包括字符串、列表等数据类型），key的数据越大，占用的内存和空间就越多



操作 bigkey 的通常比较耗时，也就意味着阻塞 Redis 可能性越大！占用的流量同时也会变得很大！

==大白话就是：bigkey 实际指一个 key 对应的 value 很大，占用的空间很大！==

> ps：
>
> - string 类型的数据：长度大于10K，认为是大key；
> - list 列表类型的数据：长度大于10240，认为是大key；



## 1. 制造两个不同的大key

1、批量写入1万个key，为了验证一下普通 key 和 大key 占用内存的情况，数据量小的时候，不好对比

```shell
for i in $(seq -w 10000);do redis-cli -a redispwd set name${i} test${i}; redis-cli -a redispwd get name${i}; done 2>/dev/null
```



2、字符串类型的大key：

```shell
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> set k1 xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx					# 制造一个字符串类型的大key
```



3、列表类型的大key：

```shell
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> lpush name yyyyyyyy			# 制造一个列表类型的大key
(integer) 1
127.0.0.1:6379> lpush name yyyyyyyy
(integer) 2
127.0.0.1:6379> lpush name yyyyyyyy
(integer) 3
127.0.0.1:6379> lpush name yyyyyyyy
(integer) 4
127.0.0.1:6379> lpush name yyyyyyyy
(integer) 5
...											# 列表左边添加元素，多添加一些
```



4、查看添加结果

```shell
[root@redis1 ~]# redis-cli -a redispwd
127.0.0.1:6379> keys *						# 查看所有的key
1) "name"
2) "k1"
3) "namexxx"
......

127.0.0.1:6379> llen name					# 查看字符串长度
(integer) 15

127.0.0.1:6379> lrange name 0 -1			# 查看列表元素
 1) "yyyyyyyy"
 2) "yyyyyyyy"
 3) "yyyyyyyy"
 4) "yyyyyyyy"
 5) "yyyyyyyy"
 6) "yyyyyyyy"
 7) "yyyyyyyy"
 8) "yyyyyyyy"
 9) "yyyyyyyy"
10) "yyyyyyyy"
11) "yyyyyyyy"
12) "yyyyyyyy"
13) "yyyyyyyy"
14) "yyyyyyyy"
15) "yyyyyyyy"
```



## 2. 扫描和分析大key

方法一：使用 redis 的大key工具

```shell
[root@redis1 ~]# redis-cli -a redispwd --bigkeys			# 扫描和分析redis的大key工具

# Scanning the entire keyspace to find biggest keys as well as
# average sizes per key type.  You can use -i 0.1 to sleep 0.1 sec
# per 100 SCAN commands (not usually needed).

[00.00%] Biggest string found so far '"name09014"' with 9 bytes
[15.18%] Biggest string found so far '"k1"' with 216 bytes
[81.50%] Biggest list   found so far '"name"' with 15 items

-------- summary -------

Sampled 10002 keys in the keyspace!
Total key length in bytes is 90006 (avg len 9.00)

Biggest   list found '"name"' has 15 items					# 查询到 list 大key 为name
Biggest string found '"k1"' has 216 bytes					# 查询到 string 大key 为k1

1 lists with 15 items (00.01% of keys, avg size 15.00)
0 hashs with 0 fields (00.00% of keys, avg size 0.00)
10001 strings with 90216 bytes (99.99% of keys, avg size 9.02)
0 streams with 0 entries (00.00% of keys, avg size 0.00)
0 sets with 0 members (00.00% of keys, avg size 0.00)
0 zsets with 0 members (00.00% of keys, avg size 0.00)
```



方法二：修改回 RDB 存储形式，再使用 RDB 工具分析大 key

使用 RDB 工具分析大 key，是通过 **dump.rdb 文件** 进行分析的

> ps：rdb 分析所有 key大小，建议拷贝到闲置的服务器进行分析



1、修改回 RDB 存储形式

```bash
[root@localhost ~]# redis-cli
127.0.0.1:6379> config get append*
1) "appendonly"
2) "yes"
3) "appendfilename"
4) "appendonly.aof"
5) "appendfsync"
6) "everysec"
127.0.0.1:6379> config set appendonly no
OK
127.0.0.1:6379> config rewrite
OK
[root@localhost /opt/redis]# systemctl stop redis
[root@localhost /opt/redis]# rm -rf appendonly.aof 
[root@localhost /opt/redis]# systemctl start redis
```



2、安装 RDB 工具

```shell
# 需要依赖python环境
[root@redis1 ~]# yum -y install python36
[root@redis1 ~]# yum -y groupinstall 'Development Tools'
[root@redis1 ~]# yum -y install python3-devel

# 安装rdb工具
[root@redis1 ~]# pip3 install rdbtools==0.1.15 -i https://mirrors.aliyun.com/pypi/simple/
[root@redis1 ~]# pip3 install python-lzf
```



3、制造两个不同的大key（继续前面 6.1 的制造操作）



4、使用 RDB 工具分析大 key

```bash
# 使用 rdb工具 分析大key并把结果输出到一个文件里，指定rdb文件
[root@redis1 ~]# cd /data/redis/
[root@redis1 ~]# rdb -c memory dump.rdb >/tmp/test.csv

# 查看文件，主要关心的是key和大小
[root@redis1 /data/redis]# cat /tmp/test.csv |head -5
database,type,key,size_in_bytes,encoding,num_elements,len_largest_element,expiry
0,string,name09014,72,string,9,9,
0,string,name02030,72,string,9,9,
0,string,name02004,72,string,9,9,
0,string,name05733,72,string,9,9,

# 按大小排序
[root@redis1 /data/redis]# cat /tmp/test.csv |sort -nrk 4 -t ',' |head -5
0,list,name,289,quicklist,15,8,
0,string,k1,272,string,216,216,
0,string,name10000,72,string,9,9,
0,string,name09999,72,string,9,9,
0,string,name09998,72,string,9,9,
```



## 3. 删除大key，观察性能分析

删除大key，观察性能分析，占用内存大的key已经消失

```shell
[root@redis1 /data/redis]# redis-cli -a redispwd
127.0.0.1:6379> del k1						# 删除一个大key
(integer) 1

# 发现占用内存大的k1已经消失
[root@redis1 /data/redis]# redis-cli -a redispwd --bigkeys

# Scanning the entire keyspace to find biggest keys as well as
# average sizes per key type.  You can use -i 0.1 to sleep 0.1 sec
# per 100 SCAN commands (not usually needed).

[00.00%] Biggest string found so far '"name09014"' with 9 bytes
[81.50%] Biggest list   found so far '"name"' with 15 items
```



# 7、缓存三难

Redis 缓存出现击穿、雪崩、穿透问题分别是什么原因？对应的解决方案有哪些？



## 1. 缓存击穿

原因：针对 **某个热点 Key**（如秒杀商品 ID），该 Key 失效的瞬间，恰好有大量请求同时访问，这些请求直接打到数据库，造成数据库瞬时压力骤增



解决方案：

- 热点 Key **设置永不过期**，由后台异步任务更新缓存；
- 使用 **互斥锁**（如 Redis 的 SETNX）：第一个请求命中锁后去数据库查数据并更新缓存，其他请求等待锁释放后直接查缓存；



## 2. 缓存雪崩

原因：**大量缓存 Key 在同一时间失效** 或者 **Redis 集群整体宕机**，导致所有请求直接穿透到数据库，数据库瞬间被压垮



解决方案：

- 缓存层面：给不同 Key 的过期时间 **添加随机值**（如基础过期时间 + 1~5 分钟），避免集体失效；搭建 Redis 高可用架构（主从 + 哨兵 / Redis Cluster），防止单点宕机；
- 数据库层面：添加 **限流、熔断** 机制（如 Sentinel），避免数据库被打垮；降级非核心业务接口；



## 3. 缓存穿透

原因：请求 **数据库中不存在的数据**（如用户 ID=-1），缓存中肯定没有该数据，导致请求每次都穿透到数据库，恶意攻击时会压垮数据库



解决方案：

- 缓存 **空值**：数据库查不到的数据，也在 Redis 中缓存一个空值（设置较短过期时间）；
- 前置校验：在网关层或业务层 **校验请求参数合法性**（如 ID 必须为正整数），拦截非法请求；
- 使用 **布隆过滤器**：将数据库所有存在的 Key 存入布隆过滤器，请求先通过过滤器判断 Key 是否存在，不存在则直接拦截；



# 8、补充

面试精选：

https://javabetter.cn/sidebar/sanfene/redis.html#_3-%F0%9F%8C%9Fredis%E6%9C%89%E5%93%AA%E4%BA%9B%E6%95%B0%E6%8D%AE%E7%B1%BB%E5%9E%8B



黑马视频：

https://www.bilibili.com/video/BV1cr4y1671t/?vd_source=3bfebb6a1fae642987b195a80d1b823bhttps://www.bilibili.com/video/BV1cr4y1671t/?vd_source=3bfebb6a1fae642987b195a80d1b823b



黑马视频文档：

Redis 基础篇笔记：https://cyborg2077.github.io/2022/10/21/RedisBasic/

Redis 实战篇笔记：https://cyborg2077.github.io/2022/10/22/RedisPractice/