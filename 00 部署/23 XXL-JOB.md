# 分布式任务调度平台

分布式任务调度平台 —— XXL-JOB



# 1、XXL-JOB 是什么

XXL-JOB 是一个分布式任务调度平台，适合把分散在各服务器上的定时任务、巡检脚本、批处理任务集中起来管理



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



# 2、XXL-JOB 部署

以 Docker 方式部署（中心调度、执行器）。关于防火墙端口，中心调度开 8080 端口、执行器开 9999 端口 ~

> 一般执行器部署在目标服务器上，比如 Windows、Linux 等甚至可以部署在 Java 应用。这里为了测试，部署在同中心调度平台一样的 Linux 环境并以 Docker 方式部署



## 1. 部署前准备

1、Linux 生成随机 Token

~~~bash
[root@localhost /opt]# openssl rand -hex 32
ad0d9f2d470d643f03f24687490a2be51494a4af91ffb7173f94cdda5c475f7b
~~~



2、创建目录

~~~bash
[root@localhost /opt]# cd xxl-job/
[root@localhost /opt/xxl-job]# mkdir -p {db,mysql/data,mysql/logs,mysql/conf,logs/admin,logs/executor,executor,scripts}
[root@localhost /opt/xxl-job]# tree
.
├── db
├── executor
├── logs
│   ├── admin
│   └── executor
├── mysql
│   ├── conf
│   ├── data
│   └── logs
└── scripts
~~~



## 2. 拉取镜像、源码

1、拉取 docker 镜像

~~~bash
[root@localhost /opt/xxl-job]# docker pull mysql:8.4
[root@localhost /opt/xxl-job]# docker pull xuxueli/xxl-job-admin:3.4.2
[root@localhost /opt/xxl-job]# docker pull eclipse-temurin:17-jre
[root@localhost /opt/xxl-job]# docker pull maven:3.9-eclipse-temurin-17
~~~



2、下载执行器（executor）源码

~~~bash
[root@localhost /opt/xxl-job]# cd executor
[root@localhost /opt/xxl-job/executor]# git clone --branch 3.4.2 https://github.com/xuxueli/xxl-job.git
[root@localhost /opt/xxl-job/executor]# vim Dockerfile
~~~

~~~bash
FROM maven:3.9-eclipse-temurin-17 AS build

WORKDIR /src

COPY xxl-job-3.4.2/ /src/

RUN --mount=type=cache,target=/root/.m2 \
    mvn -pl xxl-job-executor-samples/xxl-job-executor-sample-springboot -am clean package -DskipTests


FROM eclipse-temurin:17-jre

ENV TZ=Asia/Shanghai
ENV JAVA_OPTS="-Xms256m -Xmx256m"
ENV PARAMS=""

