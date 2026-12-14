# Linux 网络

# iptables

一个数据包流量的流向是从 硬件（网卡） -> Linux内核空间 -> 用户空间（网络应用）

<img src="assets\02-1.png">



而要进行流量过滤，需要在 Linux内核里进行过滤处理（即：防火墙）

Linux内核有一个 **netfilter 框架**，流量进来就会触发 netfilter 机制从而进行流量过滤

而直接操作 netfilter 是有难度的，好在有一个叫 **iptables** 的工具可以使用

==简单理解：iptables 相当于 netfilter 的接口，只需要使用 iptables 命令即可执行 netfilter 的复杂流量过滤逻辑==



# 1、四表五链

iptables 的四个表：**iptable_filter，iptable_mangle，iptable_nat，iptable_raw**，==默认表是 **filter**==

iptables 的五个链：**INPUT、OUTPUT、FORWARD、PREROUTING、POSTROUTING**，==常用 **INPUT、OUTPUT**==



规则表的作用：容纳各种规则链。规则链的作用：容纳各种防火墙规则

**总结：表里有链，链里有规则（iptables -> 表 -> 链 -> 规则）**。且每个表里的链不同！！！

<img src="assets\02-2.png">



## 1. 四表（table）

- **raw表**：确定是否对该数据包进行状态跟踪

  【包含两个规则链，OUTPUT、 PREROUTING】

- **mangle表**：修改数据包内容，用来做流量整形的，给数据包设置标记

  【包含五个规则链，INPUT、 OUTPUT、FORWARD、 PREROUTING、 POSTROUTING】

- **nat表**：==负责网络地址转换==，用来修改数据包中的源、目标IP地址或端口、甚至可以负载均衡

  【包含三个规则链，OUTPUT、PREROUTING、 POSTROUTING】

- **filter表**：==负责过滤数据包==，确定是否放行该数据包（过滤）

  【包含三个规则链，INPUT、 FORWARD、OUTPUT】



在 iptables 的四个规则表中，用的最多就是 **nat表** 和 **filter表** 。==而 **filter表** 更加常用！！！==

<img src="assets\02-3.png">



## 2. 五链（chain）

- **INPUT**：处理入站数据包，匹配目标IP为本机的数据包；

- **OUTPUT**：处理出站数据包，一般不在此链上做配置；

- **FORWARD**：处理转发数据包，匹配流经本机的数据包；

- **PREROUTING**：在进行路由选择前处理数据包，==用来修改目的地址，用来做 DNAT（**目的地址转换**）==。相当于把内网服务器的IP和 端口 映射到路由器的外网IP 和 端口上；

- **POSTROUTING**：在进行路由选择后处理数据包，==用来修改源地址，用来做 SNAT（**源地址转换**）==。相当于内网通过路由器NAT转换功能实现内网主机通过一个 公网IP 地址上网；



<img src="assets\02-4.png">

1、当数据包一抵达到系统时，就由 **PREROUTING链** 负责；

2、数据包的目标是本机的话，就由 **INPUT链** 负责； 

3、数据包如果从本机出去的话，就由 **OUTPUT链** 负责；

4、数据包如果不是要到本机，只是经过本机路由，就由 **FORWARD链** 负责；

5、数据包如果要离开本机或者路由后，还有个 **POSTROUTING链** 负责；



# 2、filter表

==负责过滤数据包==，确定是否放行该数据包（过滤）

filter表 包含 **INPUT**、**OUTPUT**、 **FORWARD** 这三个链

- **INPUT**：处理入站数据包，匹配目标IP为本机的数据包；
- **OUTPUT**：处理出站数据包，一般不在此链上做配置；
- **FORWARD**：处理转发数据包，匹配流经本机的数据包；

<img src="assets\02-5.png">



以 **INPUT链** 举例：

~~~bash
# 1、查看filter表链路规则
iptables --table filter --list			# iptables默认配置的就是filter（可忽略）
iptables -L								# 缩写
Chain INPUT (policy ACCEPT)
target     prot opt source               destination

Chain FORWARD (policy ACCEPT)
target     prot opt source               destination

Chain OUTPUT (policy ACCEPT)
target     prot opt source               destination
~~~

~~~bash
# 2、拒绝来自特定 IP 地址的所有入站流量
iptables \
--table filter \
--append INPUT \
--source 192.168.2.100 \
--jump REJECT
# --append INPUT：表示向INPUT链添加一条规则，INPUT链负责处理目的地是本机的数据包（即所有“进门”的流量）
# --source ip：表示指定源IP地址（只有来自 192.168.2.100 这个特定设备的数据包才会触发这条规则）
# --jump REJECT：表示执行“拒绝”动作（拦下数据包，并向源地址发送一个“目标不可达”的通知）
# 缩写：【iptables -A INPUT -s 192.168.2.100 -j REJECT】
~~~

~~~bash
# 3、继续查看filter表链路规则
iptables --table filter --list
Chain INPUT (policy ACCEPT)
target     prot opt source               destination         
REJECT     0    --  192.168.2.100        0.0.0.0/0      reject-with icmp-port-unreachable

Chain FORWARD (policy ACCEPT)
target     prot opt source               destination         

Chain OUTPUT (policy ACCEPT)
target     prot opt source               destination 

# 4、尝试用另2.100服务器 ping 本机2.90
[root@localhost ~]# ping 192.168.2.90
PING 192.168.2.90 (192.168.2.90) 56(84) bytes of data.
From 192.168.2.90 icmp_seq=1 Destination Port Unreachable
From 192.168.2.90 icmp_seq=2 Destination Port Unreachable
From 192.168.2.90 icmp_seq=3 Destination Port Unreachable
From 192.168.2.90 icmp_seq=4 Destination Port Unreachable
^C
--- 192.168.2.90 ping statistics ---
4 packets transmitted, 0 received, +4 errors, 100% packet loss, time 2999ms
# 当 192.168.2.100 发来数据包时，你的本机服务器不仅会拒绝它，还会回寄一个 ICMP 报文，告诉对方：“抱歉，你访问的这个端口在我这儿不可达。发送方会立即知道请求失败了
~~~

