# Linux



# 1、系统

## 1. 系统安装

**Ubuntu 安装教程**

安装文档参考：https://www.cnblogs.com/yeyouqing/articles/17021253.html



**ESXi 安装教程**

安装文档参考：https://www.cnblogs.com/yunweis/p/7878049.html



**镜像源**

清华镜像源下载地址：https://mirrors.tuna.tsinghua.edu.cn/

kali 系统镜像源：https://old.kali.org/kali-images/



## 2. 初始化操作

ps：以下 abc 三点 到时可通过 shell 脚本，在安装完系统后一键配置好



### a. 配置镜像源

~~~bash
# CentOS7 已淘汰，需要使用国内镜像源才能下载软件包
curl -o /etc/yum.repos.d/CentOS-Base.repo http://mirrors.aliyun.com/repo/Centos-7.repo

yum clean all				# 清空缓存
yum makecache				# 更新软件包缓存
yum -y update

yum -y install vim wget net-tools unzip tar		# 安装基础软件包
~~~

Ubuntu 在安装系统时已指定镜像源：https://mirrors.tuna.tsinghua.edu.cn/ubuntu



### b. IP 设置

ps：网关使用 202.96.134.133、202.96.128.86



**CentOS**

~~~bash
[root@localhost ~]# vim /etc/sysconfig/network-scripts/ifcfg-xxx		# 网卡名称
# 修改如下:
BOOTPROTO=static
ONBOOT=yes
# 添加如下:
IPADDR=192.168.2.100
NETMASK=255.255.255.0
GATEWAY=192.168.2.1
DNS1=202.96.134.133
DNS2=202.96.128.86

# 保存退出后更新网卡信息
[root@localhost ~]# /etc/init.d/network restart
[root@localhost ~]# ip a
~~~



**Ubuntu**

~~~bash
# 进入Netplan配置目录，查看配置文件
ls /etc/netplan/			# 文件名通常为 00-installer-config.yaml 或 50-cloud-init.yaml
vim /etc/netplan/00-installer-config.yaml

# 编辑如下:
network:
  ethernets:
    <网卡名>:
      addresses: [192.168.2.100/24]
      routes:
        - to: 0.0.0.0/0
          via: 192.168.2.1
      nameservers:
        addresses: [202.96.134.133, 202.96.128.86]
  version: 2
  renderer: networkd
  
# 应用 Netplan 配置
netplan try					# 验证配置文件语法是否有误
netplan apply

# 查看你网卡信息
ip a
~~~

~~~bash
# Ubuntu 若不想服务器上外网，需要修改网络配置信息如下：
network:
  ethernets:
    eno1:
      addresses:
      - 192.168.2.214/24
      nameservers:
        addresses:
        - 192.168.2.1
      routes:
      - to: default
        via: 192.168.2.1
  version: 2
~~~

~~~bash
# 如果修改了ip地址后，重启还是未生效
# 最可能的原因是，你的系统网络配置被 cloud-init 这个服务接管了。它会像一位固执的"网管"，在每次系统启动时，都用它自己的配置覆盖掉你手动修改的文件
# cloud-init 是许多Ubuntu云镜像和虚拟化平台模板中预装的服务，用于在实例首次启动时进行自动化初始化

# 解决方法：禁止cloud-init管理网络
# 创建一个配置文件来禁用cloud-init的网络管理功能
sudo bash -c 'echo "network: {config: disabled}" > /etc/cloud/cloud.cfg.d/99-disable-network-config.cfg'

# 继续修改 Netplan 配置文件
sudo vim /etc/netplan/00-installer-config.yaml

# 应用配置并重启
sudo netplan apply
sudo reboot
~~~



### c. SSH

 统一修改 ssh 端口为 2033 端口

~~~bash
# CentOS
[root@localhost ~]# vim /etc/ssh/sshd_config			# 修改Port值为2033

# CentOS 还需要关闭selinux配置
[root@localhost ~]# vim /etc/selinux/config				# 修改SELINUX值为disabled

# 删除ssh旧端口规则
firewall-cmd --remove-service=ssh --permanent
firewall-cmd --reload

# 然后重启服务器
~~~

~~~bash
# Ubuntu
vim /etc/ssh/sshd_config		# 修改Port值为2033
service ssh restart				# 重启SSH服务

# Ubuntu默认没有开启selinux配置
~~~



### d. 创建用户

建议使用强密码方式进行登录

~~~bash
# CentOS

# 新增用户
useradd 用户名

# 删除用户
userdel -r 用户名			# -r 彻底删除用户（同时删除家目录 推荐！）

# 修改用户密码
passwd 用户名
passwd -l 用户名			# 锁定用户密码（禁止用户通过密码登录，账号仍保留）
passwd -u 用户名			# 解锁用户密码

# 创建用户时直接指定不可登录shell
useradd -s /sbin/nologin 用户名

# 修改已有用户为不可登录shell
usermod -s /sbin/nologin 用户名

# 查询用户是否存在
id 用户名
~~~

~~~bash
# Ubuntu

# 新增用户
adduser 用户名				# 基础交互式创建（会引导设置密码、用户注释等信息）

# 删除用户
userdel -r 用户名			# -r 彻底删除用户（同时删除家目录 推荐！）

