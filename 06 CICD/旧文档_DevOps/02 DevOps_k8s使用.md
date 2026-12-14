# 1、DevOps 介绍

基于现在的互联网现状，更推崇敏捷式开发，这样就导致项目的迭代速度更快，但是由于 开发团队 与 运维团队 的沟通问题，会导致新版本上线的时间成本很高。这又违背敏捷式开发的最初目的。

传统模式痛点：

- 开发与运维互相甩锅：“代码没问题，是服务器配置错了！”；
- 手动部署导致环境差异，测试通过的代码在生产崩溃；
- 版本发布周期长，业务需求响应慢；

那么如何让 开发团队 和 运维团队整合成一个团队，协同应对一套软件呢？这就有 **DevOps** 的诞生！！！



**DevOps** ==是一种融合软件开发（Dev）与 IT 运维（Ops）的文化与实践体系，旨在通过自动化、协作和持续改进，快速交付高质量软件==

DevOps 方案：

- 用 自动化脚本 替代人工操作，减少错误；
- 通过 CI/CD 流水线确保环境一致性；
- 小步快跑式发布，降低风险；



1、目的是：

- **更快交付**：从代码提交到生产部署的时间从几周缩短到几分钟；
- **更少错误**：通过 自动化测试 和 监控 减少人为失误；
- **高效协作**：打破开发与运维的 “部门墙”，形成统一团队；



2、类比解释：

想象一家餐厅：

- **传统模式**：厨师（开发）做完菜扔给服务员（运维），发现盘子不够大时，双方争吵谁的责任。
- **DevOps模式**：厨师和服务员一起设计厨房流程：
  - 自动检测盘子尺寸（自动化测试）
  - 标准化出餐流程（CI/CD流水线）
  - 实时监控顾客反馈（日志分析）

结果：上菜更快，投诉更少。



==DevOps== 的方式可以让公司能够更快地应对更新 和 始场发展变化，开发可以快速交付，部署也更加稳定。

核心就在于 **简化 Dev 和 Ops 团队之间的流程，使整体软件开发过程更加快速**

整体的软件开发流程包括：

- Plan：开发团队根据客户的目标制定开发计划、开发周期；
- Code：根据 Plan 开始编码过程，需要将不同版本的代码存储在一个库中；
- Build：编码成功后，需要将代码构建并且运行；
- Test：成功构建项目后，需要测试代码是否存在 BUG 或 错误；
- Deploy：代码经过 手动测试 和 自动化测试 后，认定代码已经准备好部署并且交给运维团队；
- Operate：运维团队将代码部署到生产环境中；
- Monitor：项目部署上线后，需要持续的监控产品；
- Integrate：然后将监控阶段收到的反馈发送回 Plan 阶段；

整体反复的流程就是 ==DevOps== 的核心，即持续集成、持续交付。



为了保证整体流程可以高效的完成，各个阶段都有比较常见的工具，如下图所示：

<img src="assets/1-1.png" width="80%">

1. 开发团队制定开发计划、开发周期；
2. 开发团队编写 code ，并提交代码到版本控制工具（如：git、svn）；
3. 当软件发布到 git 之后并制定好一个git版本，代码即可通过 Maven/gradle 工具构建成一个可运行的软件；
4. 对软件功能的测试（手动测试 + 自动化工具测试）；
5. 测试成功后，将代码发布到运维手中；
6. 运维团队会通过docker、k8s等进行容器化部署软件；
7. 运维团队再通过监控软件（如：zabbix、Prometheus）去监控整个部署情况；
8. 以上就是整个软件的生命周期，当完成某个版本之后，后期可能还要再次迭代升级，就需要核心工具 **Jenkins** 让整个流程一直跑下去；

即：**DevOps 强调的是高效组织团队之间如何通过自动化的工具协作和沟通来完成软件的生命周期管理，从而更快、更频繁地交付更稳定的软件**



图解 ==Jenkins== 如何帮助我们进行软件生命周期管理的：

1. 开发人员对代码进行编写，编写完成后 提交代码 到git；
2. jenkins 将git上的代码进行 拉取下来；
3. jenkins 需要对所拉取下来的软件进行构建；
4. 然后根据 手动测试 + 自动化测试 方式 测试软件；
5. 测试完成后，jenkins将构建好的、可运行的软件，发布到生产环境上 ；
6. 生产环境基于docker，把整个软件部署上去；

核心  ==Jenkins== 需要安装相关插件（如：git、maven等），还要推送软件到服务器上。

<img src="assets/1-2.png" width="80%">



# 2、服务器配置需求

准备两台虚拟机服务器，配置及ip、环境如下：

| 配置   | ip             | 环境系统 |
| ------ | -------------- | -------- |
| 2c，4g | 192.168.10.130 | k8s      |
| 2c，4g | 192.168.10.131 | k8s      |

> 本文档将会用 k8s 容器编排方式部署 CI/CD ！！！