RUN apt-get update \
    && apt-get install -y --no-install-recommends bash curl ca-certificates openssh-client \
    && rm -rf /var/lib/apt/lists/*

COPY --from=docker:27-cli /usr/local/bin/docker /usr/local/bin/docker

WORKDIR /app

COPY --from=build /src/xxl-job-executor-samples/xxl-job-executor-sample-springboot/target/xxl-job-executor-sample-springboot-3.4.2.jar /app/app.jar

EXPOSE 8081 9999

ENTRYPOINT ["sh", "-c", "exec java $JAVA_OPTS -jar /app/app.jar $PARAMS"]
~~~



3、拷贝数据库文件

~~~bash
# tables_xxl_job.sql 使用 XXL-JOB 官方 3.4.2 版本 SQL
[root@localhost /opt/xxl-job]# cp executor/xxl-job-3.4.2/doc/db/tables_xxl_job.sql db/tables_xxl_job.sql
~~~



## 3. 中心调度部署

.env 配置文件

~~~bash
MYSQL_ROOT_PASSWORD=root123
XXL_JOB_ACCESS_TOKEN=ad0d9f2d470d643f03f2468749xxx		# 随机Token
~~~



docker-compose.yml 文件

~~~yaml
[root@localhost /opt/xxl-job]# cat docker-compose.yml
services:
  mysql:
    image: mysql:8.4
    container_name: xxljob-mysql
    environment:
      MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD}
      MYSQL_DATABASE: xxl_job
      TZ: Asia/Shanghai
    volumes:
      - ./mysql/data:/var/lib/mysql
      - ./mysql/logs:/var/log/mysql
      - ./mysql/conf:/etc/mysql/conf.d
      - ./db/tables_xxl_job.sql:/docker-entrypoint-initdb.d/tables_xxl_job.sql:ro
    command: >-
      --character-set-server=utf8mb4
      --collation-server=utf8mb4_unicode_ci
    healthcheck:
      test: ["CMD-SHELL", "mysqladmin ping -h 127.0.0.1 -uroot -p$${MYSQL_ROOT_PASSWORD} --silent"]
      interval: 10s
      timeout: 5s
      retries: 10
      start_period: 30s
    restart: always
    networks:
      - xxl-job-net

  xxl-job-admin:
    image: xuxueli/xxl-job-admin:3.4.2
    container_name: xxl-job-admin
    environment:
      TZ: Asia/Shanghai
      JAVA_OPTS: "-Xms512m -Xmx512m"
      PARAMS: >-
        --server.port=8080
        --spring.datasource.url=jdbc:mysql://mysql:3306/xxl_job?useUnicode=true&characterEncoding=UTF-8&autoReconnect=true&serverTimezone=Asia/Shanghai
        --spring.datasource.username=root
        --spring.datasource.password=${MYSQL_ROOT_PASSWORD}
        --xxl.job.accessToken=${XXL_JOB_ACCESS_TOKEN}
        --xxl.job.logretentiondays=30
    ports:
      - "8080:8080"
    volumes:
      - ./logs/admin:/data/applogs
    depends_on:
      mysql:
        condition: service_healthy
    restart: always
    networks:
      - xxl-job-net

networks:
  xxl-job-net:
    name: xxl-job-net
~~~

~~~bash
[root@localhost /opt/xxl-job]# docker compose up -d
~~~



## 4. 执行器部署

以 Docker 部署的执行器为例

~~~yaml
[root@localhost /opt/xxl-job]# cd executor
[root@localhost /opt/xxl-job/executor]# cat docker-compose.yml 
services:
  monitor-executor:
    build:
      context: .
      dockerfile: Dockerfile
    image: local/xxl-job-monitor-executor:3.4.2
    container_name: xxl-job-monitor-executor
    environment:
      TZ: Asia/Shanghai
      JAVA_OPTS: "-Xms256m -Xmx256m"
      PARAMS: >-
        --server.port=8081
        --xxl.job.admin.addresses=http://xxl-job-admin:8080/				# 调度中心地址
        --xxl.job.admin.accessToken=${XXL_JOB_ACCESS_TOKEN}					# 连接token
        --xxl.job.executor.appname=monitor-central							# 定义执行器名称
        --xxl.job.executor.address=http://xxl-job-monitor-executor:9999/	# 执行器地址
        --xxl.job.executor.ip=xxl-job-monitor-executor
        --xxl.job.executor.port=9999
        --xxl.job.executor.logpath=/data/applogs/xxl-job/jobhandler
        --xxl.job.executor.logretentiondays=30
    ports:
      - "9999:9999"
    volumes:
      - ../logs/executor:/data/applogs
      - ../scripts:/opt/monitor/scripts:ro
      - /var/run/docker.sock:/var/run/docker.sock	   # 加入docker指令，可查看宿主机docker内容
    restart: always
    networks:
      - xxl-job-net

networks:
  xxl-job-net:
    external: true
~~~

~~~bash
[root@localhost /opt/xxl-job/executor]# docker compose --env-file ../.env up -d --build
~~~



## 5. 调度任务测试

下面将通过 容器应用（redis、nginx）为例进行测试调度任务，嗅探这两个应用是否存在



查看 XXL-JOB 运行情况

~~~bash
[root@localhost /opt/xxl-job]# docker ps
ID      ...   PORTS                      				   		   NAMES
f3b..   ...   8081/tcp, 0.0.0.0:9999->9999/tcp, :::9999->9999/tcp  xxl-job-monitor-executor
8de..   ...   0.0.0.0:8080->8080/tcp, :::8080->8080/tcp            xxl-job-admin
bca..   ...   3306/tcp, 33060/tcp                                  xxljob-mysql
d95..   ...   0.0.0.0:6379->6379/tcp, :::6379->6379/tcp            redis			# 测试用
~~~

确认服务正常启动后，浏览器访问宿主机 8080 端口（默认登录用户名密码为：admin、123456）



### a. 添加执行器

依次操作如下：

点击【执行器管理】>【新增】> 输入【AppName】>【自动注册】>【保存】。过一会后，会出现【注册节点】地址

> 【AppName】为已配置的执行器的名称

<img src="assets\23-1.png">



### b. 添加任务

依次操作如下：

1、点击【任务管理】> 【新增】>输入【基础配置、调度配置、任务配置】（任务参数填 **redis** 。这里是传参的意思）

<img src="assets\23-2.png">



2、选择对应任务的【GLUE IDE】，输入执行脚本（监测 **redis** 容器是否正常运行）

<img src="assets\23-3.png">

~~~bash
# 输入如下执行脚本（脚本里的 $1 对应刚刚的传参 redis）
#!/usr/bin/env bash

CONTAINER="$1"

if [ -z "$CONTAINER" ]; then
  echo "缺少容器名参数"
  exit 1
fi

STATUS=$(docker inspect -f '{{.State.Status}}' "$CONTAINER" 2>/dev/null || true)

if [ "$STATUS" != "running" ]; then
  echo "Docker 容器 [$CONTAINER] 状态异常：$STATUS"
  exit 1
fi

echo "Docker 容器 [$CONTAINER] 正常运行"
exit 0
~~~

保存后，回到【任务管理】界面。点击【执行一次】，尝试跑一下任务

> 一般生产环境中，会给【任务】配置定时任务时间，让其自动跑任务。然后在调度平台上进行监测！



### c. 查看调度日志

依次操作如下：

点击【调度日志】> 选择对应【执行器】> 找到指定调度任务 > 选择【执行日志】进行查看

<img src="assets\23-4.png">



接着，返回【任务管理】。复制刚刚的 redis 任务，新启一个名称，将【任务参数】 改为 Docker 中某个没有运行的容器（如：nginx）。点击【执行一次】，继续返回到【调度日志】，将会看到报错信息（原因就是 nginx 容器不存在~）

<img src="assets\23-5.png">



# 3、其他业务执行器

## 1. 准备环境

1、Windows Server / Windows 安装

~~~bash
1. JDK 17 或 JRE 17
2. PowerShell 7+
3. NSSM 或 WinSW，用于注册 Windows 服务				# 可选
~~~



2、Linux 安装

~~~bash
# Ubuntu / Debian
sudo apt-get update
sudo apt-get install -y openjdk-17-jre bash curl

# CentOS / Rocky / AlmaLinux
sudo dnf install -y java-17-openjdk bash curl
~~~

~~~bash
# 创建用户和目录
sudo useradd -r -s /sbin/nologin xxljob || true
sudo mkdir -p /opt/xxl-job-executor/config
sudo mkdir -p /var/lib/xxl-job-executor/logs/jobhandler
sudo chown -R xxljob:xxljob /opt/xxl-job-executor /var/lib/xxl-job-executor
~~~



## 2. 获取 Executor JAR

在构建机编译

~~~bash
git clone --branch 3.4.2 https://github.com/xuxueli/xxl-job.git
cd xxl-job
mvn clean package -Dmaven.test.skip=true
~~~

将以下生成的 JAR 包 复制到 Windows / Linux 环境

```bash
xxl-job-executor-samples\xxl-job-executor-sample-springboot\target\xxl-job-executor-sample-springboot-3.4.2.jar

# Windows：C:\xxl-job-executor\xxl-job-executor.jar
# Linux：/opt/xxl-job-executor/xxl-job-executor.jar
```



## 3. Windows 原生部署 Executor

**适用场景**

检查 Windows Service、检查 IIS 站点、 执行 Windows 本机 PowerShell/cmd 命令等



**目录结构**

~~~bash
C:\xxl-job-executor\
  xxl-job-executor.jar
  config\
    application.properties
  logs\
~~~



### a. application.properties 配置

~~~bash
# 示例
server.port=8081

xxl.job.admin.addresses=http://192.168.2.168:8080/
xxl.job.admin.accessToken=ChangeThis_Random_Token_At_Least_32_Chars
xxl.job.admin.timeout=5

xxl.job.executor.enabled=true
xxl.job.executor.appname=monitor-win-01
xxl.job.executor.address=http://1.2.3.4:9999/
xxl.job.executor.ip=1.2.3.4
xxl.job.executor.port=9999
xxl.job.executor.logpath=C:/xxl-job-executor/logs/jobhandler
xxl.job.executor.logretentiondays=30

# 如果 WindowsService 在内网，1.2.3.4应改为它的内网 IP
# 如果 Admin 通过公网访问这台 WindowsService，则 xxl.job.executor.address 应配置为 Admin 能访问到的地址。例如：xxl.job.executor.address=http://Windows公网IP或映射域名:9999/
~~~



**手动启动测试**

确认 Admin UI 中执行器自动注册成功后，再配置为 Windows 服务

~~~bash
java -jar C:\xxl-job-executor\xxl-job-executor.jar `
  --spring.config.additional-location=file:C:/xxl-job-executor/config/
~~~



**注册为 Windows 服务**

以 NSSM 为例：

~~~bash
nssm install XXLJobExecutor `
  "C:\Program Files\Eclipse Adoptium\jdk-17\bin\java.exe" `
  "-jar C:\xxl-job-executor\xxl-job-executor.jar --spring.config.additional-location=file:C:/xxl-job-executor/config/"

nssm set XXLJobExecutor AppDirectory C:\xxl-job-executor
nssm set XXLJobExecutor Start SERVICE_AUTO_START
nssm start XXLJobExecutor
~~~

开放防火墙，仅允许 Admin 服务器访问 Executor：

~~~bash
New-NetFirewallRule `
  -DisplayName "XXL-JOB Executor 9999" `
  -Direction Inbound `
  -Protocol TCP `
  -LocalPort 9999 `							# Executor对外端口
  -RemoteAddress 192.168.2.168 `			# Admin服务器ip地址
  -Action Allow
~~~



### b. 脚本案例

**1、Windows Service 检查脚本**

运行模式选择：GLUE模式(PowerShell) 、任务参数选择：W3SVC

脚本如下：

~~~powershell
$serviceName = $args[0]

if ([string]::IsNullOrWhiteSpace($serviceName)) {
    Write-Error "缺少服务名参数"
    exit 1
}

$service = Get-Service -Name $serviceName -ErrorAction Stop

if ($service.Status -ne "Running") {
    Write-Error "Windows 服务 [$serviceName] 状态异常：$($service.Status)"
    exit 1
}

Write-Output "Windows 服务 [$serviceName] 正常运行"
exit 0
~~~



**2、IIS 站点检查脚本**

运行模式选择：GLUE模式(PowerShell) 、任务参数选择：Default Web Site

脚本如下：

~~~powershell
$siteName = $args[0]

if ([string]::IsNullOrWhiteSpace($siteName)) {
    Write-Error "缺少 IIS 站点名参数"
    exit 1
}

Import-Module WebAdministration

$site = Get-Website -Name $siteName

if ($site.State -ne "Started") {
    Write-Error "IIS 站点 [$siteName] 状态异常：$($site.State)"
    exit 1
}

Write-Output "IIS 站点 [$siteName] 正常运行"
exit 0
~~~



## 4. Linux 原生部署 Executor

**适用场景**

检查 Linux 本机服务、检查 Linux 本机 Docker 容器、 执行 bash/sh 脚本等



### a. application.properties 配置

~~~bash
server.port=8081

xxl.job.admin.addresses=http://192.168.2.168:8080/
xxl.job.admin.accessToken=ChangeThis_Random_Token_At_Least_32_Chars
xxl.job.admin.timeout=5

xxl.job.executor.enabled=true
xxl.job.executor.appname=monitor-linux-01
xxl.job.executor.address=http://5.6.7.8:9999/
xxl.job.executor.ip=5.6.7.8
xxl.job.executor.port=9999
xxl.job.executor.logpath=/var/lib/xxl-job-executor/logs/jobhandler
xxl.job.executor.logretentiondays=30
~~~



**手工启动测试**

~~~bash
java -jar /opt/xxl-job-executor/xxl-job-executor.jar \
  --spring.config.additional-location=file:/opt/xxl-job-executor/config/
~~~



**systemd 服务**

~~~bash
# vim sudo vi /etc/systemd/system/xxl-job-executor.service

[Unit]
Description=XXL-JOB Executor
After=network-online.target
Wants=network-online.target

[Service]
User=xxljob
Group=xxljob
WorkingDirectory=/opt/xxl-job-executor
ExecStart=/usr/bin/java -jar /opt/xxl-job-executor/xxl-job-executor.jar --spring.config.additional-location=file:/opt/xxl-job-executor/config/
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
~~~

~~~bash
sudo systemctl daemon-reload
sudo systemctl enable --now xxl-job-executor
sudo journalctl -u xxl-job-executor -f
~~~



### b. 脚本案例

**1、检查 Docker 容器脚本**

如果 Executor 需要执行 `docker` 命令：

```bash
sudo usermod -aG docker xxljob
sudo systemctl restart xxl-job-executor
```



任务配置

~~~
执行器：monitor-linux-01
任务描述：检查 nginx 容器状态
调度类型：CRON
Cron：0 */1 * * * ?
运行模式：GLUE模式(Shell)
任务参数：nginx
任务超时时间：15
失败重试次数：2
~~~