# 修改用户密码
passwd 用户名
passwd -l 用户名			# 锁定用户密码（禁止用户通过密码登录，账号仍保留）
passwd -u 用户名			# 解锁用户密码

# 创建用户时直接指定不可登录shell
adduser --shell /sbin/nologin 用户名

# 修改已有用户为不可登录shell
usermod -s /sbin/nologin 用户名

# 查询用户是否存在
id 用户名
~~~



将用户加入 sudo 权限（可选）

~~~bash
# 将新用户加入 sudo 组
usermod -aG sudo 用户名						# Ubuntu：加入sudo组
usermod -aG wheel 用户名						# Centos：加入wheel组

# 配置免密码 sudo（可选，两系统通用）
visudo -f /etc/sudoers.d/用户名-nopasswd		# 以 root 身份安全编辑配置
用户名 ALL=(ALL) NOPASSWD: ALL					# 添加规则，保存退出。visudo 会校验语法
~~~

~~~bash
# wheel/sudo 组：控制的是 sudo 权限，让你能临时以 root 身份执行命令
# docker 组：控制的是对 Docker 守护进程套接字 /var/run/docker.sock 的直接访问权限
# 因此若想 新建用户 有docker权限，需要将其加入到 docker组
usermod -aG docker 用户名

rm -f /etc/sudoers.d/用户名-nopasswd			# 当删除用户后，相应的删除其sudo权限
gpasswd -d 用户名 wheel						# 从指定组中删除用户
gpasswd -d 用户名 sudo							# 从指定组中删除用户
gpasswd -d 用户名 docker						# 从指定组中删除用户
~~~



### e. 密钥方式登录

==1》方案一==，使用 本地公钥 登录远程服务器（强建议）

~~~bash
# 本地windows创建密钥，操作如下（PowerShell执行。创建过程直接回车即可）
ssh-keygen -t rsa -b 4096
Get-Content $env:USERPROFILE\.ssh\id_rsa.pub	# 读出公钥内容，方便等下直接拷贝
~~~

~~~bash
# 服务器操作
su - 用户名
mkdir -p ~/.ssh
chmod 700 ~/.ssh
vim ~/.ssh/authorized_keys		# 把本地的公钥内容（通常是 id_rsa.pub 或 id_ed25519.pub）粘贴进去
chmod 600 ~/.ssh/authorized_keys
chmod 755 ~
ls -ld ~/.ssh ~/.ssh/authorized_keys		# 属主应为该用户，权限分别为 700 和 600
~~~



本地windows操作：

~~~bash
# 假设你的 密钥 文件放在 C:\Users\你的用户名\.ssh\id_rsa
# 直接用该私钥连接即可
ssh -i "C:\Users\你的用户名\.ssh\id_rsa" ops@服务器IP

# 如果报权限错误（Windows 下有时提示私钥权限过宽），在 PowerShell 中执行：
icacls C:\Users\你的用户名\.ssh\my-key.pem /inheritance:r
icacls C:\Users\你的用户名\.ssh\my-key.pem /grant:r "$($env:USERNAME):(R)"
~~~



在确认公钥登录可用后，可以关闭密码认证以提升安全性（该操作适合 ==方案一== 和 ==方案二==）

**务必先另开一个终端验证密钥能成功登录，再执行此操作**，避免把自己锁在外面

~~~bash
# 编辑 SSH 配置文件（需切换到root用户）
vim /etc/ssh/sshd_config

# 找到并修改以下行（若被注释则取消注释）
PubkeyAuthentication yes
PasswordAuthentication no

# 保存退出后，先检查语法
sshd -t

# 验证语法成功后，重启 SSH 服务
systemctl restart ssh			# Ubuntu 用 ssh
systemctl restart sshd			# CentOS 用 sshd
~~~



==2》方案二==，使用 远程服务器的 **.pem** 私钥文件登录

本方案演示在服务器上生成密钥对，再将私钥下载到本地使用

如果是云服务器，如阿里云。可在控制台中创建实例时创建密钥对，下载 `.pem` 文件到本地使用（推荐）



服务器端操作：

~~~bash
# 以 ops 用户身份操作
su - ops

# 生成密钥对（一路回车，不设密码短语）
ssh-keygen -t rsa -b 4096 -f ~/.ssh/ops_key

# 此时 ~/.ssh/ 下会生成两个文件：
#   ops_key      → 私钥（需要下载到本地）
#   ops_key.pub  → 公钥（留在服务器，放入 authorized_keys）

# 将公钥写入授权文件
cat ~/.ssh/ops_key.pub >> ~/.ssh/authorized_keys

# 设置权限
chmod 700 ~/.ssh
chmod 600 ~/.ssh/authorized_keys
ls -ld ~/.ssh ~/.ssh/authorized_keys		# 属主应为该用户，权限分别为 700 和 600

# 查看私钥内容，复制下来（或者用 scp 下载）
cat ~/.ssh/ops_key
scp root@服务器IP:/home/ops/.ssh/ops_key C:\Users\你的用户名\.ssh\ops_key
~~~



删除服务器上的私钥（强烈建议，下载完成后立即执行）：

~~~bash
rm ~/.ssh/ops_key
~~~



本地 Windows 操作：