# 3、Kubernetes 介绍

## 3.1 什么是 Kubernetes

==Kubernetes是⼀个开源的，⽤于管理云平台中多个主机上的容器化的应⽤==，Kubernetes的⽬标是让部署容器化的应⽤简单并且⾼效，Kubernetes提供了应⽤部署，规划，更新，维护的⼀种机制。

Kubernetes⼀个核⼼的特点就是能够⾃主的管理容器来保证云平台中的容器按照⽤户的期望状态运⾏着，管理员可以加载⼀个微型服务，让规划器来找到合适的位置，同时，Kubernetes也系统提升⼯具以及人性化方面，让用户能够⽅便的部署自己的应⽤。

Kubernetes 主要能帮助我们完成：

- **服务发现和负载均衡**

  Kubernetes 可以使⽤ DNS 名称或⾃⼰的 IP 地址公开容器，如果进⼊容器的流量很⼤， Kubernetes 可以负载均衡并分配网络流量，从而使部署稳定。

- **存储编排**

  Kubernetes 允许你⾃动挂载你选择的存储系统，比如：本地存储，类似Docker的数据卷。

- **自动部署和回滚**

  你可以使⽤ Kubernetes 描述已部署容器的所需状态，它可以以受控的速率将实际状态 更改为期望状态。Kubernetes 会自动帮你根据情况部署创建新容器，并删除现有容器给新容器提供资源。

- **自动完成装箱计算**

  Kubernetes 允许你设置每个容器的资源，比如：CPU 和 内存。
  
- **自我修复**

  Kubernetes 重新启动失败的容器、替换容器、杀死不响应⽤户定义的容器，并运行状况检查的容器。

- **秘钥与配置管理**

  Kubernetes 允许你存储 和 管理敏感信息，例如密码、OAuth 令牌和 ssh 密钥。你可以在不重建容器镜像的情况下部署 和 更新密钥和应⽤程序配置，也无需在堆栈配置中暴露密钥



## 3.2 Kubernetes 安装

安装文档参考：https://kuboard.cn/install/history-k8s/install-k8s-1.19.x.html

安装 **k8s-1.19x** 版本的原因是该版本自带有 docker，不用再自己装（1.20x以上版本将 docker 放弃了，反而使用 container 作为容器），因此选1.19x版本

<img src="assets\2-1.png">



安装完 **k8s-1.19x** 版本 后，再安装一个 可视化管理界面 ：==Kuboard==（https://kuboard.cn/install/v3/install-in-k8s.html，按照方法一进行安装即可）

<img src="assets\2-2.png">

<img src="assets\2-3.png">



输⼊初始⽤户名和密码，并登录

> ⽤户名：admin
>
> 密码： Kuboard123



## 3.3 Kubernetes 操作

要了解 Kubernetes 在运⾏我们的资源时，关联到了哪些内容（**namespace、pod、deployment、service、ingress** 等组件。慢慢从基础入门带入理解。）



而 ==k8s 资源的构建⽅式==有：

- **采用 kubectl 的命令方式**；

- **yaml文件方式**；

接下来慢慢介绍组件内容，并采用如上两种构建方式来创建他们。



### 1. Namespace

Namespace ：命名空间。主要是为了对 Kubernetes 中运⾏的资源进⾏过隔离， 但是⽹络是互通的，类似 Docker 的容器，可以将多个资源配置到⼀个 NameSpace 中

⽽ NameSpace 可以对不同环境进⾏资源隔离，默认情况下 Kubernetes 提供了 default 命名空间，在构建资源时，如果不指定资源，默认采⽤default资源



- 命令⽅式：

  ~~~shell
  # 查看现有所有命名空间
  kubectl get ns
  
  # 创建一个命名空间
  kubectl create ns <命名空间名称>
  
  # 删除现有命名空间，并且会删除该空间下的所有资源
  kubectl delete ns <命名空间名称>
  ~~~

  

- yaml 文件方式：

  ~~~yaml
  # ns.yaml
  apiVersion: v1
  kind: Namespace
  metadata:
    name: test				# 命名空间名称
  ~~~
  
  运行结果：
  
  ~~~
  [root@k8smaster ~]# vim ns.yaml
  [root@k8smaster ~]# kubectl apply -f ns.yaml
  namespace/test created
  [root@k8smaster ~]# kubectl get ns
  NAME              STATUS   AGE
  default           Active   20h
  kube-node-lease   Active   20h
  kube-public       Active   20h
  kube-system       Active   20h
  kuboard           Active   18h
  test              Active   10s
  ~~~
  
  <img src="assets\2-4.png">



### 2. Pod

Pod：Kubernetes 运⾏的⼀组容器。Pod 是 Kubernetes的最小单位，但是对于Docker而言，Pod中会运行多个Docker容器



