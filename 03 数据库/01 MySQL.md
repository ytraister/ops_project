# MySQL

MySQL 是最流行的 ==关系型数据库== 管理系统

还有NoSQL数据库，也就是非SQL的数据库，包括MongoDB、Cassandra、Dynamo等，它们都不是关系数据库

之后篇章讲解



# 1、语法

**mysql菜鸟教程：**

https://www.runoob.com/mysql/mysql-tutorial.html

 

**练习：**

https://blog.csdn.net/ytraister/article/details/116157314

https://blog.csdn.net/ytraister/article/details/116332983



**MYSQL实现排名函数RANK，DENSE_RANK 和 ROW_NUMBER：**

https://blog.csdn.net/u011726005/article/details/94592866



## 1. 数据定义语言 (DDL)

DDL 用于定义数据库和表结构，是数据库操作的基础



### a. create

CREATE：创建数据库或数据表

~~~
# 创建数据库
# CREATE DATABASE 数据库名;
CREATE DATABASE school;
~~~

~~~
# 创建数据表
# CREATE TABLE 表名 (
#    列名1 数据类型 约束,
#    列名2 数据类型 约束,
#    ...
#);
USE school;  -- 选择数据库
CREATE TABLE students (
    id INT PRIMARY KEY AUTO_INCREMENT,  	-- 学生ID，主键，自增
    name VARCHAR(255) NOT NULL,        		-- 学生姓名，非空约束
    age INT,                           		-- 学生年龄
    gender ENUM('男', '女') DEFAULT '男' 	  -- 学生性别，枚举类型，默认值为'男'
);
~~~



### b. alter

ALTER：修改数据库或数据表

~~~
# 修改表名
# ALTER TABLE 旧表名 RENAME TO 新表名;
ALTER TABLE students RENAME TO student_info;
~~~

~~~
# 添加列
# ALTER TABLE 表名 ADD 列名 数据类型 约束;
ALTER TABLE student_info ADD email VARCHAR(255);
~~~

~~~
# 修改列
# ALTER TABLE 表名 MODIFY COLUMN 列名 新数据类型 约束;
ALTER TABLE student_info MODIFY COLUMN email TEXT;
~~~

~~~
# 删除列
# ALTER TABLE 表名 DROP COLUMN 列名;
ALTER TABLE student_info DROP COLUMN email;
~~~



### c. drop

DROP：删除数据库或数据表

~~~
# 删除数据库
# DROP DATABASE 数据库名;
DROP DATABASE school;
~~~

~~~
# 删除数据表
# DROP TABLE 表名;
DROP TABLE student_info;
~~~



### d. truncate

TRUNCATE：清空数据表数据

~~~
# 清空数据表
# TRUNCATE TABLE 语句会删除表中的所有数据，并且无法回滚！
# TRUNCATE TABLE 表名;
TRUNCATE TABLE student_info;
~~~



## 2. 数据操作语言 (DML) 

DML 用于管理数据库中的数据，是数据库操作的核心



### a. insert

INSERT：插入数据

~~~
# 插入数据
# INSERT INTO 表名 (列1, 列2, ...) VALUES (值1, 值2, ...);
INSERT INTO students (name, age, gender) VALUES ('张三', 18, '男');
INSERT INTO students (name, age, gender) VALUES 
    ('李四', 19, '女'),
    ('王五', 20, '男');
~~~



### b. update

UPDATE：更新数据

~~~
# 更新数据
# UPDATE 表名 SET 列1 = 值1, 列2 = 值2, ... WHERE 条件;
UPDATE students SET age = 20 WHERE name = '张三';
UPDATE students SET age = age + 1;
~~~



### c. delete

DELETE：删除数据

~~~
# 删除数据
# DELETE FROM 表名 WHERE 条件;
DELETE FROM students WHERE name = '张三';
DELETE FROM students;
~~~



## 3. 数据查询语言 (DQL)

DQL用于查询数据库中的数据，是最常用、也是最灵活的SQL语句



### a. 基本查询

~~~
# SELECT 列1, 列2, ... FROM 表名 WHERE 条件;
SELECT * FROM students;
SELECT name, age FROM students;
~~~



### b. 条件查询

条件查询可以使用 WHERE 子句指定查询条件，并支持多种运算符和函数



**比较运算符**

~~~
=：等于、	>：大于、	<：小于、	>=：大于等于、	<=：小于等于、	!=：不等于
~~~

**逻辑运算符**

~~~
AND：并且、		OR：或、		NOT：非
~~~

**模糊查询**

~~~
LIKE：匹配模式、		NOT LIKE：不匹配模式

%: 匹配任意长度的字符序列，包括空字符串
_: 匹配任意单个字符
~~~

**范围查询**

~~~
BETWEEN ... AND ...		：在某个范围内
IN (..., ..., ...)		：在指定的集合中
NOT IN (..., ..., ...)	：不在指定的集合中
~~~

**空值判断**

~~~
IS NULL：为空、		IS NOT NULL：非空
~~~