~~~bash
# 5、拒绝来自特定 IP 地址的所有入站流量
iptables \
--table filter \
--append INPUT \
--source 192.168.2.100 \
--jump DROP
# --jump DROP：表示直接丢弃，不理会（可对比REJECT的返回情况）
# 缩写：【iptables -A INPUT -s 192.168.2.100 -j DROP】
~~~

~~~bash
# 6、继续查看filter表链路规则，并返回序号
iptables --table filter --list --line-numbers
Chain INPUT (policy ACCEPT)
num  target     prot opt source               destination         
1    REJECT     all  --  192.168.2.100        anywhere  reject-with icmp-port-unreachable
2    DROP       all  --  192.168.2.100        anywhere            

Chain FORWARD (policy ACCEPT)
num  target     prot opt source               destination         

Chain OUTPUT (policy ACCEPT)
num  target     prot opt source               destination

# 7、删除filter表链路规则中的第一条规则（注意看序号，别删错）
# iptables规则是自上而下的，所以会优先匹配到最前面的规则。因此要想DROP规则生效，需删除前面的REJECT规则
iptables --table filter --delete INPUT 1
iptables -D INPUT 1						# 缩写

# 8、继续尝试用2.100服务器 ping 本机2.90
[root@localhost ~]# ping 192.168.2.90
PING 192.168.2.90 (192.168.2.90) 56(84) bytes of data.
^C
--- 192.168.2.90 ping statistics ---
7 packets transmitted, 0 received, 100% packet loss, time 6000ms
# 当 192.168.2.100 发来数据包时，你的本机服务器直接把包扔进垃圾桶，不予理睬，不回任何话。2.100傻傻地等，直到超时，显示 Request timeout
~~~



# 3、nat表

==负责网络地址转换==，用来修改数据包中的源、目标IP地址或端口、甚至可以负载均衡

nat表 包含 **PREROUTING**、**OUTPUT**、**POSTROUTING** 这三个链

- **OUTPUT**：处理出站数据包，一般不在此链上做配置；

- **PREROUTING**：在进行路由选择前处理数据包，==用来修改目的地址，用来做 DNAT（**目的地址转换**）==。相当于把内网服务器的IP和 端口 映射到路由器的外网IP 和 端口上；
- **POSTROUTING**：在进行路由选择后处理数据包，==用来修改源地址，用来做 SNAT（**源地址转换**）==。相当于内网通过路由器NAT转换功能实现内网主机通过一个 公网IP 地址上网；

<img src="assets\02-6.png">



以 **PREROUTING、POSTROUTING链** 举例：

1、在 2.101 服务器上开启 nginx 服务

~~~bash
docker run -d -p 7788:80 --name nginx docker.1ms.run/library/nginx:1.28
~~~

<img src="assets\02-7.png">



2、在 2.90 服务器的 nat表 为访问的数据链路配置 地址转换

~~~bash
# 开启内核转发
echo 1 > /proc/sys/net/ipv4/ip_forward

iptables -t nat -A PREROUTING -p tcp --dport 7799 -j DNAT --to 192.168.2.101:7788
iptables -t nat -A POSTROUTING -p tcp -d 192.168.2.101 --dport 7788 -j SNAT --to 192.168.2.90

# 第一条：在进行路由选择前处理数据包，DNAT（改目的地）
# 寻找目的地端口是 7799 的 TCP 数据包。把包的目标地址从 2.90 强行改成 192.168.2.101:7788

# 第二条：在进行路由选择后处理数据包，SNAT（改源地址）
# 寻找发往 2.101:7788 的数据包。把包的源 IP 改成 192.168.2.90
~~~

<img src="assets\02-8.png">



# 4、raw表 & mangle表

**raw表**：确定是否对该数据包进行状态跟踪

**mangle表**：修改数据包内容，用来做流量整形的，给数据包设置标记

raw表 包含 **PREROUTING**、**OUTPUT** 这两个链

mangle表 包含 **PREROUTING**、**INPUT**、**FORWARD**、**OUTPUT**、**POSTROUTING** 这五个链

<img src="assets\02-9.png">

pass（有机会再研究）



# 5、iptables 配置



## 1. 基本语法

```bash
iptables [-t 表名] 管理选项 [链名] [匹配条件] [-j 控制类型]
```

- **表名、链名**：指定 `iptables` 命令所操作的 表 和 链，未指定表名时将默认使用 `filter` 表；
- **管理选项**：表示 `iptables` 规则的操作方式，比如：插入、增加、删除、查看 等；
- **匹配条件**：指定要处理的数据包的特征，不符合指定条件的数据包不处理；
- **控制类型**：指数据包的处理方式，比如：`允许accept`、`拒绝reject`、`丢弃drop`、`日志LOG` 等；



**管理选项（Commands）**

对规则执行的操作（增删改查）

| **选项** | **描述**                                  | **示例**             |
| -------- | ----------------------------------------- | -------------------- |
| **-A**   | 在指定链的 **末尾** 追加一条规则          | `-A INPUT ...`       |
| **-I**   | 在指定链的 **开头**（或指定序号）插入规则 | `-I INPUT 1 ...`     |
| **-D**   | **删除 **规则（按内容或按序号）           | `-D INPUT 2`         |
| **-R**   | **替换** 现有规则                         | `-R FORWARD 1 ...`   |
| **-L**   | **查看** 规则列表                         | `-L -n -v` 或 `-nvL` |
| **-F**   | **清除**（Flush）指定链或所有链的规则     | `-F INPUT`           |
| **-P**   | 设置链的 **默认策略**（Policy）           | `-P INPUT DROP`      |

常在 查看规则列表 **-L**  中搭配使用：

- -n ∶ 使用数字形式（–numeric）显示输出结果，如显示 IP 地址而不是主机名
- -v ∶ 显示详细信息，包括每条规则的匹配包数量和匹配字节数
- –line-numbers∶ 查看规则时，显示规则的序号



**匹配条件（Parameters）**

什么样的包会被规则抓住

| **选项**    | **描述**                                            | **示例**               |
| ----------- | --------------------------------------------------- | ---------------------- |
| **-p**      | 指定协议（tcp, udp, icmp, all）                     | `-p tcp`               |
| **-s**      | 指定源 IP 地址（Source）                            | `-s 192.168.1.100`     |
| **-d**      | 指定目标 IP 地址（Destination）                     | `-d 192.168.2.101`     |
| **--sport** | 指定源端口（需配合 `-p` 使用）                      | `--sport 80`           |
| **--dport** | 指定目标端口（需配合 `-p` 使用）                    | `--dport 7799`         |
| **-i**      | 指定 **入站** 网卡（Interface in）                  | `-i eth0`              |
| **-o**      | 指定 **出站** 网卡（Interface out）                 | `-o eth1`              |
| **-m**      | 使用 **扩展模块**（如 conntrack, state, multiport） | `-m state --state NEW` |