- 命令方式：

  ~~~shell
  # 查看所有运⾏的pod
  kubectl get pods -A
  
  # 查看指定Namespace下的Pod
  kubectl get pod [-n 命名空间] 				  # 默认命名空间是default
  
  # 创建Pod
  kubectl run <pod名称> --image=镜像名称
  
  # 查看Pod详细信息
  kubectl describe pod <pod名称>
  
  # 删除pod
  kubectl delete pod <pod名称> [-n 命名空间] 		# 默认命名空间是default
  
  # 查看pod输出的⽇志
  kubectl logs -f <pod名称>
  
  # 进去pod容器内部
  kubectl exec -it <pod名称> -- bash
  
  # 查看kubernetes给Pod分配的ip信息，并且通过ip和容器的端⼝，可以直接访问
  kubectl get pod -owide
  ~~~

  

- yaml 文件方式：

  ~~~yaml
  apiVersion: v1
  kind: Pod
  metadata:
    labels:								# 设置标签，可后面被其他资源调用
      run: 运行的pod名称
    name: pod名称
    namespace: 命名空间
  spec:
    containers:
    - image: 镜像名称
      name: 容器名称
      
  # 启动pod：kubectl apply -f yaml文件名称
  # 删除pod：kubectl delete -f yaml文件名称
  ~~~

  举例：

  ~~~yaml
  # pod-test.yaml
  apiVersion: v1
  kind: Pod
  metadata:
    labels:
      run: pod-test
    name: pod-test
    namespace: test
  spec:
    containers:
    - image: nginx:latest
      name: pod-nginx
    - image: tomcat:latest			# pod中启动多个容器
      name: pod-tomcat
  ~~~

  运行结果：

  ~~~shell
  [root@k8smaster ~]# kubectl apply -f pod-test.yaml
  [root@k8smaster ~]# kubectl get pod -n test
  NAME       READY   STATUS    RESTARTS   AGE
  pod-test   2/2     Running   0          5m6s
  [root@k8smaster ~]# kubectl describe pod pod-test -n test
  ...
  Events:
    Type    Reason     Age    From               Message
    ----    ------     ----   ----               -------
    Normal  Scheduled  5m24s  default-scheduler  Successfully assigned test/pod-test to k8sworker
    Normal  Pulling    5m24s  kubelet            Pulling image "nginx:latest"
    Normal  Pulled     4m1s   kubelet            Successfully pulled image "nginx:latest" in 1m22.537829641s
    Normal  Created    4m     kubelet            Created container pod-nginx
    Normal  Started    4m     kubelet            Started container pod-nginx
    Normal  Pulling    4m     kubelet            Pulling image "tomcat:latest"
    Normal  Pulled     36s    kubelet            Successfully pulled image "tomcat:latest" in 3m23.851966805s
    Normal  Created    36s    kubelet            Created container pod-tomcat
    Normal  Started    36s    kubelet            Started container pod-tomcat
  ~~~

  <img src="assets\2-5.png">



### 3. Deployment

部署时，可以通过 Deployment 管理 和 编排Pod



- 命令方式：

  ~~~shell
  # 基于Deployment启动容器
  kubectl create deployment <deployment名称> --image=镜像名称
  # ⽤deployment启动的容器会在被删除后⾃动再次创建，达到故障漂移的效果
  # 需要使⽤deploy的⽅式删除deploy
  
  # 查看现在的deployment
  kubectl get deployment
  
  # 删除deployment
  kubectl delete deployment <deployment名称>
  
  # 基于Deployment启动容器并设置Pod集群数
  kubectl create deployment <dployment名称> --image=镜像名称 --replicas 集群个数
  ~~~

  

- yaml 文件方式：

  ~~~yaml
  apiVersion: apps/v1
  kind: Deployment
  metadata:
    name: nginx-deployment
    namespace: test
    labels:
      app: nginx
  spec:
    replicas: 3
    selector:
      matchLabels:
        app: nginx
    template:
      metadata:
        app: nginx
      spec:
        containers:
        - name: nginx
          image: nginx:latest
          ports:
          - containerPort: 80
  ~~~

  运行结果：

  ~~~shell
  [root@k8smaster ~]# kubectl create -f deploy-test.yaml
  
  [root@k8smaster ~]# kubectl get deploy -n test
  NAME          READY   UP-TO-DATE   AVAILABLE   AGE
  deploy-test   3/3     3            3           103s
  
  [root@k8smaster ~]# kubectl describe deploy deploy-test -n test
  ...
  Events:
    Type    Reason             Age   From                   Message
    ----    ------             ----  ----                   -------
    Normal  ScalingReplicaSet  100s  deployment-controller  Scaled up replica set deploy-test-585449566 to 3 
  ~~~

  <img src="assets\2-6.png">



**Deployment 的弹性伸缩功能**

~~~shell
# 基于scale实现弹性伸缩
kubectl scale deploy <deployment名称> --replicas 集群个数

