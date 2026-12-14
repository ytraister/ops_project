# XXL-JOB 介绍与运维实践



# 1、XXL-JOB 是什么

XXL-JOB 是一个分布式任务调度平台，适合把分散在各服务器上的定时任务、巡检脚本、批处理任务集中起来管理

官网：https://www.xuxueli.com/xxl-job/



简单理解：

它不是业务系统本身，也不是传统监控系统；

它是一个集中管理 “什么时候、在哪台机器、执行什么任务” 的调度平台；



它主要由两部分组成：

```text
XXL-JOB Admin
  调度中心，提供 Web UI，用来配置任务、Cron、执行器、日志、失败告警

XXL-JOB Executor
  执行器，部署在目标服务器或业务服务中，负责真正执行任务
```



任务可以是：

- Java 任务
- Shell 脚本
- PowerShell 脚本
- Python 脚本
- HTTP 调用
- 业务接口调用
- 数据同步任务
- 巡检任务
- 清理任务
- 报表任务



# 2、XXL-JOB 的优势

XXL-JOB 最大的优势不是 “能执行脚本”，而是 “集中化管理定时任务”



## 1. 集中管理

不用再登录每台服务器查看 `crontab`、Windows 任务计划程序或各种脚本

所有任务可以在 Admin 页面中查看、启停、修改、手动触发



## 2. 可视化配置

通过 Web UI 配置：

```text
任务名称
执行器
Cron 表达式
任务参数
失败重试次数
任务超时时间
阻塞策略
路由策略
```

对于运维来说，管理成本比散落在各服务器上的脚本低很多



## 3. 执行日志集中留存

每次任务执行的结果、耗时、日志、失败原因都可以在 Admin 页面查看

这比单独看服务器上的脚本日志更适合排查问题



## 4. 支持失败重试和告警

任务失败后可以自动重试

XXL-JOB 默认支持邮件告警，也可以通过扩展或脚本方式接入钉钉、企微、飞书等机器人



## 5. 支持多机器执行

多个 Executor 可以组成执行器集群

例如：

```text
monitor-linux-01
monitor-linux-02
monitor-win-01
monitor-docker-01
```

不同任务可以分配到不同服务器执行



## 6. 适合任务平台化

如果一个公司里有很多定时任务，XXL-JOB 可以把这些任务从 “散落脚本” 提升为 “统一平台管理”



# 3、XXL-JOB 架构

1. Admin 和 Executor 使用 HTTP 通信
2. Executor 会向 Admin 注册和回调执行结果
3. Admin 也会主动调用 Executor 触发任务
4. 所以网络最好双向可达：
   - Executor -> Admin:8080
   - Admin -> Executor:9999
5. Token 只负责认证，不能替代网络连通性



关于 Executor，目标服务器不一定要安装 Maven，也不一定要在目标服务器上编译。常见做法有三种：

1. 直接使用官方或自建 Docker 镜像运行 Executor；
2. 在构建机上用 Maven 打包好 Executor JAR，再复制到目标服务器运行；
3. 如果现有业务系统已经是 Spring Boot，可以把 XXL-JOB Executor 集成到业务服务中；

目标服务器上一般只需要：

~~~
Java 17+
xxl-job-executor.jar
application.properties
~~~

启动命令类似：

~~~
java -jar xxl-job-executor.jar --spring.config.additional-location=file:./config/
~~~



# 4、大厂主要用 XXL-JOB 做什么

在公司内部，XXL-JOB 常见用途包括：



## 1. 业务定时任务

例如：

```text
每天凌晨生成报表
定时结算订单
定时同步库存
定时推送消息
定时刷新缓存
定时关闭超时订单
```



## 2. 数据同步任务

例如：

```text
MySQL 到 Elasticsearch 同步
业务库到数据仓库同步
第三方接口数据拉取
定时导入导出文件
```



## 3. 运维巡检任务

例如：

```text
检查网页是否返回 200
检查 Docker 容器是否运行
检查 Windows Service 是否运行
检查 IIS 站点是否启动
检查磁盘目录是否存在
检查备份文件是否生成
```



## 4. 自动化运维任务

例如：

```text
定时清理日志
定时清理临时文件
定时备份配置
定时执行数据库维护脚本
定时拉取远程文件
```



## 5. 批处理任务

例如：

```text
批量处理历史数据
批量补偿失败任务
批量重试接口调用
批量生成文件
```



# 5、运维如何维护 XXL-JOB

## 1. 维护 Admin

需要关注：

```text
Admin 页面是否可访问
MySQL 是否正常
任务日志是否过多
Admin 容器或服务是否正常
登录账号和权限是否合理
```

建议：

```text
1. 修改默认 admin 密码
2. 设置复杂 accessToken
3. 定期备份 MySQL
4. 控制谁可以编辑 GLUE 脚本
5. 定期清理历史日志
```



## 2. 维护 Executor

需要关注：

```text
Executor 是否在线
Executor 端口是否能被 Admin 访问
Executor 所在服务器是否有脚本依赖
Executor 运行账号权限是否足够
```

例如：

```text
Shell 任务需要 bash、curl、docker 等命令
PowerShell 任务需要 PowerShell 7
Docker 检查任务需要 docker CLI 和 docker 权限
IIS 检查任务需要 Windows WebAdministration 模块
```



## 3. 维护任务

任务维护重点：

```text
Cron 是否合理
失败重试次数是否合理
超时时间是否合理
任务参数是否正确
脚本是否有明确的 exit 0 / exit 1
失败日志是否能看懂
```

脚本规范建议：

```text
正常结束：exit 0
异常结束：exit 1
日志输出：说明检查对象、异常原因、关键状态
```



## 4. 维护告警

XXL-JOB 默认支持邮件告警

如果要接入钉钉、企微、飞书，有两种常见方式：

```text
1. 改造 XXL-JOB Admin，扩展 JobAlarm，实现统一告警
2. 在脚本中检测失败时直接调用机器人 Webhook
```

简单场景推荐第二种，平台化场景推荐第一种



# 6、XXL-JOB 和 Python 怎么选

如果只是少量服务器、少量任务：Python + cron / Windows 任务计划程序 会更简单

如果任务多、服务器多、需要集中管理：XXL-JOB 更合适



对比：

| 能力 | Python + cron / 任务计划 | XXL-JOB |
|---|---|---|
| 快速实现 | 强 | 中 |
| 集中管理 | 弱 | 强 |
| 页面手动触发 | 弱 | 强 |
| 执行日志查看 | 分散 | 集中 |
| 失败重试 | 需要自己写 | 内置 |
| 任务启停 | 分散 | 集中 |
| 多服务器调度 | 需要自己维护 | 内置 |
| 适合平台化 | 一般 | 强 |



结论：

```text
Python 适合轻量脚本巡检
XXL-JOB 适合企业内部任务调度平台
```
