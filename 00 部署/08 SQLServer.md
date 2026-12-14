# SQL Server

SQL Server 是微软出的关系型数据库，常用于企业系统、ERP、财务系统、Windows/.NET 生态。它和 MySQL 一样，都是用表、行、列来存数据，也都支持 SQL 查询、索引、事务、视图、存储过程等



常见场景：

SQL Server 常见于企业内部系统、Windows/.NET、ERP、报表；

MySQL 常见于 Web 系统、互联网应用、Linux/PHP/Java 生态；基础 SQL 很相似



# 1、安装 SQL Server 2022

参考：https://www.cnblogs.com/lyhabc/p/18545137/sql-server-2019-centos7-9-install-guide



数据库版本：SQL Server 2022版本（向下兼容）

操作系统：Ubuntu-22.04版本



## 1. 下载与安装

~~~
# 添加 SQL Server 2022 源，下载sqlserver
sudo curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | sudo tee /etc/apt/trusted.gpg.d/microsoft.asc
sudo curl -fsSL https://packages.microsoft.com/config/ubuntu/22.04/mssql-server-2022.list | sudo tee /etc/apt/sources.list.d/mssql-server-2022.list
sudo apt-get update
sudo apt-get install -y mssql-server
~~~

~~~
# 安装sql工具
sudo curl -fsSL https://packages.microsoft.com/config/ubuntu/22.04/prod.list | sudo tee /etc/apt/sources.list.d/mssql-release.list
sudo apt-get update
sudo ACCEPT_EULA=Y apt-get install -y mssql-tools18 unixodbc-dev

# 添加环境变量
echo 'export PATH="$PATH:/opt/mssql-tools18/bin"' >> ~/.bashrc
source ~/.bashrc

# 查询工具
which sqlcmd
which bcp
~~~



**目录结构**

安装后的 目录结构 和 文件位置 如下：

- 默认数据目录：/var/opt/mssql/
- 默认配置文件（不建议修改，保持默认即可）：/var/opt/mssql/mssql.conf
- 默认系统数据库目录：/var/opt/mssql/data/
- 默认错误日志和代理日志文件目录：/var/opt/mssql/log/
- 默认安装目录：/opt/mssql/



## 2. 初始化

在安装完SQL Server之后，需要进行简单的初始化配置

```
sudo MSSQL_SA_PASSWORD='本地SA密码' MSSQL_PID=Developer  ACCEPT_EULA=Y SQL_INSTALL_AGENT=Y /opt/mssql/bin/mssql-conf -n setup
```

参数介绍：

- MSSQL_SA_PASSWORD：设置sa用户的密码；
- MSSQL_PID：设置产品密钥（选择Developer版本（免费）即可）；
- ACCEPT_EULA：接受产品许可条款；
- SQL_INSTALL_AGENT：安装SQL代理组件；



MSSQL_PID 参数的说明：

```
MSSQL_PID 是用来指定 SQL Server 版本或激活模式的参数，该参数有以下几种取值：
- Evaluation：180 天试用版，提供企业版的功能，但到期后停止运行
- Developer：免费版，开发者版，功能和 Enterprise 完全相同，不适用于生产环境
- Express：免费版，具有一定的限制
- Web：网络版，付费版，为托管服务提供商设计
- Standard：标准版，付费版，功能较少但适合中小型企业
- Enterprise：企业版，付费版，提供完整的 SQL Server 功能集
- EnterpriseCore：核心版本的企业版，付费版，按CPU核心数付费
- ProductKey：输入 25 个字符的产品密钥来激活上面提到的特定版本
```



## 3. 关于产品激活

参考文章头部的url地址



## 4. 运行与测试

验证安装状态

```
sudo systemctl start mssql-server
sudo systemctl status mssql-server
sudo systemctl stop mssql-server
```



查询数据库版本信息

```
ops@ubuntu22-04:~$ sqlcmd -S localhost,1433 -U sa -C -Q "select @@version"
Password: 
                       
------------------------------------------------------------------------------------------
Microsoft SQL Server 2022 (RTM-CU27) (KB5104824) - 16.0.4295.3 (X64) 
        Aug 26 2026 11:02:22 
        Copyright (C) 2022 Microsoft Corporation
        Developer Edition (64-bit) on Linux (Ubuntu 22.04.5 LTS) <X64>
(1 rows affected)
```



