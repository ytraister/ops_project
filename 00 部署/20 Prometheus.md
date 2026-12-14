# Prometheus

Prometheus（普罗米修斯）是一款开源的 **实时监控告警系统**，通过 **时序数据库** 存储指标数据，支持 **多维度查询（PromQL）**和 **动态服务发现**，==专为云原生 和 微服务架构设计==，擅长监控容器、Kubernetes 和 自定义应用指标



# 1、Prometheus 介绍



## 1. 核心组件

1. **Prometheus Server**：主服务，负责抓取、存储时序数据，并提供查询 和 告警计算；
2. **Exporters**：数据暴露器（如：Node Exporter），将第三方系统指标转换为Prometheus可读格式；
3. **Pushgateway**：临时缓存短生命周期任务的指标（如：批处理作业），供Prometheus拉取；
4. **Alertmanager**：接收 Prometheus 的告警，去重、分组后通过 邮件/Slack等 发送通知；
5. **Client Libraries**：集成到应用代码中（如：Python/Go），直接暴露自定义指标；
6. **Grafana（非官方）**：可视化工具，通过 PromQL 查询数据并展示仪表盘；



## 2. 基本结构

一个典型的 `prometheus.yml` 配置文件包括以下几个部分：

1. **Global Config**（全局配置）：定义全局抓取间隔、评估规则等；
2. **Scrape Configs**（抓取配置）：定义 Prometheus 如何抓取监控目标的数据；
3. **Rule Files**（告警规则文件）：指定告警规则所在的文件路径；
4. **Alerting Config**（告警配置）：定义告警管理器的接收地址；
5. **Remote Write & Remote Read**（远程存储配置）：定义如何将数据写入或从远程存储读取数据；



##　3. 配置文件

**prometheus.yml** 核心配置文件，它定义了 Prometheus 的全局配置、抓取监控目标、告警规则和告警接收器等

1. ==全局配置== 定义 Prometheus 如何以默认方式执行抓取和评估。通常包括抓取间隔和告警规则评估间隔；
2. ==抓取配置== 定义了 Prometheus 应抓取的目标（如：节点、服务、应用程序）及其抓取方法。可以使用 **静态目标** 或 **动态服务发现** 方式（动态服务发现机制包括：Kubernetes、Consul、EC2 等）；
3. ==规则文件== 用于定义告警规则和记录规则。可以将告警规则存放在一个或多个外部文件中；
4. ==告警配置== 用于定义 Prometheus 如何与 **Alertmanager** 进行通信，以便发送告警通知；
5. ==远程存储配置== 用于将数据写入远程存储，或从远程存储读取历史数据；



在 原 `prometheus.yml`  配置文件上进行补充如下：

~~~yml
# 全局配置
global:
  scrape_interval: 15s				# 多久收集一次数据（默认15s）
  evaluation_interval: 15s			# 告警规则评估间隔（默认15s）
  scrape_timeout: 10s   			# 每次收集数据的超时时间
  external_labels:					# 当多个Prometheus服务器抓取相同数据时，用于标识数据来源
    monitor: 'prometheus-monitor'

# 抓取配置
scrape_configs:
  - job_name: 'prometheus'				# 用于标识抓取任务的名称，每个任务可以包含多个目标
    static_configs:						# 静态定义抓取目标
      - targets: ['localhost:9090']		# 要抓取的目标地址及端口

  - job_name: 'node_exporter'
    static_configs:
      - targets: ['localhost:8080', 'localhost:8081']		# 监控多个目标地址
      	labels:
          env: "production"				# 添加标签

  - job_name: 'kubernetes-pods'
    kubernetes_sd_configs:	# 通过kubernetes_sd_configs动态发现Kubernetes Pods、服务或节点
      - role: pod			# 定义服务发现的角色，如：pod（发现 Pod）、service（发现服务）
    relabel_configs:		# 用于过滤或修改抓取的目标，可以根据标签或元数据动态调整
      - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_scrape]
        action: keep
        regex: true
      - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_path]
        action: replace
        target_label: __metrics_path__
        regex: (.+)
      - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_port]
        action: replace
        target_label: __address__
        regex: (.+)
        replacement: $1

# 告警规则文件
rule_files:
  - 'rules.yml'

# 告警配置
alerting:
  alertmanagers:
  - static_configs:
      - targets: ['localhost:9093']	  # 将告警事件发送到localhost:9093的Alertmanager实例

# 远程存储配置
remote_write:				# 远程写入
  - url: 'http://remote-storage.local/api/v1/write'

remote_read:				# 远程读取
  - url: 'http://remote-storage.local/api/v1/read'
~~~



rules.yml 文件示例：

~~~yaml
groups:
  - name: example
    rules:
    - alert: HighMemoryUsage		# 告警名称
      for: 5m						# 条件持续时间
      # 告警条件，使用 PromQL 表达式
      expr: node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes < 0.2
      labels:						# 告警的标签信息，用于分类告警
        severity: critical
      annotations:					# 告警注释，提供额外信息
        summary: "Instance {{ $labels.instance }} has high memory usage"
        description: "Memory usage on {{ $labels.instance }} is above 80% at least 5min"
~~~



# 2、部署 Prometheus + Grafana

以 Docker 方式进行安装配置



1、服务器需要同步时间。安装 ntp 服务进行同步，否则会因监控时间不一致而导致 Prometheus 的时间错乱！



2、基本配置（应用目录&权限、prometheus.yml 配置文件、docker-compose.yml 安装文件）

~~~bash
# 创建 Prometheus 目录
# 修改目录属主为 Prometheus 容器里的用户（65534:65534，一般是 nobody/nogroup）
mkdir -p /service/prometheus/prometheus_data
cd /service/prometheus
chown -R 65534:65534 ./prometheus_data

# 创建 Grafana 目录
# 修改目录属主为 Grafana 镜像里的用户 (UID=472, GID=472)
mkdir grafana_data
chown -R 472:472 ./grafana_data/
~~~

~~~yml
# 编写 prometheus.yml 配置文件
# vim prometheus.yml
global:
  scrape_interval: 15s

scrape_configs:
  - job_name: 'prometheus'
    static_configs:
      - targets: ['localhost:9090']		# 监控 Prometheus 本身
~~~