# 或者修改yaml⽂件
kubectl edit deploy <deployment名称>
~~~



若在 ==Kuboard== 中操作，可以拖拉下图中的 **伸缩** 进行 Deployment 的弹性伸缩功能！！！

<img src="assets\2-7.png">

> Deployment 的其他功能介绍，可查看之前的 k8s 文章继续学习~



### 4. Service

可以将多个 Pod 对外暴露⼀个 Service，让客户端可以通过 Service 访问到这⼀组 Pod，并且可以实现负载均衡

<img src="assets\2-14.png">



**1. ClusterIP 方式：**

ClusterIP 是集群内部 Pod 之间的访问方式



- 命令方式：

  ~~~shell
  # 通过⽣成service映射⼀个Deployment下的所有pod中的某⼀个端⼝的容器
  kubectl expose deployment <deployment名称> --port=<Service端⼝号> --target-port=<Pod内容器端⼝>
  ~~~

  

  举例：

  ~~~shell
  [root@k8smaster ~]# kubectl expose deployment deploy-test --port=8888 --target-port=80 -n test
  service/deploy-test exposed
  
  [root@k8smaster ~]# kubectl get service -n test
  NAME          TYPE        CLUSTER-IP    EXTERNAL-IP   PORT(S)    AGE
  deploy-test   ClusterIP   10.96.95.86   <none>        8888/TCP   9s
  
  [root@k8smaster ~]# curl 10.96.95.86:8888
  <!DOCTYPE html>
  <html>
  <head>
  <title>Welcome to nginx!</title>
  ...
  ~~~



- yaml 文件方式：

  ~~~yaml
  # vim service-test.yaml
  apiVersion: v1
  kind: Service
  metadata:
    labels:
      app: nginx
    name: nginx
    namespace: test
  spec:
    selector:
      app: nginx
    ports:
    - port: 8888
      protocol: TCP
      targetPort: 80
  # 因为配置了标签与前面的deployment一致，所以service对deployment中的pod提供网络服务（可集群内部访问pod）
  ~~~

  运行结果：

  ~~~shell
  [root@k8smaster ~]# kubectl apply -f service-test.yaml
  service/nginx created
  
  [root@k8smaster ~]# kubectl get service -n test
  NAME    TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)    AGE
  nginx   ClusterIP   10.96.45.178   <none>        8888/TCP   10s
  
  [root@k8smaster ~]# curl 10.96.45.178:8888
  <!DOCTYPE html>
  <html>
  <head>
  <title>Welcome to nginx!</title>
  ...
  ~~~

  

**2. NodePort 方式**

ClusterIP 的方式只能在 Pod 内部实现访问，但是⼀般需要对外暴露网关，所以需要 NodePort 的方式对外暴露访问



- 命令方式：

  ~~~shell
  # 通过⽣成service映射⼀个Deployment下的所有pod中的某⼀个端⼝的容器（指定port类型为NodePort即可）
  kubectl expose deployment <deployment名称> --port=<Service端⼝号> --target-port=<Pod内容器端⼝> --type=NodePort
  ~~~

  

  举例：

  ~~~shell
  [root@k8smaster ~]# kubectl expose deployment deploy-test --port=8888 --target-port=80 --type=NodePort -n test
  service/deploy-test exposed
  
  [root@k8smaster ~]# kubectl get service -n test
  NAME          TYPE       CLUSTER-IP     EXTERNAL-IP   PORT(S)          AGE
  deploy-test   NodePort   10.96.85.169   <none>        8888:32408/TCP   9s
  
  [root@k8smaster ~]# curl 192.168.10.130:32408
  <!DOCTYPE html>
  <html>
  <head>
  <title>Welcome to nginx!</title>
  ...
  ~~~

  <img src="assets\2-9.png">

  <img src="assets\2-8.png" width="80%" align="left">





- yaml 文件方式：

  ~~~yaml
  # vim service-test.yaml
  apiVersion: v1
  kind: Service
  metadata:
    labels:
      app: nginx
    name: nginx
    namespace: test
  spec:
    selector:
      app: nginx
    ports:
    - port: 8888
      protocol: TCP
      targetPort: 80
    type: NodePort
  # 因为配置了标签与前面的deployment一致，所以service对deployment中的pod提供网络服务
  # 要想集群外部可以访问pod，在service中指定port类型为NodePort即可
  ~~~

  运行结果：

  ~~~shell
  [root@k8smaster ~]# kubectl apply -f service-test.yaml
  service/nginx created
  
  [root@k8smaster ~]# kubectl get service -n test
  NAME    TYPE       CLUSTER-IP      EXTERNAL-IP   PORT(S)          AGE
  nginx   NodePort   10.96.248.237   <none>        8888:32139/TCP   5s
  
  [root@k8smaster ~]# curl 192.168.10.130:32139
  <!DOCTYPE html>
  <html>
  <head>
  <title>Welcome to nginx!</title>
  ....
  ~~~

  <img src="assets\2-10.png" width="80%" align="left">