~~~
# 案例
SELECT * FROM students WHERE age >= 18;
SELECT * FROM students WHERE name = '张三' AND age = 20;
SELECT * FROM students WHERE name LIKE '张%';
SELECT * FROM students WHERE age BETWEEN 18 AND 22;
SELECT * FROM students WHERE age IN (18, 20);
~~~



### c. 排序查询

排序查询可以使用 ORDER BY 子句对查询结果进行排序

~~~
# SELECT 列1, 列2, ... FROM 表名 WHERE 条件 ORDER BY 列名 [ASC|DESC];
ASC: 升序排序 (默认)
DESC: 降序排序
~~~



~~~
SELECT * FROM students ORDER BY age;
SELECT * FROM students ORDER BY age DESC;
SELECT * FROM students ORDER BY age DESC, name ASC;
~~~



### d. 连接查询

连接查询用于从多个表中查询数据，根据连接方式的不同，可以分为内连接、左连接、右连接等



**内连接 (INNER JOIN)**

返回两个表中满足连接条件的所有记录

~~~
SELECT column_name(s)
FROM table1
INNER JOIN table2
ON table1.column_name = table2.column_name;
~~~

~~~
SELECT s.name AS student_name, c.name AS class_name
FROM students AS s
INNER JOIN classes AS c ON s.class_id = c.id;
~~~



**左连接 (LEFT JOIN)**

返回左表中所有记录，以及右表中满足连接条件的记录

~~~
SELECT column_name(s)
FROM table1
LEFT JOIN table2
ON table1.column_name = table2.column_name;
~~~

~~~
SELECT s.name AS student_name, c.name AS class_name
FROM students AS s
LEFT JOIN classes AS c ON s.class_id = c.id;
~~~



**右连接 (RIGHT JOIN)**

~~~
SELECT column_name(s)
FROM table1
RIGHT JOIN table2
ON table1.column_name = table2.column_name;
~~~

~~~
SELECT s.name AS student_name, c.name AS class_name
FROM students AS s
RIGHT JOIN classes AS c ON s.class_id = c.id;
~~~



### e. 子查询

子查询是指将一个查询语句嵌套在另一个查询语句中，内部的查询语句称为子查询

~~~
SELECT column_name(s)
FROM table_name
WHERE column_name operator (
    SELECT column_name
    FROM table_name
    WHERE condition
);
~~~

~~~
SELECT *
FROM students
WHERE age > (SELECT AVG(age) FROM students);
~~~



### f. 聚合查询

聚合函数用于对一组值进行计算并返回单个值，常用于统计分析

~~~
COUNT(*)：统计记录数、	SUM(列名)：求和、	AVG(列名)：求平均值、	MAX(列名)/MIN(列名)：求最大/最小值
~~~

~~~
SELECT COUNT(*) FROM students;
SELECT AVG(age) FROM students;
SELECT name, age FROM students ORDER BY age DESC LIMIT 1;
~~~



### g. 分组查询

分组查询可以使用 GROUP BY 子句对查询结果进行分组，并可以使用聚合函数对每个分组进行统计计算

~~~
SELECT 列1, 列2, ...
FROM 表名
WHERE 条件
GROUP BY 列名
[HAVING 条件];
~~~

~~~
SELECT c.name AS class_name, COUNT(*) AS student_count
FROM students AS s
INNER JOIN classes AS c ON s.class_id = c.id
GROUP BY c.name;

SELECT c.name AS class_name, COUNT(*) AS student_count
FROM students AS s
INNER JOIN classes AS c ON s.class_id = c.id
GROUP BY c.name
HAVING COUNT(*) > 2;
~~~



## 4. 数据控制语言 (DCL) 

DCL 用于管理数据库用户的权限，常用的语句有:

- **GRANT**：授予用户访问权限；
- **REVOKE**：取消用户的访问权限；



### a. GRANT 授予权限

~~~
GRANT 权限列表 ON 数据库对象 TO 用户名@主机名 [IDENTIFIED BY '密码'] [WITH GRANT OPTION];

# 权限列表: 可以是多个权限，用逗号分隔，例如 SELECT, INSERT, UPDATE, DELETE
# 数据库对象: 可以是数据库名、表名或者具体的列名，使用 * 表示所有对象
# 用户名@主机名: 指定用户名和允许访问的主机名，使用 % 表示任意主机
# IDENTIFIED BY '密码': 设置用户密码
# WITH GRANT OPTION: 允许用户将权限授予其他用户
~~~

~~~
# 授予用户 testuser 对数据库 testdb 的所有权限
GRANT ALL PRIVILEGES ON testdb.* TO 'testuser'@'localhost' IDENTIFIED BY 'password';

# 授予用户 testuser 对数据库 testdb 的 students 表的查询和插入权限
GRANT SELECT, INSERT ON testdb.students TO 'testuser'@'localhost';
~~~



### b. REVOKE 取消权限

~~~
REVOKE 权限列表 ON 数据库对象 FROM 用户名@主机名;
~~~

~~~
# 收回用户 testuser 对数据库 testdb 的所有权限
REVOKE ALL PRIVILEGES ON testdb.* FROM 'testuser'@'localhost';

