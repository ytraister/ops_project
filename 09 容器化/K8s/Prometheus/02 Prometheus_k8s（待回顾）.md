# 1、快速实现Prometheus监控k8s

前面监控工具的对比得出 Prometheus 更适合监控k8s、微服务等云原生的场景

所以这里将介绍 Prometheus 监控k8s的node 以及 k8s的容器



环境准备

| 服务器     | 物理ip         | 系统环境  | 部署应用                     |
| ---------- | -------------- | --------- | ---------------------------- |
| 监控主机   | 192.168.10.110 | centos7.9 | docker、prometheus + grafana |
| k8s-master | 192.168.10.121 | centos7.9 | k8s                          |
| k8s-node1  | 192.168.10.122 | centos7.9 | k8s                          |
| k8s-node2  | 192.168.10.123 | centos7.9 | k8s                          |

> ps：k8s 环境自行参考之前的文章安装部署；



## 1.1 Prometheus 核心架构

<img src="assets/3-1.png" width="80%">

通过访问 http://localhost:9090 会返回一个基于Prometheus的 ==web UI接口==

而它是通过 Prometheus 的 **HTTP Server** 拿到数据的，最终将 Prometheus 收集到的数据通过 web 界面展示



它与 **Grafana** 地位一致，都是用于数据展示，统称为 **数据可视化与报告（Data visualization and export）**，也称之为 **API Clients**。它们对应 **HTPP Server** 请求来的数据，进行对外展示



当然，还可以使用 Prometheus 自带的 **PromQL** 专属查询语言，支持灵活分析和聚合数据

<img src="assets/3-2.png">

### 1. 获取数据

而 **HTTP Server** 是如何拿到这些数据的呢？

这是通过 Prometheus 的核心 **TSDB（时间序列形数据库）**中拿取的，进行周期性拿数据存放到 **TSDB**

（周期性区别于：5s 跟 10s拿到的数据也有差异的）



### 2. 采集数据

那谁去拿的呢？

这是通过 Prometheus 的 **Retrieval（数据采集器）**来获取监控数据的，最典型的就是通过 ==pull拉取方式==，把数据拽到服务器端。拉取方式的前提是要有 **目标（Prometheus targets）**可被拉

当前 Prometheus 的 **Retrieval** 就是暴露一个 ==metrics端口==（如：http://localhost:9090/metrics），周期性的拉取目标，进而把数据收集到 **TSDB** 中

当要展示数据时，再通过 **HTTP Server**，将 **TSDB** 中的数据整理完后响应给数据可视化客户端（如：**Grafana**）

<img src="assets/3-3.png">



### 3. 监控数据

而若想 ==监控k8s集群==，就是通过k8s暴露的 ==API 接口==。而这些 **目标targets**，Prometheus 是如何去管理的呢？

比如：==静态的话就直接写配置文件（**file_sd**）==即可，==动态的话需要用到服务发现（**Service discovery**）==



所谓静态，即：通过固定ip可进行访问监测到的，而动态的就像k8s集群里的节点数量不固定，ip会经常变动，需要以一种动态机制告诉 Prometheus 要监控多少目标，而这种操作就叫做 **服务发现（Service discovery）**



总体来说，Prometheus不知道要监控多少目标，它需要去问别人，在k8s集群中，则需要问 **API Server**

Prometheus 通过 **kube-state-metrics** 和 **CAdvisor** 获取集群指标，==需配置 ServiceAccount 权限访问 API Server==（稍后额外讲）



其他如 **告警**，是通过拿到数据去做告警，基于规则（如：阈值）触发告警；

还有个叫 **临时性任务（Short-lived jobs）**，它通过 **Pushgateway 中转**，推送临时任务指标（而非直接 Push 到 Prometheus），避免因任务生命周期短导致数据丢失



## 1.2 监控 k8s 核心步骤

1. 监控的目标k8s 集群/容器/pod应用，暴露API接口，提供指标；
2. Prometheus 将 k8s 集群/容器/pod应用 设置为监控目标；

> ps：接下来就按照这两点来实现 Prometheus 监控 k8s



k8s的Grafana看板可参考: https://grafana.com/grafana/dashboards/14623-kubernetes-monitoring-overview



## 1.3 监控 k8s 集群