使用SSMS工具连接数据库（SQL Server Management Studio 22）

测试 导入/导出 数据库功能



## 5. 配置阶段

在 Linux平台上，服务器级别的配置项可通过 mssql-conf 命令来设置，而非服务器级别配置项只能使用SQL语句来设置



mssql-conf 命令的主要参数如下：

```
/opt/mssql/bin/mssql-conf 
setup             		# 初始化并设置 Microsoft SQL Server。
set               		# 设置某个设置的值
unset             		# 取消设置某个设置的值
list              		# 列出受支持的设置
get               		# 获取节中所有设置的值或各个设置的值
traceflag         		# 启用/禁用一个或多个跟踪标志
set-sa-password   		# 设置系统管理员(SA)密码
set-collation     		# 设置系统数据库的排序规则
validate          		# 验证配置文件
set-edition       		# 设置 SQL Server 实例的版本
```



### a. 设置默认数据和日志目录

```
# 自行创建存储目录，如下：
# mkdir -p /data/mssql/{database,dbbackup,dump}

/opt/mssql/bin/mssql-conf set filelocation.defaultdatadir /data/mssql/database
/opt/mssql/bin/mssql-conf set filelocation.defaultlogdir /data/mssql/database
/opt/mssql/bin/mssql-conf set filelocation.defaultbackupdir /data/mssql/dbbackup
/opt/mssql/bin/mssql-conf set filelocation.defaultdumpdir /data/mssql/dump
```



### b. 启用死锁跟踪标志

使用下面命令启用死锁跟踪的相关标志

```
/opt/mssql/bin/mssql-conf traceflag 1211 1222 1204 on
```



### c. 配置数据库最大内存

根据调整公式进行数据库最大内存的调整。使用下面命令进行设置

```
/opt/mssql/bin/mssql-conf set memory.memorylimitmb 4000			# 4096表示4G
```



### d. 启用 Always On 可用性组



如果需要使用数据库的高可用性集群架构，那么建议开启Always On 可用性组选项，Always On 可用性组是SQL Server的高可用性集群架构功能。 使用下面命令启用Always On 可用性组选项

```
/opt/mssql/bin/mssql-conf set hadr.hadrenabled true
```



### e. 启用 SQL Server Agent

SQL Server Agent 是用于调度和自动化 SQL Server 任务的服务。在Linux平台上，微软把SQL Server服务和SQL Server Agent服务合二为一，默认在安装完SQL Server之后已经自带了SQL Server Agent服务，这个跟Windows平台上的SQL Server有比较大的区别。 使用以下命令启用 SQL Server Agent

```
/opt/mssql/bin/mssql-conf set sqlagent.enabled true
```



# 2、SQL Server 语法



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

~~~
sqlcmd -S localhost -U sa -P '本地SA密码' -C
~~~

2、创建数据库

~~~
CREATE DATABASE demo_db;
GO
~~~

3、使用数据库

~~~
USE demo_db;
GO
~~~

4、创建表

~~~
CREATE TABLE dbo.Users (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    UserName NVARCHAR(50) NOT NULL,
    Age INT NULL,
    CreatedAt DATETIME NOT NULL DEFAULT GETDATE()
);
GO
~~~

5、插入数据

~~~
INSERT INTO dbo.Users (UserName, Age)
VALUES 
(N'张三', 20),
(N'李四', 25),
(N'王五', 30);
GO
~~~

6、查询数据

~~~
SELECT * FROM dbo.Users;
GO
~~~

7、更新数据

~~~
UPDATE dbo.Users
SET Age = 26
WHERE UserName = N'李四';
GO
~~~

8、删除几条数据

~~~
DELETE FROM dbo.Users
WHERE UserName = N'张三';
GO
~~~

9、再次查询

~~~
SELECT * FROM dbo.Users;
GO
~~~

10、删除表

~~~
DROP TABLE dbo.Users;
GO
~~~

11、查当前库所有表

~~~
SELECT name FROM sys.tables ORDER BY name;
GO
~~~

12、切回 master，再删除数据库

~~~
USE master;
GO

DROP DATABASE demo_db;
GO
~~~

13、查所有数据库

~~~
SELECT name FROM sys.databases ORDER BY name;
GO
~~~