# 收回用户 testuser 对数据库 testdb 的 students 表的插入权限
REVOKE INSERT ON testdb.students FROM 'testuser'@'localhost';
~~~



# 2、数据备份



## 1. 全量备份

**全量备份语法**

备份某个数据库：

~~~bash
# 格式：
mysqldump -uroot -p<数据库密码> <要备份的数据库名> > <保存sql文件位置>

# 示例：
mysqldump -uroot -proot test_db > /root/local_bak.sql					# 备份本地数据
mysqldump -uroot -proot -h192.168.1.100 test_db > /root/remote_bak.sql	# -h：连接远程数据库
~~~



备份所有数据库：

~~~bash
# 格式：
mysqldump -uroot -p<数据库密码> --all-databases > <保存sql文件位置>

mysqldump -uroot -proot --all-databases > /root/local_bak.sql
mysqldump -uroot -proot -h192.168.1.100 --all-databases > /root/remote_bak.sql
~~~



**开启 MySQL 的 Binlog**（可选）

如果需要做 主从同步 或 增量恢复，需要配置如下（增量备份会启用该参数，往下会讲解）

编辑 MySQL 配置文件（`/etc/my.cnf` 或 `/etc/mysql/my.cnf`）

~~~bash
[mysqld]
log-bin=mysql-bin
server-id=1  				# 开启binlog必须设置server-id
~~~

重启 MySQL 服务：`systemctl restart mysqld`



**》备份案例**

编写 shell脚本 + crontab 定时任务：

~~~bash
mkdir -p /var/data/mysql_backup/fullbak
vim fullbak.sh
~~~

~~~bash
#!/bin/bash

BAKDIR="/var/data/mysql_backup/fullbak"
LOGFILE="$BAKDIR/fullbak.log"
CONFIGFILE="$HOME/.my.cnf"			# 不显示数据库连接用户及密码，改用配置文件形式引用，提高安全性
RETAINCOUNT=4						# 保留最近4周的备份

# 预创建目录并锁定权限
[ -d "$BAKDIR" ] || mkdir -p "$BAKDIR"
chmod 700 "$BAKDIR"

BEGIN=$(date +"%Y-%m-%d %H:%M:%S")
DATE=$(date +%Y%m%d)
DUMPFILE="$BAKDIR/fullbak_$DATE.sql"
GZDUMPFILE="$BAKDIR/fullbak_$DATE.sql.tar.gz"

if [ ! -f "$CONFIGFILE" ]; then
    echo "$BEGIN error: mysql配置文件 $CONFIGFILE 不存在!" | tee -a "$LOGFILE"
    exit 1
fi

echo "$BEGIN 开始执行全量备份..." | tee -a "$LOGFILE"

# 核心备份逻辑
if ! mysqldump --defaults-file="$CONFIGFILE" \
    --all-databases \
    --single-transaction \
    --routines \
    --triggers \
    --events \
    --master-data=2 \
    > "$DUMPFILE"
then
    echo "$(date +"%Y-%m-%d %H:%M:%S") error: 数据库备份失败" | tee -a "$LOGFILE"
    exit 1
fi

# 压缩逻辑
if ! tar -czf "$GZDUMPFILE" -C "$BAKDIR" "fullbak_$DATE.sql"; then
    echo "$(date +"%Y-%m-%d %H:%M:%S") error: 压缩失败" | tee -a "$LOGFILE"
    exit 1
fi

rm -f "$DUMPFILE"

# 安全清理旧备份：xargs -r 确保空时不报错
find "$BAKDIR" -name "*.tar.gz" -type f | sort | head -n -"$RETAINCOUNT" | xargs -r rm -f

LAST=$(date +"%Y-%m-%d %H:%M:%S")
FILESIZE=$(du -h "$GZDUMPFILE" | awk '{print $1}')
echo -e "$LAST success: 备份完成！文件：$GZDUMPFILE（大小：$FILESIZE）\n" | tee -a "$LOGFILE"
~~~

> 配置说明：
>
> --single-transaction  			# 针对 InnoDB 引擎，能在不锁表的情况下保证数据一致性，备份时业务不中断
> --routines                       		# 备份存储过程和函数
> --triggers                        		# 备份触发器
> --events                         	 	# 备份事件调度器
> --master-data=2           		# 记录 binlog 位置（用于主从复制恢复）



~~~bash
crontab -e

# Sunday 0:00 make Full Log 每周星期日0点执行全量备份
0 0 * * 7 /root/fullbak.sh >/dev/null 2>&1
~~~



**》备份导出方式**

~~~bash
# 只导出表结构，不导出数据
mysqldump -uroot -p<密码> --opt -d <库名> > xxx.sql

# 导出数据不导出结构
mysqldump -uroot -p<密码> -t <库名> > xxx.sql

# 导出表的部分数据
mysqldump -uroot -p<密码> <库名> <表名> --where="id < 10" > xxx.sql