### 1. k8s集群暴露指标

默认情况下，==kubelet==（调度核心，默认10250端口） 暴露 node 资源级别的指标信息

```shell
# 注意，节点ip地址是变化的
https://192.168.10.121:10250/metrics
https://192.168.10.122:10250/metrics
https://192.168.10.123:10250/metrics
```

<img src="assets/3-4.png" width="90%">

如上图，将返回一个无认证的信息提示 **Unauthorized**

若想通过前端调度工具（API post软件）获取 ==kubelet== 暴露出来的 node 指标信息，就需要通过认证拿到信息



### 2. 创建服务账户

**创建Prometheus服务账户，绑定 cluster-admin 角色**（cluster-admin是k8s集群的管理员角色）

```shell
# 创建命名空间
kubectl create ns dev

# 创建service accounts
kubectl create sa prometheus -n dev

# 整个集群范围，将名为 cluster-admin 的 ClusterRole 与 dev:prometheus sa绑定
# dev:prometheus 具有 cluster-admin 定义的权限
kubectl create clusterrolebinding prometheus --clusterrole cluster-admin --serviceaccount=dev:prometheus

-------------------------------------------------------------------------------------

# 获取token，client基于Beare认证的（就可以用prometheus这个sa账号去访问k8s集群）

# k8s v1.24+以上版本可直接生成 Token，命令如下：
kubectl create token prometheus -n dev

# k8s v1.24以下版本要通过Secret获取Token，命令如下：
# 1. 查看ServiceAccount的Secret：
kubectl get sa prometheus -n dev -o yaml
# 2. 提取Token（将 prometheus-token-xxxxx 替换为实际 Secret 名称）：
kubectl get secret prometheus-token-xxxxx -n dev -o jsonpath='{.data.token}' | base64 --decode
```

<img src="assets/3-5.png">

<img src="assets/3-6.png">

如上图，携带 ==基于Beare认证的prometheus这个sa账号== 去获取 ==kubelet== 暴露出来的node指标信息

> https://NodeIP:10250/metrics = https://NodeIP:6443/api/v1/nodes/${1}/proxy/metrics 查询结果相同



### 3. 将k8s集群设为监控目标

需要使用 Prometheus 的服务发现技术，来确定需要监控的动态目标（因为目标是动态的）



**Prometheus服务器发现的原理**：向k8s集群的 Api Server问，你有几个目标需要监控

k8s集群的全部指标，都是通过 **Api Server (:6443) 暴露的**，而不是直接通过10250暴露的（10250只是测试用）。==需要将前面 kubelet (:10250) 的地址转换为 Api Server (:6443) 的地址（通过relabel实现）==



1、Prometheus主机保存前面提取的token值（/opt/prometheus/k8s_token）；



2、编写 prometheus.yml 规则；

vim /opt/prometheus/prometheus.yml

```yaml
global:
  scrape_interval: 5s

scrape_configs:
  - job_name: 'prometheus'
    static_configs:						# 静态资源，只需要给定一个目标ip地址进行监控就行
      - targets: ['localhost:9090']
  
  # 监控k8s集群
  - job_name: 'kube-node-kubelet'
    scheme: https						# 动态资源，需要配合Prometheus的服务发现，动态追踪
    tls_config:
      insecure_skip_verify: true					# 跳过TLS证书验证（生产环境不建议）
    bearer_token_file: /prometheus/k8s_token		# 使用token值（存储上面提取的token）
    
    # k8s服务发现配置
    kubernetes_sd_configs:
      - role: node									# 使用node级别发现所有集群节点
        api_server: 'https://192.168.10.121:6443'
        tls_config:
          insecure_skip_verify: true				# 跳过API Server的TLS验证
        bearer_token_file: /prometheus/k8s_token	# 同上token值（该路径为容器内路径）
      
    relabel_configs:
      # 将标签(.*)作为新标签名，原有值不变
      - action: labelmap
        regex: __meta_kubernetes_node_label_(.*)
      
      # 修改 NodeIP:10250 为 APIServerIP:6443
	  - action: replace
	    regex: (.*)
	    source_labels: [ __address__ ]
	    target_label: __address__
	    replacement: 192.168.10.121:6443
	    
	  # https://NodeIP:10250/metrics 这个接口只能 APIServer 自身访问
	  # 重写metrics路径为通过API Server代理访问kubelet
	  - action: replace
	    source_labels: [ __meta_kubernetes_node_name ]
	    target_label: __metrics_path__
	    regex: (.*)
	    replacement: /api/v1/nodes/${1}/proxy/metrics
	    # 重写后的地址：192.168.10.121:6443/api/v1/nodes/master/proxy/metrics
	    # 重写后的地址：192.168.10.121:6443/api/v1/nodes/node1/proxy/metrics
	    # 重写后的地址：192.168.10.121:6443/api/v1/nodes/node2/proxy/metrics
```