脚本：

~~~bash
#!/usr/bin/env bash

CONTAINER="$1"

if [ -z "$CONTAINER" ]; then
  echo "缺少容器名参数"
  exit 1
fi

STATUS=$(docker inspect -f '{{.State.Status}}' "$CONTAINER" 2>/dev/null || true)

if [ "$STATUS" != "running" ]; then
  echo "Docker 容器 [$CONTAINER] 状态异常：$STATUS"
  exit 1
fi

echo "Docker 容器 [$CONTAINER] 正常运行"
exit 0
~~~



**2、网页 200 探活**

任务配置

~~~
执行器：monitor-central
任务描述：检查官网首页
运行模式：GLUE模式(Shell)
任务参数：https://www.example.com/
Cron：0 */1 * * * ?
任务超时时间：15
失败重试次数：2
~~~



GLUE Shell 脚本

~~~bash
#!/usr/bin/env bash

URL="$1"

if [ -z "$URL" ]; then
  echo "缺少 URL 参数"
  exit 1
fi

STATUS=$(curl -L -sS \
  -o /dev/null \
  -w "%{http_code}" \
  --max-time 10 \
  "$URL") || {
    echo "网页访问失败：$URL"
    exit 1
  }

if [ "$STATUS" != "200" ]; then
  echo "HTTP 状态码异常：$STATUS, URL=$URL"
  exit 1