# 导出一个库中多个表，表名中间用空格隔开就行
mysqldump -uroot -p<密码> <库名> <表1> <表2> > xxx.sql
~~~



## 2. 增量备份

增量备份的特点：

- 增量备份没有重复数据，备份量不大，时间短；
- 恢复麻烦。需上次完全备份及完全备份之后所有的增量备份才能恢复，且对所有增量备份进行逐个反推恢复；
- MySQL 没有提供直接的增量备份办法，可通过 MySQL 提供的二进制日志 (binary logs) 间接实现增量备份；



~~~bash
# 首先查看 mysql 配置
mysql -p
show variables like '%log_bin%';
~~~

若想实现增量备份，则需要开启 log_bin 和 log_bin_index

<img src="assets/1-1.png" align="left">



**》配置 mysql**

1、开启 log_bin 和 log_bin_index

找到 my.cnf 文件（一般在 /etc 路径下），添加如下配置：

~~~bash
[mysqld]
log-bin-index=mysql-bin.index
log-bin=mysql-bin
server-id=1
binlog_format=ROW
expire_logs_days=7					# 表示删除7天前的日志信息
~~~

2、重启 mysql

3、再次查看 mysql 配置，如果 log_bin 和 log_bin_index 变为 on 则成功



**》增量备份案例**

**增量备份语法**

~~~bash
# 格式：
mysqladmin -uroot -p<密码> flush-logs

# 示例：
mysqladmin -uroot -proot flush-logs							# 备份本地数据
mysqladmin -uroot -proot -h192.168.1.100 flush-logs			# -h：连接远程数据库

# 增量备份文件一般存在 /var/lib/mysql 路径下
# 且这样命名：mysql-bin.000001、mysql-bin.000002、...
~~~



编写 shell脚本 + crontab定时任务：

~~~
mkdir -p /var/data/mysql_backup/partbak
vim partbak.sh
~~~

~~~bash
#!/bin/bash

MYSQLDIR="/var/lib/mysql"
BAKDIR="/var/data/mysql_backup/partbak"
LOGFILE="$BAKDIR/partbak.log"
BININDEX="$MYSQLDIR/mysql-bin.index"
CONFIGFILE="$HOME/.my.cnf"			# 不显示数据库连接用户及密码，改用配置文件形式引用，提高安全性

# 预创建目录并锁定权限
[ -d "$BAKDIR" ] || mkdir -p "$BAKDIR"
chmod 700 "$BAKDIR"

if ! mysqladmin --defaults-file="$CONFIGFILE" flush-logs; then
    echo "$(date +'%F %T') error: 刷新binlog失败" | tee -a "$LOGFILE"
    exit 1
fi

# 输入重定向。计算当前 mysql-bin.index 文件的总行数
total=$(wc -l < "$BININDEX")
# 设置计数器。当前为0
current=0
# 这两行是为后面的 “跳过当前活跃文件” 做准备的

# 每次从文件中读取一行，并存入变量 $line
while read -r line; do
    # 每读一行计数器就自增 1
    current=$((current + 1))
    BINNAME=$(basename "$line")
  
    # 跳过当前正在使用的binlog
    [ $current -eq $total ] && continue

    # 如果备份目录已存在该文件，则跳过
    if [ -f "$BAKDIR/$BINNAME" ]; then
      continue
    fi

    if cp "$MYSQLDIR/$BINNAME" "$BAKDIR/"; then
      echo "$(date +'%F %T') $BINNAME 备份成功" | tee -a "$LOGFILE"
    else
      echo "$(date +'%F %T') $BINNAME 备份失败" | tee -a "$LOGFILE"
    fi

# 输入重定向。将 $BININDEX 文件的内容一行一行地“喂”给循环
done < "$BININDEX"

echo -e "$(date +'%F %T') --- 增量备份任务结束 ---\n" | tee -a "$LOGFILE"
~~~

> 解释：
>
> while 循环：
>
> while read -r line; do ... done < "$BININDEX"
>
> - **done < "$BININDEX"**：输入重定向。它告诉 while 循环：不要从键盘读数据，而是把 $BININDEX 文件的内容一行一行地“喂”给循环
> - **read -r line**：每次从文件中读取一行，并存入变量 $line。-r 参数防止转义斜杠，保证路径原样读取
>
> 
>
> 循环内部细节：
>
> - **current=$((current + 1))**：每读一行，计数器就自增 1；
>
> - **BINNAME=$(basename "$line")**：如果索引文件里写的是 ./mysql-bin.000005，basename 会把前面的 ./ 去掉，只剩下 mysql-bin.000005。这样方便在备份目录里命名；
>
> - **[ $current -eq $total ] && continue**：核心安全逻辑。由于之前执行了 flush-logs，MySQL 会产生一个新的 binlog（假设是 006），并把它写在索引文件的最后一行；
>
>   006 是当前正在使用的文件，里面内容随时在变，直接拷贝会损坏；
>
>   当计数器等于总行数时，说明到了最后一行，continue 表示 “跳过不处理”，直接结束本次循环；
>
> - **if [ -f "$BAKDIR/$BINNAME" ]; then continue; fi**：去重逻辑。如果这个 binlog 之前已经备份过了，就不再重复拷贝，节省磁盘 IO 和时间；
>
> - **if cp ...**：执行真正的物理拷贝。若 cp 成功，执行 && 后的成功提示；若失败，执行 || 后的错误提示；