~~~bash
# 假设你的 pem 文件放在 C:\Users\你的用户名\.ssh\my-key.pem
# 直接用该私钥连接即可
ssh -i "C:\Users\你的用户名\.ssh\my-key.pem" ops@服务器IP
ssh -i "C:\Users\你的用户名\.ssh\my-key.pem" ops@服务器IP -p ssh端口		# 若ssh端口有改动

# 如果报权限错误（Windows 下有时提示私钥权限过宽），在 PowerShell 中执行：
icacls C:\Users\你的用户名\.ssh\my-key.pem /inheritance:r
icacls C:\Users\你的用户名\.ssh\my-key.pem /grant:r "$($env:USERNAME):(R)"
~~~



## 3. 找回密码

找回 root 登录密码

Centos：https://cloud.tencent.com/developer/article/2425674

Ubuntu：https://www.cnblogs.com/mylive/p/19088193



## 4. 查看系统

**CPU**

~~~bash
# cpu型号
[root@localhost ~]# cat /proc/cpuinfo |grep name |awk -F": " '{print $2}' |head -1

# cpu数量
[root@localhost ~]# cat /proc/cpuinfo| grep "physical id"| sort| uniq| wc -l

# 单核数
[root@localhost ~]# lscpu |grep '^Core(s) per socket'

# 线程数
[root@localhost ~]# lscpu |grep '^Thread(s) per core'

# 总核数	
[root@localhost ~]# lscpu |grep '^CPU(s)'
~~~

**内存**

~~~bash
[root@localhost ~]# dmidecode|grep -P -A5 "Memory Device" |grep Size

[root@localhost ~]# free -mh
~~~

**硬盘**

~~~bash
[root@localhost ~]# lsblk
[root@localhost ~]# lsblk |awk '/disk/ {print $4}' |paste -s -d "+"
[root@localhost ~]# fdisk -l
[root@localhost ~]# df -hT

# 硬盘读写速率测试
[root@localhost ~]# cd ~
[root@localhost ~]# time dd if=/dev/zero of=./testfile bs=2M count=1000 oflag=direct
[root@localhost ~]# sh -c "sync && echo 3 > /proc/sys/vm/drop_caches"	 # 清除内存缓存
[root@localhost ~]# time dd if=./testfile of=/dev/null bs=2M iflag=direct
~~~

**网卡**

~~~bash
# 查看网卡硬件信息
[root@localhost ~]# lspci |grep -i 'eth'
[root@localhost ~]# ip a
~~~



# 2、存储

~~~bash
# 查看磁盘分区及挂载情况
sudo lsblk
sudo fdisk -l
df -h

# 查看目录占用空间
du -sh [目录]

# 挂载磁盘 / 分区
sudo mount /dev/sdb1 /mnt/data

# 卸载磁盘 / 分区
sudo umount /mnt/data

# 检查磁盘错误
sudo fsck [设备路径]				# 需先卸载该分区，不可检查正在挂载的根分区
~~~



# 3、网络

## 1. 查看网络

~~~bash
# 查看网络接口及 IP 地址
ip a

# 重启网络
/etc/init.d/network restart				# centos
/etc/init.d/networking restart			# ubuntu

# 查看端口监听
netstat -tulpn
ss -tulpn
~~~



## 2. 常用高级网络工具

### a. ss

它是 `netstat` 的现代替代品，速度更快，信息更全。在排查 Docker 端口映射和本地服务监听时必不可少



**优势：**

1、利用内核的 `tcp_diag` 模块直接获取数据，在连接数极多时比 `netstat` 快得多；

2、支持详细的 TCP/UDP/UNIX 套接字统计和丰富的过滤逻辑；



**常用参数：**

| **参数** | **说明**        | **记忆点**                              |
| -------- | --------------- | --------------------------------------- |
| **-t**   | **T**CP sockets | 查 Web、数据库连接                      |
| **-u**   | **U**DP sockets | 查 DNS、NTP 等                          |
| **-n**   | **N**umeric     | **不解析域名**，直接显示 IP（速度最快） |
| **-l**   | **L**istening   | 只显示正在监听的服务                    |
| **-p**   | **P**rocesses   | 显示是哪个 **进程/PID** 在用这个端口    |
| **-a**   | **A**ll         | 显示所有状态（ESTABLISHED + LISTENING） |
| **-s**   | **S**ummary     | 汇总统计（快速看当前连接总数）          |



**应用场景：**

~~~bash
# 1、排查服务启动，谁占用了端口
ss -tunlp |grep :8000

# 2、查看所有已建立的连接
ss -ant |grep ESTAB

# 3、查看网络摘要（健康检查）
ss -s									# 直接输出 TCP 有多少、UDP 有多少，适合写进巡检脚本

# 4、高级过滤，只查特定状态或网段
ss -nt dst 192.168.200.0/23				# 只看来自 192.168.200.x (VPN) 的连接
ss -t state fin-wait-1					# 查看所有状态为 FIN-WAIT-1 的连接（排查连接挂死）
~~~



### b. nc

**Netcat (nc)**：被称为“网络界的瑞士军刀”。它能通过 TCP 或 UDP 协议读写网络连接，常用于端口扫描、文件传输、甚至作为简单的后门/代理

~~~bash
yum install -y nc
apt install -y nc
~~~



**常用参数：**

建议将参数组合为 **-zv**（扫描模式）或 **-lv**（监听模式）