fi

echo "网页正常：HTTP 200, URL=$URL"
exit 0
~~~



# 4、任务失败如何报警？

XXL-JOB 支持失败告警。基础方式是邮件告警（可额外配置插件，如：钉钉、微信等）

XXL-JOB 就能根据任务失败状态记录日志，并触发失败告警。脚本中只要：正常：exit 0、异常：exit 1



此外，XXL-JOB 还可以配置失败重试、任务超时和账号权限等（详细等需要再补充在此）



# 5、公司 XXL-JOB 运行方式

公司当前 XXL-JOB 方案是基于 Java 8 旧版 XXL-JOB 的 “中心调度 + 业务服务执行器” 模式：

通过 Docker 部署 `xxl-job-admin` 作为统一调度中心并连接阿里云 RDS 保存任务数据，各 SpringBoot 业务服务引入 `xxl-job-core` 后作为 Executor 注册到调度中心，由 Admin 按页面配置 Cron 触发业务服务中的 `@XxlJob` 定时任务



## 1. 主要配置文件

**项目目录**

~~~bash
/service/xxl-job/
├── /log
├── docker-compose.yml
├── Dockerfile
└── xxl-job-admin-2.4.2-SNAPSHOT.jar	# 编译打包好的 xxl-job-admin jar包
~~~