**3. 编写yaml配置文件，让Deployment部署，并通过Service暴露**

~~~yaml
# test.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-deployment
  namespace: test
  labels:
    app: nginx-deployment
spec:
  replicas: 2
  selector:
    matchLabels:
      app: nginx-deployment
  template:
    metadata:
      labels:
        app: nginx-deployment
    spec:
      containers:
      - name: nginx-deployment
        image: nginx
        ports:
        - containerPort: 80
---
apiVersion: v1
kind: Service
metadata:
  name: nginx-service
  namespace: test
  labels:
    app: nginx-service
spec:
  selector:
    app: nginx-deployment			# 与nginx-deployment标签的deployment进行绑定
  ports:
  - port: 8888
    protocol: TCP
    targetPort: 80
  type: NodePort					# 让deployment中的pod可以被外部访问
~~~

运行结果：

~~~shell
[root@k8smaster ~]# kubectl apply -f test.yaml
deployment.apps/nginx-deployment created
service/nginx-service created

[root@k8smaster ~]# kubectl get service -n test
NAME            TYPE       CLUSTER-IP     EXTERNAL-IP   PORT(S)          AGE
nginx-service   NodePort   10.96.60.112   <none>        8888:30076/TCP   21s

[root@k8smaster ~]# curl 192.168.10.130:30076
<!DOCTYPE html>
<html>
<head>
<title>Welcome to nginx!</title>
...
~~~



### 5. Ingress

Kubernetes 推荐将 **Ingress** 作为所有 Service的入口，提供统⼀的入口，避免多个服务之间需要记录⼤量的 IP 或者 域名，毕竟 IP 可能改变，服务太多域名记录不⽅便。

<img src="assets\2-15.png">



**Ingress** 底层其实就是⼀个Nginx， 可以在 ==Kuboard== 上直接点击安装

<img src="assets\2-11.png">

> 副本数默认为1，而我的集群中只有一个worker节点，所以继续使用副本数为1。显示下⾯即为安装成功



<img src="assets\2-12.png">



可以将 Ingress 接收到的请求转发到不同的 Service 中。需要先确保前面的 Service 有在运行中。

~~~shell
[root@k8smaster ~]# kubectl apply -f test.yaml
deployment.apps/nginx-deployment created
service/nginx-service created

[root@k8smaster ~]# kubectl get service -n test
NAME            TYPE       CLUSTER-IP      EXTERNAL-IP   PORT(S)          AGE
nginx-service   NodePort   10.96.236.101   <none>        8888:32691/TCP   7s
~~~



ingress 编写。推荐使用 yaml ⽂件方式

~~~yaml
# vim ingress-test.yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: nginx-ingress
  namespace: test
spec:
  ingressClassName: ingress
  rules:
  - host: nginx.test.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: nginx-service
            port:
              number: 8888
~~~



运行结果：

~~~shell
[root@k8smaster ~]# kubectl apply -f ingress-test.yaml
ingress.networking.k8s.io/nginx-ingress created

[root@k8smaster ~]# kubectl get ingress -n test
Warning: extensions/v1beta1 Ingress is deprecated in v1.14+, unavailable in v1.22+; use networking.k8s.io/v1 Ingress
NAME            CLASS     HOSTS            ADDRESS   PORTS   AGE
nginx-ingress   ingress   nginx.test.com             80      10s
~~~



配置本地hosts文件

访问 windows 中的 C:\Windows\System32\drivers\etc 位置，对 hosts 文件进行修改，添加如下（宿主机ip、ingress编写好的域名）

<img src="assets\2-16.png">



访问：`nginx.test.com:32691`

<img src="assets\2-13.png" width="80%" align="left">



# 4、Jenkins 集成 Kubernetes



## 4.1 准备部署的 yaml 文件

~~~yaml
# test.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: test
  namespace: dev
  labels:
    app: test
spec:
  replicas: 2
  selector:
    matchLabels:
      app: test
  template:
    metadata:
      labels:
        app: test
    spec:
      containers:
      - name: test
        image: 192.168.10.111:80/repo/test:v3.0.0
        imagePullPolicy: Always
        ports:
        - containerPort: 8080
---
apiVersion: v1
kind: Service
metadata:
  name: test
  namespace: dev
  labels:
    app: test
spec:
  selector:
    app: test
  ports:
  - port: 8081
    targetPort: 8080
  type: NodePort
---
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: test
  namespace: dev
spec:
  ingressClassName: ingress
  rules:
  - host: nginx.test.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: test
            port:
              number: 8081
~~~



## 4.2 Harbor 私服配置

在尝试⽤ kubernetes 的 yml 文件启动 test 服务时，会出现 Kubernetes 无法拉取镜像的问题，这⾥需要在 kubernetes 所在的 Linux 中配置 Harbor 服务信息，并且保证 Kubernetes 可以拉取 Harbor 上的镜像