~~~yaml
# 编写 docker-compose.yml 安装文件
# vim docker-compose.yml
services:
  prometheus:
    image: docker.1ms.run/prom/prometheus:v2.45.5
    container_name: prometheus
    restart: always
    ports:
      - 9090:9090
    environment:
      - TZ=Asia/Shanghai
    volumes:
      - /etc/localtime:/etc/localtime:ro
      - ./prometheus_data:/prometheus
      - ./prometheus.yml:/etc/prometheus/prometheus.yml
      - ./rules:/etc/prometheus/rules

  grafana:
    image: docker.1ms.run/grafana/grafana:10.4.13
    container_name: grafana
    restart: always
    ports:
      - 3000:3000
    environment:
      - TZ=Asia/Shanghai
    volumes:
      - /etc/localtime:/etc/localtime:ro
      - ./grafana_data:/var/lib/grafana
    depends_on:
      - prometheus

networks:
  default:
    name: monitor_net
~~~



3、运行

~~~bash
docker compose up -d
docker ps
~~~



4、访问测试

访问：http://<服务器ip>:9090/targets，查看 prometheus.yml 编写的 job 是否有 up

访问：http://<服务器ip>:3000	（用户名、密码都是：admin）

<img src="assets\20-1.png">

<img src="assets\20-2.png">



5、添加 Grafana 看板

访问 Grafana，添加 Prometheus 数据源（http://prometheus:9090），然后再导入看板数据

<img src="assets\20-3.png">



# 3、监控 ESXi

## 1. 添加 ESXi 监控用户

访问 ESXi web端

添加用户：zabbix，密码：ZbxMon@123456

<img src="assets\20-4.png">



给 zabbix 用户设置 **只读** 权限

<img src="assets\20-5.png">



## 2. 安装 vmware-exporter 服务

在 Prometheus 服务器上安装

~~~bash
mkdir /service/vmware-exporter
cd /service/vmware-exporter
~~~

~~~yaml
# vim docker-compose.yml
services:
  vmware-exporter1:
    image: docker.1ms.run/pryorda/vmware_exporter:latest
    container_name: esxi_210
    restart: always
    environment:
      - TZ=Asia/Shanghai
      - VSPHERE_HOST=192.168.2.210
      - VSPHERE_USER=zabbix
      - VSPHERE_PASSWORD=ZbxMon@123456
      - VSPHERE_IGNORE_SSL=True
    volumes:
      - /etc/localtime:/etc/localtime:ri

  vmware-exporter2:
    image: docker.1ms.run/pryorda/vmware_exporter:latest
    container_name: esxi_215
    restart: always
    environment:
      - TZ=Asia/Shanghai
      - VSPHERE_HOST=192.168.2.215
      - VSPHERE_USER=zabbix
      - VSPHERE_PASSWORD=ZbxMon@123456
      - VSPHERE_IGNORE_SSL=True
    volumes:
      - /etc/localtime:/etc/localtime:ri

networks:
  default: 
    name: monitor_net
    external: true
~~~



## 3. 添加配置

修改 prometheus.yml 配置文件

~~~bash
global:
  scrape_interval: 15s

scrape_configs:
  - job_name: 'esxi'
    honor_timestamps: false							# 使用Prometheus自身采集时间
    static_configs:
      - targets: ['esxi_210:9272']					# 默认端口
        labels:
          real_host: 'ESXi-210'
      - targets: ['esxi_210:9272']
        labels:
          real_host: 'ESXi-215'
    
    relabel_configs:
      # 核心操作：把自定义的 real_host 赋值给原始数据里的 host_name 标签
      - source_labels: [real_host]
        target_label: host_name
      # 同时把这个值也给 instance 标签，方便 Grafana 识别
      - source_labels: [real_host]
        target_label: instance
~~~

运行 vmware-exporter 服务 并 重启 prometheus 服务



访问：http://<服务器ip>:9090/targets，查看 prometheus.yml 编写的 job 是否有 up

<img src="assets\20-6.png">

访问 Grafana，然后再导入 vmware 看板数据

~~~
# 推荐使用的仪表盘：
https://grafana.com/grafana/dashboards/18019-vmware-vm/
https://grafana.com/grafana/dashboards/18018-vmware-host/
~~~



# 4、监控 物理机/云主机

监控 物理机也是一样的操作，这里以 监控云主机为例子

本地 Prometheus Server（采集数据） + ECS 上的 Node Exporter（暴露指标） + 安全组/防火墙（控制访问）



## 1. 安装 node_exporter 服务

在 云主机上 安装

~~~bash
# 下载并解压 Node Exporter（选择最新版本）
wget https://github.com/prometheus/node_exporter/releases/download/v1.6.1/node_exporter-1.6.1.linux-amd64.tar.gz
tar xvf node_exporter-*.tar.gz -C /usr/local/
cd /usr/local
mv node_exporter-* node_exporter
cd node_exporter/

# 启动 Node Exporter（默认端口 9100）	记得防火墙开放端口！！！
./node_exporter &
~~~



将其设为系统服务文件（开机自启）

vim /etc/systemd/system/node_exporter.service

> ps：如果9100端口被占用，可以添加如下配置，将端口更换为 9200 

~~~bash
[Unit]
Description=Node Exporter
After=network.target

[Service]
User=nobody
ExecStart=/usr/local/node_exporter/node_exporter --web.listen-address=:9200
Restart=on-failure

[Install]
WantedBy=multi-user.target
~~~

~~~bash
systemctl daemon-reload
systemctl enable --now node_exporter
~~~



## 2. 添加配置

修改 prometheus.yml 配置文件

```bash
global:
  scrape_interval: 15s

scrape_configs:
  ...

  - job_name: 'aliyun-ecs'
    honor_timestamps: false					# 使用Prometheus自身采集时间
    static_configs:
      - targets: ['120.77.54.37:9100', '120.25.246.91:9100']
        labels:
          env: 'test'
```

重启 prometheus 服务



访问：http://<服务器ip>:9090/targets，查看 prometheus.yml 编写的 job 是否有 up

<img src="assets\20-7.png">

访问 Grafana，然后再导入 node_exporter 看板数据

```
# 推荐使用的仪表盘： 1860、8919
# 官方仪表盘模板地址：https://grafana.com/grafana/dashboards
```



# 5、监控 Docker 容器

