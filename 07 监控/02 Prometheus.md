# Prometheus

Prometheus（普罗米修斯）是一款开源的 **实时监控告警系统**，通过 **时序数据库** 存储指标数据，支持 **多维度查询（PromQL）**和 **动态服务发现**，==专为云原生 和 微服务架构设计==，擅长监控容器、Kubernetes 和 自定义应用指标



**核心组件**

1. **Prometheus Server**：主服务，负责抓取、存储时序数据，并提供查询 和 告警计算；
2. **Exporters**：数据暴露器（如：Node Exporter），将第三方系统指标转换为Prometheus可读格式；
3. **Pushgateway**：临时缓存短生命周期任务的指标（如：批处理作业），供Prometheus拉取；
4. **Alertmanager**：接收 Prometheus 的告警，去重、分组后通过 邮件/Slack等 发送通知；
5. **Client Libraries**：集成到应用代码中（如：Python/Go），直接暴露自定义指标；
6. **Grafana（非官方）**：可视化工具，通过 PromQL 查询数据并展示仪表盘；



**基本结构**

一个典型的 `prometheus.yml` 配置文件包括以下几个部分：

1. **Global Config**（全局配置）：定义全局抓取间隔、评估规则等；
2. **Scrape Configs**（抓取配置）：定义 Prometheus 如何抓取监控目标的数据；
3. **Rule Files**（告警规则文件）：指定告警规则所在的文件路径；
4. **Alerting Config**（告警配置）：定义告警管理器的接收地址；
5. **Remote Write & Remote Read**（远程存储配置）：定义如何将数据写入或从远程存储读取数据；



**配置文件**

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



详细部署及使用教程，见：**部署/20 Prometheus.md** 文档（关于 K8S的监控见 **09 容器化\K8s** 目录下的文档）