3、重启docker（添加k8s的token值）；

```shell
docker run --name prometheus \
--user root \
--restart unless-stopped \
-p 9090:9090 \
-v /opt/prometheus/prometheus.yml:/etc/prometheus/prometheus.yml  \
-v /opt/prometheus/k8s_token:/prometheus/k8s_token \
-v /opt/prometheus/data:/prometheus \
-d prom/prometheus
```

<img src="assets/3-7.png">



## 1.4 监控 k8s 容器

**cAdvisor** 是 K8s 内置的容器监控工具，集成在 Kubelet 中。提供容器的CPU、内存、磁盘、网络等资源使用情况



### 1. k8s容器暴露指标

https://NodeIP:10250/metrics/cadvisor 等同 https://NodeIP:6443/api/v1/nodes/${1}/proxy/metrics/cadvisor

<img src="assets/3-8.png">



### 2. 基于Beare认证的token信息

继续使用前面基于Beare认证的token信息

```shell
# 获取token，client基于Beare认证的（就可以用prometheus这个sa账号去访问k8s集群）

# k8s v1.24+以上版本可直接生成 Token，命令如下：
kubectl create token prometheus -n dev

# k8s v1.24以下版本要通过Secret获取Token，命令如下：
# 1. 查看ServiceAccount的Secret：
kubectl get sa prometheus -n dev -o yaml
# 2. 提取Token（将 prometheus-token-xxxxx 替换为实际 Secret 名称）：
kubectl get secret prometheus-token-xxxxx -n dev -o jsonpath='{.data.token}' | base64 --decode
```



### 3. 将k8s容器设为监控目标

1、Prometheus主机保存面提取的token值（/opt/prometheus/k8s_token）；



2、编写 prometheus.yml 规则；

vim /opt/prometheus/prometheus.yml

```yaml
global:
  scrape_interval: 5s

scrape_configs:
  - job_name: 'prometheus'
    static_configs:						# 静态资源，只需要给定一个目标ip地址进行监控就行
      - targets: ['localhost:9090']

  # 监控k8s集群
  - job_name: 'kube-node-kubelet'
    scheme: https
    ....
  
  # 监控k8s容器
  - job_name: 'kube-node-cadvisor'
    scheme: https						# 动态资源，需要配合Prometheus的服务发现，动态追踪
    tls_config:
      insecure_skip_verify: true					# 跳过TLS证书验证（生产环境不建议）
    bearer_token_file: /prometheus/k8s_token		# 使用token值（存储上面提取的token）
    
    # k8s服务发现配置
    kubernetes_sd_configs:
      - role: node									# 使用node级别发现所有集群节点
        api_server: 'https://192.168.10.121:6443'
        tls_config:
          insecure_skip_verify: true				# 跳过API Server的TLS验证
        bearer_token_file: /prometheus/k8s_token	# 同上token值
      
    relabel_configs:
      # 将标签(.*)作为新标签名，原有值不变
      - action: labelmap
        regex: __meta_kubernetes_node_label_(.*)
      
      # 修改 NodeIP:10250 为 APIServerIP:6443
	  - action: replace
	    regex: (.*)
	    source_labels: [ __address__ ]
	    target_label: __address__
	    replacement: 192.168.10.121:6443

	  # https://NodeIP:10250/metrics/cadvisor 这个接口只能 APIServer 访问
	  # 重写metrics路径为通过API Server代理访问kubelet
	  - action: replace
	    source_labels: [ __meta_kubernetes_node_name ]
	    target_label: __metrics_path__
	    regex: (.*)
	    replacement: /api/v1/nodes/${1}/proxy/metrics/cadvisor
	    # 重写后的地址：192.168.10.121:6443/api/v1/nodes/master/proxy/metrics/cadvisor
	    # 重写后的地址：192.168.10.121:6443/api/v1/nodes/node1/proxy/metrics/cadvisor
	    # 重写后的地址：192.168.10.121:6443/api/v1/nodes/node2/proxy/metrics/cadvisor
```