~~~bash
crontab -e

# Monday to Sunday 0:00 make Daily Log 每天0点执行增量备份
0 0 * * * /root/partbak.sh >/dev/null 2>&1
~~~



# 3、数据恢复



## 1. 全量恢复

1、在命令行模式中恢复

~~~bash
# 使用 mysql 命令恢复数据
~~~



2、在数据库模式中恢复

~~~bash
# 使用 source 恢复数据（需要绝对路径）
mysql -uroot -p<密码>
source /backup/xxx.sql
~~~



## 2. 增量恢复

常用的增量恢复的方法有三种：一般恢复、基于位置的恢复、基于时间点的恢复

且要想实现增量恢复，前提是有做过一次全量的备份才行！！！



### a. 一般恢复

将所有备份的二进制日志内容全部恢复

```bash
# 一般恢复格式
mysqlbinlog [--no-defaults] <增量备份文件> |mysql -uroot -p<密码>

# 示例：
mysqlbinlog mysql-bin.000005 |mysql -uroot -proot

# 带上 --no-defaults 可以确保该工具只运行你命令行里给出的指令，不受系统环境干扰，这在编写自动化恢复脚本时尤其重要。如果不带 --no-defaults，mysqlbinlog 会尝试读取 MySQL 的默认配置文件（如 /etc/my.cnf）如果你的配置文件中包含了一些它“看不懂”或者“不兼容”的参数，命令会直接报错退出
```



### b. 基于位置的恢复

数据库管理员在操作数据库时可能在同一时间点既有错误的操作也有正确的操作，基于位置进行恢复可以更加精准

```shell
# 基于位置的恢复格式--恢复数据到指定位置。
mysqlbinlog [--no-defaults] --stop-position='操作 id' 二进制日志 |mysql -uroot -p<密码>

# 从指定的位置开始恢复数据格式
mysqlbinlog [--no-defaults] --start-position='操作 id' 二进制日志 |mysql-uroot -p<密码>

# 示例：
# 恢复到误操作 “之前”
mysqlbinlog --no-defaults --stop-position=2195 mysql-bin.000005 | mysql -u root -proot

# 跳过误操作，继续恢复后面的数据
mysqlbinlog --no-defaults --start-position=2260 mysql-bin.000005 | mysql -u root -proot

# 带上 --no-defaults 可以确保该工具只运行你命令行里给出的指令，不受系统环境干扰，这在编写自动化恢复脚本时尤其重要。如果不带 --no-defaults，mysqlbinlog 会尝试读取 MySQL 的默认配置文件（如 /etc/my.cnf）如果你的配置文件中包含了一些它“看不懂”或者“不兼容”的参数，命令会直接报错退出
```



关于 操作id：

“操作 ID” 在 MySQL 的专业术语里叫 **Log Pos（日志偏移量）**

~~~bash
# 由于二进制日志是加密的，必须使用 mysqlbinlog 工具将日志“翻译”出来
# -v 代表查看详细 SQL 语句，--base64-output=DECODE-ROWS 是为了隐藏乱码
mysqlbinlog -v --base64-output=DECODE-ROWS /var/data/mysql_backup/partbak/mysql-bin.000005 | grep -A 5 "你的操作关键字"
~~~

~~~bash
# 输出内容可能如下：
# at 2195            <-- 这里就是 Pos (操作 ID)
#260212  4:10:01 server id 1  end_log_pos 2260 CRC32 0x... 
Query   thread_id=12  exec_time=0  error_code=0
SET TIMESTAMP=1739333401/*!*/;
DROP TABLE `important_data`   <-- 这是你想要跳过的“误操作”
/*!*/;
# at 2260            <-- 这是误操作之后的下一个 Pos

# at 2195：代表这条 SQL 语句的起始位置
# end_log_pos 2260：代表这条 SQL 语句结束后的结束位置
~~~



如何快速定位 ID

~~~bash
# 1、先粗略定位时间段
mysqlbinlog --start-datetime="2026-02-12 04:00:00" --stop-datetime="2026-02-12 04:15:00" mysql-bin.000005 > check.sql

# 2、打开 check.sql 搜关键字（如表名、DELETE 等）

# 3、找到对应的 # at XXX 编号
~~~



### c. 基于时间点的恢复

跳过某个发生错误的时间点实现数据恢复，有三种方式

~~~bash
# 1、从日志开头截止到某个时间点的恢复
mysqlbinlog --stop-datetime='年-月-日 小时:分钟:秒' 二进制日志 |mysql -uroot -p<密码>

# 2、从某个时间点到日志结尾的恢复
mysqlbinlog --start-datetime='年-月-日 小时:分钟:秒' 二进制日志 |mysql -uroot -p<密码>