- 分别设置 Master 和 Worker 节点的私服地址信息

  ~~~shell
  [root@k8smaster ~]# cat /etc/docker/daemon.json
  {
    "insecure-registries": ["192.168.10.111:80"],
    "registry-mirrors": [
      ...
    ]
  }
  ~~~

  > ps：记得编辑完 daemon.json 文件后，需要重启docker！！！
  >
  > ~~~shell
  > [root@k8smaster ~]# systemctl daemon-reload
  > [root@k8smaster ~]# systemctl restart docker
  > ~~~

  

- 在 ==Kuboard== 上设置私服密⽂信息

  找到 **命名空间 > 配置中心 > 密文**，选择 **创建Secret**，编写 Harbor 信息

  <img src="assets\2-17.png">

  按照复制指令的位置测试认证，效果如下：

  ~~~shell
  [root@k8smaster ~]# docker login 192.168.10.111:80 -u admin -p Harbor12345
  WARNING! Using --password via the CLI is insecure. Use --password-stdin.
  WARNING! Your password will be stored unencrypted in /root/.docker/config.json.
  Configure a credential helper to remove this warning. See
  https://docs.docker.com/engine/reference/commandline/login/#credentials-store
  
  Login Succeeded
  ~~~



## 4.3 测试使用效果

~~~shell
[root@k8smaster ~]# kubectl create -f test.yaml
deployment.apps/test created
service/test created
ingress.networking.k8s.io/test created

[root@k8smaster ~]# kubectl get ingress -n dev
Warning: extensions/v1beta1 Ingress is deprecated in v1.14+, unavailable in v1.22+; use networking.k8s.io/v1 Ingress
NAME   CLASS     HOSTS            ADDRESS   PORTS   AGE
test   ingress   nginx.test.com             80      8s

[root@k8smaster ~]# kubectl get service -n dev
NAME   TYPE       CLUSTER-IP      EXTERNAL-IP   PORT(S)          AGE
test   NodePort   10.96.179.189   <none>        8081:30410/TCP   14s

[root@k8smaster ~]# kubectl get deploy -n dev
NAME   READY   UP-TO-DATE   AVAILABLE   AGE
test   0/2     2            0           21s

[root@k8smaster ~]# kubectl get pod -n dev
NAME                    READY   STATUS              RESTARTS   AGE
test-7497fc745f-5p25l   0/1     ContainerCreating   0          27s
test-7497fc745f-gg428   0/1     ContainerCreating   0          27s

[root@k8smaster ~]# kubectl get pod -n dev
NAME                    READY   STATUS    RESTARTS   AGE
test-7497fc745f-5p25l   1/1     Running   0          2m48s
test-7497fc745f-gg428   1/1     Running   0          2m48s
~~~

<img src="assets\2-18.png">



## 4.4 Jenkins 远程调用

1、将 test.yaml 配置到 Gitlab 中

把写好的 test.yaml 文件，添加到 Gitlab 的 mytest 项目中。并修改拉取的镜像为 v4.0.0，然后给 mytest 项目重新打上4.0.0标签，进行提交

<img src="assets\2-19.png">



2、配置 Jenkins 的目标服务器，可以将 yaml 文件传输到 K8s 的 Master 上

在 k8s master节点上，创建目录：`/usr/local/k8s`

~~~
[root@k8smaster ~]# mkdir -p /usr/local/k8s
~~~

<img src="assets\2-20.png">



3、修改 Jenkinsfile，重新设置流水线任务脚本，并测试效果

- 编辑 流水线语法，将文件传送到目标服务器中；

  <img src="assets\2-21.png">

  

- 拷贝 生成的流水线脚本，在 Jenkinsfile 中添加一个新的 stage，并将此 流水线脚本 复制到其 step 中；

  ~~~groovy
  // 删除原本的 stage('通过Publish Over SSH通知目标服务器')
  // 添加如下：
  stage('将yaml文件上传到k8s-master上') {
     steps {
      sshPublisher(publishers: [sshPublisherDesc(configName: 'k8s', transfers: [sshTransfer(cleanRemote: false, excludes: '', execCommand: '', execTimeout: 120000, flatten: false, makeEmptyDirs: false, noDefaultExcludes: false, patternSeparator: '[, ]+', remoteDirectory: '', remoteDirectorySDF: false, removePrefix: '', sourceFiles: 'test.yaml')], usePromotionTimestamp: false, useWorkspaceInPromotion: false, verbose: false)])
    }
  }
  ~~~

  <img src="assets\2-23.png">



4、设置 Jenkins 容器内无密码登录 k8s-master，并添加 此流水线脚本 到 Jenkinsfile 文件中

