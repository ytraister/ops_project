# Docker 网络

Docker 使用 Linux 桥接网卡，在宿主机虚拟一个 **Docker 容器网桥（docker0）**

Docker 启动一个容器时会根据Docker 网桥的网段分配给容器一个 IP地址，称为 Container-IP，同时 Docker 网桥是每个容器的默认网络网关。因为在同一宿主机内的容器都接入同一个网桥，这样容器之间就能够通过容器的 Container-IP 直接通信

Docker 网桥 是 宿主机 虚拟出来的，并不是真实存在的网络设备，外部网络是无法寻址到的，这也意味着外部网络无法通过直接 Container-IP 访问到容器

如果容器希望外部访问能够访问到，可以通过映射容器端口到宿主主机（端口映射），即 docker run 创建容器时候通过 -p 或 -P 参数来启用，访问容器的时候就通过 `宿主机IP:容器端口` 访问容器



# 1、Docker 网络的底层原理

## 1. Network Namespace

Namespace 是 Linux 内核的 **资源隔离机制**

==Network Namespace 专门隔离网络资源==，每个 namespace 里拥有 **独立的**：

- 网卡（网络接口）；
- IP 地址、路由表；
- iptables 规则；
- 端口号空间；
- `/proc/net` 等网络相关文件；



可以把它理解为一台 "虚拟的独立网络主机"：两个不同 namespace 里的进程，各自的 eth0、各自的路由表互不干扰，端口号也可以重复（比如：两个容器都能监听 80）

Docker 容器的网络隔离本质：Docker 为每个容器创建一个独立的 Network Namespace，容器内的进程就运行在这个 namespace 里。这就是为什么容器有 "自己独立的 IP 和 网卡"，且和宿主机、其他容器互相隔离



关键点：**namespace 只是隔离，默认不提供连通性**

刚创建的 namespace 里只有一个 lo（回环）接口，无法和外界通信。要连通，就需要下面的 **VETH Pair**



## 2. VETH Pair

VETH Pair 是 ==成对出现的虚拟网络接口==，**像一根网线**：

- 创建时一定是 **一对**（如：veth0 和 veth1），一端收到报文，内核会立刻从另一端发出；
- 单独一个 veth 没有意义，必须成对使用；
- 它本身不"连接"任何东西，**它的两端可以被分别放进不同的 namespace**，从而把两个 namespace 连起来



**veth pair 最核心的用途**：

一端放在容器 namespace 里，另一端放在宿主机 namespace 里，就等于在容器和宿主机之间拉了一根网线

> 对比：namespace 负责 "隔离出一台虚拟主机"，veth pair 负责 "给这台虚拟主机插上网线"



## 3. docker0 网桥

有了 "虚拟主机 (namespace) + 网线 (veth pair)"，还缺一个 "交换机" 来让多台虚拟主机互通——这就是 **docker0 网桥**

- docker0 是宿主机上的一个 ==虚拟二层网桥==（类似一台虚拟交换机）；
- 它本身有 IP（默认 `172.17.0.1`），是容器的默认网关；
- 所有容器的 veth 对 中 "宿主机这一端" 都插到 docker0 上，于是所有容器就在同一个二层网络里，可以互通；



**层次关系一句话总结：**

~~~bash
Network Namespace  = 隔离出一个个"虚拟主机"（容器）
VETH Pair          = 连接虚拟主机与宿主机的"网线"
docker0 网桥       = 汇聚所有网线的"虚拟交换机"
~~~



## 4. Docker 组装网络全过程

以 bridge 模式举例：

Docker 守护进程启动一个 bridge 模式（默认模式）容器时，按以下步骤组装网络：

1. **创建 Network Namespace**：为新容器创建独立的网络命名空间（独立网卡、IP、路由表）；
2. **创建 VETH Pair**：在宿主机上创建一对对等虚拟接口，假设为 veth0 / veth1；
3. **宿主机端接入网桥**：把 veth0 附加到 docker0 网桥上，保证宿主机报文可发往 veth0；
4. **容器端移入 namespace 并改名**：把 veth1 移入容器所属的 namespace，并改名为 `eth0`，成为容器的网卡；
5. **分配 IP 与网关**：从 docker0 私有地址空间（`172.17.0.0/16`）给容器分配IP，并把 docker0 IP 设为容器默认网关



**数据流验证：**

- **容器 → 宿主机/外网**：容器 eth0 发出 → 经 veth pair 到宿主机 veth0 → 进入 docker0 → 经宿主机 NAT 发出；
- **宿主机 → 容器**：宿主机报文发往 veth0 → 立即被容器 eth0 接收；
- **容器A → 容器B**：A的eth0 → veth pair → docker0 → B的veth宿主机端 → B的eth0，数据包经 docker0 二层转发

这样既实现了 **连通性**（宿主机、容器、外网互通），又保留了 **隔离性**（每个容器独立 namespace、独立 eth0）

<img src="assets\3-1.png" width="60%" align="left">



# 2、四种网络模式

装 Docker 以后，会默认创建三种网络，可以通过 `docker network ls` 查看

~~~shell
[root@localhost ~]# docker network ls
NETWORK ID          NAME                DRIVER              SCOPE
f869d1c3534a        bridge              bridge              local
1543d4d4b945        host                host                local
d06a4fca4238        none                null                local
~~~

| 网络模式  | 简介                                                         |
| :-------- | :----------------------------------------------------------- |
| bridge    | 为每一个容器分配、设置 IP 等，并将容器连接到一个 ==docker0== 虚拟网桥，默认为该模式 |
| host      | 容器将不会虚拟出自己的网卡，配置自己的 IP 等。而是使用宿主机的 IP 和端口 |
| none      | 容器有独立 Network namespace，但没有进行任何网络设置，如分配 veth pair,网桥连接,IP等 |
| container | 新创建的容器不会创建自己的网卡和配置自己的 IP，而是和一个指定的容器共享 IP、端口范围 |



## 1. bridge 模式

可以理解为在物理服务器内部虚拟出一个 "隐形的交换机"，所有容器都插在上面

