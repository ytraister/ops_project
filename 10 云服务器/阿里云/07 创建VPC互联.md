# 创建VPC互联

# 1、需求

旧海外仓库服务器与海外数据库在同一阿里云账号、同一区域（美国硅谷）、同一内网下。内网传输速率快

现旧海外仓库服务器不用了，迁移到新的服务器上（不同阿里云账号，但同一美国硅谷区），刚开始修改业务的配置项是采用【外网地址】进行数据库连接。迁移完成当天，海外用户反馈网站访问慢、卡顿。经排查对比后，确实是数据库连接问题，因此 AI 寻求方案后，采用阿里云的【VPC 对等连接】

内网地址：rm-rj9dr37t4038txi2i.sqlserver.rds.aliyuncs.com,3433

外网地址：uswmsdbsql.sqlserver.rds.aliyuncs.com,3433



## 1. 差异对比

内外网差异对比效果如下：

<img src="assets\7-1.png">

 

## 2. 方案

AI 给予的方案：

官网操作地址：https://help.aliyun.com/zh/vpc/vpc-peer-to-peer-connection#f880c6ac35amd

<img src="assets\7-2.png">



查询官方给出的收费标准：

同地域VPC对等连接：两端VPC属于同账号或跨账号，均不收取任何费用

跨地域VPC对等连接：统一由[云数据传输CDT](https://help.aliyun.com/zh/cdt/product-overview/what-is-cdt)按出向流量收取[流量传输费](https://help.aliyun.com/zh/cdt/inter-region-data-transfers)

> 目前需求方案，属于免费的！！！



# 2、VPC实操

基本上官方链接 [创建对等连接](https://help.aliyun.com/vpc/vpc-peer-to-peer-connection#f880c6ac35amd) 都有写明如何操作了。这里图文展示更清晰点



## 1. 创建VPC对等连接

不同VPC默认网络隔离，无法互通。通过创建对等连接，并为两端VPC分别配置路由，可以实现VPC私网互通。对等连接功能支持同账号/跨账号、同地域/跨地域VPC互连，配置前请确保两端VPC的网段不重叠。详情请参考 [创建对等连接](https://help.aliyun.com/vpc/vpc-peer-to-peer-connection#f880c6ac35amd)



在 源实例上 **创建对等连接**（需求这里是在 海外数据库 创建的）

<img src="assets\7-3.png">



## 2. 接收连接

在 目标实例上 **接收VPC对等连接**（需求这里是在 跨账号同域的一台海外服务器 确认连接）

<img src="assets\7-4.png">



## 3. 配置路由条目

待目标实例接收连接后，源、目标实例双方都需要 **配置路由条目**，选对 **路由表**（各自查看路由表名称），**确认网段**

<img src="assets\7-5.png">

<img src="assets\7-6.png">



## 4. 测试连接

方法一：

官方 公测项目（**发起诊断**），可以测试VPC连接双方的连通性

<img src="assets\7-7.png">



方法二：

手动验证：在发起端VPC内的ECS，执行`ping <对端 ECS 的私网 IP>`



本次采取的方案：

根据业务需求，到新服务器上测试 海外数据库内网地址 的连通性、查询表测试速率。成功后，修改业务配置项（database.config）文件，然后重启服务，再到网页验证