常在 添加多个目标端口中配合 **-m** 扩展模块使用：

- iptables -A INPUT -p tcp -m multiport --dport 80,22,21,20,53 -j ACCEPT



**控制类型（Targets）**

匹配成功的包该怎么处理

| **类型**       | **动作描述**                                            |
| -------------- | ------------------------------------------------------- |
| **ACCEPT**     | **允许** 数据包通过                                     |
| **DROP**       | **直接丢弃** 数据包，不给源端任何回应                   |
| **REJECT**     | **拒绝** 数据包，并给源端发送错误信息（如回绝 ICMP 包） |
| **LOG**        | 在内核日志中 **记录** 包信息，随后继续匹配下一条规则    |
| **DNAT**       | **目标地址转换**（常用于外网访问内网）                  |
| **SNAT**       | **源地址转换**（常用于内网访问外网）                    |
| **MASQUERADE** | **伪装**（特殊的 SNAT，用于拨号或动态 IP 环境）         |



## 2. 基本命令

一般配置 **filter 表（INPUT、OUTPUT链）**居多

记住 `iptables` 是 **自上而下** 匹配的，如果数据包符合第一条（网段），直接通过，不再看后面的



1、查看表链路规则

~~~bash
iptables --table filter --list
iptables -L
iptables -nL INPUT					# -n：禁用反向域名解析，显示具体的IP和端口
iptables -nL OUTPUT
iptables -nvL --line-numbers		# --line-numbers：显示行号（删除时必查）
~~~



2、开放入站端口（INPUT）

~~~bash
# 允许外部访问本机的 80 (HTTP) 和 443 (HTTPS) 端口
iptables -A INPUT -p tcp --dport 80 -j ACCEPT
iptables -A INPUT -p tcp --dport 443 -j ACCEPT
iptables -A INPUT -p tcp -m multiport --dports 80,443 -j ACCEPT		# 允许多个特定端口

# 仅允许特定 网段/IP 访问本机的 22 (SSH) 端口
iptables -A INPUT -s 192.168.2.0/24 -p tcp --dport 22 -j ACCEPT
iptables -A INPUT -s 192.168.2.2 -p tcp --dport 22 -j ACCEPT

# 如果想允许整个网段，但唯独拒绝其中的某一台机器（拒绝规则必须排在允许规则前面）
iptables -I INPUT -s 192.168.2.5 -p tcp --dport 22 -j DROP
iptables -A INPUT -s 192.168.2.0/24 -p tcp --dport 22 -j ACCEPT
~~~



3、开放出站端口（OUTPUT）

通常只在 INPUT 链做严格限制，==而 OUTPUT 保持默认允许所有出站==

~~~bash
# 允许本机访问外部的 DNS (53 端口)
iptables -A OUTPUT -p udp --dport 53 -j ACCEPT

# 允许本机通过 80 端口从外部下载数据
iptables -A OUTPUT -p tcp --dport 80 -j ACCEPT
~~~



4、清空所有 iptables 规则

~~~bash
iptables --flush
iptables -F							# 缩写
~~~



5、永久生效

~~~bash
# Ubuntu (Debian系)
sudo apt-get install iptables-persistent -y
sudo netfilter-persistent save						# 保存配置
sudo netfilter-persistent reload					# 重载配置

# CentOS (RedHat系)
yum install iptables-services -y
service iptables save
~~~



# 6、iptables 与 路由表 的区别

路由表负责 “指路”（去哪儿），而 iptables 负责 “安检”（能不能去、改不改属性）



**路由表**：

- 决定数据包的 **下一跳（Next Hop）**。它查看目标 IP 地址，查表确定是从 `eth0` 出去还是发往本地回环；
- 它是基础。如果没有路由，数据包就会因为 “网络不可达” 直接丢弃，iptables 甚至可能还没来得及处理；

**iptables**：

- 负责 **过滤（Filter）**、**地址转换（NAT）和 修改（Mangle）**。它根据你设定的规则，决定是 `ACCEPT`（放行）、`DROP`（丢弃）还是 `REJECT`（拒绝）；
- 它是策略。它可以在路由选择之前或之后，修改数据包的地址（DNAT/SNAT）或者拦截违规包；



# 7、iptables、UFW、Firewalld

关于防火墙，前面 iptables 已经介绍清楚了。==iptables 是 Linux内核 netfilter 框架的命令工具==

配置防火墙，其实就是对 iptables 进行修改配置



## 1. 三者的关系

- **iptables**：Linux 内核防火墙的 **底层规则工具**（真正干活的）
- **ufw**：Ubuntu/Debian 默认的 **iptables 前端 / 简化包装器**
- **firewalld**：CentOS/RHEL 默认的 **iptables/nftables 前端**

==ufw / firewalld 底层都是调用 iptables（或 nftables）生成规则==



## 2. UFW、Firewalld 默认使用方式

UFW：

~~~bash
# 1、开/关服务
sudo ufw enable
sudo ufw status
sudo ufw status verbose				# 详细状态
sudo ufw disable
sudo ufw reset						# 重置

# 2、添加/删除操作
sudo ufw allow 22					# 允许特定端口入站（默认会对外开放该端口，不安全）
sudo ufw allow 8080:8090/tcp		# 允许特定端口范围入站
sudo ufw allow from 192.168.2.0/24 to any port 22 proto tcp
sudo ufw deny 3306					# 拒绝特定端口入站
sudo ufw delete allow 22			# 删除已添加的规则

# 3、删除特定规则
sudo ufw status numbered
sudo ufw delete [num]

# 4、刷新/查询配置
sudo ufw reload
sudo ufw status
~~~



Firewalld：

~~~bash
# 1、开/关服务
systemctl enable firewalld
systemctl start firewalld
systemctl status firewalld
systemctl stop firewalld
systemctl disable firewalld