- 容器获得私有 IP（通常 `172.17.0.x`）；
- 容器间通信：数据包直接通过 docker0 网桥转发；
- 访问外网：数据包经过 docker0，再通过宿主机的 **NAT** 发出；
- 使用方式：`--net bridge` 或 `--network bridge`，**默认即此模式，参数可省略**；



**案例：**

启动一个 tomcat 容器，查看它的网络，并验证容器与宿主机、容器与外网的连通性

~~~bash
# 启动容器（默认就是 bridge 模式，可省略 --net bridge）
[root@localhost ~]# docker run -d -p 8080:8080 --name tomcat1 b8
0cca6ee909138d19b27136a32463d367e0a673f3ae2d29928f0d144531c383c8

[root@localhost ~]# docker ps
CONTAINER ID   IMAGE     COMMAND             CREATED         STATUS        PORTS   NAMES
0cca6ee90913   b8        "catalina.sh run"   2 seconds ago   Up 1 second   8080	   tomcat1

[root@localhost ~]# docker exec -it tomcat1 ip addr
1: lo: <LOOPBACK,UP,LOWER_UP> mtu ... state UNKNOWN group default qlen 1000
    link/loopback 00:00:00:00:00:00 brd 00:00:00:00:00:00
    inet 127.0.0.1/8 scope host lo
    ...
270: eth0@if271: <BROADCAST,MULTICAST,UP,LOWER_UP> ... state UP group default 
    link/ether 02:42:ac:11:00:02 brd ff:ff:ff:ff:ff:ff
    inet 172.17.0.2/16 brd 172.17.255.255 scope global eth0
~~~

容器内 `ip addr` 能看到：

- `lo` 回环接口
- `eth0`，IP 类似 `172.17.0.2/16`



在宿主机 `ip addr` 能看到一个类似 `vethxxxx` 的接口（这就是 veth pair 的宿主机端）

~~~bash
[root@localhost ~]# ip addr
1: lo: <LOOPBACK,UP,LOWER_UP> mtu ... state UNKNOWN group default qlen 1000
    link/loopback 00:00:00:00:00:00 brd 00:00:00:00:00:00
    inet 127.0.0.1/8 scope host lo
    ...
2: ens192: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu ... state UP group default qlen 1000
    link/ether 00:0c:29:cf:f9:8d brd ff:ff:ff:ff:ff:ff
    inet 192.168.2.168/24 brd 192.168.2.255 scope global noprefixroute ens192
    ...
3: docker0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu ... state UP group default 
    link/ether 02:42:b3:6d:1c:c8 brd ff:ff:ff:ff:ff:ff
    inet 172.17.0.1/16 brd 172.17.255.255 scope global docker0
    ...
27: veth1d2e47f@if270: <BROADCAST,MULTICAST,UP>  ... master docker0 state UP group default 
    link/ether 2e:ac:c4:10:a7:f0 brd ff:ff:ff:ff:ff:ff link-netnsid 0
    ...
~~~



可安装 `yum install -y bridge-utils` ，通过 ==brctl show== 命令查看网桥信息：

```bash
[root@localhost ~]# brctl show
bridge name     bridge id               STP enabled     interfaces     
docker0         8000.0242b36d1cc8       no              veth1d2e47f
```