**Dockerfile 打包镜像**

```yaml
FROM openjdk:8-jdk-alpine
EXPOSE 8081
ENV LANG C.UTF-8
ENV LC_ALL C.UTF-8
ENV TZ=PRC
ENV JAVA_OPTS="-Xms512m -Xmx512m -Djava.awt.headless=true -Djava.awt.headlesslib=true"
RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone
ADD xxl-job-admin-*.jar /app.jar
ENTRYPOINT ["sh","-c","java -jar $JAVA_OPTS /app.jar $PARAMS"]
```



**docker-compose.yml**

```yaml
services:
  xxl-job:
    build:
      context: .
      dockerfile: Dockerfile
    image: xxljob-image:latest
    container_name: neewerhome-xxljob
    ports:
      - "8081:8081"
    volumes:
      - ./log:/logs
    restart: always

networks:
  default:
    name: neewerhome-network
    external: true
```



## 2. 详细步骤	

**调度中心部署方式**

调度中心通过 Docker 部署。将 xxl-job-admin-*.jar 封装成 Docker 镜像运行，并对外暴露 8081 端口，用于访问 XXL-JOB 管理页面（管理执行器、触发任务调度等）。其 jar 包内置源码 application.properties 配置了远程阿里云RDS数据库（用于保存 XXL-JOB 的核心数据）