# 2、添加规则（以8000端口举例）
# 方案一（给全网开放端口。内网这样配置相对安全，但是在公网的话就直接暴漏了）：
firewall-cmd --permanent --add-port=8000/tcp

# 方案二（给指定网段开放端。更安全可靠）：
firewall-cmd --permanent --add-rich-rule='rule family="ipv4" source address="192.168.2.0/24" port port="8000" protocol="tcp" accept'

# 3、删除规则（add改为remove即可）
firewall-cmd --permanent --remove-port=8000/tcp
firewall-cmd --permanent --remove-rich-rule='rule family="ipv4" source address="192.168.2.0/24" port port="8000" protocol="tcp" accept'

# 4、刷新/查询配置
firewall-cmd --reload
firewall-cmd --list-ports
firewall-cmd --list-all
~~~



**使用场景模拟**

场景：访问传统方式安装的应用（如：GitLab）

GitLab 服务器的防火墙需要开放其 web 端口（如：8000）。操作如下：

~~~bash
# CentOS:
# 方案一（给全网开放端口。内网这样配置相对安全，但是在公网的话就直接暴漏了）：
sudo firewall-cmd --permanent --add-port=8000/tcp

# 方案二（给指定网段开放端。更安全可靠）：
sudo firewall-cmd --permanent --add-rich-rule='rule family="ipv4" source address="192.168.2.0/24" port port="8000" protocol="tcp" accept'

# Ubuntu：
# 方案一（给全网开放端口。内网这样配置相对安全，但是在公网的话就直接暴漏了）：
sudo ufw allow 8000/tcp

# 方案二（给指定网段开放端。更安全可靠）：
sudo ufw allow from 192.168.2.0/24 to any port 8000 proto tcp
~~~



## 3. Docker 绕过防火墙的原理与修复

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

~~~bash
#!/bin/bash

# 》宿主机
# 允许本地回环；允许已经建立的、处于对话状态的连接通过
iptables -F INPUT
iptables -A INPUT -i lo -j ACCEPT
iptables -A INPUT -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT

# ssh
iptables -A INPUT -p tcp --dport 22 -s 192.168.2.0/24 -j ACCEPT
iptables -A INPUT -p tcp --dport 22 -s 10.0.80.0/24 -j ACCEPT
iptables -P INPUT DROP

# 》docker
# 允许本地回环；允许已经建立的、处于对话状态的连接通过
iptables -F DOCKER-USER 2>/dev/null
iptables -A DOCKER-USER -i lo -j ACCEPT
iptables -A DOCKER-USER -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT

# 允许容器内部通信
iptables -A DOCKER-USER -s 172.16.0.0/12 -j ACCEPT

# 允许特定IP访问特定端口
iptables -A DOCKER-USER -p tcp --dport 80 -s 1.2.3.4,5.6.7.8 -j ACCEPT
iptables -A DOCKER-USER -p tcp --dport 80 -s 192.168.2.0/24 -j ACCEPT
iptables -A DOCKER-USER -p tcp --dport 80 -s 10.0.80.0/24 -j ACCEPT

# 拒绝所有对 Docker 容器的“新入站连接”
iptables -A DOCKER-USER -m conntrack --ctstate NEW -j DROP
~~~



关于持久化（以上的设置只是临时的，重启服务器就会失效。需要将其写入到Systemd 服务中，开机自启）

> 而且前提是 Ubuntu 关闭 ufw 防火墙、Centos关 闭 firewalld 防火墙。全权由 iptables 来控制防火墙策略

~~~
# Linux通用设置
sudo vim /etc/systemd/system/custom-firewall.service

[Unit]
Description=Custom Pure IPTables Firewall Rules
# 必须在网络就绪、且 Docker 彻底启动之后才准执行脚本
After=network-online.target docker.service
Wants=network-online.target
Requires=docker.service

[Service]
Type=oneshot
ExecStart=/usr/local/iptables.sh
# 告诉系统执行完就代表成功，不需要常驻后台
RemainAfterExit=yes

[Install]
# 挂载在多用户系统完全就绪的最终序列里
WantedBy=multi-user.target
~~~

~~~
sudo systemctl daemon-reload
sudo systemctl enable custom-firewall.service
sudo systemctl start custom-firewall.service
~~~

~~~bash
# 查看已配置的 DOCKER-USER、INPUT 链策略
iptables -nvL DOCKER-USER
iptables -nvL INPUT
~~~



# 8、什么场景需要用 iptables

**1. 追求极致掌控力**

当你不想用 ufw 或者 firewalld 来管理你的服务器防火墙，可以转用 iptables 更加高效、实用

~~~bash
# 初始化iptables
sudo iptables -A INPUT -i lo -j ACCEPT				# 允许本地回环接口的流量
sudo iptables -A INPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
sudo iptables -A INPUT -s 10.0.80.0/24 -p tcp --dport 22 -j ACCEPT
sudo iptables -A INPUT -s 192.168.2.0/24 -p tcp --dport 22 -j ACCEPT
sudo iptables -A INPUT -s 192.168.2.0/24 -p icmp -j ACCEPT
sudo iptables -P INPUT DROP

# 解释第二条规则（即：允许回程包。重要！！！）：
# -m conntrack：加载conntrack（连接跟踪）模块。Linux内核会在内存中维护一张表，记录每条正进行的网络对话
# --ctstate：根据数据包在连接跟踪表中的状态进行匹配
# ESTABLISHED（已建立）：匹配那些已经完成双向握手的流量
# RELATED（相关联）：匹配那些虽然是新发起的，但与已有连接相关的流量

# 查看iptables列表信息
sudo iptables -nvL
~~~

~~~bash
# 开放指定应用端口（比如：80/443） 根据需要自行添加（要用 -I 插入到如上 INPUT DROP 前面）
sudo iptables -I INPUT -p tcp --dport 80 -j ACCEPT
sudo iptables -I INPUT -p tcp --dport 443 -j ACCEPT
~~~



**2. 精确权限管控**

比如：Gitlab 服务器放行了特定的 9100、9168、8082 端口，只为 Prometheus（2.101）可以监控到所需指标

GitLab 服务器可以放行如下：

