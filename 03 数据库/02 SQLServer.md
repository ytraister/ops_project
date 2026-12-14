# SQL Server 

SQL Server 是微软出的关系型数据库，常用于企业系统、ERP、财务系统、Windows/.NET 生态。它和 MySQL 一样，都是用表、行、列来存数据，也都支持 SQL 查询、索引、事务、视图、存储过程等



常见场景：

SQL Server 常见于企业内部系统、Windows/.NET、ERP、报表；

MySQL 常见于 Web 系统、互联网应用、Linux/PHP/Java 生态；基础 SQL 很相似



# 1、SQL Server 语法

## 1. 连接数据库

方式一：在终端输入 sql语法，末尾跟上 GO 执行命令。如下：

~~~bash
ops@ubuntu22-04:~$ sqlcmd -S localhost -U sa -P '本地SA密码' -C
1> SELECT name FROM sys.databases ORDER BY name
2> GO
name                         
------------------------------------------------------------------------------------------
master                                    
model
msdb
tempdb
(4 rows affected)
# -C 表示信任服务器证书
~~~



方式二：使用 -Q 参数，后面紧跟着 sql语法。如下：

~~~bash
ops@ubuntu22-04:~$ sqlcmd -S localhost -U sa -P '本地SA密码' -C -Q "SELECT name FROM sys.databases ORDER BY name"
# -C 表示信任服务器证书
~~~



## 2. 基本语法

SQL 方言：

- SQL Server 用 T-SQL；

- MySQL 用 MySQL 自己的 SQL 方言；



SQL Server 与 MySQL 基础 SQL 很相似，比如：

~~~sql
SELECT * FROM Users WHERE Id = 1;
INSERT INTO Users(Name) VALUES('Tom');
UPDATE Users SET Name = 'Jerry' WHERE Id = 1;
DELETE FROM Users WHERE Id = 1;
~~~



但一到分页、函数、建表、自增、存储过程、变量、时间处理、批量导入，差异就比较明显。简单理解：**会 MySQL 的人上手 SQL Server 不难，但不能完全照搬语法**

~~~sql
# 1.分页语法：
# SQL Server：
SELECT * FROM Users ORDER BY Id OFFSET 0 ROWS FETCH NEXT 10 ROWS ONLY;

# MySQL：
SELECT * FROM Users LIMIT 0, 10;

------------------------------------------------------------------------------------------

# 2.取前几条：
# SQL Server：
SELECT TOP 10 * FROM Users;

# MySQL：
SELECT * FROM Users LIMIT 10;

------------------------------------------------------------------------------------------

# 3.自增字段：
# SQL Server：
Id INT IDENTITY(1,1)

# MySQL：
Id INT AUTO_INCREMENT

------------------------------------------------------------------------------------------

# 4.字符串拼接：
# SQL Server：
SELECT FirstName + LastName;

# MySQL：
SELECT CONCAT(FirstName, LastName);

------------------------------------------------------------------------------------------

# 5.日期函数：
# SQL Server：
GETDATE()

# MySQL：
NOW()
~~~



## 3. 案例演示

演示数据库的 **增删改查** 操作



1、进入 SQL Server

~~~sql
sqlcmd -S localhost -U sa -P '本地SA密码' -C
~~~

2、创建数据库

~~~sql
CREATE DATABASE demo_db;
GO
~~~

3、使用数据库

~~~sql
USE demo_db;
GO
~~~

4、创建表

~~~sql
CREATE TABLE dbo.Users (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    UserName NVARCHAR(50) NOT NULL,
    Age INT NULL,
    CreatedAt DATETIME NOT NULL DEFAULT GETDATE()
);
GO
~~~

5、插入数据

~~~sql
INSERT INTO dbo.Users (UserName, Age)
VALUES 
(N'张三', 20),
(N'李四', 25),
(N'王五', 30);
GO
~~~

6、查询数据