**业务服务执行器接入方式**

业务侧一般是 Spring Boot 服务，例如订单服务、库存服务、同步服务等。这些业务服务会引入：xxl-job-core。然后在业务服务的配置文件中，例如：application-pro.yml。配置 XXL-JOB 调度中心信息如下：

~~~yaml
xxl:
  job:
    admin:
      addresses: http://xxl-job-admin地址:8081
    accessToken: 调度中心token
    executor:
      appname: 当前服务的执行器名称
      ip:
      port: 9999
      logpath: /data/applogs/xxl-job/jobhandler
      logretentiondays: 30
~~~

业务代码中通过 `@XxlJob` 定义具体任务：

~~~java
@XxlJob("syncOrderJobHandler")
public void syncOrderJobHandler() {
    // 业务定时任务逻辑
}
~~~

业务服务启动后，会作为 Executor 注册到 XXL-JOB Admin

调度中心页面中配置任务时，会选择对应的 执行器 和 JobHandler：

~~~bash
执行器：业务服务 appname
运行模式：BEAN
JobHandler：syncOrderJobHandler
Cron：0 0/5 * * * ?
~~~

到达调度时间后，流程如下：

~~~bash
XXL-JOB Admin
  -> 根据 Cron 触发任务
  -> 调用对应业务服务 Executor
  -> Executor 执行业务代码中的 @XxlJob 方法
  -> 执行结果回调给 Admin
  -> Admin 记录调度日志
~~~