| **参数** | **说明**       | **运维实战点**                                         |
| -------- | -------------- | ------------------------------------------------------ |
| **-z**   | Zero-I/O 模式  | 只在扫描端口时使用，**不发送数据包**，探测 “门” 开没开 |
| **-v**   | Verbose        | 显示详细执行过程。不加它你不知道结果是成功还是失败     |
| **-n**   | Numeric        | 直接使用 IP 地址，**不解析域名**。排查时防止 DNS 干扰  |
| **-w**   | Wait / Timeout | 设置超时秒数。防止在不通的端口上卡死太久               |
| **-u**   | UDP 模式       | 默认是 TCP。排查 DNS (53) 或 NTP (123) 时必须加        |
| **-l**   | Listen         | 进入 **监听模式**。模拟一个服务器端口，测试防火墙入站  |
| **-p**   | Port           | 指定本地监听的端口号                                   |



**应用场景：**

~~~bash
# 1、端口连通性探测（排查防火墙/Rich Rule）
# 测试 192.168.2.100 的 8000 端口是否通畅，超时 2 秒
# 输出解析：看到 Connection to ... 8000 port [tcp/*] succeeded! 说明防火墙已过
nc -zvn -w 2 192.168.2.100 8000

# 2、临时监听端口
# 在服务器（100）上执行，模拟监听 8000
nc -l 8000

# 在客户端（VPN端）尝试连接
nc 192.168.2.100 8000				# 然后随便打点字，看服务器能不能收到。能收到说明防火墙是通的

# 3、UDP 端口扫描
nc -uzv -w 2 192.168.2.103 51820

# 4、扫描一段端口（巡检服务器安全）
# 扫描 1 到 100 端口，看开启了哪些基础服务
nc -zv 192.168.2.100 1-100
~~~



### c. dig

dig 是排查 **域名解析不准、内网 DNS 转发失效、或者 VPN 无法解析内部域名** 的必备工具



**常用参数**

建议将参数组合为 `dig @[server] [domain] [type]`

| **参数**    | **说明**        | **运维实战点**                                          |
| ----------- | --------------- | ------------------------------------------------------- |
| **@server** | 指定 DNS 服务器 | **排查关键**：绕过本地缓存，直接问内网 DNS 服务器       |
| **+short**  | 精简模式        | 只输出 IP 地址，适合写脚本或快速获取 A 记录             |
| **+trace**  | 追踪模式        | 从根域名开始层层解析，排查 **DNS 劫持** 或 **授权错误** |
| **-x**      | 反向解析        | 通过 IP 查域名（PTR 记录）                              |
| **any**     | 查询所有记录    | 一次性看 A、MX、NS、TXT 等所有记录                      |



**应用场景：**

~~~bash
# 1、基础解析（看解析到哪个 IP）
# 查看 gitlab.example.com 的 A 记录
dig gitlab.example.com						# 重点看 ANSWER SECTION 值

# 2、只想要 IP（用于自动化脚本）
# 精简输出（只要 IP）
dig gitlab.yourcompany.com +short

# 3、查看解析的全过程（追踪节点）
dig gitlab.example.com +trace
~~~



## 3. 路由表

以 CentOS 举例



**查看路由表**

~~~bash
# 安装插件
yum -y install net-tools

# 查看路由表（方法一）
[root@localhost ~]# route -n
Kernel IP routing table
Destination     Gateway         Genmask         Flags Metric Ref    Use Iface
0.0.0.0         192.168.2.1     0.0.0.0         UG    100    0        0 ens192
192.168.2.0     0.0.0.0         255.255.255.0   U     100    0        0 ens192

------------------------------------------------------------------------------------------

# 查看路由表（方法二）
[root@localhost ~]# ip route
default via 192.168.2.1 dev ens192 proto static metric 100 
192.168.2.0/24 dev ens192 proto kernel scope link src 192.168.2.100 metric 100
# 这是一个典型的路由表输出，这个路由表的含义是：
# 对于目标地址不在本地网络 192.168.2.0/24 内的流量，将使用默认路由发送到 192.168.2.1。而对于目标地址在本地网络内的流量，将通过直连路由使用 ens192 网络接口直接发送

# 解析：
# 默认路由：
default via 192.168.2.1 dev ens192 proto static metric 100 
# 表示所有不匹配本地网络（即192.168.2.0/24内）的流量都将通过 ens192 网络接口发送到下一跳:192.168.2.1
# proto dhcp 表示这是由DHCP协议自动配置的
# metric 100 是指定路由的优先级，用于确定最佳匹配

# 本地网络路由
192.168.2.0/24 dev ens192 proto kernel scope link src 192.168.2.100 metric 100
# 表示本地网络 192.168.2.0/24 通过 ens192 网络接口直接连接
# scope link 表示这是一个直连路由
# src 192.168.2.100  指定本地网络的源IP地址
# metric 100 是指定路由的优先级，用于确定最佳匹配
~~~

~~~bash
# 举例说明：

例 A：你要访问 192.168.2.50（局域网内）
- 内核查表，发现匹配第二行 192.168.2.0/24
- 因为掩码长度是 /24（比 default 的 /0 长），所以匹配第二行
- 结果：直接从 ens192 发出，不找网关

例 B：你要访问 8.8.8.8（公网地址）
- 内核查表，发现不匹配第二行
- 只能匹配第一行 default（也就是 0.0.0.0/0）
- 结果：把包发给网关 192.168.2.1
~~~