~~~sql
SELECT * FROM dbo.Users;
GO
~~~

7、更新数据

~~~sql
UPDATE dbo.Users
SET Age = 26
WHERE UserName = N'李四';
GO
~~~

8、删除几条数据

~~~sql
DELETE FROM dbo.Users
WHERE UserName = N'张三';
GO
~~~

9、再次查询

~~~sql
SELECT * FROM dbo.Users;
GO
~~~

10、删除表

~~~sql
DROP TABLE dbo.Users;
GO
~~~

11、查当前库所有表

~~~sql
SELECT name FROM sys.tables ORDER BY name;
GO
~~~

12、切回 master，再删除数据库

~~~sql
USE master;
GO

DROP DATABASE demo_db;
GO
~~~

13、查所有数据库

~~~sql
SELECT name FROM sys.databases ORDER BY name;
GO
~~~



# 2、数据同步

需求：线上阿里云 RDS 数据库的指定数据表需要同步到测试环境。在不干扰已有测试环境的情况下，新建一个 SQLServer 环境用于专门存储线上阿里云 RDS 中的几个大表，然后用脚本方式定时同步数据到本地 SQLServer

> ps：SQLServer 新环境参考 部署文档



## 1. 创建数据库

~~~bash
# 登录，并新建数据库（库名同线上阿里云 RDS 数据库名称一致：erpq7db）
sqlcmd -S localhost -U sa -P '本地SA密码' -C -Q "CREATE DATABASE erpq7db COLLATE Chinese_PRC_CI_AS"
~~~



## 2. 导出/导入 指定表结构

**1. 导出 阿里云线上RDS数据库 表即构**

采用 SSMS 导表结构

在本机 Windows 上打开 SSMS，连接 RDS

1. 数据库 erpq7db -> 任务 -> 生成脚本
2. 选择特定数据库对象（表 -> 如：dbo.SystemUser）
3. 高级选项里选择：

   1. 编写数据的脚本类型：仅架构
   2. 包括索引：True
   3. 包括主键：True
   4. 包括外键：按需，第一次可 True
   5. 包括触发器：按需
   6. 检查对象是否存在：True



**2. 导入 表结构 到新SQLServer环境中**

~~~bash
sudo mkdir -p /data/table_sync
sudo chown -R ops:ops /data/table_sync
chmod 755 /data/table_sync

sqlcmd -S localhost -U sa -P '本地SA密码' -C -d 'erpq7db' -i /data/table_sync/SystemUser_schema.sql
~~~



## 3. 导出/导入 指定表数据

**1. 导出 RDS 指定表数据**

~~~bash
bcp 'erpq7db.dbo.SystemUser' out '/data/table_sync/SystemUser.bcp' \
-S 'erpq7dbsqlop.sqlserver.rds.aliyuncs.com,1433' \
-U '用户名' \
-P '密码' \
-n \
-b 100000 \
-a 32767 \
-Yo

# 参数说明
# out        从远程表导出
# -n         SQL Server native 格式，SQL Server 到 SQL Server 推荐，速度快
# -b 100000  每 10 万行一个批次
# -a 32767   调大网络包
# -Yo		 加密连接但信任服务器证书
~~~

~~~bash
ls -lh /data/table_sync/SystemUser.bcp
~~~



**2. 导入数据到本地**

~~~bash
bcp 'erpq7db.dbo.SystemUser' in '/data/table_sync/SystemUser.bcp' \
-S localhost \
-U sa \
-P '本地SA密码' \
-n \
-b 100000 \
-a 32767 \
-Yo
~~~



## 4. 定时同步

一般需要同步的大表的【表结构】一般都不会有变化。因此采用 **bcp** 工具进行数据 导出/导入 操作就非常快捷



下面这个脚本支持 **表列表遍历同步**，一个表失败不影响后面的表

~~~bash
cat > /data/table_sync/sync_tables.sh <<'EOF'
#!/usr/bin/env bash
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/opt/mssql-tools18/bin"
cd /data/table_sync