- 创建 Jenkins 的密钥

  ~~~shell
  # 在 jenkins 容器中操作
  [root@111 ~]# docker exec -it jenkins bash
  jenkins@6e3e7713bdf8:/$ cd ~
  jenkins@6e3e7713bdf8:~$ ssh-keygen -t rsa -C "test@test.com"
  Generating public/private rsa key pair.
  Enter file in which to save the key (/var/jenkins_home/.ssh/id_rsa):
  Created directory '/var/jenkins_home/.ssh'.
  Enter passphrase (empty for no passphrase):
  Enter same passphrase again:
  Your identification has been saved in /var/jenkins_home/.ssh/id_rsa
  Your public key has been saved in /var/jenkins_home/.ssh/id_rsa.pub
  The key fingerprint is:
  SHA256:Cp/+... test@test.com
  
  jenkins@6e3e7713bdf8:~$ ls ~/.ssh/
  id_rsa  id_rsa.pub
  
  jenkins@6e3e7713bdf8:~$ cat ~/.ssh/id_rsa.pub
  ssh-rsa ...
  ~~~

  

- 将 Jenkins 中公钥信息（~/.ssh/id_rsa.pub的信息）复制到 k8s-master 的 `~/.ssh/authorized_keys` 中，保证远程连接无密码；

  ~~~shell
  # 在 k8s-master 中操作
  [root@k8smaster ~]# mkdir ~/.ssh
  [root@k8smaster ~]# cd ~/.ssh
  [root@k8smaster .ssh]# touch authorized_keys
  [root@k8smaster .ssh]# vim authorized_keys
  ssh-rsa ...
  ~~~

  ~~~shell
  # 在 jenkins 容器中操作（ssh连接上 k8s-master 服务器随便操作，确保远程连接 k8s-master 服务器不需要密码进行登录）
  jenkins@6e3e7713bdf8:~$ ssh root@192.168.10.130 123
  The authenticity of host '192.168.10.130 (192.168.10.130)' can't be established.
  ED25519 key fingerprint is SHA256:8rS8NoMiy0+u1YAOLqzsC9XB4x6VGtrojc1lpxMjKuw.
  This key is not known by any other names.
  Are you sure you want to continue connecting (yes/no/[fingerprint])? yes
  Warning: Permanently added '192.168.10.130' (ED25519) to the list of known hosts.
  bash: 123: command not found
  ~~~

  

- 继续编辑 流水线语法，将 如上ssh连接的信息 生成流水线脚本，在 Jenkinsfile 中添加一个新的 stage，并将此 流水线脚本 复制到其 step 中；

  <img src="assets\2-22.png">

  ~~~groovy
  // 新增如下stage
  stage('远程执行k8s-master上的kubectl命令') {
    steps {
      sh 'ssh root@192.168.10.130 kubectl apply -f /usr/local/k8s/test.yaml'
    }
  }
  ~~~

  <img src="assets\2-24.png">



5、执行查看效果（略）



总结：这种方式更适应与CD操作，将项目基于某个版本部署到指定的目标服务器



# 5、基于 GitLab 的 WebHooks

这里要实现自动化的⼀个CI操作，也就是开发⼈员Push代码 到 Git仓库 后，Jenkins会自动的构建项⽬，将最新的提交点代码构建并进行打包部署。

这里区别与上述的CD操作，CD操作需要基于某个版本进行部署，而这里每次都是将最新的提交点集成到主干上并测试



## 5.1 安装 GitLab 插件

搜索 GitLab 插件进行安装，然后重启 Jenkins 服务器

<img src="assets\2-25.png">



## 5.2 WebHooks 通知

- 开启 Jenkins 的自动构建

1. 找到流水线项目 ---> 配置 ---> 构建触发器（Triggers）---> 选择 ==Build when a change is pushed to GitLab==

   记录下图划线的发送请求路径

<img src="assets\2-26.png">

2. 继续往下拉，找到 **高级**，生成一个 ==secret密钥==，操作如下图所示：

<img src="assets\2-27.png">



- 设置 Gitlab 的 Webhooks

1. 新版本中 Gitlab 默认不允许向本地网络发送webhook请求，需要进行以下配置

   <img src="assets\2-28.png" width="80%">

   <img src="assets\2-29.png">

2. 定位到项目的设置，选择 ==webhooks==，**Add new webhook**

<img src="assets\2-30.png" width="70%">

3. 填写具体的 ==Jenkins url、secret密钥、触发条件==

<img src="assets\2-31.png">



- 测试 Webhooks

1. 查看 GitLab 配置好的项目webhooks是否生效，可点击右侧的 ==Test==，测试不同的触发任务是否成功构建CICD

<img src="assets\2-32.png">

​	如下图所示，点击了两次 ==Test==，#22是点击的按照特定分支触发、#23是点击的按照tag推送事件触发

> 我上面只配置Push events且按照正则表达式选择master、main推送事件触发任务，所以#22成功构建CICD

<img src="assets\2-33.png" width="80%">