**添加/删除 路由**

~~~bash
# 添加网段路由/主机路由
# 格式：ip route add [目标网段]/[目标主机] via [下一跳IP] dev [出接口]

# 假设需要访问另一个办公室的网段 10.0.80.0/24，且网关是 192.168.2.1
ip route add 10.0.80.0/24 via 192.168.2.1 dev ens192		 # 指定从这块ens192网卡把包扔出去

# 假设需要连接一台特定的服务器（比如 172.16.1.100）
ip route add 172.16.1.100 via 192.168.2.1 dev ens192

# 删除路由
ip route del 10.0.80.0/24
ip route del 172.16.1.100
~~~

永久生效方法

使用 `ip route` 命令添加的路由在系统重启或网卡重启后会消失。要永久生效，需要修改配置文件：

~~~bash
# 1. CentOS / RHEL 系列 (使用 NetworkScripts)
# 在 /etc/sysconfig/network-scripts/ 目录下创建以 route-网卡名 命名的文件
vi /etc/sysconfig/network-scripts/route-ens192
10.0.80.0/24 via 192.168.2.1 dev ens192				# 写入如下内容
172.16.1.100 via 192.168.2.1 dev ens192

# 执行如下命令生效
systemctl restart network

-----------------------------------------------------------------------------------------

# 2. Ubuntu / Debian 系列 (使用 Netplan)
# 现代 Ubuntu 使用 YAML 文件管理网络，通常位于 /etc/netplan/ 目录下（如 01-netcfg.yaml）
vi /etc/netplan/01-netcfg.yaml
network:
  version: 2
  ethernets:
    ens192:
      routes:
        - to: 10.0.80.0/24
          via: 192.168.2.1
        - to: 172.16.1.100
    	  via: 192.168.2.1

# 执行如下命令生效
netplan apply
~~~



## 4. 防火墙

关于防火墙，==iptables 是 Linux内核 netfilter 框架的命令工具==

配置防火墙，其实就是对 iptables 进行修改配置



**iptables与ufw、firewalld 的关系**

- **iptables**：Linux 内核防火墙的 **底层规则工具**（真正干活的）
- **ufw**：Ubuntu 默认的 **iptables 前端 / 简化包装器**
- **firewalld**：CentOS/RHEL 默认的 **iptables/nftables 前端**

==ufw / firewalld 底层都是调用 iptables（或 nftables）生成规则==



**ufw**

ufw 本身就是 iptables 的前端管理工具

一般来说，ufw 配置的规则会自动同步到底层 iptables，手动改 iptables 反而会导致规则冲突、难以维护，且在 ufw 重启后会消失。除非遇到 DOCKER-USER 链问题！！！（ **02 Linux_网络** 文章中讲解）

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



**firewalld**

firewalld 本身就是 iptables 的前端管理工具

一般来说，firewalld 配置的规则会自动同步到底层 iptables，手动改 iptables 反而会导致规则冲突、难以维护，且在 firewalld 重启后会消失。除非遇到 DOCKER-USER 链问题！！！（ **02 Linux_网络** 文章中讲解）

~~~bash
# 1、开/关服务
systemctl enable firewalld
systemctl start firewalld
systemctl status firewalld
systemctl stop firewalld
systemctl disable firewalld

# 2、添加规则（以8000端口举例）
# 方案一（给全网开放端口。内网这样配置相对安全，但是在公网的话就直接暴漏了	）：
sudo firewall-cmd --permanent --add-port=8000/tcp

# 方案二（给指定网段开放端。更安全可靠）：
sudo firewall-cmd --permanent --add-rich-rule='rule family="ipv4" source address="192.168.2.0/24" port port="8000" protocol="tcp" accept'

# 3、刷新/查询配置
firewall-cmd --reload
firewall-cmd --list-ports
firewall-cmd --list-all
~~~



多条 firewalld 富规则的操作

~~~bash
# 1、创建一个名为 office_networks 的集合
firewall-cmd --permanent --new-ipset=office_networks --type=hash:net

# 2、把所有网段一次性塞进去
for ip in 10.0.50.0/24 10.0.60.0/24 10.0.0.0/24 10.0.21.0/24 192.168.2.0/24 \
          10.0.30.0/24 10.0.40.0/24 10.0.70.0/24 10.0.80.0/24 10.0.10.0/24 \
          10.0.5.0/24 10.0.8.0/24 10.0.24.0/23; do
    firewall-cmd --permanent --ipset=office_networks --add-entry=$ip
done

# 3、添加富规则
firewall-cmd --permanent --add-rich-rule='rule family="ipv4" source ipset="office_networks" port port="2033" protocol="tcp" accept'

# 4、别忘了重载
firewall-cmd --reload
~~~

~~~bash
# 如果需要新增某个网段，执行如下：

# 添加单个网段
firewall-cmd --permanent --ipset=office_networks --add-entry=10.0.90.0/24

# 添加指定的单一 IP（例如管理员的电脑 IP）
firewall-cmd --permanent --ipset=office_networks --add-entry=192.168.1.100

firewall-cmd --reload			# 记得重载生效
~~~

~~~bash
# 如果需要删除某个网段，执行如下：