~~~bash
# 仅允许 101 这台机器采集指标
sudo iptables -A INPUT -p tcp -s 192.168.2.101 --dport 9100 -j ACCEPT
sudo iptables -A INPUT -p tcp -s 192.168.2.101 --dport 9168 -j ACCEPT
sudo iptables -A INPUT -p tcp -s 192.168.2.101 --dport 8082 -j ACCEPT

# 拦截其他所有人
sudo iptables -A INPUT -p tcp --dport 9100 -j DROP
sudo iptables -A INPUT -p tcp --dport 9168 -j DROP
sudo iptables -A INPUT -p tcp --dport 8082 -j DROP
~~~



**3. 解决 DOCKER-USER 链**

也就是前面 第7节的第3小节提及的 **Docker 绕过防火墙的原理与修复**

~~~bash
# 编辑 iptables 的 DOCKER-USER 链如下，可参考如下配置：

iptables -F DOCKER-USER
iptables -A DOCKER-USER -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT
iptables -I DOCKER-USER -i lo -j ACCEPT		# 允许本地回环地址访问

# 单独放行某个特定端口
iptables -I DOCKER-USER -p tcp -s 10.0.80.0/24 --dport 9090 -j ACCEPT

# 允许内网网段访问（可访问容器所有端口。仅该内网网段可访问）
iptables -I DOCKER-USER -s 192.168.2.0/24 -j ACCEPT

# 拒绝其他所有外部主动发起的连接
iptables -A DOCKER-USER -m conntrack --ctstate NEW -j DROP
~~~



**4. 复杂的网络地址转换**

比如前面 nat表 配置的 `2.90` 转发到 `2.101`。这种 “流量二道贩子” 的角色，必须依靠 `iptables -t nat` 里的 `PREROUTING`（改目的地）和 `POSTROUTING`（改源地址）。`ufw` 的语法很难简洁地表达这种逻辑



**5. 连接频率限制**

如果想防止别人疯狂爆破 SSH 或 DDoS 攻击

`iptables` 的 `recent` 模块或 `limit` 模块可以做到：“单个 IP 每分钟连接不能超过 5 次，否则封锁 10 分钟”

~~~bash
# 限制单个 IP 每分钟只能发起 3 次 SSH 连接尝试
sudo iptables -I INPUT -p tcp --dport 22 -m state --state NEW -m nth --counter 0 --every 3 --packet 0 -j REJECT

# 或者使用更常用的 recent 模块（60秒内超过3次就加入黑名单）
sudo iptables -I INPUT -p tcp --dport 22 -m state --state NEW -m recent --set
sudo iptables -I INPUT -p tcp --dport 22 -m state --state NEW -m recent --update --seconds 60 --hitcount 3 -j DROP
~~~



# 9、ipset 过滤

访问：https://www.ipdeny.com/ipblocks/，下载某个国家的ip规则记录，对国外ip进行过滤

参考文章：

https://e-mailky.github.io/2018-04-03-ipset

https://cloud.tencent.com/developer/article/1676205?policyId=1003



后续，网络安全篇章再着重讲解。这里仅作简单的命令介绍，操作如下：

~~~bash
# 安装工具
yum install -y ipset  # CentOS
apt install -y ipset  # Ubuntu
~~~

~~~bash
# 创建名为blacklist的集合。以hash方式存储，存储内容为单个IP或整个网段
ipset create blacklist hash:net

# 添加iptables规则。若源ip地址属于blacklist集合的，就进行DROP（黑名单）
iptables -I INPUT -m set --match-set blacklist src -j DROP

# 若要把某个集合（如whitelist）作为白名单，添加一个 ‘!’ 符号就可以
iptables -I INPUT -m set ! --match-set whitelist src -j DROP

# 往blacklist集合添加黑名单
ipset add blacklist 1.2.3.4
ipset add blacklist 4.5.6.7
ipset add blacklist 100.200.0.0/16
ipset add blacklist ...

# 列出blacklist集合所有黑名单
ipset list blacklist

# 有多少“坏” IP，就添加多少 IP，因为针对这些封禁的 IP 只需要一条 iptables 规则， 而这些 IP 是以 hash 方式存储，所以封禁大量的 IP 也不会影响性能，这也是 ipset 存在的最大目的
~~~

~~~bash
# 移除blacklist集合里的ip或网段
ipset del blacklist 1.2.3.4

# 清空整个黑名单
ipset flush blacklist
~~~



使用场景有：

1、比如对 Nginx 出现的请求数太多的 ip 进行拉黑；

~~~bash
awk '{print $1}' /var/log/nginx/access.log | sort | uniq -c | sort -nr
~~~

2、对特定某个 ip 或者集合进行拉黑；

3、对某个国家的 ip 集合进行拉黑（配合 ipdeny 网址使用）；



# 10、iptables 的升级版 nftables（待）

参考文章：https://zhuanlan.zhihu.com/p/552721425

nftables 需要编程管理防火墙规则，相对于 iptables 需要花时间上手操作。目前使用程度上没 iptables 火爆

ps：有需求了再来学



# 



# VPN

**WireGuard** 是一种实现 加密虚拟专用网络（VPN） 的通信协议 和 免费开源软件其设计目标是易于使用、高速性能和低攻击面；WireGuard 协议通过 UDP 传递流量

它旨在比 IPsec 和 OpenVPN 这两种常见的隧道协议具有更好的性能和更强大的功能；



而 wg-easy 是一个基于 Docker 的 WireGuard + WireGuard 管理UI的一个应用程序，以 Docker 方式搭建更加便捷、高效且易于配置管理

本教程将基于 ubuntu_22.04 下搭建（centos7 安装存在内核升级问题，不推荐）



# 1、环境准备

我的 wg-easy 服务将安装在虚拟机（192.168.2.103）服务器上，通过 VPN 可以连接到 192.168.2.0 网段进行通信。我的 VPN 内网设置为 192.168.200.0/24 网段里（够台用户/设备进行连接）



打开公司路由的端口映射功能 (外6020 转 内51820) ，促使 VPN 连接时可通过 公网ip:6020 进行访问内网

<img src="assets/02-10.png">

> ps：wg-easy 默认开启的是 51820/udp（核心）、51821/tcp 端口



## 1. 安装 Docker 环境

```bash
sudo apt update
sudo apt install -y docker.io docker-compose
sudo systemctl enable --now docker
```



## 2. 服务器开启防火墙