3、重启docker（添加k8s的token值）；

```shell
docker run --name prometheus \
--user root \
--restart unless-stopped \
-p 9090:9090 \
-v /opt/prometheus/prometheus.yml:/etc/prometheus/prometheus.yml  \
-v /opt/prometheus/k8s_token:/prometheus/k8s_token \
-v /opt/prometheus/data:/prometheus \
-d prom/prometheus
```

<img src="assets/3-9.png">



## 1.5 Prometheus监控k8s-Pod

**kube-state-metrics** 是 Kubernetes 官方提供的组件，用于将 Kubernetes 集群中对象的状态指标数据（如：Pod、Node、Deployment、Service 等）

==它专注于反映资源的 “状态信息”==（例如：Pod 是否 Running、Deployment 的期望副本数与实际副本数）

但不会收集 CPU、内存、网络等资源使用率指标（这些收集操作通常是 **cAdvisor / kubelet** 来获取）



### 1. 部署 kube-state-metrics

kube-state-metrics.yaml 文件在 install 包中（需要定位到文件182行，修改 k8s master节点的nodeName名）

```shell
# 以下步骤都在k8s的master节点进行操作
[root@master ~]# vim kube-state-metrics.yaml 

[root@master ~]# kubectl apply -f kube-state-metrics.yaml 
serviceaccount/kube-state-metrics created
clusterrole.rbac.authorization.k8s.io/kube-state-metrics created
clusterrolebinding.rbac.authorization.k8s.io/kube-state-metrics created
service/kube-state-metrics created
deployment.apps/kube-state-metrics created

[root@master ~]# kubectl get pod -A
NAMESPACE      NAME                                 READY   STATUS    RESTARTS   AGE
...
kube-system    kube-state-metrics-965bd75d6-7xc2p   1/1     Running   0          12m

[root@master ~]# kubectl get pod kube-state-metrics-965bd75d6-7xc2p -o wide -n kube-system
NAME                                 READY   STATUS    RESTARTS   AGE   IP           NODE     NOMINATED NODE   READINESS 
kube-state-metrics-965bd75d6-7xc2p   1/1     Running   0          16m   10.244.0.2   master   <none>           <none>
```



### 2. k8s-pod暴露指标

由于我的 Prometheus 部署在docker中，与 k8s 内部服务不在同一个网段里（仅宿主机的物理ip在同一网段 192.168.10.0 中）



因此需要 **跨主机访问 k8s 内部服务**

将动态发现的 Endpoints 地址强制替换为 Kubernetes 节点的 **Node IP + NodePort，绕过 DNS 解析问题**

```shell
# 方法：通过 NodePort 暴露 kube-state-metrics（以下操作在k8s的master节点操作）

# 1. 修改 kube-state-metrics 服务类型：
[root@master ~]# kubectl patch svc kube-state-metrics -n kube-system -p '{"spec":{"type":"NodePort"}}'
service/kube-state-metrics patched

# 2. 获取 NodePort 端口：
[root@master ~]# kubectl get svc kube-state-metrics -n kube-system -o jsonpath='{.spec.ports[?(@.name=="http-metrics")].nodePort}'
32433
```

> 得知 NodePort 暴露 kube-state-metrics 的端口，等等配置 prometheus.yml 时用上
>
> 且 ==kube-state-metrics 只支持 HTTP 协议==！！！



倘若 Prometheus部署在k8s，与k8s内部服务在同一个网段里，那么Prometheus配置时，将 **使用 DNS 方式解析**，会访问到 `kube-state-metrics.kube-system.svc.cluster.local:8080 ` 这个默认服务地址



### 3. 基于Beare认证的token信息

继续使用前面基于Beare认证的token信息