# 删除单个网段
firewall-cmd --permanent --ipset=office_networks --remove-entry=10.0.90.0/24

firewall-cmd --reload			# 记得重载生效
~~~

~~~bash
# 查看当前 ipset 中的所有网段
firewall-cmd --ipset=office_networks --get-entries
~~~



## 5. iptables（pass）

见 **02 Linux_网络** 文章中讲解



# 4、安全防护（pass）

可搭建 堡垒机（JumpServer）、宝塔 等进行安全审计的方式进行访问/控制 服务器

见 **03 Linux\_安全** 文章中讲解



# 5、基础命令

## 1. 系统信息

~~~bash
# 显示当前Linux系统的版本信息
cat /etc/os-release
uname -a

# 查看系统的启动时间
uptime
who -b

# 查看cpu信息
cat /proc/cpuinfo

# 查看内存信息
cat /proc/meminfo

# 查看当前用户名
whoami
who
w
users

# 显示磁盘占用情况
df

# 显示目录空间占用情况
du

# 列出所有磁盘分区信息
fdisk -l

# 挂载一个USB设备
mount /dev/sdX /mnt				# X为设备标识符

# 显示内存及交换区占用情况
free -mh
top

# 查看命令的完整路径？
which <命令名>
type <命令名>

# 查看应用/服务在哪个路径
whereis <应用/服务>

# 查看当前系统中运行的进程？
ps aux
ps -ef
top
~~~



## 2. 网络

~~~bash
# 查询ip信息
ip addr
ip a
ifconfig

# ip信息更改
vi /etc/sysconfig/network-scripts/ifcfg-eth0 	# 或将eth0改为ens33

# 显示数据包到达目标主机经过的路由路径
traceroute

# 列出所有防火墙规则
iptables -L

# 临时禁用或启用网络接口
ifdown <接口名>
ifup <接口名>

# 临时启用或禁用ip地址
ifconfig eth0 192.168.1.100 netmask 255.255.255.0 up
ifconfig eth0 192.168.1.100 netmask 255.255.255.0 down

# 查看端口号信息（前提是安装了 netstat 服务。查看端口如：nginx）
netstat -antp |grep nginx

# ping ip地址并输出结果
ping host  				# 如ping 192.168.1.10

# 获取domain的DNS信息（前提是安装了 bind-utils 服务）
dig domain  			# 如dig www.baidu.com

# 逆向查询host
dig -x host  			# 如dig -x 183.2.172.42

# 下载file
wget <file>

# 防火墙添加/删除端口
firewall-cmd --zone=public --add-port=<目标端口号>/tcp --permanent
firewall-cmd --zone=public --remove-port=<目标端口号>/tcp --permanent

# 重载防火墙命令，并查看生效的端口
firewall-cmd --reload
firewall-cmd --list-ports

# 添加路由
route -n     # 查看路由表
route add -net 192.168.5.0 netmask 255.255.255.0 gw 192.168.1.6  # 添加路由
vim /etc/rc.local   # 将上面添加路由的命令保存到下面开机自启的文件中

# 禁止/允许服务器被ping？
echo 1 > /proc/sys/net/ipv4/icmp_echo_ignore_all  	# 禁止被ping
echo 0 > /proc/sys/net/ipv4/icmp_echo_ignore_all  	# 允许被ping
~~~



## 3. 安装

~~~bash
# 从源码安装
./configure
make
make install

# rpm软件包管理
rpm -ivh package_name.rpm   	# 安装rpm包
rpm -Uvh package_name.rpm   	# 升级rpm包
rpm -e package_name     		# 卸载rpm包

# dpkg软件包管理
dpkg -i package.deb    			# 安装本地 deb 包
dpkg -l | grep xxx     			# 列出已安装的包
dpkg -r xxx            			# 移除包

# yum
yum -y install xxx
yum list installed | grep xxx
yum -y remove xxx

# apt
apt update
apt -y install xxx
apt remove xxx
apt upgrade
~~~



## 4. 进程管理

~~~bash
# 显示当前的活动进程
ps
ps aux
ps -ef |grep nginx    		# 查看nginx进程

# 显示所有正在运行的进程
top

# 杀掉进程
kill
# kill -9 和 kill -15有什么区别？
-9 (SIGKILL)强制终止
-15 (SIGTERM)优雅终止

# 列出已停止或后台的作业
bg

# 让一个进程在后台运行？
方法一：命令后加 `&`
方法二：Ctrl+Z 然后`bg`
~~~



## 5. 用户管理

~~~bash
# /etc/passwd 文件的格式是什么
用户名:密码占位符:UID:GID:描述:家目录:登录shell

# /etc/shadow 文件中保存了什么信息？
用户加密密码、密码过期信息等

# 如何锁定和解锁一个用户账户？
passwd -l 用户名				# 锁定
passwd -u 用户名				# 解锁

# 查看用户的登录历史？
last
lastlog			# 输出用户最后一次登录记录

# sudo 和 su 命令有什么区别？
sudo			# 以root权限执行单个命令
su				# 切换到root用户

# 创建一个新用户并设置密码
useradd <用户名>							# 默认也会创建一个与<用户名>相同名称的用户组
passwd <用户名>
useradd -r -s /bin/nologin <用户名>		# 创建一个不登陆的用户
userdel									  # 删除用户