为了能够获取 Docker容器 的运行状态，用户可以通过 Docker 的 **stats** 命令获取当前主机上运行容器的统计信息，可以查看容器的CPU利用率、内存使用量、网络IO总量 以及 磁盘IO总量等信息



```shell
[root@localhost ~]# docker stats
```

<img src="assets\20-8.png">



## 1. 安装 CAdvisor 服务

除了使用上面的 **stats** 命令以外，还可以通过 Docker 提供的 HTTP API 查看容器详细的监控统计信息

**CAdvisor** 是谷歌开源的一款用于 展示 和 分析容器运行状态 的可视化工具。通过在主机上运行 CAdvisor ，用户可以轻松的获取到当前主机上容器的运行统计信息，并以图标的形式向用户展示



被监控端服务器（含有docker）进行安装操作

~~~bash
mkdir /usr/local/cadvisor
cd /usr/local/cadvisor
vim docker-compose.yaml
~~~

~~~yaml
services:
  cadvisor:
    image: docker.1ms.run/google/cadvisor:latest
    container_name: cadvisor
    volumes:
      - /:/rootfs:ro
      - /var/run:/var/run:rw  					# 某些系统需要写入权限（需改为rw）
      - /sys:/sys:ro
      - /var/lib/docker:/var/lib/docker:ro
      - /cgroup:/cgroup:ro  					# 添加cgroup挂载（某些系统需要）
    ports:
      - "8080:8080"								# 记得防火墙/安全组策略开放端口
    privileged: true							# 获取系统权限（必需）
    devices:
      - /dev/kmsg:/dev/kmsg						# 挂载设备
    restart: unless-stopped
    deploy:										# 资源限制（可选）
      resources:
        limits:
          memory: 512M
        reservations:
          memory: 256M
~~~

~~~
docker-compose up -d
~~~

直接访问 http://localhost:8081/containers/ 进入可视化界面



## 2. 添加配置

修改 prometheus.yml 配置文件

```bash
global:
  scrape_interval: 15s

scrape_configs:
  ...

  - job_name: 'cadvisor'
    honor_timestamps: false					# 使用Prometheus自身采集时间
    static_configs:
      - targets: ['192.168.2.105:8081']
```

重启 prometheus 服务



访问：http://<服务器ip>:9090/targets，查看 prometheus.yml 编写的 job 是否有 up

<img src="assets\20-9.png">



访问 Grafana，然后再导入 docker 看板数据

```
# 推荐使用的仪表盘： 13946
# 官方仪表盘模板地址：https://grafana.com/grafana/dashboards
```



# 6、监控 Springboot 应用



## 1. 项目引入依赖

1、编写 pom.xml 文件，添加如下：

~~~xml
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-actuator</artifactId>
</dependency>
<dependency>
    <groupId>io.micrometer</groupId>
    <artifactId>micrometer-registry-prometheus</artifactId>
</dependency>
~~~



2、修改 ./src/main/resources/application.yml 配置文件，添加如下：

~~~yaml
management:
  server:
    port: 8086						# 监听端口
  endpoint:
    prometheus:
      enabled: true
  endpoints:
    web:
      exposure:
        include: '*'
  metrics:
    tags:
      application: ${spring.application.name}
    export:
      prometheus:
        enabled: true
~~~



3、添加监控 JVM 的配置类

新建 ./src/main/java/com/neewer/common/config/MetricsConfig.java，配置如下：

~~~java
package com.neewer.common.config;

import io.micrometer.core.instrument.MeterRegistry;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.actuate.autoconfigure.metrics.MeterRegistryCustomizer;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class MetricsConfig {

    @Bean
    public MeterRegistryCustomizer<MeterRegistry> configurer(
        @Value("${spring.application.name:default-app}") String applicationName) {
        // 这段代码的作用是：给所有监控指标打上 application="xxx" 的标签
        // 这样在 Grafana 里就能按应用名称进行筛选
        return (registry) -> registry.config().commonTags("application", applicationName);
    }
}
~~~



## 2. 添加配置

修改 prometheus.yml 配置文件

```bash
global:
  scrape_interval: 15s

scrape_configs:
  ...

  - job_name: 'jvm'
    honor_timestamps: false					# 使用Prometheus自身采集时间
    metrics_path: '/actuator/prometheus'
    static_configs:
      - targets: ['192.168.2.105:8086']
```

重启 prometheus 服务



访问 java 应用 ip+端口，如：http://192.168.2.105:8086/actuator/prometheus 查看是否有一大串的返回值