# 3、从某个时间点到某个时间点的恢复
mysqlbinlog --start-datetime='年-月-日 小时:分钟:秒' --stop-datetime='年-月-日小时:分钟:秒' 二进制日志 |mysql -uroot -p<密码>

# 带上 --no-defaults 可以确保该工具只运行你命令行里给出的指令，不受系统环境干扰，这在编写自动化恢复脚本时尤其重要。如果不带 --no-defaults，mysqlbinlog 会尝试读取 MySQL 的默认配置文件（如 /etc/my.cnf）如果你的配置文件中包含了一些它“看不懂”或者“不兼容”的参数，命令会直接报错退出
~~~



关于三种恢复的操作，可参考：https://blog.csdn.net/kimowinter/article/details/108205838



# 4、MySQL 进阶与运维管理

本节重点放在索引设计、执行计划、慢查询、容量、复制、高可用和日常巡检

运维排障时建议遵循 “先确认现象，再定位原因，最后修改配置或 SQL” 的顺序，避免只凭经验调参数



## 1. 索引是不是越多越好

不是。索引的本质是用空间和写入成本换取查询速度

索引可以减少全表扫描，但每增加一个索引，`INSERT`、`UPDATE`、`DELETE` 都可能需要同步维护该索引

索引还会占用磁盘、Buffer Pool 和 备份空间。索引过多还会增加优化器选择执行计划的复杂度，甚至选错索引



通常应保留以下类型的索引：

- 主键索引：保证行定位和唯一性；
- 唯一索引：保证业务唯一约束，例如手机号、订单号；
- 高频过滤条件索引：常出现在 `WHERE`、`JOIN`、`ORDER BY`、`GROUP BY` 中的列；
- 能覆盖常用查询的联合索引：减少回表，但不应为了 “覆盖” 所有 SQL 无限扩展索引；



创建索引前先检查查询：

```sql
EXPLAIN SELECT * FROM student WHERE name = 'zhangsan';
```

重点关注 `type`、`possible_keys`、`key`、`rows` 和 `Extra`。一般来说，`const`、`eq_ref`、`ref` 通常优于 `range`、`index`、`ALL`；但不能只看 `type`，还要结合实际返回行数、执行时间和业务场景判断



查看表上的索引：

```sql
SHOW INDEX FROM student;
```



查看索引基数和重复索引时，可以查询：

```sql
SELECT
    table_schema,
    table_name,
    index_name,
    GROUP_CONCAT(column_name ORDER BY seq_in_index) AS index_columns,
    non_unique,
    cardinality
FROM information_schema.statistics
WHERE table_schema = 'school'
GROUP BY table_schema, table_name, index_name, non_unique, cardinality
ORDER BY table_name, index_name;
```



联合索引要遵循最左匹配原则。例如：

```sql
CREATE INDEX idx_student_name_age ON student(name, age);
```

该索引通常可以支持 `WHERE name = ...` 和 `WHERE name = ... AND age = ...`，但不能等价支持只按 `age` 查询。实际能否使用，还会受到数据分布、隐式类型转换、函数运算和查询条件选择性的影响



常见索引问题包括：

- 在低区分度字段上单独建索引，例如只有男女两个值的字段。
- 对列使用函数或隐式转换，导致索引失效，例如 `WHERE DATE(create_time) = ...`。
- 在字符串列上无必要地建立过长索引。
- 建立重复索引，例如已经有 `(a,b)`，又建立单独的 `(a)`，需要结合查询场景判断是否可删除。
- 只添加索引，不用 `EXPLAIN` 验证执行计划。

删除索引前必须确认没有业务 SQL 依赖它，并先观察线上执行计划：

```sql
ALTER TABLE student DROP INDEX idx_student_name_age;
```

生产环境修改索引前应考虑表大小、锁影响、在线 DDL 能力、回滚方案和磁盘余量



## 2. 通过 student 表实际理解索引

假设当前 `student` 表有 `id`、`name`、`age`、`gender` 等字段，并且只有 `id` 是主键。现在执行：

```sql
EXPLAIN
SELECT *
FROM student
WHERE name = 'zhangsan';
```

如果结果中出现以下内容：

```text
type            ALL
possible_keys  	NULL
key             NULL
rows            3
filtered        33.33
Extra           Using where
```

可以这样理解：

| 字段 | 当前结果 | 说明 |
|---|---|---|
| `type` | `ALL` | 全表扫描，MySQL 需要检查表中的所有行 |
| `possible_keys` | `NULL` | `WHERE name = ...` 没有发现可使用的索引 |
| `key` | `NULL` | 本次查询实际没有使用索引 |
| `rows` | `3` | 优化器估算需要扫描 3 行 |
| `filtered` | `33.33` | 优化器估算约 33.33% 的行满足过滤条件 |
| `Extra` | `Using where` | 扫描数据后再使用 `WHERE` 条件过滤 |

当前执行过程相当于：

```text
读取 student 全部 3 行
        ↓
逐行判断 name 是否等于 zhangsan
        ↓
返回符合条件的行
```