# 创建一个新组并向组中添加用户
groupadd <组名>
usermod -aG <组名> <用户名>
groupdel								  # 删除用户组

# 查看当前用户属于哪些组？
groups
id

# 修改文件的所有者和所属组
chown <所有者>:<所属组> <文件名>
chown -R jira:jira /opt/atlassian/jira/data		# -R参数递归修改该目录及其目录下的文件所有者
chmod -R 750 /opt/atlassian/jira/data			# 一般配合chmod一起使用
~~~



## 6. 文件命令

~~~bash
# 列出目录
ls

# 切换到home目录
cd /home

# 显示当前目录
pwd

# 创建目录dir
mkdir dir

# 删除文件file
rm -f file

# 将file1复制到file2
cp file1 file2
cp -r dir1 dir2  		# 将dir1目录下的内容递归复制到dir2中（若dir2不存在则创建）

# 重命名 或 移动
mv file1 file2

# 创建file的符号连接link
ln -s file link			# ln -s 创建软链接，删除软链接不影响实际文件。但实际文件删除，软链接也删除

# 创建file
touch file

# 查看file内容
cat file
more file
head file   			# 默认查看file的前10行
tail file   			# 默认查看file的后10行
tail -f file   			# 实时查看file的变动，一般用于查看日志

# 查看文件的前10行
head -10 文件名

# 查看文件的后15行
tail -15 文件名

# 实时监控一个不断更新的日志文件
tail -f 日志文件

# 统计文件的行数、字数和字符数
wc 文件名

# 比较两文件的差异
diff 文件1 文件2
vimdiff 文件1 文件2

# 将多个文件的内容合并到一个文件中
cat 文件1 文件2 > 合并文件

# 同时输出到屏幕和文件
tee

# 使用 uniq 命令统计重复行的数量（包括换行）
sort 文件 | uniq -c

# 使用 cut 命令提取文件的第3列
cut -d'分隔符' -f3 文件名

# 使用 sed 删除文件中的空行（但不会做修改）
sed '/^$/d' 文件名								# sed -i 会做修改
~~~



## 7. 文件权限

**1、权限基础：rwx**

==rwx== 代表三种基本权限：

| 权限                   | 对文件的作用     | 对目录的作用                        |
| :--------------------- | :--------------- | :---------------------------------- |
| **r** (Read - 读)      | 可以读取文件内容 | 可以列出目录中的文件（如使用 `ls`） |
| **w** (Write - 写)     | 可以修改文件内容 | 可以在目录中创建、删除、重命名文件  |
| **x** (Execute - 执行) | 可以作为程序执行 | 可以进入该目录（如使用 `cd`）       |



**2、三种身份类别**

Linux 为每个文件/目录定义了三种身份：

| 身份                      | 说明                                 | 缩写 |
| :------------------------ | :----------------------------------- | :--- |
| **u** (User - 所有者)     | 文件的主人，通常是创建者             | `u`  |
| **g** (Group - 所属组)    | 文件所属的用户组                     | `g`  |
| **o** (Others - 其他用户) | 既不是所有者，也不在所属组的其他用户 | `o`  |
| **a** (All - 所有用户)    | 包含以上所有三种身份                 | `a`  |



**3、 权限表示法**

1. 符号表示法（易懂）

```shell
# 格式：chmod [身份][操作符][权限] 文件名

# 给所有者添加执行权限
chmod u+x filename

# 给组用户移除写权限  
chmod g-w filename

# 给其他用户设置读权限（移除其他所有权限）
chmod o=r filename

# 给所有用户添加读权限
chmod a+r filename

# 同时设置多种权限
chmod u=rwx,g=rx,o= filename
```



2. 数字表示法（常用）

使用 3 位八进制数字表示权限，每位数字是 rwx 的二进制转十进制：

| 权限 | 二进制 | 十进制 |
| :--- | :----- | :----- |
| ---  | 000    | 0      |
| --x  | 001    | 1      |
| -w-  | 010    | 2      |
| -wx  | 011    | 3      |
| r--  | 100    | 4      |
| r-x  | 101    | 5      |
| rw-  | 110    | 6      |
| rwx  | 111    | 7      |

格式：`chmod ABC filename`（所有者、组、其他用户 同 rwx 一起表示）

- **A** = 所有者权限
- **B** = 组权限
- **C** = 其他用户权限

实例：

~~~bash
# 1、查看权限

# ls -l filename
# 输出：-rwxr-xr-- 1 user group 1024 Aug 28 10:00 filename

# 解析：-rwxr-xr-- 可以分解为：
# -         : 文件类型（- 普通文件，d 目录，l 链接等）
# rwx       : 所有者权限（读、写、执行）
# r-x       : 组权限（读、执行）
# r--       : 其他用户权限（只读）
~~~

```shell
# 2、设置权限

# 设置文件为：所有者可读写执行，组可读+执行，其他用户只读
chmod 754 filename
# 等同于：rwxr-xr--

# 设置目录为：所有者有全部权限，组可读+执行，其他用户无权限
chmod 750 directory/
# 等同于：rwxr-x---

# 设置脚本文件为：只有所有者可读写执行，其他用户无任何权限
chmod 700 script.sh
# 等同于：rwx------
```



3. 数字表示

```shell
7=rwx, 6=rw-, 5=r-x, 4=r--, 3=-wx, 2=-w-, 1=--x, 0=---
```