```bash
sudo ufw allow ssh					# 允许 SSH 访问
sudo ufw allow 51820/udp			# WireGuard 数据传输端口
sudo ufw allow 51821/tcp			# 允许 Web 管理界面端口

# 启用防火墙
sudo ufw enable

# 重启防护墙
sudo ufw reload

# 查看防火墙状态
sudo ufw status
sudo ufw delete allow xxx		# 删除某个端口			
```



# 2、部署 wg-easy



## 1. 生成哈希密码

wg-easy 使用 Hash 密码进行登录管理界面（替换之前版本的明文密码方式，更加安全可靠）

```bash
# 将 YOUR_PASSWORD 替换成你将要设置的密码
sudo docker run --rm -it ghcr.io/wg-easy/wg-easy wgpw YOUR_PASSWORD

# 输出结果如下（复制引号里的字符，保存备用）：
PASSWORD_HASH='$2a$12$X7futSgOlyl8LBVZ3QGRN.yBYyA19Y6Rt7xdKbFQRvBTf/.xFYugy'

# 若有出现$符号的字符，需要再加$符号进行转义
# 如：$2a$12$X7futSgOlyl8LBVZ3QGRN.yBYyA19Y6Rt7xdKbFQRvBTf/.xFYugy
# 替换成：$$2a$$12$$X7futSgOlyl8LBVZ3QGRN.yBYyA19Y6Rt7xdKbFQRvBTf/.xFYugy
```



## 2. 创建目录与配置文件

```bash
sudo mkdir -p /opt/wg-easy && cd /opt/wg-easy
sudo vim docker-compose.yml
```



## 3. 编写 docker-compose 文件

```bash
services:
  wg-easy:
    environment:
      - WG_HOST=183.47.49.2									# 公网IP
      - PASSWORD_HASH=$$2a$$12$$S0SIV538UuedNGHNyDKT4uP/YlieunKVvgQhDxhBA0NZNQIp3Xhby
      - WG_DEFAULT_ADDRESS=192.168.200.x					# 指定VPN内部网段
      - WG_ALLOWED_IPS=192.168.200.0/24, 192.168.2.0/24		# 客户端默认允许访问的网段
      - WG_DEFAULT_DNS=114.114.114.114						# 设置DNS
      - WG_PORT=6020										# 需与下面的6020一致
      - WG_PERSISTENT_KEEPALIVE=25							# 心跳检测
    image: ghcr.io/wg-easy/wg-easy
    container_name: wg-easy
    volumes:
      - ./etc_wireguard:/etc/wireguard
    ports:
      - "51820:6020/udp"									# 端口映射（VPN 数据传输）
      - "51821:51821/tcp"									# 端口映射（网页管理后台）
    restart: unless-stopped
    cap_add:
      - NET_ADMIN
      - SYS_MODULE
    sysctls:
      - net.ipv4.ip_forward=1
      - net.ipv4.conf.all.src_valid_mark=1

# 链路闭合： 路由器(6020) -> 宿主机(51820) -> 容器内部(6020)
# 将WG_PORT=6020这样设置，确保生成的客户端配置 Endpoint 为6020。即：vpn连接到公网ip:6020进行访问内网
# 因为设置了WG_PORT=6020，WireGuard 服务正在监听容器内的6020。因此容器内部端口也应设为6020

# 根据需要，若路由器端口映射外部端口不是6020，自行修改WG_PORT、ports这两处内容
```

```bash
# 启动服务
sudo docker compose up -d

# 查看服务启动情况
sudo docker ps
```



# 3、设置 NAT 网络规则

确保虚拟机服务器作为中转站，把 VPN 流量伪装成 103 自己的身份

```bash
# 假设你的网卡名是 ens160，可用 ip addr 查看确认
sudo iptables -t nat -A POSTROUTING -s 192.168.200.0/24 -o ens160 -j MASQUERADE
```

```bash
# 查看网络配置结果
test@test:~/wg-easy$ sudo iptables -t nat -L POSTROUTING -n -v
Chain POSTROUTING (policy ACCEPT 0 packets, 0 bytes)
 pkts bytes target     prot opt in     out     source               destination         
  0     0 MASQUERADE  all  --  *      !br-361f6db07228  172.18.0.0/16   0.0.0.0/0
  0     0 MASQUERADE  all  --  *      !docker0  172.17.0.0/16        	0.0.0.0/0
  0     0 MASQUERADE  all  --  *      ens160  192.168.200.0/24     		0.0.0.0/0
```



配置网络规则永久生效（前面的规则在服务器重启后便会失效，需设置成永久生效）

```bash
sudo apt install iptables-persistent
# 安装过程中弹窗询问是否保存当前规则，选择 “Yes”
```



优化 UDP 接收缓冲区

```bash
# WireGuard 基于 UDP，高并发下可能会丢包。建议优化内核参数：
sudo tee -a /etc/sysctl.conf <<EOF
net.core.rmem_max = 26214400
net.core.wmem_max = 26214400
net.netfilter.nf_conntrack_max = 262144
EOF

# 执行以下命令使之立即生效
sudo sysctl -p
```



# 4、扩大更多子网范围

前面的配置只最多只能提供 253 个可用 IP 地址

若需要满足 300+ 用户使用，需要扩大子网范围，将掩码从 `/24` 改为 `/23`，这样可以提供 510 个可用地址

```bash
vim docker-compose.yml 

version: "3.8"
services:
  wg-easy:
    environment:
      ...
      - WG_DEFAULT_ADDRESS=192.168.200.x
      - WG_DEFAULT_NETWORK=192.168.200.0/23						# 新增
      - WG_ALLOWED_IPS=192.168.200.0/23, 192.168.2.0/24			# 修改（24改23）
      - WG_DEFAULT_DNS=114.114.114.114
      - WG_PORT=6020
	...
```



修改 NAT 网络规则

```bash
# 删除旧规则
sudo iptables -t nat -D POSTROUTING -s 192.168.200.0/24 -o ens160 -j MASQUERADE

# 添加新规则
sudo iptables -t nat -A POSTROUTING -s 192.168.200.0/23 -o ens160 -j MASQUERADE

# 查看网络配置结果
root@test:/opt/wg-easy# sudo iptables -t nat -L POSTROUTING -n -v
Chain POSTROUTING (policy ACCEPT 0 packets, 0 bytes)
pkts bytes target     prot opt in     out     source               destination         
 0     0 MASQUERADE  all  --  *      !br-d4831dbea559  172.18.0.0/16    0.0.0.0/0
 0     0 MASQUERADE  all  --  *      !docker0  172.17.0.0/16        	0.0.0.0/0
 0     0 MASQUERADE  all  --  *      ens160  192.168.200.0/23     		0.0.0.0/0
```