因为当前表只有 3 行，全表扫描的成本很低，所以这是正常结果。`type = ALL` 并不代表一定有问题，但如果表中有几百万行，就可能扫描大量数据并导致查询变慢



查看当前表有哪些索引：

```sql
SHOW INDEX FROM student;
```

如果结果中只有：

```text
Key_name  Column_name  Non_unique  Cardinality  Index_type
PRIMARY   id           0           3            BTREE
```

说明：

- `PRIMARY`：索引名称，表示这是主键索引。
- `id`：索引建立在 `id` 字段上。
- `Non_unique = 0`：索引值不能重复，符合主键唯一性要求。
- `Cardinality = 3`：优化器估算该索引中有 3 个不同值。
- `BTREE`：索引使用 B+Tree 结构，适合等值查询、范围查询和排序。

虽然表有主键索引，但查询条件使用的是 `name`。主键索引只能帮助 MySQL 快速查找 `id`，不能帮助它快速查找 `name`，因此本次查询仍然是全表扫描



查看数据库中所有索引的汇总信息：

```sql
SELECT
    table_schema,
    table_name,
    index_name,
    GROUP_CONCAT(column_name ORDER BY seq_in_index) AS index_columns,
    non_unique,
    cardinality
FROM information_schema.statistics
WHERE table_schema = 'school'
GROUP BY table_schema, table_name, index_name, non_unique, cardinality
ORDER BY table_name, index_name;
```

其中：

- `table_schema`：数据库名称。
- `table_name`：表名称。
- `index_name`：索引名称。
- `index_columns`：索引包含的列；联合索引会按照索引顺序拼接显示。
- `non_unique`：是否允许重复值，`0` 表示唯一索引，`1` 表示普通索引。
- `cardinality`：索引列不同值数量的估算值，优化器会使用它判断索引选择性。

如果确认 `name` 是高频查询条件，可以添加索引：

```sql
CREATE INDEX idx_student_name
ON student(name);
```

然后再次验证：

```sql
EXPLAIN
SELECT *
FROM student
WHERE name = 'zhangsan';
```

在数据量较大的表中，通常可以看到：

```text
possible_keys  idx_student_name
key            idx_student_name
```

这表示优化器发现并使用了 `name` 索引。但在只有几行数据的测试表中，即使已经创建索引，MySQL 仍可能选择 `type = ALL`，因为扫描几行数据比走索引、再回表取完整数据更便宜。这是优化器基于成本的正常选择



查看 `EXPLAIN` 出现警告的具体原因：

```sql
SHOW WARNINGS;
```

索引验证不能只看 “有没有索引”，还要结合是否使用预期索引、`rows` 是否过大、是否出现 `ALL`、是否出现 `Using filesort` 或 `Using temporary`，以及实际执行耗时是否下降来判断



## 3. 慢查询日志

MySQL 的慢查询日志类似 Redis 慢日志，但记录粒度和分析方式不同

它记录执行时间超过阈值的 SQL，也可以按扫描行数筛选



查看当前配置：

```sql
SHOW VARIABLES LIKE 'slow_query%';
SHOW VARIABLES LIKE 'long_query_time';
SHOW VARIABLES LIKE 'min_examined_row_limit';
SHOW VARIABLES LIKE 'log_output';
SHOW VARIABLES LIKE 'log_queries_not_using_indexes';
```



测试环境可以临时开启慢查询日志，并写入系统表：

```sql
SET GLOBAL slow_query_log = ON;
SET GLOBAL long_query_time = 2;
SET GLOBAL min_examined_row_limit = 1000;
SET GLOBAL log_output = 'TABLE';
```

含义如下：

- `long_query_time = 2`：执行时间超过 2 秒才记录
- `min_examined_row_limit = 1000`：至少扫描 1000 行才记录
- `log_output = TABLE`：写入 `mysql.slow_log`
- `log_output = FILE`：写入慢日志文件



查询慢日志表：

```sql
SELECT
    start_time,
    query_time,
    lock_time,
    rows_sent,
    rows_examined,
    db,
    sql_text
FROM mysql.slow_log
ORDER BY query_time DESC
LIMIT 100;
```

筛选执行时间超过 5 秒的 SQL：

```sql
SELECT start_time, query_time, rows_examined, db, sql_text
FROM mysql.slow_log
WHERE query_time >= '00:00:05'
ORDER BY query_time DESC;
```

筛选最近一小时扫描行数较多的 SQL：

```sql
SELECT start_time, query_time, rows_examined, db, sql_text
FROM mysql.slow_log
WHERE start_time >= NOW() - INTERVAL 1 HOUR
  AND rows_examined >= 100000
ORDER BY rows_examined DESC;
```



如果 `log_output` 是 `FILE`，查看日志文件路径：

```sql
SHOW VARIABLES LIKE 'slow_query_log_file';
```

Linux 上可以使用官方工具汇总：

```bash
mysqldumpslow -s t -t 20 /var/lib/mysql/主机名-slow.log
pt-query-digest /var/lib/mysql/主机名-slow.log
```