4. 常用权限

- 755：可执行文件/目录（rwxr-xr-x）
- 644：普通文件（rw-r--r--）
- 700：私有文件/目录（rwx------）



5. 补充

```shell
# 查看当前用户属于哪个组？
groups
id
```



## 8. 搜索

~~~bash
# 搜索file中匹配pattern的内容
grep <pattern> files

# 递归搜索dir中匹配pattern的内容
grep -r <pattern> dir

# 搜索command输出中匹配pattern的内容
command |grep <pattern>
~~~



## 9. 压缩和解压缩

**zip & unzip**

```shell
zip -r test.zip test    	# 将test目录压缩为test.zip文件

unzip -l test.zip			# 查看解压路径及内容（不进行解压）
unzip -o test.zip -d .		# 解压缩指定文件到当前目录下
```

 

**tar**

```shell
tar -cf test.tar file1.txt file2.txt   	# 创建归档文件
tar -xf test.tar          				# 解压缩归档文件
tar -czf test.tar.gz diresctory/   		# 将diresctory/目录压缩并打包为test.tar.gz归档文件
```

 其他参数：

- -z：使用 gzip 压缩算法
- -j：使用 bzip2 压缩算法
- -C：切换到指定目录



**gzip**

```shell
gzip -c file.txt > file.txt.gz		# 将file.txt压缩为file.txt.gz，但保留原始文件
gzip -d file.txt.gz     			# 解压缩file.txt.gz，生成file.txt，并删除file.txt.gz
gunzip file.txt.gz      			# 解压缩file.txt.gz，生成file.txt，并删除file.txt.gz  
```

 

**bzip**

```shell
bizp -c file.txt > file.txt.bz2  	# 将file.txt压缩为file.txt.bz2，但保留原始文件
bzip -d file.txt.bz2     			# 解压缩file.txt.bz2，生成file.txt，并删除file.txt.bz2
bunzip file.txt.bz2      			# 解压缩file.txt.bz2，生成file.txt，并删除file.txt.bz2  
```



## 10. SSH

~~~bash
# 以user用户身份连接到host
ssh user@host

# 在端口port以user用户身份连接到host
ssh -p port user@host

# 将密钥添加到host以实现免密登录
ssh -copy-id user@host
~~~



## 11. scp、rsync 传输文件

**scp**

scp（Secure Copy）是基于 SSH 的文件拷贝工具，几乎所有 Linux/Mac 都自带，不需要额外安装

~~~bash
# 将目标服务器的results目录下文件，递归传输到当前results目录下
scp -P 2033 -r root@192.168.1.100:/data/results/ ./results/

# 将当前results目录下的文件，递归传输到目标服务器端results目录下
scp -P 2033 -r ./results/ root@192.168.1.100:/data/results/
~~~



**rsync**

rsync 是 scp 的升级版。它会 **对比本地和远程的文件差异，只传输有变化的部分**。第一次全量传，之后增量传，速度快

~~~bash
# 指定端口
rsync -avz -e "ssh -p 2222" root@server:/data/results/ ./results/

# 排除某些文件
rsync -avz --exclude="*.log" --exclude="__pycache__/" root@server:/data/results/ ./results/

# 三个常用参数：
-a： archive 模式，保留权限、时间戳、子目录等，最常用；
-v： verbose，显示传输过程；
-z： 传输时压缩，网络慢的时候有用；
~~~



## 12. Linux文件描述符

### a. 输出重定向

| **名称**               | **文件描述符** | **操作** |
| ---------------------- | -------------- | -------- |
| 标准输入（stdin）      | 0              | <，<<    |
| 标准输出（stdout）     | 1              | >，>>    |
| 标准错误输出（stderr） | 2              | 2>，2>>  |

```shell
# 覆盖
< >

# 追加
>> <<

# 忽略警告输出
2>/dev/null
```



**command 2>/dev/null** 与 **command > /dev/null 2>&1** 的区别

| **命令**                | **标准输出（stdout）** | **标准错误（stderr）** | **效果**     |
| ----------------------- | ---------------------- | ---------------------- | ------------ |
| command 2>/dev/null     | 保留                   | 丢弃                   | 仅隐藏错误   |
| command >/dev/null 2>&1 | 丢弃                   | 丢弃                   | 隐藏所有输出 |

解释如下：

```shell
command 2>/dev/null:
# 作用：仅将 标准错误（stderr） 重定向到 /dev/null（即丢弃错误输出）
# 标准输出（stdout）：仍然会显示在终端（除非另有重定向）
# 典型用途：只隐藏错误消息

command > /dev/null 2>&1:
# 作用：
# 1. 先将 标准输出（stdout） 重定向到 /dev/null（丢弃正常输出）;
# 2. 再将 标准错误（stderr） 重定向到 当前 stdout 的位置（即/dev/null，&1指向/dev/null位置 ）;
# 结果：所有输出（stdout 和 stderr） 均被丢弃
# 典型用途：完全静默命令，不显示任何输出
```



### b. 输入重定向

例如：

```shell
# 关键参数：cat >> 指定文件 <<
# 首、尾EOF可替换成任何字符，但都需要存在
cat >> hosts << EOF
192.168.18.128 node01
192.168.18.138 node02
192.168.18.148 node03
EOF
```

