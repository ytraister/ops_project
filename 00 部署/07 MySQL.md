# MySQL 安装部署

MySQL 是最流行的 ==关系型数据库== 管理系统

还有NoSQL数据库，也就是非SQL的数据库，包括MongoDB、Cassandra、Dynamo等，它们都不是关系数据库

之后篇章讲解



## 1. 传统方式安装

以 CentOS 为例

下载软件包管理工具（ [**http://repo.mysql.com**](http://repo.mysql.com)）



**1、安装**

```bash
# 下载mysql5.7
rpm -ivh https://repo.mysql.com/mysql57-community-release-el7.rpm

# 安装
yum install -y mysql-community-server

# 安装过程可能会出现 GPG 密钥过期报错
# 解决方案：输入如下命令，更新GPG 密钥
rpm --import https://repo.mysql.com/RPM-GPG-KEY-mysql-2022
# 之后再重新安装一遍
```

```bash
# 检查是否安装成功
[root@localhost ~]# ls /etc/my.cnf
/etc/my.cnf
[root@localhost ~]# which mysqld
/usr/sbin/mysqld
[root@localhost ~]# which mysql
/usr/bin/mysql
[root@localhost ~]# mysql --version
mysql  Ver 14.14 Distrib 5.7.44, for Linux (x86_64) using  EditLine wrapper
```



**2、运行**

设置开机自启并启动

```bash
systemctl enable mysqld --now
ps -ef | grep mysqld
```



修改配置文件 采用无密码方式登录

```bash
vim /etc/my.cnf

# 添加并修改如下：
port=3306							# 端口
character-set-server=utf8			# 编码
default-storage-engine=innodb		# 默认存储引擎
skip-grant-tables					# 免密登录
```



重启 mysql 再登录

```bash
systemctl restart mysqld
mysql -uroot                        # 免密码回车即可
show databases;                     # 查看所有数据库
```



**3、配置**

修改密码（最好是英文 + 数字）

```mysql
# MySQL5.7版本后，修改密码的命令改为：
use mysql;
update user set authentication_string=password("要修改的密码") where user="root";

# 刷新缓存
flush privileges;
```



管理 mysql 用户权限

```mysql
# root用户可以从任何IP地址连接到数据库服务器
update user set host='%' where user='root';

# root用户可以从任何主机(root@'%')连接到数据库，并拥有所有权限
grant all privileges on *.* to root@'%' identified by '刚提交的密码';

# 刷新缓存
flush privileges;
```



查看修改后的用户权限是否生效

```mysql
mysql> select host,user,plugin from user;
+-----------+---------------+-----------------------+
| host      | user          | plugin                |
+-----------+---------------+-----------------------+
| %         | root          | mysql_native_password |
| localhost | mysql.session | mysql_native_password |
| localhost | mysql.sys     | mysql_native_password |
+-----------+---------------+-----------------------+
```



退出 mysql，进入 my.cnf 注释 "无密码登录" 的配置项，重启 mysql



**4、测试**

方法一：可以使用 HeidiSQL 等工具进行连接测试，输入：主机名ip、用户名、密码、端口 即可连接；

方法二：运行命令 `mysql -uroot -p<密码>` 即可；



## 2. Docker方式安装

**1、下载并运行**

```bash
# 创建 mysql 镜像
docker pull docker.io/library/mysql:5.7

# 运行 mysql 容器
docker run -d -p 3306:3306 --name=mysql \
-v /mnt/docker/mysql/conf:/etc/mysql/conf.d \
-v /mnt/docker/mysql/logs:/logs \
-v /mnt/docker/mysql/data:/var/lib/mysql \
-e MYSQL_ROOT_PASSWORD=root \
docker.io/library/mysql:5.7
```

~~~yaml
# docker-compose文件部署方式
services:
  mysql:
    image: docker.io/library/mysql:5.7
    container_name: mysql
    restart: unless-stopped
    environment:
      MYSQL_ROOT_PASSWORD: root
    ports:
      - "3306:3306"
    volumes:
      - ./conf:/etc/mysql/conf.d
      - ./logs:/logs
      - ./data:/var/lib/mysql
~~~



**2、测试**

方法一：可以使用 HeidiSQL 等工具进行连接测试，输入：主机名ip、用户名、密码、端口 即可连接；

方法二：进入mysql后台，创建数据库测试（mysql 创建的数据库都会在 /mnt/docker/mysql/data/ 下看到）；

```bash
docker exec -it mysql /bin/bash
create database test_docker;
exit

ls /mnt/docker/mysql/data/
```



## 3. 非明文方式登录

不显示数据库连接用户及密码，改用配置文件形式引用，以提高安全性



1、编辑客户端登录信息文件

该文件通常放在用户的主目录下的 .my.cnf 或 /etc/my.cnf 文件中

```bash
[client]
user=root
password=<密码>
```



2、引用参数进行登录

```bash
mysql --defaults-file=/etc/my.cnf
mysql --defaults-file=$HOME/.my.cnf
```

> 后续在数据备份时，也可以在 shell 脚本中使用此方式进行非明文方式登录操作



# MySQL 主从配置



# 1、主从原理

master 节点 开启 binlog，slave 节点 开启 relay log、通过 i/o 线程、SQL 线程 与 master 节点通信

- **主服务器（master）**：

  主服务器负责处理所有的写操作和事务。所有更改（如 insert、update 和 delete）首先在主服务器上执行；

- **从服务器（slave）**：

  从服务器通过读取主服务器的二进制日志（binlog）来获取数据更改信息，并将这些更改应用到自身的数据库中；

- **二进制（binlog）**：

  binlog 是 MySQL 中记录所有更改数据的日志文件。主服务器在执行每个更改操作时，会将该操作以事件的形式记录到binlog 中；

- **复制线程**：

  从服务器通过一个 I/O 线程连接到主服务器，读取 binlog 并将其存储到本地的中继日志（relay log）中。然后，由一个 SQL 线程从中继日志中读取事件并应用到服务器的数据库中；



# 2、集群搭建

需求：主从两库，主库负责写操作，从库负责读操作，从库同步主库数据



业务场景比拟：

假设你开了一家总店（**主库**）生意火爆。为了分担客流，决定在马路对面开一家分店（**从库**）。总店负责接收所有新订单（**写操作**），分店只负责让顾客查询商品信息（**读操作**），且分店货架商品要和总店保持一致（**数据同步**）



需再准备一台 MySQL 服务器，按照前面安装的方式一样（保证版本一致）

这里给出两台服务器的 ip、端口信息表（注意：关闭防火墙或开启3306端口）

| 版本           | IP             | 端口 |
| -------------- | -------------- | ---- |
| 主库 mysql 5.7 | 192.168.10.90  | 3306 |
| 从库 mysql 5.7 | 192.168.10.100 | 3306 |



## 1. 配置主库

1、编辑 主库MySQL 配置文件 `/etc/my.cnf`：

```bash
[mysqld]
port=3306
character-set-server=utf8
default-storage-engine=innodb

server-id=1						# 唯一ID，主从不能相同
log-bin=mysql-bin				# 开启二进制日志，这是数据同步的根源
binlog-format=ROW				# 推荐使用ROW格式，数据一致性更好
```



2、重启 主库MySQL服务 后，登录MySQL，创建用于复制的账号（ip地址 选择 从库的ip）：

```mysql
mysql> create user 'repl'@'192.168.10.100' identified by 'Securepass123!';
Query OK, 0 rows affected (0.00 sec)

mysql> grant replication slave on *.* to 'repl'@'192.168.10.100';
Query OK, 0 rows affected (0.00 sec)

mysql> flush privileges;
Query OK, 0 rows affected (0.00 sec)
```



## 2. 配置从库

1、编辑 从库MySQL 配置文件 `/etc/my.cnf`：

```bash
[mysqld]
port=3306
character-set-server=utf8
default-storage-engine=innodb

server-id=2						# 唯一ID，不能与主库相同
relay-log=mysql-relay-bin		# 开启中继日志
read-only=ON					# 设置从库为只读，防止误写

# 若需要在从库做增量备份，需开启binlog
log-bin=mysql-bin
log-bin-index=mysql-bin.index
log-slave-updates=1				# 记录主从库同步过来的操作步骤
```



2、重启 从库MySQL服务



## 3. 数据同步

### a. 添加数据

在 主库 中添加数据表

```mysql
mysql> create database test;
Query OK, 1 row affected (0.09 sec)

mysql> use test;
Database changed

# 添加表1
CREATE TABLE `user` (
  `id` INT PRIMARY KEY AUTO_INCREMENT COMMENT '用户ID（自增，主从同步重点验证字段）',
  `username` VARCHAR(50) NOT NULL COMMENT '用户名',
  `phone` VARCHAR(20) UNIQUE COMMENT '手机号',
  `gender` TINYINT DEFAULT 0 COMMENT '性别：0-未知，1-男，2-女',
  `create_time` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户表';

# 添加表2
CREATE TABLE `product` (
  `id` INT PRIMARY KEY AUTO_INCREMENT COMMENT '商品ID',
  `product_name` VARCHAR(100) NOT NULL COMMENT '商品名称',
  `price` DECIMAL(10,2) NOT NULL COMMENT '商品单价',
  `stock` INT DEFAULT 0 COMMENT '库存',
  `category_id` INT COMMENT '分类ID',
  `status` TINYINT DEFAULT 1 COMMENT '状态：1-在售，0-下架',
  `create_time` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='商品表';

# 添加表3
CREATE TABLE `order` (
  `id` BIGINT PRIMARY KEY AUTO_INCREMENT COMMENT '订单ID',
  `user_id` INT NOT NULL COMMENT '关联用户ID（关联user.id）',
  `product_id` INT NOT NULL COMMENT '关联商品ID（关联product.id）',
  `quantity` INT NOT NULL COMMENT '购买数量',
  `total_amount` DECIMAL(10,2) NOT NULL COMMENT '订单总金额',
  `order_status` TINYINT DEFAULT 1 COMMENT '订单状态：1-待支付，2-已支付，3-已取消',
  `create_time` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '下单时间',
  FOREIGN KEY (`user_id`) REFERENCES `user`(`id`),
  FOREIGN KEY (`product_id`) REFERENCES `product`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='订单表';
```



### b. 查看主库状态

记录下 File 和 Position 的值，后续配置 从库 要用

```MYSQL
mysql> show master status;
+------------------+----------+--------------+------------------+-------------------+
| File             | Position | Binlog_Do_DB | Binlog_Ignore_DB | Executed_Gtid_Set |
+------------------+----------+--------------+------------------+-------------------+
| mysql-bin.000005 |     2446 |              |                  |                   |
+------------------+----------+--------------+------------------+-------------------+
1 row in set (0.00 sec)
```



### c. 锁主库并备份

在 主库 使用 `mysqldump` 或 `xtrabackup` 工具进行全量备份

```bash
# 主库 全量备份
mysqldump -u root -p --all-databases --master-data > /root/master_db.sql

# 主库 拷贝文件到 从库
scp master_db.sql root@192.168.10.100:/root/master_db.sql
```



### d. 恢复至从库

从库 导入备份文件

```mysql
# 从库 导入数据
mysql -u root -p < /root/master_db.sql

# 登录 从库 查看数据
mysql> use test;
mysql> show tables;
+----------------+
| Tables_in_test |
+----------------+
| order          |
| product        |
| user           |
+----------------+
3 rows in set (0.02 sec)
```



### e. 配置主从连接

在 从库 上执行，告诉 从库 主库在哪里，从哪里开始同步

```mysql
# 从库 执行如下代码：
CHANGE MASTER TO
MASTER_HOST='192.168.10.90',				# 主库ip
MASTER_USER='repl',							# 用于复制的账号
MASTER_PASSWORD='Securepass123!',			# 用于复制的账号密码
MASTER_LOG_FILE='mysql-bin.000006',			# 上面记录的File值
MASTER_LOG_POS=6487;						# 上面记录的Position值
```



### f. 启动 从库复制

在 从库 上执行

```mysql
mysql> START SLAVE;
Query OK, 0 rows affected (0.02 sec)
```



### g. 检查从库状态

在 从库 上执行

```mysql
mysql> SHOW SLAVE STATUS\G
*************************** 1. row ***************************
               Slave_IO_State: Connecting to master
                  Master_Host: 192.168.10.131
                  Master_User: repl
                  Master_Port: 3306
                Connect_Retry: 60
              Master_Log_File: mysql-bin.000006
          Read_Master_Log_Pos: 6487
               Relay_Log_File: mysql-relay-bin.000001
                Relay_Log_Pos: 4
        Relay_Master_Log_File: mysql-bin.000006
             Slave_IO_Running: Connecting					# 看这
            Slave_SQL_Running: Yes							# 看这
# 关键看 Slave_IO_Running 和 Slave_SQL_Running 是否都为 Yes
```



若只有 Slave_IO_Running，那么继续往下拉，看 Last_IO_Errno、Last_IO_Error 报错的信息进行解决

```bash
# 报错一：
# error connecting to master 'repl@xxx:3306' - retry-time: 60  retries: 16
一般是 防火墙 或者 repl密码输错问题

解决方法：
1、主从服务器都关闭防火墙
2、从库执行 STOP SLAVE; 重新配置主从连接，然后再 START SLAVE; 同步

# 报错二：
# The slave I/O thread stops because master and slave have equal MySQL server UUIDs;
一般是因为从虚拟机克隆过来的服务器，出现 主从 两台服务器的 mysql uuid 冲突

解决方法：
1、systemctl stop mysqld
2、mv /var/lib/mysql/auto.cnf /var/lib/mysql/auto.cnf.bak
3、systemctl start mysqld
4、mysql -uroot -p
5、START SLAVE;
6、SHOW SLAVE STATUS\G
```



### h. 再次添加数据

主库 创建新的表，看 从库 是否同步过来

```mysql
# 主库操作：
CREATE TABLE `logistics` (
  `id` INT PRIMARY KEY AUTO_INCREMENT COMMENT '物流ID',
  `order_id` BIGINT NOT NULL COMMENT '关联订单ID（关联order.id）',
  `logistics_company` VARCHAR(50) NOT NULL COMMENT '物流公司',
  `tracking_no` VARCHAR(50) UNIQUE COMMENT '物流单号',
  `status` TINYINT DEFAULT 0 COMMENT '物流状态：0-待发货，1-已发货，2-运输中，3-已签收',
  `create_time` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  FOREIGN KEY (`order_id`) REFERENCES `order`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='物流表';
```

```mysql
# 从库操作：
mysql> show tables;
+----------------+
| Tables_in_test |
+----------------+
| logistics      |
| order          |
| product        |
| user           |
+----------------+
4 rows in set (0.00 sec)
```



## 4. 数据备份

**核心原则**：永远在 从库 上进行备份，避免影响 主库 的写性能



### a. 全量备份

1、在 从库 上执行备份命令：

```bash
# 备份所有数据库
mysqldump -u root -p \
    --all-databases \
    --single-transaction \
    --dump-slave=2 \
    --include-master-host-port \
    > slave_backup.sql

# 备份单个业务数据库（如 `shop_db`）
mysqldump -u root -p shop_db \
    --single-transaction \
    --dump-slave=2 \
    --include-master-host-port \
    > shop_db_backup.sql

# --single-transaction：确保备份期间数据一致性，适用于InnoDB引擎
# --dump-slave=2：会在备份文件中以注释形式记录主库的 MASTER_LOG_FILE 和 MASTER_LOG_POS
# --include-master-host-port：会顺便把主库的 IP 和端口也记下来
```

```bash
# 补充1：
# 在从库备份时，虽然 --single-transaction 对 InnoDB 引擎很友好，但为了绝对的数据一致性（尤其是涉及非 InnoDB 表时），有些运维会选择在备份期间暂时停止从库的 SQL 线程

# 操作如下：
# 1、连入数据库停止 SQL 线程（回放停止，位点固定）
mysql -u root -p -e "STOP SLAVE SQL_THREAD;"

# 2、执行备份
mysqldump -u root -p \
    --all-databases \
    --dump-slave=2 \
    --single-transaction \
    --routines --triggers --events \
    --quick \
    > slave_full_bak_$(date +%F).sql

# 3、备份完成后，恢复 SQL 线程
mysql -u root -p -e "START SLAVE SQL_THREAD;"

# 这样可以确保备份出来的文件，其位点（Position）是绝对静止且准确的

# 备份参数解释：
# --dump-slave=2：会在备份文件中以注释形式记录主库的 MASTER_LOG_FILE 和 MASTER_LOG_POS
# --single-transaction：确保备份期间数据一致性，适用于InnoDB引擎
# --routines：备份存储过程（Stored Procedures）和 函数（Functions）
# --triggers：备份表相关的触发器（Triggers）
# --events：备份 MySQL 的事件调度器（Events）
# --quick：强制 mysqldump 从服务器查询数据后直接写入磁盘，而不是先缓存到内存中
```

```bash
# 补充2：
# 快速查看某张表的引擎（单表查询）
SHOW CREATE TABLE 表名\G
# 在输出内容的最后一行，会看到 ENGINE=MyISAM 或 ENGINE=InnoDB 的字样
```



2、恢复数据（当需要时）：

```bash
mysql -u root -p < slave_backup.sql
```



### b. 增量备份

1、确保 从库 的 `/etc/my.cnf` 配置文件开启如下功能：

```bash
[mysqld]
server-id = 2

# 若需要在从库做增量备份，需开启binlog
log-bin=mysql-bin
log-bin-index=mysql-bin.index
log-slave-updates=1				# 记录主从库同步过来的操作步骤
```

记得重启 mysql



2、确保 从库 执行一次全量备份

```bash
# 从库上执行
mysqldump -u root -p \
    --all-databases \
    --single-transaction \
    --dump-slave=2 \
    --include-master-host-port \
    > slave_backup.sql
```



3、清理 从库 旧的 binlog 日志文件



4、开始 从库 执行增量备份（每次主库有改动都执行 / 定时执行）

在 从库 上执行备份命令：

```bash
# 从库增量备份的完整链路：
# 主库更新 -> 主库 Binlog -> 从库 Relay Log -> 从库 Binlog（因为开启了 log-slave-updates）
mysqladmin -uroot -p flush-logs
```



5、恢复数据

当 主库挂了，或者 主库数据乱了，就需要进行恢复了

1. 在 主库 导入 从库的全量备份包：`mysql -u root -p < slave_full_bak.sql`；
2. 在 主库 按顺序追回增量，把 从库 备份目录里的 `mysql-bin.000001`、`000002` 等文件拷到 主库，然后执行增量恢复；



常用的增量恢复的方法有三种：一般恢复、基于位置的恢复、基于时间点的恢复

如下，只讲解 一般恢复，其余两种方法回看上一章

```bash
# 如需在 主库 上执行恢复测试
# 加上 --skip-gtids 后，mysqlbinlog 在解析日志时会忽略掉原有的 GTID（全局事务 ID）信息
# 可避免 主库 查看到已经有了相同的 GTID，而直接忽略掉这条数据
mysqlbinlog --no-defaults --skip-gtids mysql-bin.00000x | mysql -uroot -p

# 如需在 从库 上执行恢复测试
# 记得临时把 read-only 关掉（set global read_only=0;），否则数据写不进去。再执行上述命令
```



### c. 主从增量恢复实践

```bash
# 1、从库 查询主从同步状态（确保 Slave_IO_Running、Slave_SQL_Running 的值都为Yes）
mysql> SHOW SLAVE STATUS\G

# 2、从库 做一次全量备份
[root@localhost ~]# mysqldump -u root -p \
--all-databases \
--single-transaction \
--dump-slave=2 \
--include-master-host-port \
> slave_backup.sql

# 3、主库 插入一条
mysql> INSERT INTO `user` (username, phone, gender) 
VALUES ('张三', '13800138000', 1);

# 4、从库 查看 并 做一次增量备份
mysql> select * from user;
+----+----------+-------------+--------+---------------------+---------------------+
| id | username | phone       | gender | create_time         | update_time         |
+----+----------+-------------+--------+---------------------+---------------------+
|  1 | 张三     | 13800138000 |      1 | 2026-02-13 11:46:11 | 2026-02-13 11:46:11 |
+----+----------+-------------+--------+---------------------+---------------------+
1 row in set (0.00 sec)

[root@localhost ~]# mysqladmin -uroot -proot flush-log
[root@localhost ~]# ls /var/lib/mysql/mysql-bin.*
mysql-bin.000001 mysql-bin.000002 mysql-bin.index

# 5、主库 插入多条
mysql> INSERT INTO `user` (username, phone, gender) VALUES 
('李四', '13912345678', 2),
('王五', '13788889999', 1),
('赵六', '13666667777', 0),
('阿强', '13500001111', 1),
('大美', '13122223333', 2);

# 6、从库 查看 并 再做一次增量备份
mysql> select * from user;
+----+----------+-------------+--------+---------------------+---------------------+
| id | username | phone       | gender | create_time         | update_time         |
+----+----------+-------------+--------+---------------------+---------------------+
|  1 | 张三     | 13800138000 |      1 | 2026-02-13 11:46:11 | 2026-02-13 11:46:11 |
|  2 | 李四     | 13912345678 |      2 | 2026-02-13 11:47:25 | 2026-02-13 11:47:25 |
|  3 | 王五     | 13788889999 |      1 | 2026-02-13 11:47:25 | 2026-02-13 11:47:25 |
|  4 | 赵六     | 13666667777 |      0 | 2026-02-13 11:47:25 | 2026-02-13 11:47:25 |
|  5 | 阿强     | 13500001111 |      1 | 2026-02-13 11:47:25 | 2026-02-13 11:47:25 |
|  6 | 大美     | 13122223333 |      2 | 2026-02-13 11:47:25 | 2026-02-13 11:47:25 |
+----+----------+-------------+--------+---------------------+---------------------+
6 rows in set (0.00 sec)

[root@localhost ~]# mysqladmin -uroot -proot flush-log
[root@localhost ~]# ls /var/lib/mysql/mysql-bin.*
mysql-bin.000001  mysql-bin.000002 mysql-bin.000003 mysql-bin.index

# 7、主库 不小心删数据
mysql> delete from user where gender!=0;
Query OK, 5 rows affected (0.00 sec)

mysql> select * from user;
+----+----------+-------------+--------+---------------------+---------------------+
| id | username | phone       | gender | create_time         | update_time         |
+----+----------+-------------+--------+---------------------+---------------------+
|  4 | 赵六     | 13666667777 |      0 | 2026-02-13 11:47:25 | 2026-02-13 11:47:25 |
+----+----------+-------------+--------+---------------------+---------------------+
1 row in set (0.00 sec)

# 8、开始增量恢复操作
# 从库 操作如下：
scp -P 2033 /root/slave_backup.sql root@192.168.10.90:/root/backup.sql	# 上传全量文件
scp -P2033 mysql-bin.000001 root@192.168.10.90:/root/				  # 依次上传增量文件
scp -P2033 mysql-bin.000002 root@192.168.10.90:/root/

# 主库 操作如下：
[root@localhost ~]# mysql -uroot -proot < backup.sql 
[root@localhost ~]# mysqlbinlog --no-defaults --skip-gtids mysql-bin.000001 | mysql -uroot -proot
[root@localhost ~]# mysqlbinlog --no-defaults --skip-gtids mysql-bin.000002 | mysql -uroot -proot

mysql> select * from user;
+----+----------+-------------+--------+---------------------+---------------------+
| id | username | phone       | gender | create_time         | update_time         |
+----+----------+-------------+--------+---------------------+---------------------+
|  1 | 张三     | 13800138000 |      1 | 2026-02-13 11:46:11 | 2026-02-13 11:46:11 |
|  2 | 李四     | 13912345678 |      2 | 2026-02-13 11:47:25 | 2026-02-13 11:47:25 |
|  3 | 王五     | 13788889999 |      1 | 2026-02-13 11:47:25 | 2026-02-13 11:47:25 |
|  4 | 赵六     | 13666667777 |      0 | 2026-02-13 11:47:25 | 2026-02-13 11:47:25 |
|  5 | 阿强     | 13500001111 |      1 | 2026-02-13 11:47:25 | 2026-02-13 11:47:25 |
|  6 | 大美     | 13122223333 |      2 | 2026-02-13 11:47:25 | 2026-02-13 11:47:25 |
+----+----------+-------------+--------+---------------------+---------------------+
6 rows in set (0.00 sec)
```

核心逻辑：日志截断 与 数据恢复

1、“滚动” 与 “封存”

- 节点 A (第 25 行)：执行 flush-logs 触发了第一次日志滚动。此时，系统将之前的操作“封口”并持久化到 mysql-bin.000001，同时开启 000002 作为当前活跃（Active）日志；
- 节点 B (第 51 行)：执行第二次 flush-logs。这标志着 000002 正式完成使命，进入只读备份状态。系统随后开启 000003 接收后续所有变更；

2、故障隔离 与 “脏数据” 规避

- 物理隔离：由于 “误删数据（第 56 行）” 发生在第二次滚动之后，该破坏性指令被自动隔离在 mysql-bin.000003 中；
- 恢复策略：在增量恢复时，我们只需按序重放 “纯净” 的 000001 和 000002 即可。严禁恢复 000003，否则会再次触发删除逻辑；

3、恢复公式

- 完整数据 = 全量快照 (Backup.sql) + 增量区间 (000001 + 000002)；
- 顺序要求：必须严格按编号由小到大恢复，不可跳跃；



总结：

执行 `flush-log` 的瞬时动作会产生 “日志滚动”。旧文件变更为静态备份，新文件（如 `000003`）变为 Active 状态



## 5. 数据迁移

需求：针对 一主一从架构 平滑迁移到 “新主库”（旧主库A + 旧从库B -> 新主库C + 旧从库B）



**方案一**：停机做数据备份迁移（不建议）



**方案二**：主从复制（适合不停机业务平滑迁移）

架构目标：

- **迁移前**：`旧主库A` -> `旧从库B`
- **迁移中**：`旧主库A` -> `新主库C (级联中转)` -> `旧从库B`
- **迁移后**：`新主库C` -> `旧从库B`



这里给出两台服务器的 ip、端口信息表（注意：关闭防火墙 或 开启3306端口）

| 版本              | IP             | 端口 |
| ----------------- | -------------- | ---- |
| 旧主库A mysql 5.7 | 192.168.10.90  | 3306 |
| 旧从库B mysql 5.7 | 192.168.10.100 | 3306 |
| 新主库C mysql 5.7 | 192.168.10.200 | 3306 |



### a. 初始化新主库C

1、配置 新主库C（my.cnf）：

必须添加以下参数，否则无法实现级联同步

```bash
server-id=3					# 唯一ID，主从不能相同
log-bin=mysql-bin			# 开启二进制日志，这是数据同步的根源
log_slave_updates=1  		# 允许 C 将 A 同步过来的数据记入自己的 binlog
read_only=1          		# 迁移期间设为只读
binlog-format=ROW			# 推荐使用ROW格式，数据一致性更好
```

重启 MySQL 生效

```bash
mysqldump -uroot -proot \
--all-databases \
--single-transaction \
--master-data=2 \
> full_init.sql
```

```bash
scp -P 2033 full_init.sql root@192.168.10.200:/root/
```



3、在 新主库C 导入数据

```bash
mysql -uroot -p < full_init.sql
```



4、此时再给 旧主库A 添加点数据（模拟刚刚的 全量备份是昨天的数据，传输完后，旧主库A 还在持续新增数据）

```mysql
INSERT INTO `user` (username, phone, gender) VALUES 
('姚明', '13912387654', 2),
('林丹', '13788882222', 1),
('乔丹', '13666666666', 0),
('悟空', '13500003323', 1),
('悟饭', '13122227783', 2);
```



### b. 建立 A → C 的链路

1、旧主库A 开放 新主库C 的连接

```mysql
GRANT REPLICATION SLAVE ON *.* TO 'repl'@'192.168.10.200' IDENTIFIED BY 'Securepass123!';
FLUSH PRIVILEGES;
```



2、解析备份文件，寻找 “起跑线”：

在 新主库C，打开 `full_init.sql`，看前 30 行左右，找 `CHANGE MASTER TO...` 这一行

```bash
[root@localhost ~]# head -n 30 full_init.sql | grep "CHANGE MASTER TO"
-- CHANGE MASTER TO MASTER_LOG_FILE='mysql-bin.000006', MASTER_LOG_POS=154;
```



3、在 新主库C 执行 “接水管” 命令：

进入 新主库C 的 MySQL 命令行，把刚才在那一行里看到的参数填进去：

```mysql
mysql> STOP SLAVE;						# 确保同步是停止的

mysql> CHANGE MASTER TO
MASTER_HOST='192.168.10.90',			# 旧主库A_IP
MASTER_USER='repl',     				# 沿用之前 主库A 与 从库B 创建的同步账号
MASTER_PASSWORD='Securepass123!',		# 账号密码
MASTER_LOG_FILE='mysql-bin.000006',		# 刚刚在 sql 文件头看到的 File
MASTER_LOG_POS=154;                 	# 刚刚在 sql 文件头看到的 Pos

mysql> START SLAVE;
```



4、检查同步状态： 

在 新主库C，执行 `SHOW SLAVE STATUS\G`

- `Slave_IO_Running: Yes`
- `Slave_SQL_Running: Yes`
- `Seconds_Behind_Master: 0` (等到这个值为 0，说明 C 已经追上 A 了。且前面新插入的数据也同步成功)



### c. 旧从库B 的平滑转接

现在要把 B 挂到 C 下面

1、在 新主库C 上查看 “新起跑线”： 因为要把 B 连到 C，所以要去 C 上看位点：

```mysql
# 在 新主库C 执行
mysql> SHOW MASTER STATUS;
+------------------+----------+--------------+------------------+-------------------+
| File             | Position | Binlog_Do_DB | Binlog_Ignore_DB | Executed_Gtid_Set |
+------------------+----------+--------------+------------------+-------------------+
| mysql-bin.000001 |   878172 |              |                  |                   |
+------------------+----------+--------------+------------------+-------------------+

# 记录如上的 File、Position值
```



2、在 旧从库B 执行指向变更：

```mysql
# 在 旧从库B 执行
STOP SLAVE;

CHANGE MASTER TO
MASTER_HOST='192.168.10.200',			# 新主库C_IP
MASTER_USER='repl',						# 沿用之前 主库A 与 从库B 创建的同步账号
MASTER_PASSWORD='Securepass123!',		# 账号密码
MASTER_LOG_FILE='mysql-bin.000001', 	# 刚才在 C 上查到的 File
MASTER_LOG_POS=878172;					# 刚才在 C 上查到的 Pos
    
START SLAVE;
```

```mysql
mysql> SHOW SLAVE STATUS\G
*************************** 1. row ***************************
               Slave_IO_State: Waiting for master to send event
                  Master_Host: 192.168.10.200
                  Master_User: repl
                  Master_Port: 3306
                Connect_Retry: 60
              Master_Log_File: mysql-bin.000001
          Read_Master_Log_Pos: 878172
               Relay_Log_File: mysql-relay-bin.000002
                Relay_Log_Pos: 320
        Relay_Master_Log_File: mysql-bin.000001
             Slave_IO_Running: Yes					# 看这
            Slave_SQL_Running: Yes					# 看这（两个值都是 Yes 即成功）
```



### d. 终极切换（业务迁移）

1、旧主库A 设为只读：

```mysql
mysql> SET GLOBAL read_only = 1;
```



2、新主库C 晋升：

在 新主库C 上观察数据完全追平后执行：

```mysql
STOP SLAVE;
RESET SLAVE ALL;					# 彻底和 A 脱离关系
SET GLOBAL read_only = 0;			# 变成真正的主库
```



3、切流量：把之前应用项目 App 里的数据库 IP 指向 新主库C