若没有，则需要排查问题。比如：是否 /actuator/* 路径被框架拦截限制访问了

~~~java
// 比如常见的解决方法是：
// 访问 ./src/main/java/com/neewer/common/config/WebSecurityConfig.java 末尾添加如下：
@Override
public void configure(WebSecurity web) throws Exception {
	web.ignoring().antMatchers("/actuator/**");
}

// 并在开头导入：
import org.springframework.security.config.annotation.web.builders.WebSecurity;
~~~



访问：http://<服务器ip>:9090/targets，查看 prometheus.yml 编写的 job 是否有 up

<img src="assets\20-10.png">



访问 Grafana，然后再导入 jvm 看板数据

```
# 推荐使用的仪表盘：
https://grafana.com/grafana/dashboards/12856-jvm-micrometer/
```



# 7、监控 GitLab

GitLab 官方已经 **内置了整套 Prometheus 导出器**，只需要在其配置文件里 “开关” 一下就能获得极其细致的数据



GitLab 内置的可监控数据，集成了多个 Exporter，开启后可以监控到：

| **监控维度**         | **数据内容**                                                 |
| -------------------- | ------------------------------------------------------------ |
| **GitLab Rails**     | HTTP 请求量、响应延迟、API 调用统计、用户登录情况            |
| **Sidekiq**          | 异步任务处理进度、队列积压数量（这是 GitLab 性能瓶颈的常见点） |
| **Gitaly**           | Git 存储层的读写性能、RPC 调用统计                           |
| **Redis / Postgres** | 缓存命中率、数据库连接数、慢查询统计                         |
| **Puma**             | Web 服务器的线程池状态、运行状况                             |



## 1. 开启 GitLab 的监控接口

~~~bash
# 修改配置文件：vim /etc/gitlab/gitlab.rb
# 找到并修改以下配置（取消注释并设为 true）

# 允许 Prometheus 抓取指标
prometheus['enable'] = true

# 服务器基础指标
node_exporter['enable'] = true
node_exporter['listen_address'] = '192.168.2.100:9100'

# GitLab 业务逻辑监控（用户活跃度、API 响应）
gitlab_exporter['enable'] = true
gitlab_exporter['listen_address'] = '192.168.2.100'
gitlab_exporter['listen_port'] = 9168

# Sidekiq 异步任务监控
sidekiq['metrics_enabled'] = true
sidekiq['listen_address'] = "192.168.2.100"
sidekiq['listen_port'] = 8082

# Gitaly 代码存储监控
gitaly['prometheus_listen_addr'] = "192.168.2.100:9236"
~~~

~~~bash
# 生效配置
gitlab-ctl reconfigure
~~~



对应的，防火墙需要开启 4个核心端口：

**9100**: 基础系统指标、**9168**: 业务指标、**8082**: Sidekiq 异步监控指标、**9236**: Gitaly 代码存储监控



补充：

1、Sidekiq 负责 GitLab 所有的后台异步任务（如发送邮件、合并代码后的处理、运行 Webhook 等）

如果 **8082** 端口的数据进来了，你可以监控到以下核心指标：

- `sidekiq_running_jobs`: 当前正在运行的任务数；
- `sidekiq_queue_duration_seconds`: 任务在队列中等待的时长（若这个值很高，说明 GitLab 反应很慢）；

2、Gitaly 负责 GitLab 底层所有的 Git 仓库操作（如代码的推拉 Push/Pull、分支创建、网页端查看代码内容、搜索文件等）。它是 GitLab 的 “磁盘管理员”，直接决定了代码存取的稳定性

如果 **9236** 端口的数据进来了，你可以监控到以下核心指标：

- `gitaly_service_client_requests_total`: 总的 Git 请求处理数；
- `gitaly_service_client_requests_duration_seconds`: Git 请求的平均响应时长；
- `gitaly_inflight_requests`: 当前正在处理中的并发请求数；



## 2. 添加配置

修改 prometheus.yml 配置文件

```bash
global:
  scrape_interval: 15s

scrape_configs:
  ...

  - job_name: 'gitlab-node'
    honor_timestamps: false							# 使用Prometheus自身采集时间
    static_configs:
      - targets: ['192.168.2.100:9100'] 			# GitLab 服务器 IP

  - job_name: 'gitlab-business'
    honor_timestamps: false
    static_configs:
      - targets: ['192.168.2.100:9168']
      
  - job_name: 'gitlab-sidekiq'
    honor_timestamps: false
    static_configs:
      - targets: ['192.168.2.100:8082']
      
  - job_name: 'gitlab-gitaly'
    honor_timestamps: false
    static_configs:
      - targets: ['192.168.2.100:9236']
```

重启 prometheus 服务



访问：http://<服务器ip>:9090/targets，查看 prometheus.yml 编写的 job 是否有 up

<img src="assets\20-11.png" width="80%">



访问 Grafana，然后再导入 docker 看板数据

```
# 推荐使用的仪表盘：
https://grafana.com/grafana/dashboards/18925-gitlab-jihu-sidekiq/
```



# 8、报警规则

使用 **Alertmanager + prometheus-webhook-dingtalk**，对监控数据进行监测与报警输出到钉钉通知

同样的，在 Prometheus 服务器上安装



**目录结构**

~~~bash
[root@ubuntu-22-04 /service]# tree .
.
├── alertmanager
│   ├── docker-compose.yml				# 安装 Alertmanager + dingtalk 服务
│   ├── alertmanager.yml				# Alertmanager 配置
│   ├── data/
│   ├── dingtalk-config.yml				# 钉钉接收器配置
│   └── templates/						# 钉钉消息模板
│   	├── node_exporter.tmp
│   	├── docker.tmp
│   	├── java.tmp
│       └── gitlab.tmp
└── prometheus
	├── docker-compose.yml				# 安装 Prometheus + Grafana 服务
	├── grafana_data/
	├── prometheus_data/
	├── prometheus.yml					# Prometheus 配置
	└── rules/							# 告警规则
		├── node_exporter.yml
		├── docker.yml
		├── java.yml
		└── gitlab.yml
~~~



## 1. 安装 Alertmanager + dingtalk

~~~bash
mkdir -p /service/alertmanager/data
cd /service/alertmanager
chown -R 65534:65534 ./data			# 将目录的所有权更改为 Alertmanager 容器内的 nobody 用户
chmod -R 775 ./data					# 赋予适当的读写权限
~~~

~~~yaml
# 编写 docker-compose.yaml
services:
  alertmanager:
    image: docker.1ms.run/prom/alertmanager:latest
    container_name: alertmanager
    restart: always
    environment:
      - TZ=Asia/Shanghai
    command:
      - '--config.file=/etc/alertmanager/alertmanager.yml'
      - '--storage.path=/alertmanager'
    volumes:
      - /etc/localtime:/etc/localtime:ro
      - ./alertmanager.yml:/etc/alertmanager/alertmanager.yml
      - ./data:/alertmanager
    ports:
      - 9093:9093
    
  dingtalk:
    image: docker.1ms.run/timonwong/prometheus-webhook-dingtalk:latest
    container_name: dingtalk
    restart: always
    environment:
      - TZ=Asia/Shanghai
    command:
      - '--config.file=/etc/prometheus-webhook-dingtalk/config.yml'
    volumes:
      - /etc/localtime:/etc/localtime:ro
      - ./dingtalk-config.yml:/etc/prometheus-webhook-dingtalk/config.yml
      - ./templates:/etc/prometheus-webhook-dingtalk/templates
    ports:
      - 8060:8060

networks:
  default:
    name: monitor_net
    external: true
~~~



## 2. 钉钉消息模板

1、编辑 templates/node_exporter.tmp，**针对 物理机/云主机 的消息模板**

```yaml
{{ define "__alert_node_message" }}
**触发 云服务器/物理机 报警**

{{ range .Alerts }}
---
**告警名称**: {{ .Labels.alertname }}

**告警级别**: {{ if eq .Labels.severity "critical" }}严重{{ else if eq .Labels.severity "warning" }}警告{{ else }}信息{{ end }}

**主机ip**: {{ (split ":" .Labels.instance)._0 }}

**详情**:
- **触发时间**: {{ dateInZone "2006-01-02 15:04:05" .StartsAt "Asia/Shanghai" }}
- **描述信息**: {{ .Annotations.description }}
{{ if .Annotations.value }}- **当前值**: {{ .Annotations.value }}{{ end }}
{{ end }}
{{ end }}
```



2、编辑 templates/docker.tmp，**针对 Docker 容器 的消息模板**

~~~yaml
{{ define "__alert_docker_message" }}
**触发 Docker服务 报警**

{{ range .Alerts }}
---
**告警名称**: {{ .Labels.alertname }}

**告警级别**: {{ if eq .Labels.severity "critical" }}严重{{ else if eq .Labels.severity "warning" }}警告{{ else }}信息{{ end }}

**主机 IP**: {{ (split ":" .Labels.instance)._0 }}

{{ if .Labels.name }}**容器名称**: {{ .Labels.name }}{{ end }}

**详情**:
- **触发时间**: {{ dateInZone "2006-01-02 15:04:05" .StartsAt "Asia/Shanghai" }}
- **描述信息**: {{ .Annotations.description }}
{{ if .Annotations.value }}- **当前值**: {{ .Annotations.value }}{{ end }}
{{ end }}
{{ end }}
~~~



3、编辑 templates/java.tmp，**针对 Java 应用 的消息模板**

~~~yaml
{{ define "__alert_java_message" }}
**触发 Java应用 报警**

{{ range .Alerts }}
---
**告警名称**: {{ .Labels.alertname }}
**告警级别**: {{ if eq .Labels.severity "critical" }}严重{{ else }}警告{{ end }}
**服务实例**: {{ .Labels.instance }}

**详情**:
- **触发时间**: {{ dateInZone "2006-01-02 15:04:05" .StartsAt "Asia/Shanghai" }}
- **描述信息**: {{ .Annotations.description }}
{{ if .Annotations.value }}- **当前数值**: {{ .Annotations.value }}{{ end }}

**运维建议**: 
- 请检查该 JVM 实例的堆内存 dump 或 GC 日志
{{ end }}
{{ end }}
~~~



4、编辑 templates/gitlab.tmp，**针对 GitLab 的消息模板**

~~~yaml
{{ define "__alert_gitlab_message" }}
**触发 GitLab服务 报警**

{{ range .Alerts }}
---
**告警项**: {{ .Labels.alertname }}
**级别**: {{ if eq .Labels.severity "critical" }}严重{{ else }}警告{{ end }}
**实例**: {{ .Labels.instance }}

**详情**:
- **触发时间**: {{ dateInZone "2006-01-02 15:04:05" .StartsAt "Asia/Shanghai" }}
- **描述信息**: {{ .Annotations.description }}
{{ if .Annotations.value }}- **当前值**: {{ .Annotations.value }}{{ end }}

**运维建议**: 
{{ if eq .Labels.alertname "GitLabDiskFull" }}- 请及时清理 /var/opt/gitlab/backups 下的旧备份
{{ else if eq .Labels.alertname "GitLabSidekiqJobsQueued" }}- 检查是否有大型项目在推送，或重启 Sidekiq 服务
{{ else }}- 请登录 GitLab 服务器执行 `gitlab-ctl status` 检查组件{{ end }}
{{ end }}
{{ end }}
~~~



## 3. 钉钉机器人配置

钉钉 webhook 转换器配置，编辑 dingtalk-config.yml 文件

使用同一钉钉机器人输出不同的报警模板（确保 templates 目录下有两个 tmp 文件）

```yaml
templates:
  - /etc/prometheus-webhook-dingtalk/templates/*.tmp		# 使用的模板在容器内部的路径

targets:
  webhook:
  	url: https://oapi.dingtalk.com/robot/send?access_token=xxx
    secret: "SECxxxxxxxxxxxxxxxx"   						# 钉钉机器人开启加签
    message:
      text: >-
        {{- $alert := (index .Alerts 0) -}}
        {{- if eq $alert.Labels.app_type "java" -}}
          {{ template "__alert_java_message" . }}
        {{- else if eq $alert.Labels.app_type "gitlab" -}}
          {{ template "__alert_gitlab_message" . }}
        {{- else if or (eq $alert.Labels.job "esxi") (eq $alert.Labels.job "node_exporter") -}}
          {{/* 命中 ESXi 或普通主机标签，走物理机模板 */}}
          {{ template "__alert_node_message" . }}
        {{- else if or (eq $alert.Labels.job "docker_metrics") (contains "Container" $alert.Labels.alertname) -}}
          {{/* 命中 Docker 任务名，或告警名称中包含 Container 关键字 */}}
          {{ template "__alert_docker_message" . }}
        {{- else -}}
          {{/* 如果都不匹配，默认走 node 模板，这样更安全 */}}
          {{ template "__alert_node_message" . }}
        {{- end }} 