2. 也可以在 GitLab 项目中，新建一个新的分支 test，然后在新分支里创建新文件，回到 Jenkins 看看是否触发构建（显然是没有构建的）；再回到默认的 main分支，创建新文件，回到 Jenkins 看看是否触发构建（显然出发了 webhooks，且成功构建的）【亲测有效！】



## 5.2 修改配置

- 修改 Jenkinsfile 实现基于最新提交点实现持续集成效果，将之前引用 ${tag} 的全部去掉，更改成 'latest' 或 '*/master'

~~~groovy
# 主要修改如下的15行、31行、37行、38行、58行、66行
pipeline {
    agent any

    environment {
        harborAddress = '192.168.10.111:80'
        harborUser = 'admin'
        harborPasswd = 'Harbor12345'
        harborRepo = 'repo'
    }

    stages {
        stage('拉取Git仓库代码') {
            steps {
                checkout scmGit(branches: [[name: '*/master']], extensions: [], userRemoteConfigs: [[url: 'http://192.168.10.110:8929/root/mytest.git']])
            }
        }
        stage('通过maven构建项目') {
            steps {
                sh '/var/jenkins_home/maven/bin/mvn clean package -DskipTests'
            }
        }
        stage('通过SonarQube做代码质量检测') {
            steps {
                sh '/var/jenkins_home/sonar-scanner/bin/sonar-scanner -Dsonar.sources=./ -Dsonar.projectName=${JOB_NAME} -Dsonar.projectKey=${JOB_NAME} -Dsonar.java.binaries=./target -Dsonar.login=sqa_d4fdf447a3956c64a310f19c3f9bec375e36d971'
            }
        }
        stage('通过Docker制作自定义镜像') {
            steps {
                sh '''mv ./target/*.jar ./docker/
docker build -t ${JOB_NAME}:latest ./docker/'''
            }
        }
        stage('将自定义镜像推送到Harbor') {
            steps {
                sh '''docker login -u ${harborUser} -p ${harborPasswd} ${harborAddress}
docker tag ${JOB_NAME}:latest ${harborAddress}/${harborRepo}/${JOB_NAME}:latest
docker push ${harborAddress}/${harborRepo}/${JOB_NAME}:latest'''
            }
        }
        stage('将yaml文件上传到k8s-master上') {
            steps {
                sshPublisher(publishers: [sshPublisherDesc(configName: 'k8s', transfers: [sshTransfer(cleanRemote: false, excludes: '', execCommand: '', execTimeout: 120000, flatten: false, makeEmptyDirs: false, noDefaultExcludes: false, patternSeparator: '[, ]+', remoteDirectory: '', remoteDirectorySDF: false, removePrefix: '', sourceFiles: 'test.yaml')], usePromotionTimestamp: false, useWorkspaceInPromotion: false, verbose: false)])
            }
        }
        stage('远程执行k8s-master上的kubectl命令') {
            steps {
                sh 'ssh root@192.168.10.130 kubectl apply -f /usr/local/k8s/test.yaml'
            }
        }
        stage('钉钉通知CICD部署流程信息') {
            steps {
                echo '向群组发送钉钉通知'
            }
            post {
                success {
                    dingtalk (
                    	robot: 'Jenkins-dingding',
                        type:'MARKDOWN',
                        title: "success: ${JOB_NAME}",
 						text: ["- 成功构建：${JOB_NAME}项目!\n- 版本：latest\n- 持续时间：${currentBuild.durationString}"]
                    )
                }
                failure {
                    dingtalk (
                    	robot: 'Jenkins-dingding',
                        type:'MARKDOWN',
                        title: "fail: ${JOB_NAME}",
 						text: ["- 失败构建：${JOB_NAME}项目!\n- 版本：latest\n- 持续时间：${currentBuild.durationString}"]
                    )
                }
            }
        }
    }
}
~~~



- 修改 test.yaml，更改镜像版本

~~~yaml
# 只需要将 deployment 部分的image修改为latest
apiVersion: apps/v1
kind: Deployment
metadata:
  namespace: dev
  name: test
  labels:
    app: test
spec:
  ...
  template:
    spec:
      containers:
 	  - name: pipeline
        image: 192.168.10.111:80/repo/test:latest 			# 这里
~~~



## 5.3 滚动更新

因为 test.yaml 没有改变时，每次不会重新加载，这样会导致Pod中的容器不会动态更新，这里需要使用 kubectl 的 `rollout restart` 命令滚动更新

~~~groovy
// 编辑 Jenkinsfile文件，新增如下第5行内容
stage('远程执行k8s-master上的kubectl命令') {
  steps {
    sh '''ssh root@192.168.10.130 kubectl apply -f /usr/local/k8s/test.yaml
    ssh root@192.168.10.130 kubectl rollout restart deployment test -n dev''' 
  }
}
~~~

<img src="assets\2-34.png">