```shell
# 获取token，client基于Beare认证的（就可以用prometheus这个sa账号去访问k8s集群）

# k8s v1.24+以上版本可直接生成 Token，命令如下：
kubectl create token prometheus -n dev

# k8s v1.24以下版本要通过Secret获取Token，命令如下：
# 1. 查看ServiceAccount的Secret：
kubectl get sa prometheus -n dev -o yaml
# 2. 提取Token（将 prometheus-token-xxxxx 替换为实际 Secret 名称）：
kubectl get secret prometheus-token-xxxxx -n dev -o jsonpath='{.data.token}' | base64 --decode
```



### 4. 将k8s-pod设为监控目标

1、Prometheus主机保存面提取的token值（/opt/prometheus/k8s_token）；



2、编写 prometheus.yml 规则；

vim /opt/prometheus/prometheus.yml

```yaml
global:
  scrape_interval: 5s				# 全局抓取间隔：每5秒收集一次指标

scrape_configs:
  - job_name: 'prometheus'
    static_configs:						# 静态资源，只需要给定一个目标ip地址进行监控就行
      - targets: ['localhost:9090']
      
  - job_name: 'kube-node-kubelet'
    scheme: https
    ....
  
  - job_name: 'kube-state-metrics'		# 动态资源，需要配合Prometheus的服务发现，动态追踪
    scheme: http						# 目标服务（kube-state-metrics）实际上只支持 HTTP
    tls_config:
      insecure_skip_verify: true					# 跳过TLS证书验证（生产环境不建议）
    bearer_token_file: /prometheus/k8s_token		# 使用token值（存储上面提取的token）
    
    # k8s服务发现配置
    kubernetes_sd_configs:
      - role: endpoints								# 监听K8s的Endpoints资源变化
        api_server: 'https://192.168.10.121:6443'	# K8s API地址
        tls_config:
          insecure_skip_verify: true				# 跳过API Server的TLS验证
        bearer_token_file: /prometheus/k8s_token	# 同上认证token值
    
    # 标签重写规则
    relabel_configs:
      # 1. 仅保留名为 kube-state-metrics 的 Service
      - action: keep
        source_labels: [ __meta_kubernetes_service_name ]
        regex: 'kube-state-metrics'

      # 2. 仅保留端口名为 http-metrics 的 Endpoint（kube-state-metrics 默认端口）
      - action: keep
        source_labels: [ __meta_kubernetes_endpoint_port_name ]
        regex: 'http-metrics'

      # 3. 将访问地址替换为Node IP + NodePort，绕过 DNS 解析问题（关键修改！）
      - action: replace
        target_label: __address__
        replacement: '192.168.10.121:32123'  		# 替换为你的NodePort
        
      # 以下方式使用的是DNS方式解析，适用于Prometheus与k8s内部服务在同一网段的情况（上面有提及到）
      # 3. 重写 __address__ 为 kube-state-metrics 的实际访问地址
      #- action: replace
      #  source_labels: [ __meta_kubernetes_service_name ]
      #  target_label: __address__
      #  replacement: 'kube-state-metrics.kube-system.svc.cluster.local:8080'

      # 4. 设置正确的指标路径（kube-state-metrics 默认是 /metrics）
      - action: replace
        target_label: __metrics_path__
        replacement: '/metrics'

      # 5. 将K8s节点标签 (__meta_kubernetes_node_label_*) 保留为监控标签
      - action: labelmap
        regex: __meta_kubernetes_node_label_(.+)
```



3、重启docker（添加k8s的token值）；

```shell
docker run --name prometheus \
--user root \
--restart unless-stopped \
-p 9090:9090 \
-v /opt/prometheus/prometheus.yml:/etc/prometheus/prometheus.yml  \
-v /opt/prometheus/k8s_token:/prometheus/k8s_token \
-v /opt/prometheus/data:/prometheus \
-d prom/prometheus
```

<img src="assets/3-10.png">



## 1.6 监控 Pod 的自定义指标

如果 Pod 暴露自定义指标（如：业务指标），可以通过 Pod 注解 让 Prometheus 自动发现并抓取

可实现，待以后补充



觉得这篇文章甚好，可好好阅读：

https://cloud.tencent.com/developer/article/2357105

https://www.cnblogs.com/liugp/p/16702342.html



## 1.7 监控微服务

参考：[Prometheus如何在微服务中实现监控_微服务使用prometheus 日志 示例-CSDN博客](https://blog.csdn.net/m0_57836225/article/details/141907219)