```

~~~yaml
# 由于我的gitlab设置了凌晨2点的备份操作，其i/o读写速率会在那时飙升。因此增加过滤条件如下：
targets:
	...
	message:
      text: >-
        {{- $alert := (index .Alerts 0) -}}
        {{- $hour := $alert.StartsAt.Local.Hour -}}

        {{- /* 1. 定义精准过滤逻辑：GitLab主机 + 凌晨2点 + 磁盘相关IO报警 */ -}}
        {{- $is_gitlab_server := contains "192.168.2.100" $alert.Labels.instance -}}
        {{- $is_disk_io_alert := contains "磁盘" $alert.Labels.alertname -}}
        {{- if and (eq $hour 2) $is_gitlab_server $is_disk_io_alert -}}
          {{- /* 命中备份时段的磁盘IO报警，留空不发 */ -}}

        {{- /* 2. 正常分流逻辑 */ -}}
        {{- else if eq $alert.Labels.app_type "java" -}}
          {{ template "__alert_java_message" . }}
        {{- else if eq $alert.Labels.app_type "gitlab" -}}
          {{ template "__alert_gitlab_message" . }}
        {{- else if or (eq $alert.Labels.job "esxi") (eq $alert.Labels.job "node_exporter") -}}
          {{/* 命中 ESXi 或普通主机标签，走物理机模板 */}}
          {{ template "__alert_node_message" . }}
        {{- else if or (eq $alert.Labels.job "docker_metrics") (contains "Container" $alert.Labels.alertname) -}}
          {{/* 命中 Docker 任务名，或告警名称中包含 Container 关键字 */}}
          {{ template "__alert_docker_message" . }}
        {{- else -}}
          {{/* 如果都不匹配，默认走 node 模板，这样更安全 */}}
          {{ template "__alert_node_message" . }}
        {{- end }} 
~~~



## 4. Alertmanager配置

编辑 alertmanager.yml 文件，把告警发给 dingtalk 容器

~~~yaml
# 告警路由配置，定义告警如何分发
route:
  receiver: 'dingtalk'				# 默认使用名为 'dingtalk' 的接收器
  group_wait: 10s					# 等待10秒，将同一时间段内的告警分组后一起发送
  group_interval: 5m				# 同一组告警的下次发送最小间隔为5分钟
  repeat_interval: 30m				# 相同告警的重发间隔为30分钟（若不想一直被发送可设置24h）
  group_by: ['alertname', 'job']	# 同一台机器的同类告警会合并发送，避免被钉钉限流

# 接收器定义列表
receivers:
- name: 'dingtalk'									# 接收器名称，与route中的receiver对应
  webhook_configs:										# 使用webhook方式发送告警
  - url: 'http://dingtalk:8060/dingtalk/webhook/send'  	# 指定dingtalk容器名+容器端口
    send_resolved: false 								# 当告警恢复时将不再发送消息提醒
~~~



## 5. 告警规则

新建告警规则

~~~bash
mkdir -p /service/prometheus/rules
vim /service/prometheus/rules/node_exporter.yml		# 专属监控 物理机/云主机的规则
vim /service/prometheus/rules/docker.yml			# 专属监控 Docker 容器的规则
vim /service/prometheus/rules/java.yml				# 专属监控 Java 应用的规则
vim /service/prometheus/rules/gitlab.yml			# 专属监控 GitLab 应用的规则

chmod 755 /service/prometheus/rules
chmod 644 /service/prometheus/rules/*.yml
~~~



**1、rules/node_exporter.yml**

~~~yaml
groups:
- name: node_alerts
  rules:
  - alert: "CPU 使用率过高"
    expr: 100 - (avg by(instance) (rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100) > 80
    for: 2m
    labels:
      severity: warning
    annotations:
      description: "CPU 使用率高于 80%"
      value: "{{ $value | printf \"%.2f\" }}%"

  - alert: "内存使用率过高"
    expr: (1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100 > 80
    for: 2m
    labels:
      severity: critical
    annotations:
      description: "内存使用率高于 80%"
      value: "{{ $value | printf \"%.2f\" }}%"

  - alert: "磁盘使用率过高"
    expr: (node_filesystem_size_bytes{fstype!~"tmpfs|overlay"} - node_filesystem_free_bytes{fstype!~"tmpfs|overlay"}) / node_filesystem_size_bytes{fstype!~"tmpfs|overlay"} * 100 > 85
    for: 5m
    labels:
      severity: critical
    annotations:
      description: "磁盘分区使用率高于 85%"
      value: "{{ $value | printf \"%.2f\" }}%"

  - alert: "节点宕机"
    expr: up == 0
    for: 1m
    labels:
      severity: critical
    annotations:
      description: "节点 {{ $labels.instance }} 宕机超过 1 分钟"

  - alert: "网络流出速率过高"
    expr: round(irate(node_network_transmit_bytes_total{instance!~"data.*",device!~'tap.*|veth.*|br.*|docker.*|vir.*|lo.*|vnet.*'}[1m])/1024) > 2048
    for: 1m
    labels:
      severity: warning
    annotations:
      description: "网络流出速率超过 2048 KB/s"
      value: "{{ $value | printf \"%.2f\" }} KB/s"

  - alert: "磁盘读速率过高"
    expr: rate(node_disk_read_bytes_total{device!~"loop.*|ram.*"}[1m]) / 1024 / 1024 > 100
    for: 1m
    labels:
      severity: warning
    annotations:
      description: "磁盘读速率超过 100 MB/s"
      value: "{{ $value | printf \"%.2f\" }} MB/s"

  - alert: "磁盘写速率过高"
    expr: rate(node_disk_written_bytes_total{device!~"loop.*|ram.*"}[1m]) / 1024 / 1024 > 100
    for: 1m
    labels:
      severity: warning
    annotations:
      description: "磁盘写速率超过 100 MB/s"
      value: "{{ $value | printf \"%.2f\" }} MB/s"

  - alert: "磁盘 IOPS 过高"
    expr: rate(node_disk_io_time_seconds_total{device!~"loop.*|ram.*"}[1m]) * 1000 > 500
    for: 1m
    labels:
      severity: warning
    annotations:
      description: "磁盘每秒操作次数超过 500"
      value: "{{ $value | printf \"%.0f\" }} ops/s"
~~~



**2、rules/docker.yml**

~~~yaml
groups:
- name: docker_alerts
  rules:
  
  # 1. 容器状态监控
  - alert: 容器频繁重启
    expr: increase(container_restarts{name!=""}[10m]) > 3
    for: 2m
    labels:
      severity: warning
    annotations:
      summary: "容器频繁重启 (容器: {{ $labels.name }})"
      description: "容器 {{ $labels.name }} 在10分钟内重启次数过多"

  # 2. 内存监控
  - alert: 容器内存使用率过高		# 只针对设置了内存限制的容器
    expr: |
      (container_memory_working_set_bytes{name!=""} * 100 / container_spec_memory_limit_bytes{name!=""}) > 80
      and container_spec_memory_limit_bytes{name!=""} > 0
    for: 3m
    labels:
      severity: warning
    annotations:
      summary: "容器内存使用率过高 (容器: {{ $labels.name }})"
      description: "容器内存使用率超过80%"
      value: "{{ $value | printf \"%.2f\" }}%"

  - alert: 容器内存使用量过高			# 4GB绝对阈值
    expr: container_memory_working_set_bytes{name!=""} > 4 * 1024 * 1024 * 1024  
    for: 2m
    labels:
      severity: critical
    annotations:
      summary: "容器内存使用量过高 (容器: {{ $labels.name }})"
      description: "容器内存使用量超过限制的4G"
      value: "{{ $value | humanize }} bytes"

  # 3. CPU 监控
  - alert: 容器CPU使用率过高
    expr: (sum(rate(container_cpu_usage_seconds_total{name!=""}[2m])) by (instance, name) * 100) > 90
    for: 3m
    labels:
      severity: warning
    annotations:
      summary: "容器CPU使用率过高 (容器: {{ $labels.name }})"
      description: "容器CPU使用率超过90%"
      value: "{{ $value | printf \"%.2f\" }}%"

  - alert: 容器CPU被限制
  # 当容器尝试使用超过其分配限额的CPU时，Docker会限制（throttle） 容器的CPU使用
    expr: rate(container_cpu_cfs_throttled_seconds_total{name!=""}[5m]) / rate(container_cpu_cfs_periods_total{name!=""}[5m]) > 0.2
    for: 5m
    labels:
      severity: warning
    annotations:
      summary: "容器CPU被限制 (容器: {{ $labels.name }})"
      description: "容器CPU被限制率超过阈值"
      value: "{{ $value | printf \"%.2f\" }}%"

  # 4. 磁盘IO监控
  - alert: 容器磁盘IO过高
    expr: |
      (rate(container_fs_reads_bytes_total{name!=""}[5m]) + rate(container_fs_writes_bytes_total{name!=""}[5m])) > 100 * 1024 * 1024  # 100MB/s
    for: 3m
    labels:
      severity: warning
    annotations:
      summary: "容器磁盘IO过高 (容器: {{ $labels.name }})"
      description: "容器磁盘IO超过100"
      value: "{{ $value | printf \"%.2f\" }} MB/s"

  - alert: 容器磁盘IO延迟过高
    expr: |
      rate(container_fs_io_time_seconds_total{name!=""}[5m]) > 0.3  # 300ms
    for: 3m
    labels:
      severity: warning
    annotations:
      summary: "容器磁盘IO延迟过高 (容器: {{ $labels.name }})"
      description: "容器磁盘IO延迟超过300ms"
      value: "{{ $value | printf \"%.2f\" }}秒"

  # 5. 网络监控
  - alert: 容器网络流量过高
    expr: |
      (rate(container_network_receive_bytes_total{name!=""}[2m]) + rate(container_network_transmit_bytes_total{name!=""}[2m])) > 200 * 1024 * 1024  # 200MB/s
    for: 2m
    labels:
      severity: warning
    annotations:
      summary: "容器网络流量过高 (容器: {{ $labels.name }})"
      description: "容器网络流量超过200"
      value: "{{ $value | printf \"%.2f\" }} MB/s"

  - alert: 容器网络错误率过高
    expr: |
      (rate(container_network_receive_errors_total{name!=""}[5m]) + rate(container_network_transmit_errors_total{name!=""}[5m])) > 10
    for: 3m
    labels:
      severity: warning
    annotations:
      summary: "容器网络错误率过高 (容器: {{ $labels.name }})"
      description: "容器网络错误数超过10次"
      value: "{{ $value | printf \"%.0f\" }} 错误/分钟"

  # 6. OOM 监控
  - alert: 容器被OOM杀死	
  # Out Of Memory（内存不足） 当容器使用的内存超过其限制时，Linux内核的OOM Killer会杀死容器进程
    expr: increase(container_oom_events_total{name!=""}[10m]) > 0
    for: 0m
    labels:
      severity: critical
    annotations:
      summary: "容器被OOM Killer杀死 (容器: {{ $labels.name }})"
      description: "容器被OOM Killer杀死"
      value: "{{ $value }}次"
~~~



**3、rules/java.yml**

~~~yaml
groups:
- name: java_alerts
  rules:
  - alert: JavaHeapUsageHigh
    expr: jvm_memory_used_bytes{area="heap"} / jvm_memory_max_bytes{area="heap"} > 0.8
    for: 2m
    labels:
      severity: warning
      app_type: java
    annotations:
      summary: "Java 堆内存占用过高"
      description: "应用 {{ $labels.instance }} 堆内存使用率已超过 80%"
      value: "{{ $value | printf \"%.2f\" }}"

  - alert: JavaGCPauseTooLong
    expr: increase(jvm_gc_pause_seconds_sum[5m]) > 1
    for: 1m
    labels:
      severity: critical
      app_type: java
    annotations:
      summary: "JVM GC 停顿时间过长"
      description: "应用 {{ $labels.instance }} 最近5分钟 GC 停顿累计超过 1s，可能存在性能风险"
      value: "{{ $value }}s"
~~~



**4、rules/gitlab.yml**

~~~yaml
groups:
- name: gitlab_alerts
  rules:
  # 1. 磁盘空间预警 (GitLab 核心告警)
  - alert: GitLabDiskFull
    expr: node_filesystem_avail_bytes{mountpoint="/", job="gitlab-server"} / node_filesystem_size_bytes{job="gitlab-server"} < 0.15
    for: 5m
    labels:
      severity: critical
      app_type: gitlab
    annotations:
      summary: "GitLab 服务器磁盘空间不足"
      description: "GitLab 剩余磁盘空间少于 15%"
      value: "{{ $value | printf \"%.2f\" }})"

  # 2. Sidekiq 任务积压 (如果不处理，代码推上去后页面不更新)
  # 1) 监控 Sidekiq 存活
  - alert: GitLabSidekiqDown
    expr: up{job="gitlab-sidekiq"} == 0
    for: 1m
    labels:
      severity: critical
      app_type: gitlab
    annotations:
      summary: "GitLab Sidekiq 服务挂了"
      description: "无法连接到 Sidekiq 监控端口 8082，后台任务可能已停滞"

  # 2) 修改任务积压的表达式（针对 8082 端口的指标）
  - alert: GitLabSidekiqQueuedJobs
    expr: sum(sidekiq_queue_size) > 100
    for: 5m
    labels:
      severity: warning
      app_type: gitlab
    annotations:
      summary: "GitLab 队列任务堆积"
      description: "当前 Sidekiq 队列中等待任务数已超过100，请检查系统负载"
      value: "{{ $value }}"

  # 3. GitLab 服务宕机
  - alert: GitLabInstanceDown
    expr: up{job="gitlab-business"} == 0
    for: 1m
    labels:
      severity: critical
      app_type: gitlab
    annotations:
      summary: "GitLab 服务不可用"
      description: "无法抓取到 GitLab 业务指标，请检查 GitLab 进程或 9168 端口"
~~~



## 6. 修改 Prometheus 配置

1、修改 prometheus.yml

~~~yaml
# vim /service/prometheus/prometheus.yml

global:
  scrape_interval: 15s					# 每15秒抓取一次监控目标的数据
  evaluation_interval: 15s				# 每15秒评估一次告警规则

...

# 添加如下：
rule_files:								# 告警规则文件路径列表
  - /etc/prometheus/rules/*.yml			# rule_files路径 要对应容器内部的路径

alerting:								# 告警相关配置
  alertmanagers:
    - static_configs:
        - targets:
            - 'alertmanager:9093'		# Docker容器名称+端口，通过Docker网络解析
~~~



2、修改 Prometheus 服务

~~~yaml
# vim /service/prometheus/docker-compose.yml

services:
  prometheus:
    image: docker.1ms.run/prom/prometheus:v2.45.5
    container_name: prometheus
    restart: always
    ports:
      - 9090:9090
    volumes:
      - ./prometheus_data:/prometheus
      - ./prometheus.yml:/etc/prometheus/prometheus.yml
      - ./rules:/etc/prometheus/rules						# 新增规则目录
	...
~~~



## 7. 启动服务并监测

~~~bash
# 分别启动服务
cd /service/prometheus
docker compose down && docker compose up -d	  # 若仅restart prometheus，可能没加载配置文件

cd /service/alertmanager
docker compose down && docker compose up -d
~~~

~~~bash
# 访问 Prometheus 的 alerts 路径 和 rules 路径，查看是否有查询到告警信息和规则存在
http://192.168.2.101:9090/alerts
http://192.168.2.101:9090/rules
~~~



**测试钉钉告警全链路**

测试 **钉钉模板** 和 **Webhook** 是否真的能通。可以不用等服务器真的挂掉，直接用 `curl` 给 Alertmanager 发送一个 “伪造” 的告警：

~~~bash
curl -H "Content-Type: application/json" -d '[
  {
    "labels": {
      "alertname": "ManualTestAlert",
      "instance": "192.168.2.101:9090",
      "severity": "critical",
      "job": "prometheus"
    },
    "annotations": {
      "summary": "手动测试告警",
      "description": "这是一条手动触发的测试告警，用于验证钉钉通知链路。",
      "value": "100"
    },
    "generatorURL": "http://prometheus.local"
  }
]' http://localhost:9093/api/v2/alerts
~~~



# 9、补充

## 1. 关于防火墙问题

仅开放 9090、3000 端口即可。满足正常的 web 界面访问和查询

~~~bash
# ubuntu docker方式安装的Prometheus、grafana等。需要对 docker-user 链设置规则
# 这是由于服务器自身防火墙 和 docker 之间对 iptables 的使用有所不同。详细可看之前的Linux网络防火墙

# 1. 清空当前自定义规则
iptables -F DOCKER-USER

# 2. 保证回程通畅
iptables -A DOCKER-USER -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT

# 3. 【核心】保证 Docker 内部互访
# 注意：这里我们只管 172 段（Docker常用的），且只管内部
iptables -I DOCKER-USER 2 -s 172.16.0.0/12 -j ACCEPT

# 4. 允许白名单内网
# 单独放行某个特定端口（该端口是docker内部的端口，而不是宿主机的端口）
iptables -I DOCKER-USER -p tcp -s 10.0.80.0/24 --dport 9090 -j ACCEPT
iptables -I DOCKER-USER -p tcp -s 10.0.80.0/24 --dport 3000 -j ACCEPT

# 5. 拒绝其他所有外部主动发起的连接
iptables -A DOCKER-USER -m conntrack --ctstate NEW -j DROP
~~~

~~~bash
# 查看规则
iptables -L DOCKER-USER -n -v
~~~



## 2. 关于时间同步问题

由于服务器没有同步时间，会因为监控时间不一致而导致 Prometheus 的时间错乱！！！

且 Grafana 看板会出现很多 None 数据！！！

~~~bash
root@ubuntu-22-04:/service/prometheus# docker logs -f prometheus

# 会出现如下大量的 "out of bounds" 报错：
ts=2026-02-04T02:02:36.805Z caller=scrape.go:1393 level=warn component="scrape manager" scrape_pool=aliyun-ecs target=http://120.25.246.91:9100/metrics msg="Append failed" err="out of bounds"

ts=2026-02-04T02:02:36.805Z caller=scrape.go:1338 level=warn component="scrape manager" scrape_pool=aliyun-ecs target=http://120.25.246.91:9100/metrics msg="Appending scrape report failed" err="out of bounds"
...
~~~



解决方法：

1、同步服务器时间（很关键！安装 Prometheus 前就该配置！！！）

2、停止容器

```bash
docker stop prometheus
```

3、清理损坏的 WAL 数据

进入挂载的 Prometheus 数据目录

~~~bash
cd /service/prometheus_data
mv wal wal.bak						# 备份并清理 wal 目录
mkdir wal
chown -R 65534:65534 wal  			# 确保权限正确，Prometheus 默认用户 ID 是 65534
~~~

4、启动容器

~~~bash
docker start prometheus
~~~



## 3. 其他监控项

可参考如下：

[Prometheus实战篇:Prometheus监控 nginx-腾讯云开发者社区-腾讯云](https://cloud.tencent.com/developer/article/2377009?policyId=1003)

[Prometheus实战篇:Prometheus监控 rabbitmq-腾讯云开发者社区-腾讯云](https://cloud.tencent.com/developer/article/2377764?policyId=1003)

[Prometheus实战篇:Prometheus监控 redis-腾讯云开发者社区-腾讯云](https://cloud.tencent.com/developer/article/2377255?policyId=1003)

[Prometheus实战篇:Prometheus监控 mongodb-腾讯云开发者社区-腾讯云](https://cloud.tencent.com/developer/article/2378167?policyId=1003)

[EMQX 集成 Prometheus监控](https://docs.emqx.com/zh/emqx/latest/observability/prometheus.html)