# 5、连接测试

WireGuard 软件安装包：https://www.wireguard.com/install/

> ps：推荐使用 WireGuard 官方软件包进行 VPN 连接（本人使用小火箭连接测试失败）



1、访问 WireGuard 管理UI：192.168.2.103:51821，输入管理员密码

<img src="assets/02-11.png">



2、连接测试

举例（以 iphone 举例配置）：

<img src="assets/02-12.png" align="left">

<img src="assets/02-13.png" align="left">

实测，可以跑满公司内网带宽进行下载

<img src="assets/02-14.png" align="left">



# 6、解决 Docker 绕过 ufw 的安全漏洞

情况跟前面 iptables 的 Docker 绕过防火墙的原理与修复 问题一致。可以参考前面的 02 iptables 文章



由于该 WireGuard 服务是 Docker 方式安装的，Docker 会绕过 Ubuntu 的 ufw 防火墙，允许外界连接到容器内

这一行为很危险，特别是 VPN 服务（WireGuard 服务拥有可视化的 web 端配置 VPN参数），**VPN 管理后台 **会直接暴露给全网，容易被外界直接通过容器内的端口号访问进来，创建一个客户端文件（`.conf`），然后堂而皇之地进入公司内网

所以在正式使用之前，需要对 Docker 添加 DOCKER-USER链（详细在 02 iptables 篇章中讲解了）

```bash
#!/bin/bash

# 》宿主机
iptables -F INPUT
iptables -A INPUT -i lo -j ACCEPT
iptables -A INPUT -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT

# ssh
iptables -A INPUT -p tcp --dport 2033 -s 192.168.2.0/24,10.0.80.0/24 -j ACCEPT

# 放行wg-VPN容器回包（连接vpn的客户端可直接访问到wg-vpn管理后台界面）
iptables -A INPUT -s 172.16.0.0/12 -j ACCEPT

iptables -P INPUT DROP

# 》docker
# 允许本地回环地址访问
iptables -F DOCKER-USER 2>/dev/null
iptables -A DOCKER-USER -i lo -j ACCEPT
iptables -A DOCKER-USER -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT
iptables -A DOCKER-USER -s 172.16.0.0/12 -j ACCEPT

# 允许访问 vpn管理后台
iptables -A DOCKER-USER -p tcp --dport 51821 -s 192.168.2.0/24,10.0.80.0/24 -j ACCEPT

# 允许全世界拨号 VPN (UDP 隧道端口)
# WireGuard 的6020端口本身自带更高级的安全防护，端口扫描不到该端口的，所以正常开放没问题
iptables -A DOCKER-USER -p udp --dport 6020 -j ACCEPT

# 允许宿主机物理内网回访 (2.0 网段)
iptables -A DOCKER-USER -s 192.168.2.0/24 -j ACCEPT

# 允许 VPN 虚拟网段互访
iptables -A DOCKER-USER -s 192.168.200.0/23 -j ACCEPT

# 拦截所有其他新连接
iptables -A DOCKER-USER -m conntrack --ctstate NEW -j DROP
```

```bash
sudo ufw disable

# 然后执行 iptables.sh 脚本
# 还可以将 iptables.sh 脚本写入到systemd服务。参考 02 iptables 篇章中的内容
# DOCKER-USER链 已覆盖所有访问控制需求（仅开放所有内网 / VPN 网段的访问需求）。外网攻不破！更安全！
```



# 7、一键生成多用户脚本（待编辑）

参考文章：
https://blog.csdn.net/sunyuhua_keyboard/article/details/145999818

```
# 客户端下载的 conf 配置文件，格式如下：
[Interface]
PrivateKey = MAVedmuAgmbaiwPwDmiSehL5O9f+Im59nnnR/CtUI08=
Address = 192.168.200.3/24
DNS = 114.114.114.114

[Peer]
PublicKey = 46kwHAJV0VV1IMZt1j572Y9STpdyGt7ajJFJsBaiEGY=
PresharedKey = JW+V7+LlR/q0Dz6oaEpMWj8CjMTwddAUeL2mhA19/Lk=
AllowedIPs = 192.168.200.0/23, 192.168.2.0/24
PersistentKeepalive = 25
Endpoint = 183.47.49.2:6020
```



参考代码：

```
# 一键生成300用户配置文件
import json
import uuid
import subprocess
import os
from datetime import datetime

# --- 配置项 ---
CONFIG_DIR = '/opt/wg-easy/etc_wireguard'
JSON_FILE = os.path.join(CONFIG_DIR, 'wg0.json')
USER_COUNT = 300
NAME_PREFIX = "User_"
# 根据您的 /23 子网，从 192.168.200.4 开始递增
START_IP_OFFSET = 4 

def generate_wg_keys():
    """调用系统 wg 命令生成密钥对和预共享密钥"""
    priv = subprocess.check_output(["wg", "genkey"]).decode().strip()
    pub = subprocess.check_output(["wg", "pubkey"], input=priv.encode()).decode().strip()
    psk = subprocess.check_output(["wg", "genpsk"]).decode().strip()
    return priv, pub, psk

def get_iso_timestamp():
    """生成 wg-easy 要求的 ISO 时间戳格式"""
    return datetime.utcnow().strftime('%Y-%m-%dT%H:%M:%S.%f')[:-3] + 'Z'

def main():
    if not os.path.exists(JSON_FILE):
        print(f"错误: 找不到 {JSON_FILE}。请确保 wg-easy 已至少启动过一次。")
        return

    # 1. 加载现有配置
    with open(JSON_FILE, 'r', encoding='utf-8') as f:
        data = json.load(f)

    # 备份原始文件
    backup_path = JSON_FILE + ".bak"
    with open(backup_path, 'w', encoding='utf-8') as f:
        json.dump(data, f)
    print(f"已备份原始配置至: {backup_path}")

    # 2. 批量生成用户
    timestamp = get_iso_timestamp()
    added = 0
    
    for i in range(USER_COUNT):
        # 计算 IP (支持 /23 子网跨段逻辑)
        total_offset = START_IP_OFFSET + added
        third_octet = 200 + (total_offset // 256)
        fourth_octet = total_offset % 256
        
        # 避开网段地址 .0 和广播地址 .255
        if fourth_octet == 0 or fourth_octet == 255:
            START_IP_OFFSET += 1
            continue
            
        ip_addr = f"192.168.{third_octet}.{fourth_octet}"
        u_id = str(uuid.uuid4())
        u_name = f"{NAME_PREFIX}{added + 1:03d}"
        
        priv, pub, psk = generate_wg_keys()
        
        data['clients'][u_id] = {
            "id": u_id,
            "name": u_name,
            "address": ip_addr,
            "privateKey": priv,
            "publicKey": pub,
            "preSharedKey": psk,
            "createdAt": timestamp,
            "updatedAt": timestamp,
            "enabled": True
        }
        added += 1

    # 3. 写入文件
    with open(JSON_FILE, 'w', encoding='utf-8') as f:
        # wg-easy 默认不压缩 JSON，使用 indent=2 保持可读性
        json.dump(data, f, indent=2, ensure_ascii=False)

    print(f"成功添加 {added} 个用户。新配置已存入 {JSON_FILE}")
    print("请重启容器生效: docker-compose restart wg-easy")

if __name__ == "__main__":
    main()
```