~~~bash
[root@localhost ~]# docker inspect tomcat1
[
    {
        "Id": "0cca6ee909138d19b27136a32463d367e0a673f3ae2d29928f0d144531c383c8",
        "Created": "2026-11-19T09:59:17.467081069Z",
        "Path": "catalina.sh",
        "Args": [
            "run"
        ],
        "State": {
            "Status": "running",
            "Running": true,
            "Paused": false,
            "Restarting": false,
            "OOMKilled": false,
            "Dead": false,
            "Pid": 29388,
            "ExitCode": 0,
            "Error": "",
            "StartedAt": "2026-11-19T09:59:17.716683251Z",
            "FinishedAt": "0001-01-01T00:00:00Z"
        },
        "Image": "sha256:b8dfe9ade31661d865d11388245a3382365bxxx",
...

[root@localhost ~]# docker inspect tomcat1 -f "{{.NetworkSettings.Gateway}}"
172.17.0.1

[root@localhost ~]# docker inspect tomcat1 -f "{{.NetworkSettings.IPAddress}}"
172.17.0.2
~~~

在 `NetworkSettings` 中看到 IP `172.17.0.2`、Gateway `172.17.0.1`（即 docker0 的 IP）。



还可以通过 `docker network inspect bridge` 查看所有 ==bridge== 网络模式下的容器

在 `Containers` 节点中可以看到容器名称：

~~~bash
[root@localhost ~]# docker network inspect bridge
[
    {
        "Name": "bridge",
        "Id": "24d5e6af6b7b65a786e1cce71adc52b3c2f7209cdc0e0a0a2eae8b7402723203",
        ...
        "IPAM": {
            "Driver": "default",
            "Options": null,
            "Config": [
                {
                    "Subnet": "172.17.0.0/16",
                    "Gateway": "172.17.0.1"
                }
            ]
        },
		"ConfigOnly": false,
        "Containers": {
            "0cca6ee909138d19b27136a32463d367e0a673f3ae2d29928f0d144531c383c8": {
                "Name": "tomcat1",
                "EndpointID": "fe8b363a813806e0b2ee7f74a891f49e78a586a3cxxx",
                "MacAddress": "02:42:ac:11:00:02",
                "IPv4Address": "172.17.0.2/16",
                "IPv6Address": ""
            }
        },
		...
~~~



**底层原因**

- Docker 为 bbox1 **创建了独立 Network Namespace**（所以它有独立的 eth0 和 IP）；
- **创建了一对 veth pair**，一端改名 eth0 放进容器 namespace，另一端（vethxxxx）插在 docker0 网桥上；
- 容器访问外网：eth0 → veth pair → docker0 → 宿主机 **NAT** 发出；
- 外部无法直接通过 172.17.0.2 访问容器，必须 -p 做端口映射；



## 2. host 模式

- 使用方式：`--net host` 或 `--network host`；
- 容器 **直接使用宿主机 IP 与外界通信**，若宿主机 eth0 是公网 IP，容器也拥有该公网 IP；
- 容器内服务端口直接使用宿主机端口，**无需额外 NAT 转换**；
- 优点：外部主机与容器直接通信；缺点：**容器网络缺少隔离性**；
- 验证：容器内 `ip addr` 与宿主机 `ip addr` 返回的信息完全一致；

<img src="assets\3-2.png" width="60%" align="left">



**案例：**

用 host 模式启动容器，对比容器内与宿主机的网络信息

~~~bash
[root@localhost ~]# docker run -it --name tomcat2 --net host b8 ip addr
1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536 ... state UNKNOWN group default qlen 1000
    link/loopback 00:00:00:00:00:00 brd 00:00:00:00:00:00
    inet 127.0.0.1/8 scope host lo
	...
2: ens192: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 ... state UP group default qlen 1000
    link/ether 00:0c:29:cf:f9:8d brd ff:ff:ff:ff:ff:ff
    inet 192.168.2.168/24 brd 192.168.2.255 scope global noprefixroute ens192
    ...
3: docker0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu ... state UP group default 
    link/ether 02:42:b3:6d:1c:c8 brd ff:ff:ff:ff:ff:ff
    inet 172.17.0.1/16 brd 172.17.255.255 scope global docker0
    ...
27: veth1d2e47f@if270: <BROADCAST,MULTICAST,UP>  ... master docker0 state UP group default 
    link/ether 2e:ac:c4:10:a7:f0 brd ff:ff:ff:ff:ff:ff
    ...
~~~

两者返回的信息 **一模一样**（网卡、IP、路由表全部相同）。容器内能看到宿主机的 eth0、宿主机的所有 IP



**底层原因**

- host 模式 **不创建独立的 Network Namespace**，容器进程直接运行在宿主机的 network namespace 里；
- **不创建 veth pair**，不接入 docker0；
- 因此容器直接使用宿主机网卡和 IP，**端口也直接占用宿主机端口，无需 NAT**；
- 代价：**网络无隔离性** ——容器监听 80 端口，宿主机 80 端口就被占用了，且容器能看到宿主机所有网络；



**典型适用**

需要极致网络性能、或容器服务本就该以宿主机身份暴露的场景（如某些监控 agent、高性能网关）



## 3. none 模式

- 使用方式：`--net none` 或 `--network none`；
- **禁用网络功能，只有 lo 接口**（127.0.0.1 本地环回）；
- 不为容器创建任何网络环境，容器内只能使用 loopback 设备；
- 用途：为开发者提供极简网络基础，便于在此基础上做自定义网络定制开发；
- 验证：`docker network inspect none` 可在 Containers 节点看到容器；



**案例**

用 none 模式启动容器，查看网络

~~~bash
[root@localhost ~]# docker run -it --name tomcat3 --net none b8 ip addr
1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536 qdisc noqueue state UNKNOWN group default qlen 1000
    link/loopback 00:00:00:00:00:00 brd 00:00:00:00:00:00
    inet 127.0.0.1/8 scope host lo
       valid_lft forever preferred_lft forever
    inet6 ::1/128 scope host 
       valid_lft forever preferred_lft forever
~~~



容器内 **只有 lo 接口**（127.0.0.1），没有任何 eth0，没有 IP，无法访问外网，外部也无法访问它

`docker network inspect none` 在 `Containers` 节点能看到 tomcat3

~~~bash
[root@localhost ~]# docker stop tomca3

[root@localhost ~]# docker run -d --name tomcat3 --net none b8
b42edb6a0bb5dd814b3a270e60215110c69ef8d2da0758e7b24b4e6691034f66

[root@localhost ~]# docker network inspect none
[
    {
        "Name": "none",
        "Id": "1dc5c2a8717131e6ea26eddf25cb236364b99074d35c478c951d663992347022",
        "Created": "2026-01-28T15:53:13.443358628+08:00",
        "Scope": "local",
        "Driver": "null",
        "EnableIPv6": false,
        "IPAM": {
            "Driver": "default",
            "Options": null,
            "Config": null
        },
        "Internal": false,
        "Attachable": false,
        "Ingress": false,
        "ConfigFrom": {
            "Network": ""
        },
        "ConfigOnly": false,
        "Containers": {
            "b42edb6a0bb5dd814b3a270e60215110c69ef8d2da0758e7b24b4e6691034f66": {
                "Name": "tomcat3",
		...
~~~



**底层原因**

- Docker **创建了独立 Network Namespace**（所以有 lo）；
- 但 **不创建 veth pair**、不接入任何网桥、不分配 IP；
- 相当于 "虚拟主机建好了，但没拉网线"；



**典型适用**

需要完全自定义网络的场景——由开发者在此基础手工配置网络（如自己配 veth、路由、iptables）

或作为 纯计算/离线任务容器



## 4. container 模式

- 使用方式：`--net container:已运行的容器名称|ID` 或 `--network container:...`；
- 新容器 **共享指定容器的网络栈**，两个容器之间可用 localhost 高效快速通信；
- 新容器不创建自己的网卡、不配置自己的 IP，而是共享指定容器的 IP、端口范围；
- 除网络外，文件系统、进程列表等仍然隔离；
- **依赖关系**：若被共享的容器停止，共享容器就只剩 lo 接口；被共享容器重启后，共享容器也需重启才能重新获取网卡信息；

<Img src="assets\3-3.png" width="60%" align="left">

**Container 网络模式** 即：新创建的容器不会创建自己的网卡、配置自己的 IP，而是和一个指定的容器共享 IP、端口范围等。同样两个容器除了网络方面相同之外，其他的如文件系统、进程列表等还是隔离的



**案例**

基于已运行的 tomcat1 创建 container 模式容器 tomcat4，对比二者网络，并测试 tomcat1 停止后的影响

~~~bash
[root@localhost ~]# docker run -it --name tomcat4 --net container:tomcat1 b8 /bin/bash
root@d30e61c6e9e1:/usr/local/tomcat# ip addr
1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536 ... state UNKNOWN group default qlen 1000
    link/loopback 00:00:00:00:00:00 brd 00:00:00:00:00:00
    inet 127.0.0.1/8 scope host lo
276: eth0@if277: <BROADCAST,MULTICAST,UP,... mtu 1500 qdisc noqueue state UP group default 
    link/ether 02:42:ac:11:00:02 brd ff:ff:ff:ff:ff:ff
    inet 172.17.0.2/16 brd 172.17.255.255 scope global eth0

# 另开一个终端，将 tomcat1 停止后，再查看 tomcat4 的网络情况。发现仅剩下 lo 了
root@d30e61c6e9e1:/usr/local/tomcat# ip addr
1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536 ... state UNKNOWN group default qlen 1000
    link/loopback 00:00:00:00:00:00 brd 00:00:00:00:00:00
    inet 127.0.0.1/8 scope host lo
~~~

- tomcat4 的 `ip addr` 输出与 tomcat1 **完全一致**（相同的 eth0、相同的 IP `172.17.0.2`）；
- 宿主机 `ip addr` 中 **没有为 tomcat4 新增 veth**——Docker 只创建了一对 veth 给 tomcat1（最开始 bridge时）；
- 两个容器可以用 **localhost 直接互访**（因为共享网络栈，端口空间也共享）；
- 而当 stop tomcat1时，tomcat4 的 `ip addr` **只剩 lo**。重启 tomcat1 后，tomcat4 也需重启才能重新获取网卡；



**底层原因**

- tomcat4 **不创建自己的 Network Namespace**，而是 **共享 tomcat1 的 namespace**；

- **不创建新的 veth pair**，直接复用 tomcat1 那根 "网线"；

- 所以 tomcat1 一停，namespace 对应的 veth 被移除，tomcat4 就 "断网" 了（它俩共用同一根网线，网线是挂在 tomcat1 上的）；



**典型适用**

需要多个容器共享同一网络身份的场景，如 sidecar 模式（一个主容器 + 一个网络代理容器共享 localhost）



## 5. 四种模式的区别

理解了前面的 ==Docker组装网络流程== + ==四种模式的介绍==。这 四种模式 的区别就一目了然了：

**区别就在于"是否创建 namespace、是否创建 veth pair、是否接入网桥"**

| 模式          | Network Namespace      | VETH Pair              | 接入 docker0         | 结果                               |
| :------------ | :--------------------- | :--------------------- | :------------------- | :--------------------------------- |
| **bridge**    | 创建（独立）           | 创建一对               | 是                   | 独立 IP，经 NAT 访问外网           |
| **host**      | 不创建，共享宿主机的   | 不创建                 | 否                   | 直接用宿主机网卡、IP、端口，无隔离 |
| **none**      | 创建（独立）           | 不创建                 | 否                   | 只有 lo，无任何网络                |
| **container** | 不创建，共享目标容器的 | 不创建，复用目标容器的 | 否（目标容器已接入） | 与目标容器共享网卡、IP、端口       |



# 3、自定义网络

虽然 Docker 提供的默认网络使用比较简单，但是为了保证各容器中应用的安全性，==在实际开发中更推荐使用自定义的网络进行容器管理==，以及启用容器名称到 IP 地址的自动 DNS 解析（往下【4、容器间网络通信】会讲解）



可通过 `docker network create` 命令可以创建自定义网络模式，命令提示如下：

~~~bash
[root@localhost ~]# docker network --help
Usage:  docker network COMMAND
Manage networks
Commands:
  connect     Connect a container to a network
  create      Create a network
  disconnect  Disconnect a container from a network
  inspect     Display detailed information on one or more networks
  ls          List networks
  prune       Remove all unused networks
  rm          Remove one or more networks
Run 'docker network COMMAND --help' for more information on a command.

[root@localhost ~]# docker network create --help
Usage:  docker network create [OPTIONS] NETWORK
Create a network
Options:
      --attachable           Enable manual container attachment
      --aux-address map      Auxiliary IPv4 or IPv6 addresses used by Network driver
      --config-from string   The network from which to copy the configuration
      --config-only          Create a configuration only network
  -d, --driver string        Driver to manage the Network (default "bridge")
      --gateway strings      IPv4 or IPv6 Gateway for the master subnet
...
~~~



## 1. 创建网络

~~~bash
docker network create custom_network
~~~



**案例**

~~~bash
[root@localhost ~]# docker network create custom_network
4530f00c70e1b7d2aab310def63457ceafb8ec15e37933c7e274c4482a5c9654

[root@localhost ~]# docker network ls
NETWORK ID     NAME              DRIVER    SCOPE
24d5e6af6b7b   bridge            bridge    local
4530f00c70e1   custom_network    bridge    local
c3c996355f8f   host              host      local
1dc5c2a87171   none              null      local

[root@localhost ~]# docker run -di --name tomcat5 --net custom_network b8;
22182759df6a89fc713c6470b2ae6ce0da98ecb94e639d44bdd17aae9b1d292e

[root@localhost ~]# docker network inspect custom_network
[
    {
        "Name": "custom_network",
        "Id": "4530f00c70e1b7d2aab310def63457ceafb8ec15e37933c7e274c4482a5c9654",
        "Created": "2026-11-20T13:31:59.683572372+08:00",
        "Scope": "local",
        "Driver": "bridge",
        "EnableIPv6": false,
        "IPAM": {
            "Driver": "default",
            "Options": {},
            "Config": [
                {
                    "Subnet": "172.29.0.0/16",
                    "Gateway": "172.29.0.1"
                }
            ]
        },
        "Internal": false,
        "Attachable": false,
        "Ingress": false,
        "ConfigFrom": {
            "Network": ""
        },
        "ConfigOnly": false,
        "Containers": {
            "22182759df6a89fc713c6470b2ae6ce0da98ecb94e639d44bdd17aae9b1d292e": {
                "Name": "tomcat5",
                "EndpointID": "412939c64d6f9a326639ead1252e9b346ba590d330f71ed3e494ccxxx",
                "MacAddress": "02:42:ac:1d:00:02",
                "IPv4Address": "172.29.0.2/16",
                "IPv6Address": ""
            }
        },
        "Options": {},
        "Labels": {}
    }
]

[root@localhost ~]# docker inspect tomcat5 -f '{{json .NetworkSettings}}' |jq
{
  "Bridge": "",
  "SandboxID": "27094d6dda2864c4a115a61a243893a648902bc6964f4610fa184d6bec06492a",
  "SandboxKey": "/var/run/docker/netns/27094d6dda28",
  "Ports": {
    "8080/tcp": null
  },
  "HairpinMode": false,
  "LinkLocalIPv6Address": "",
  "LinkLocalIPv6PrefixLen": 0,
  "SecondaryIPAddresses": null,
  "SecondaryIPv6Addresses": null,
  "EndpointID": "",
  "Gateway": "",
  "GlobalIPv6Address": "",
  "GlobalIPv6PrefixLen": 0,
  "IPAddress": "",
  "IPPrefixLen": 0,
  "IPv6Gateway": "",
  "MacAddress": "",
  "Networks": {
    "custom_network": {
      "IPAMConfig": null,
      "Links": null,
      "Aliases": null,
      "MacAddress": "02:42:ac:1d:00:02",
      "NetworkID": "4530f00c70e1b7d2aab310def63457ceafb8ec15e37933c7e274c4482a5c9654",
      "EndpointID": "412939c64d6f9a326639ead1252e9b346ba590d330f71ed3e494ccbecaf5d165",
      "Gateway": "172.29.0.1",
      "IPAddress": "172.29.0.2",
      "IPPrefixLen": 16,
      "IPv6Gateway": "",
      "GlobalIPv6Address": "",
      "GlobalIPv6PrefixLen": 0,
      "DriverOpts": null,
      "DNSNames": [
        "tomcat5",
        "22182759df6a"
      ]
    }
  }
}
~~~

- `docker network create` 默认使用 `bridge` 驱动，可通过 `--driver` 指定其他模式；
- 创建后 `docker network ls` 可看到新网络；
- 用自定义网络创建容器：`docker run -di --name tomcat5 --net custom_network b8`；
- `docker network inspect custom_network` 可以看到 tomcat5 容器在此网络状态中运行；
- `docker inspect 容器名称|ID` 在 `NetworkSettings` 查看详细信息；
- `docker inspect -f '{{json .NetworkSettings}}' tomcat5 |jq` 可查看 容器中 NetworkSettings 的配置；



## 2. 连接网络

~~~bash
docker network connect 网络名称 容器名称

# 例如：docker network connect bridge tomcat5
~~~



**案例**

为容器连接新的网络模式，`docker inspect` 后会发现容器多了一个网络配置

~~~bash
[root@localhost ~]# docker network connect bridge tomcat5

[root@localhost ~]# docker inspect tomcat5 -f '{{json .NetworkSettings}}' |jq
{
  "Bridge": "",
  "SandboxID": "27094d6dda2864c4a115a61a243893a648902bc6964f4610fa184d6bec06492a",
  "SandboxKey": "/var/run/docker/netns/27094d6dda28",
  "Ports": {
    "8080/tcp": null
  },
  "HairpinMode": false,
  "LinkLocalIPv6Address": "",
  "LinkLocalIPv6PrefixLen": 0,
  "SecondaryIPAddresses": null,
  "SecondaryIPv6Addresses": null,
  "EndpointID": "416579cb99e58a550e705ab3cf1ae8b5002e2f119757de19a52d2ceb5745d7f6",
  "Gateway": "172.17.0.1",
  "GlobalIPv6Address": "",
  "GlobalIPv6PrefixLen": 0,
  "IPAddress": "172.17.0.3",
  "IPPrefixLen": 16,
  "IPv6Gateway": "",
  "MacAddress": "02:42:ac:11:00:03",
  "Networks": {
    "bridge": {
      "IPAMConfig": {},
      "Links": null,
      "Aliases": [],
      "MacAddress": "02:42:ac:11:00:03",
      "NetworkID": "24d5e6af6b7b65a786e1cce71adc52b3c2f7209cdc0e0a0a2eae8b7402723203",
      "EndpointID": "416579cb99e58a550e705ab3cf1ae8b5002e2f119757de19a52d2ceb5745d7f6",
      "Gateway": "172.17.0.1",
      "IPAddress": "172.17.0.3",
      "IPPrefixLen": 16,
      "IPv6Gateway": "",
      "GlobalIPv6Address": "",
      "GlobalIPv6PrefixLen": 0,
      "DriverOpts": {},
      "DNSNames": null
    },
    "custom_network": {
      "IPAMConfig": null,
      "Links": null,
      "Aliases": null,
      "MacAddress": "02:42:ac:1d:00:02",
      "NetworkID": "4530f00c70e1b7d2aab310def63457ceafb8ec15e37933c7e274c4482a5c9654",
      "EndpointID": "412939c64d6f9a326639ead1252e9b346ba590d330f71ed3e494ccbecaf5d165",
      "Gateway": "172.29.0.1",
      "IPAddress": "172.29.0.2",
      "IPPrefixLen": 16,
      "IPv6Gateway": "",
      "GlobalIPv6Address": "",
      "GlobalIPv6PrefixLen": 0,
      "DriverOpts": null,
      "DNSNames": [
        "tomcat5",
        "22182759df6a"
      ]
    }
  }
}
~~~



## 3. 断开网络

~~~bash
docker network disconnect 网络名称 容器名称

# 例如：docker network disconnect custom_network tomcat5
~~~



**案例**

断开后 `docker inspect` 发现只剩默认的 bridge

~~~bash
[root@localhost ~]# docker network disconnect custom_network tomcat5

[root@localhost ~]# docker inspect tomcat5 -f '{{json .NetworkSettings}}' |jq
{
  "Bridge": "",
  "SandboxID": "27094d6dda2864c4a115a61a243893a648902bc6964f4610fa184d6bec06492a",
  "SandboxKey": "/var/run/docker/netns/27094d6dda28",
  "Ports": {
    "8080/tcp": null
  },
  "HairpinMode": false,
  "LinkLocalIPv6Address": "",
  "LinkLocalIPv6PrefixLen": 0,
  "SecondaryIPAddresses": null,
  "SecondaryIPv6Addresses": null,
  "EndpointID": "416579cb99e58a550e705ab3cf1ae8b5002e2f119757de19a52d2ceb5745d7f6",
  "Gateway": "172.17.0.1",
  "GlobalIPv6Address": "",
  "GlobalIPv6PrefixLen": 0,
  "IPAddress": "172.17.0.3",
  "IPPrefixLen": 16,
  "IPv6Gateway": "",
  "MacAddress": "02:42:ac:11:00:03",
  "Networks": {
    "bridge": {
      "IPAMConfig": {},
      "Links": null,
      "Aliases": [],
      "MacAddress": "02:42:ac:11:00:03",
      "NetworkID": "24d5e6af6b7b65a786e1cce71adc52b3c2f7209cdc0e0a0a2eae8b7402723203",
      "EndpointID": "416579cb99e58a550e705ab3cf1ae8b5002e2f119757de19a52d2ceb5745d7f6",
      "Gateway": "172.17.0.1",
      "IPAddress": "172.17.0.3",
      "IPPrefixLen": 16,
      "IPv6Gateway": "",
      "GlobalIPv6Address": "",
      "GlobalIPv6PrefixLen": 0,
      "DriverOpts": {},
      "DNSNames": null
    }
  }
}
~~~



## 4. 移除网络

~~~bash
docker network rm 网络名称
~~~



**案例**

成功会返回网络名称。**注意：如果某个自定义网络下还有容器，该网络无法删除**

~~~bash
[root@localhost ~]# docker network rm custom_network
custom_network
~~~



# 4、容器间网络通信

前提原则：容器之间要互相通信，必须要有属于同一个网络的网卡



## 1. 默认 bridge 网络下的通信问题

创建两个默认 bridge 容器：

~~~bash
[root@localhost ~]# docker run -di --name bbox01 busybox
a37cd836378b33e68874a3d9236e9213205198f70c5f2746208df6049e0b6385

[root@localhost ~]# docker run -di --name bbox02 busybox
d9c9b9143c626b3c52c03123367be1a239eb4d7638c4364a490235b3f17c5faa

# 补充解释：
-di：后台运行且保持 STDIN 打开 → busybox 的 sh 不会退出，容器保持 Up；
-d：后台运行但关闭 STDIN → busybox 的 sh 读到 EOF 立即退出，容器变 Exited；

对本身就会常驻的服务进程（如 nginx、tomcat）来说，-d 和 -di 都能让容器保持运行，区别不明显；
但对 shell 这类依赖 STDIN 的进程（如 busybox），差异就是"活着"和"秒退"
~~~

~~~bash
[root@localhost ~]# docker network inspect bridge
[
    {
        "Name": "bridge",
        "Id": "24d5e6af6b7b65a786e1cce71adc52b3c2f7209cdc0e0a0a2eae8b7402723203",
        "Created": "2026-11-11T17:56:52.115783252+08:00",
        "Scope": "local",
        "Driver": "bridge",
        "EnableIPv6": false,
        "IPAM": {
            "Driver": "default",
            "Options": null,
            "Config": [
                {
                    "Subnet": "172.17.0.0/16",
                    "Gateway": "172.17.0.1"
                }
            ]
        },
        "Internal": false,
        "Attachable": false,
        "Ingress": false,
        "ConfigFrom": {
            "Network": ""
        },
        "ConfigOnly": false,
        "Containers": {
            "a37cd836378b33e68874a3d9236e9213205198f70c5f2746208df6049e0b6385": {
                "Name": "bbox01",
                "EndpointID": "10b56673be1341f62af170842265d0a44fb01786ff9d3a7601f7xxx",
                "MacAddress": "02:42:ac:11:00:02",
                "IPv4Address": "172.17.0.2/16",
                "IPv6Address": ""
            },
            "d9c9b9143c626b3c52c03123367be1a239eb4d7638c4364a490235b3f17c5faa": {
                "Name": "bbox02",
                "EndpointID": "08c193f5a87a68eed3bd38edf3839489f2bf0012b8c2268cd628xxx",
                "MacAddress": "02:42:ac:11:00:03",
                "IPv4Address": "172.17.0.3/16",
                "IPv6Address": ""
            }
        },
        "Options": {
            "com.docker.network.bridge.default_bridge": "true",
            "com.docker.network.bridge.enable_icc": "true",
            "com.docker.network.bridge.enable_ip_masquerade": "true",
            "com.docker.network.bridge.host_binding_ipv4": "0.0.0.0",
            "com.docker.network.bridge.name": "docker0",
            "com.docker.network.driver.mtu": "1500"
        },
        "Labels": {}
    }
]
~~~

~~~bash
[root@localhost ~]# docker exec -it bbox01 ping 172.17.0.3
PING 172.17.0.3 (172.17.0.3): 56 data bytes
64 bytes from 172.17.0.3: seq=0 ttl=64 time=0.130 ms
64 bytes from 172.17.0.3: seq=1 ttl=64 time=0.112 ms
^C
--- 172.17.0.3 ping statistics ---
2 packets transmitted, 2 packets received, 0% packet loss
round-trip min/avg/max = 0.112/0.121/0.130 ms

[root@localhost ~]# docker exec -it bbox02 ping 172.17.0.2
PING 172.17.0.2 (172.17.0.2): 56 data bytes
64 bytes from 172.17.0.2: seq=0 ttl=64 time=0.095 ms
64 bytes from 172.17.0.2: seq=1 ttl=64 time=0.115 ms
^C
--- 172.17.0.2 ping statistics ---
2 packets transmitted, 2 packets received, 0% packet loss
round-trip min/avg/max = 0.095/0.105/0.115 ms

[root@localhost ~]# docker exec -it bbox01 ping bbox02
ping: bad address 'bbox02'

[root@localhost ~]# docker exec -it bbox02 ping bbox01
ping: bad address 'bbox01'
~~~

- 通过 `docker network inspect bridge` 查看两容器 IP；
- 测试结果：**同属一个网络的两个容器可以通过 IP 互相通信**；
- 但问题在于：**IP 地址可能不固定**（容器重启等情况下会变化），一旦 IP 变化，所有依赖 IP 的通信配置都要改；
- 测试用 **容器名称** 通信：**不行**！！！



## 2. Docker 内嵌 DNS：用容器名通信

从 **Docker 1.10 版本**开始，docker daemon 实现了 **内嵌的 DNS server**，使容器可以直接通过容器名称通信



**使用方法**：创建容器时用 `--name` 为容器命名即可

**关键限制**：**Docker DNS 只能在 user-defined（自定义）网络中使用**，默认的 bridge 网络无法使用 DNS



## 3. 正确做法：自定义网络 + 容器名通信

~~~bash
[root@localhost ~]# docker network create custom_network
bcff1ef5c36b1a3bc9f104faf93d486f3ac07c1152a41a51f16963754c9173b9

[root@localhost ~]# docker run -di --name custom_bbox01 --net custom_network busybox
487ffd9bc8882f4380468ae7e8ffe8eb1f955b85a40ef76cd7810d068c2a5424

[root@localhost ~]# docker run -di --name custom_bbox02 --net custom_network busybox
5024ddea7c9c581dc094058cfc3d1aea924f404ac2a06ced6e5d40c9ab77e408
~~~

~~~bash
[root@localhost ~]# docker network inspect custom_network
[
    {
        "Name": "custom_network",
        "Id": "bcff1ef5c36b1a3bc9f104faf93d486f3ac07c1152a41a51f16963754c9173b9",
        "Created": "2026-11-20T14:28:37.051257342+08:00",
        "Scope": "local",
        "Driver": "bridge",
        "EnableIPv6": false,
        "IPAM": {
            "Driver": "default",
            "Options": {},
            "Config": [
                {
                    "Subnet": "172.30.0.0/16",
                    "Gateway": "172.30.0.1"
                }
            ]
        },
        "Internal": false,
        "Attachable": false,
        "Ingress": false,
        "ConfigFrom": {
            "Network": ""
        },
        "ConfigOnly": false,
        "Containers": {
            "487ffd9bc8882f4380468ae7e8ffe8eb1f955b85a40ef76cd7810d068c2a5424": {
                "Name": "custom_bbox01",
                "EndpointID": "a7b9e941a461a536e77048bef87b31db09d81d24ca5c060d9b6bxxx",
                "MacAddress": "02:42:ac:1e:00:02",
                "IPv4Address": "172.30.0.2/16",
                "IPv6Address": ""
            },
            "5024ddea7c9c581dc094058cfc3d1aea924f404ac2a06ced6e5d40c9ab77e408": {
                "Name": "custom_bbox02",
                "EndpointID": "d0a02e5465099f48478f222d42692a985486ba3e25fcde7341ad4dxxx",
                "MacAddress": "02:42:ac:1e:00:03",
                "IPv4Address": "172.30.0.3/16",
                "IPv6Address": ""
            }
        },
        "Options": {},
        "Labels": {}
    }
]
~~~

~~~bash
[root@localhost ~]# docker exec -it custom_bbox01 ping custom_bbox02
PING custom_bbox02 (172.30.0.3): 56 data bytes
64 bytes from 172.30.0.3: seq=0 ttl=64 time=0.095 ms
64 bytes from 172.30.0.3: seq=1 ttl=64 time=0.081 ms
^C
--- custom_bbox02 ping statistics ---
2 packets transmitted, 2 packets received, 0% packet loss
round-trip min/avg/max = 0.081/0.088/0.095 ms

[root@localhost ~]# docker exec -it custom_bbox02 ping custom_bbox01
PING custom_bbox01 (172.30.0.2): 56 data bytes
64 bytes from 172.30.0.2: seq=0 ttl=64 time=0.069 ms
64 bytes from 172.30.0.2: seq=1 ttl=64 time=0.109 ms
^C
--- custom_bbox01 ping statistics ---
2 packets transmitted, 2 packets received, 0% packet loss
round-trip min/avg/max = 0.069/0.089/0.109 ms
~~~

- 通过 `docker network inspect custom_network` 查看两容器 IP；
- 测试：**既可以用具体 IP 通信，也可以用容器名称通信**（DNS 解析生效）



**注意事项**

1. 默认 bridge 网络 **不支持 NDS**，容器名通信必须自定义网络；
2. `container` 模式有 **依赖关系**，被共享容器停止后共享容器网络会失效，需重启恢复；
3. 自定义网络下 **还有容器时无法删除** 该网络，需先移除或断开容器；



# 4、Docker 网络 与 iptables

Docker 本身 **不直接实现网络功能**，而是通过 **调用宿主机的 iptables**  来完成网络隔离、端口映射、容器互通等核心网络操作。可以把 iptables 理解为 Docker 网络的 “底层执行者”，Docker 是 “指挥者”



## 1. Docker 网络为什么依赖 iptables？

Linux 系统中，iptables 是内核态的防火墙工具，负责管理网络数据包的转发、过滤、修改。Docker 为了实现：

1. 容器之间的网络隔离（比如：不同容器网络的容器不能互通）；
2. 容器与宿主机 / 外网的通信；
3. 端口映射（如：`-p 8080:80`）；
4. 网络策略（如：禁止某个容器访问外网）；

会在宿主机的 iptables 中 **自动创建专属的链（Chain）和规则**，所有容器的网络流量都会经过这些规则处理



## 2. Docker 创建的 iptables 关键链

先回顾基础：==iptables 的表 与 链 核心逻辑==

iptables 有5个核心表（常用的是 `nat` 和 `filter`），每个表包含若干预设链，数据包会按固定流程穿过这些链：

- `nat` 表：负责 **地址转换（DNAT/SNAT）**，仅处理 “新建连接” 的第一个数据包；
- `filter` 表：负责 **流量过滤（允许 / 拒绝）**，处理所有数据包；



Docker 仅用到 `nat` 和 `filter` 表，且会在这两个表中创建专属链，避免和系统原有规则冲突

| 表 + 链                | 核心作用                    | 关键特点                                 |
| ---------------------- | --------------------------- | ---------------------------------------- |
| nat / DOCKER           | 地址转换（端口映射 / SNAT） | 仅处理新建连接，自动创建 / 清理          |
| filter / DOCKER        | 容器访问权限控制            | 处理转发流量，与 nat 链联动              |
| filter / ISOLATION-1/2 | 跨 Docker 网络隔离          | 默认拒绝跨网流量，自动更新               |
| filter / DOCKER-USER   | 用户自定义策略              | 优先级最高，不被 Docker 覆盖（唯一可改） |



### a. nat / DOCKER

核心作用：地址转换

- **重点**：端口映射 = DNAT，容器上网 = SNAT
- **难点**：仅处理 “新建连接首包”，后续包自动沿用规则

~~~bash
# 查看规则（端口映射/SNAT）
iptables -t nat -L DOCKER -n

# 示例规则解读：8080端口转发到容器172.17.0.2:80
DNAT tcp -- 0.0.0.0/0 0.0.0.0/0 tcp dpt:8080 to:172.17.0.2:80
~~~



### b. filter / DOCKER 链

核心作用：容器访问权限控制

**重点**：有端口映射（nat）必然有对应放行规则（filter），否则流量会被拦截

**难点**：只管控 “转发流量”，宿主机直接访问容器走 INPUT 链，不走此链

~~~bash
# 1. 查看filter/DOCKER规则
iptables -t filter -L DOCKER -n

# 2. 示例规则解读（对应8080:80端口映射的放行规则）
ACCEPT tcp -- 0.0.0.0/0 172.17.0.2 tcp dpt:80
# 含义：允许所有来源访问容器172.17.0.2的80端口（配合nat的DNAT规则生效）
~~~



### c. filter / ISOLATION-1/2

核心作用：网络隔离核心

- **重点**：不同 Docker 网络默认不通，同网默认通
- **难点**：隔离分两步（STAGE1 识别网络→STAGE2 执行 DROP）

```bash
# 查看隔离规则
iptables -t filter -L DOCKER-ISOLATION-STAGE-2 -n

# 示例规则：拒绝172.17.0.0/16访问172.18.0.0/16
DROP all -- 172.17.0.0/16 172.18.0.0/16
```



### d. filter / DOCKER-USER（重点）

核心作用：用户自定义策略

- **重点**：所有自定义规则必须加这里，否则会被 Docker 覆盖
- **难点**：规则优先级（-I 插入头部，先执行）

~~~bash
# 1. 禁止所有容器访问外网
iptables -I DOCKER-USER -s 172.17.0.0/16 -j DROP

# 2. 仅允许192.168.2.200访问容器8080
iptables -I DOCKER-USER -p tcp --dport 8080 -s 192.168.2.200 -j ACCEPT
iptables -I DOCKER-USER -p tcp --dport 8080 -j DROP

# 3. 查看自定义规则
iptables -t filter -L DOCKER-USER -n --line-numbers

# 4. 删除规则（数字为规则序号）
iptables -D DOCKER-USER 1
~~~



## 3. Docker 绕过防火墙的原理与修复

即：配置 iptables 的 DOCKER-USER 链

> ps：下文内容在 iptables 章节也有讲述



在 Ubuntu 系统中，通常习惯使用 `ufw`（Uncomplicated Firewall）来管理网络安全

然而，当运行一个 Docker 容器并映射宿主机端口（例如 `-p 8080:80`）时，你会发现：**即使 ufw 明确禁用了 8080 端口，外部公网依然能直接访问该端口**（同理，firewalld 也是一样）

无论是 Ubuntu 的 **ufw** 还是 CentOS 的 **firewalld**，在 Docker 面前似乎都成了 “摆设”



简单来说，是因为 **Docker 直接接管了系统的 iptables 规则**，而它的优先级比 ufw 或 firewalld 高！！！

1. **优先级差异**：ufw 和 firewalld 只是前端工具，它们最终都会把规则写入内核的 `iptables`；
2. **规则链位置**：Docker 会在 **PREROUTING** 阶段创建自己的规则链（DOCKER 链）。当一个数据包进入网卡时，它会先进入 Docker 的规则链进行处理；
3. **NAT 转发**：当你使用 `-p 8080:80` 时，Docker 会在 `iptables` 中添加一条允许转发的规则。因为这条规则在 ufw 定义的过滤规则之前就被触发了，所以数据包直接绕过了防火墙的拦截，通过 NAT 进入了容器；

==总结：UFW 和 Firewalld 的默认规则通常只重点防御 **INPUT 链**，而对 **FORWARD 链** 的控制力相对较弱。Docker 为了确保转发成功，会在 **FORWARD 链** 的最前面插入自己的规则（包括跳转到 DOCKER-USER）==



**解决方案：使用 DOCKER-USER 链**

为了在不破坏 Docker 网络功能的前提下修复此问题，不能简单地禁用 Docker 的 `iptables` 管理功能（那会导致容器无法上网）。正确的做法是利用 Docker 预留的 **DOCKER-USER** 链

`DOCKER-USER` 链是 Docker 官方专门提供给用户自定义规则的 “安全闸口”

所有进入容器的流量在被 Docker 转发之前，都会 **强制通过** 这个链。举例如下：

```bash
# 编辑 iptables 的 DOCKER-USER 链如下：

iptables -F DOCKER-USER									# 清空当前自定义规则
iptables -A DOCKER-USER -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT # 保证回程
iptables -I DOCKER-USER -s 172.16.0.0/12 -j ACCEPT		# 保证 Docker 内部互访

# 单独放行某个/多个特定端口（该端口是docker内部的端口，而不是宿主机的端口）
iptables -I DOCKER-USER -p tcp -s 10.0.80.0/24 --dport 9090 -j ACCEPT	 # 允许白名单
iptables -I DOCKER-USER -p tcp -s 10.0.80.0/24 -m multiport --dports 9090,3000 -j ACCEPT 
iptables -A DOCKER-USER -m conntrack --ctstate NEW -j DROP # 拒绝其他所有外部主动发起的连接
```

```bash
# 持久化（以上的设置只是临时的，重启服务器就会失效。执行如下命令即可）

# ubuntu：
apt-get update && apt-get install iptables-persistent -y
netfilter-persistent save

# centos：
yum install iptables-services -y
service iptables save
```