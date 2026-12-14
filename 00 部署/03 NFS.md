# NFS

NFS（Network File System）是一种分布式文件系统协议，最初由 Sun Microsystems 开发，并于1984年发布

它允许不同主机通过网络共享文件和目录，就像这些文件和目录是本地存储的一部分



架构

- NFS 服务器：负责管理远程文件系统并将其共享给网络中的客户端
- 客户端：通过挂载远程文件系统，使得用户可以像访问本地文件一样访问远程文件
- 传输协议：NFS 使用 TCP/IP 协议进行通信，并基于 RPC 协议来传输数据和控制信息



优势

- 简单易用：NFS 提供了透明的文件访问方式，用户可以像访问本地文件一样访问远程文件
- 跨平台支持：支持多种操作系统，包括 Unix、Linux 和 Windows
- 高效的数据共享：可以在多个客户端之间高效地共享文件，支持大量用户同时访问相同数据
- 集中管理：通过 NFS，文件可以集中存储在服务器上，简化了备份和管理
- 灵活的权限管理：支持 UNIX 文件权限模型，允许细粒度的访问控制
- 良好的扩展性：可以轻松扩展，以适应更多的用户和更大的数据集



# 1、安装 NFS 服务端

需求：

目前需要 NFS 服务器来存储 ESXi 里虚拟机的备份数据。之后还可以扩展给其他服务器连接作为文件系统用



环境准备：

一台容量大的物理服务器（5t及以上），安装了 Ubuntu-22.04 版本，ip 为：192.168.2.214

客户端 / ESXi 服务器 ip 为：192.168.2.210



NFS 默认必须开放的端口列表：

- **Port 111 (TCP/UDP)**： RPC Portmapper（告诉客户端哪个服务在哪个端口）

- **Port 2049 (TCP/UDP)**： NFS 主服务

- **Mountd 端口**： 这是随机的（动态端口）



1、安装 NFS 服务端

~~~bash
sudo apt update
sudo apt install nfs-kernel-server -y
~~~



2、创建备份目录并设置权限

~~~bash
sudo mkdir /nfsshare
sudo chmod 777 /nfsshare
# 为了保证 ESXi 的 root 用户可以写入，必须放开权限
~~~



3、配置导出路径 ( /etc/exports )

编辑配置文件：`sudo vim /etc/exports`。针对你的内网环境，添加以下两行（分别对应两个需求）：

~~~bash
# 场景一：给普通 Linux/Unix 客户端使用 (限制 IP 段)
/nfsshare 192.168.2.0/24(rw,sync,no_subtree_check)

# 场景二：专门给 ESXi 备份使用 (必须加 no_root_squash)
/nfsshare 192.168.2.210(rw,sync,no_root_squash,no_subtree_check)
~~~



4、生效配置

~~~bash
sudo exportfs -ra
sudo systemctl start nfs-kernel-server
sudo systemctl enable nfs-kernel-server
~~~



# 2、连接 NFS

## 1. 普通客户端手动连接 

这种方式适用于平时想在其他 Linux 电脑上读写备份文件



### a. 安装 NFS 客户端

~~~bash
# 客户端工具安装
sudo apt install nfs-common -y

# 创建挂载点
sudo mkdir -p /mnt/nfs_client

# 手动挂载
sudo mount -t nfs 192.168.2.214:/nfsshare /mnt/nfs_client

# 验证（看到挂载条目即表示成功）
df -h
~~~



### b. 配置自动挂载

如果希望在客户端开机时自动挂载 NFS 共享目录，可以编辑 /etc/fstab 文件：

~~~bash
sudo vi /etc/fstab

# 添加如下
192.168.2.214:/nfsshare /mnt/nfs_client nfs defaults 0 0
~~~



### c. 防火墙策略

以下在 NFS 服务器配置（按 IP 开放防火墙策略，更安全）

~~~bash
# 开放整个 192.168.2.x 网段访问 NFS 相关服务
sudo ufw allow from 192.168.2.0/24 to any app NFS

# 或者仅开放一台服务器进行访问
# 假设你的办公电脑 IP 是 192.168.2.210
sudo ufw allow from 192.168.2.210 to any app NFS
~~~



配置完防火墙后，可以在 客户端 的 SSH 界面运行以下命令探测服务器端口是否开放：

~~~bash
nc -zv 192.168.2.214 2049
nc -zv 192.168.2.214 111
~~~



## 2. ghettoVCB 备份

在这种场景下，**不需要在 ESXi 上手动输入任何挂载命令**。ghettoVCB 脚本会充当 “客户端管理器”



### a. 修改 ghettoVCB.conf 配置

在 ghettoVCB 配置文件中，确保以下项与服务器设置匹配：

~~~bash
VM_BACKUP_VOLUME=/vmfs/volumes/nfs/esxi_backups
DISK_BACKUP_FORMAT=thin
VM_BACKUP_ROTATION_COUNT=1
POWER_VM_DOWN_BEFORE_BACKUP=0
ENABLE_NON_PERSISTENT_NFS=0
VM_SNAPSHOT_QUIESCE=0
VM_SNAPSHOT_MEMORY=0
ALLOW_VMS_WITH_SNAPSHOTS_TO_BE_BACKEDUP=1
SNAPSHOT_TIMEOUT=15
~~~

~~~bash
mkdir /vmfs/volumes/nfs/esxi_backups
~~~



### b. ESXI 手动挂载 nfs

<img src="assets\3-1.png">



### c. 防火墙策略

以下在 NFS 服务器配置

~~~bash
# 假设 192.168.2.210 是你的 ESXi IP
# 针对 IP 全开放
sudo ufw allow from 192.168.2.210
sudo ufw reload
~~~



### d. 备份测试

继续在 ESXi 的 SSH 界面运行以下命令，备份测试

~~~bash
cd /opt/ghettovcb/bin/
./ghettoVCB.sh -f ../vms.txt -g ../default.conf -d dryrun
~~~



终止备份

~~~bash
# 查找所有 vmkfstools 进程
ps | grep vmkfstools | grep -v grep | awk '{print $1}'

# 强制终止所有 vmkfstools 进程
ps | grep vmkfstools | grep -v grep | awk '{print $1}' | xargs kill -9
~~~



### e. 卸载nfs

~~~bash
[root@localhost:/opt/ghettovcb/bin] esxcli storage nfs list
Volume Name  Host           Share      Accessible  Mounted  Read-Only  isPE  Hardware 
-----------  -------------  ---------  ----------  -------  ---------  -----  --------
nfs          192.168.2.214  /nfsshare      true     true      false  false  Not Supported 

[root@localhost:/opt/ghettovcb/bin] esxcli storage nfs remove -v nfs
~~~