REMOTE_DB="指定数据库"
LOCAL_DB="指定数据库"
SCHEMA_NAME="dbo"

REMOTE_SERVER="远程RDS连接地址,1433"
REMOTE_USER="远程RDS用户名"
REMOTE_PASSWORD="远程RDS密码"

LOCAL_SERVER="localhost"
LOCAL_USER="sa"
LOCAL_PASSWORD="本地SA密码"

WORK_DIR="/data/table_sync"
BCP_DIR="${WORK_DIR}/bcp"
LOG_DIR="${WORK_DIR}/logs"
LOG_FILE="${LOG_DIR}/sync_$(date '+%Y%m%d').log"

# 需要同步的表名列表，只写表名即可
TABLES=(
  "SystemUser"
  "表1"
  "表2"
)

mkdir -p "$WORK_DIR" "$BCP_DIR" "$LOG_DIR"

for TABLE in "${TABLES[@]}"; do
  START_TIME="$(date '+%Y-%m-%d %H:%M:%S')"
  STATUS="成功"

  BCP_FILE="${BCP_DIR}/${TABLE}.bcp"
  REMOTE_TABLE="${REMOTE_DB}.${SCHEMA_NAME}.${TABLE}"
  LOCAL_TABLE="${LOCAL_DB}.${SCHEMA_NAME}.${TABLE}"

  {
    ROW_COUNT="$(sqlcmd -S "$REMOTE_SERVER" \
      -U "$REMOTE_USER" \
      -P "$REMOTE_PASSWORD" \
      -C \
      -d "$REMOTE_DB" \
      -h -1 \
      -W \
      -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM [${SCHEMA_NAME}].[${TABLE}];" | tr -d '[:space:]')"

    rm -f "$BCP_FILE"

    bcp "$REMOTE_TABLE" out "$BCP_FILE" \
      -S "$REMOTE_SERVER" \
      -U "$REMOTE_USER" \
      -P "$REMOTE_PASSWORD" \
      -n \
      -b 100000 \
      -a 32767 \
      -Yo

    sqlcmd -S "$LOCAL_SERVER" \
      -U "$LOCAL_USER" \
      -P "$LOCAL_PASSWORD" \
      -C \
      -d "$LOCAL_DB" \
      -Q "TRUNCATE TABLE [${SCHEMA_NAME}].[${TABLE}];"

    bcp "$LOCAL_TABLE" in "$BCP_FILE" \
      -S "$LOCAL_SERVER" \
      -U "$LOCAL_USER" \
      -P "$LOCAL_PASSWORD" \
      -n \
      -b 100000 \
      -a 32767 \
      -Yo

  } >/tmp/sync_${TABLE}_$$.tmp 2>&1 || STATUS="失败"

  END_TIME="$(date '+%Y-%m-%d %H:%M:%S')"

  printf "正在执行：%-36s 数据量：%-10s 开始同步：%s 结束同步：%s 同步状态：%s\n" \
            "$TABLE" "$ROW_COUNT" "$START_TIME" "$END_TIME" "$STATUS" >> "$LOG_FILE"

  rm -f "/tmp/sync_${TABLE}_$$.tmp"
done
EOF

chmod +x /data/table_sync/sync_tables.sh
~~~

~~~bash
# 设置定时任务
crontab -e

# 每周六凌晨 1 点执行。且带日志版本输出（如果脚本启动失败，错误也会进 cron_run.log）
0 1 * * 6 /bin/bash /data/table_sync/sync_tables.sh >> /data/table_sync/logs/cron_run.log 2>&1

# 重启定时任务生效
sudo systemctl restart cron
~~~



注意：这个脚本要求本地已提前建好这些【表结构】。如果某张表本地不存在，或者结构和线上不一致，那张表会记录 “失败”，但后面的表会继续同步。因此如果发现有【表结构】失败的表就手动同步处理