其中 `pt-query-digest` 适合分析执行次数、总耗时、平均耗时和扫描行数最高的 SQL 模板。开启 `log_queries_not_using_indexes` 可能产生大量日志，生产环境应谨慎使用



`performance_schema` 还可以查看 SQL 指纹汇总：

```sql
SELECT
    DIGEST_TEXT,
    COUNT_STAR AS exec_count,
    ROUND(SUM_TIMER_WAIT / 1000000000000, 2) AS total_seconds,
    ROUND(AVG_TIMER_WAIT / 1000000000000, 4) AS avg_seconds,
    SUM_ROWS_EXAMINED AS rows_examined
FROM performance_schema.events_statements_summary_by_digest
ORDER BY SUM_TIMER_WAIT DESC
LIMIT 20;
```

慢查询排查顺序通常是：先确认慢 SQL 的执行次数和总耗时，再使用 `EXPLAIN` 或 `EXPLAIN ANALYZE` 检查执行计划，然后检查索引、过滤条件、返回数据量、锁等待、磁盘 IO 和数据库连接数。慢查询日志不是只用来找 “超过几秒” 的 SQL，频繁执行且每次只慢几十毫秒的 SQL 也可能是主要性能问题



## 4. 数据库容量和表空间

查看各数据库的数据和索引空间：

```sql
SELECT
    table_schema AS db_name,
    ROUND(SUM(data_length) / 1024 / 1024, 2) AS data_mb,
    ROUND(SUM(index_length) / 1024 / 1024, 2) AS index_mb,
    ROUND(SUM(data_length + index_length) / 1024 / 1024, 2) AS used_mb
FROM information_schema.tables
WHERE table_schema NOT IN ('information_schema', 'mysql', 'performance_schema', 'sys')
GROUP BY table_schema
ORDER BY used_mb DESC;
```



查看占用空间最大的表：

```sql
SELECT
    table_schema,
    table_name,
    engine,
    ROUND((data_length + index_length) / 1024 / 1024, 2) AS used_mb,
    ROUND(index_length / 1024 / 1024, 2) AS index_mb,
    table_rows
FROM information_schema.tables
WHERE table_schema NOT IN ('information_schema', 'mysql', 'performance_schema', 'sys')
ORDER BY data_length + index_length DESC
LIMIT 50;
```

以上是逻辑表空间统计，不等于实例实际磁盘占用。实际磁盘还可能包括 Binlog、Redo/Undo、临时文件、系统表、备份和存储引擎碎片；RDS 的实例磁盘和日志空间应结合云平台指标查看



## 5. 复制、主从和高可用

主从复制需要关注：

- 主库是否开启 Binlog，复制格式是否合理。
- 主从 `server_id` 是否唯一。
- 复制账号权限是否最小化。
- `Seconds_Behind_Source`、复制线程状态和错误信息。
- Binlog 保留时间是否足够，磁盘是否会被 Binlog 占满。
- 从库是否真的承担读流量或备份任务。



MySQL 8.0.23 以后可以使用：

```sql
SHOW REPLICA STATUS\G
```

旧版本常见命令是：

```sql
SHOW SLAVE STATUS\G
```



生产环境的一主多从不仅是复制配置，还要考虑故障检测、主库选举、从库提升、应用连接切换、防脑裂、备份恢复和故障演练。单机 Docker Compose 不能提供真正的跨主机高可用；生产环境可以考虑 RDS 高可用版，或多机部署的 InnoDB Cluster、Group Replication 等方案



## 6. MySQL 日常运维巡检

建议至少监控以下指标：

| 类别 | 重点指标 | 典型风险 |
|---|---|---|
| 连接 | 当前连接数、最大连接数、连接失败数 | 连接耗尽、应用报错 |
| 性能 | QPS、TPS、慢查询数、锁等待、CPU、IOPS | SQL 变慢、资源瓶颈 |
| 空间 | 数据空间、索引空间、Binlog、磁盘使用率 | 磁盘满、写入失败 |
| InnoDB | Buffer Pool 命中率、脏页、行锁等待 | 内存不足、锁冲突 |
| 复制 | IO/SQL 线程、延迟、复制错误 | 从库不一致、切换失败 |
| 可靠性 | 备份成功率、恢复验证、Binlog 保留 | 无法恢复、误删无法回滚 |
| 安全 | 弱密码、空密码、过大权限、远程暴露 | 越权和入侵风险 |



常用检查命令：

```sql
SHOW FULL PROCESSLIST;
SHOW ENGINE INNODB STATUS\G
SHOW GLOBAL STATUS LIKE 'Threads_connected';
SHOW GLOBAL STATUS LIKE 'Threads_running';
SHOW GLOBAL STATUS LIKE 'Questions';
SHOW GLOBAL STATUS LIKE 'Slow_queries';
SHOW VARIABLES LIKE 'max_connections';
```

建议补充学习的 MySQL 运维主题包括：执行计划与锁、备份恢复演练、Binlog 与时间点恢复、主从复制和高可用、容量增长预测、参数变更与在线 DDL、监控告警、权限安全、版本升级和故障应急预案