```
# 运行前注意事项
# 1、确保宿主机安装了 wireguard-tools 以便脚本生成密钥
sudo apt install wireguard-tools -y

# 2、将代码保存为 gen_users.py 放到 /opt/wg-easy 目录下。执行如下：
python3 gen_users.py

# 3、重启生效： wg-easy 在运行时会将配置缓存在内存中，必须重启容器才能读取新的 JSON 文件：
docker-compose restart wg-easy
```



# 



# 科学上网

参考地址：https://github.com/wnlen/clash-for-linux



一键安装部署

~~~
git clone --branch master --depth 1 https://ghfast.top/https://github.com/wnlen/clash-for-linux.git
cd clash-for-linux
bash install.sh
~~~



相关命令及配置

~~~
常用命令
  clashon           🚀 开启代理
  clashoff          ⛔ 关闭代理
  clash select      💫 选择节点
  clash mode        🧭 查看或切换路由模式
  clashtest         🌐 测试当前节点访问 Google / YouTube
  
控制台
  clashui           🕹️  查看 Web 控制台
  
订阅
  clash add          ➕ 添加订阅
  clash add local    ➕ 从 runtime/subscriptions 导入本地订阅
  clash use          💱 切换订阅
  clash ls           📜 查看订阅列表
  
密钥管理
  clash secret       🔑 查看密钥
  clash secret 123   🔐 设置密钥
  
高级
  clash lan          🏠 局域网代理管理
  clash ipv6         🌐 IPv6 / IPv6-only 节点管理
  clash tun          🧪 Tun 模式管理（需root方式安装）
  clash boot         🚦 开机代理接管管理
  clash mixin        🧩 Mixin 配置管理
  clash relay        🔗 多跳节点管理
  clash sub          🧩 订阅高级管理（启用 / 禁用 / 重命名 / 删除）
  clash upgrade      🚀 升级当前或指定内核
  clash update       🔄 更新项目代码
  
日志
  clash doctor       🩺 诊断面板
  clash log/logs     📜 查看日志

显示更多帮助命令：clash -h
~~~



修改分流、限制外网访问

vim /opt/clash-for-linux/config/mixin.yaml

~~~yaml
# 仅内网暴漏端口
override:
  mixed-port: 7890
  allow-lan: false
  bind-address: 127.0.0.1
  external-controller: 127.0.0.1:9001
  dns:
    listen: 127.0.0.1:1053

# 设置分流规则
prepend:
  proxy-groups:
    - name: OpenAI-SG
      type: select
      proxies:
        - 新加坡01
        - 新加坡02
        - 新加坡03
        - 新加坡04
        - 新加坡05
        - 新加坡06
        - 新加坡07
        - 新加坡08
  rules:
    - DOMAIN-SUFFIX,openai.com,OpenAI-SG
    - DOMAIN-SUFFIX,chatgpt.com,OpenAI-SG
    - DOMAIN-SUFFIX,oaistatic.com,OpenAI-SG
    - DOMAIN-SUFFIX,oaiusercontent.com,OpenAI-SG
~~~

~~~bash
# 应用
clashctl config regen

# 查看配置是否生效
grep -nE 'mixed-port|allow-lan|bind-address|external-controller|listen:' /opt/clash-for-linux/runtime/config.yaml

# 测试
curl -I https://www.google.com
~~~



其他情况：

如果不止 仅本地访问科学上网，还要 Docker 容器内的应用也要科学上网。那么配置如下：

vim /opt/clash-for-linux/config/mixin.yaml

~~~yaml
override:
  mixed-port: 7890
  allow-lan: true
  bind-address: 0.0.0.0
  external-controller: 127.0.0.1:9001
  lan-allowed-ips:
    - 127.0.0.0/8
    - 172.16.0.0/12
  dns:
    listen: 127.0.0.1:1053
~~~

~~~bash
# 暴漏7890端口。科学上网配置限制：仅本地127.0.0.1 以及 172.16.0.0/12容器内应用可连接
clashctl config regen

# 宿主机本身加强防火墙规则，同样仅本地127.0.0.1 以及 172.16.0.0/12容器内应用可连接
iptables -I INPUT 1 -i lo -p tcp --dport 7890 -j ACCEPT
iptables -I INPUT 2 -s 172.16.0.0/12 -p tcp --dport 7890 -j ACCEPT
iptables -I INPUT 3 -p tcp --dport 7890 -j DROP
iptables -I INPUT 1 -i lo -p udp --dport 7890 -j ACCEPT
iptables -I INPUT 2 -s 172.16.0.0/12 -p udp --dport 7890 -j ACCEPT
iptables -I INPUT 3 -p udp --dport 7890 -j DROP

netfilter-persistent save
netfilter-persistent reload

iptables -nvL INPUT --line-numbers | grep 7890
ss -lntp |grep 7890
~~~



# 抓包（待）