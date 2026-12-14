# Samba

Samba 是 Linux、Unix 系统上的开源 SMB/CIFS 服务软件

SMB 是 Windows 常用的文件共享协议，因此 Samba 可以让 Linux 服务器提供 Windows 网络共享



# 1、Samba 作用

- 为 Windows、Linux、macOS 提供统一文件共享；
- 将服务器目录映射为 Windows 网络驱动器；
- 通过用户和组控制访问权限；
- 集成 LDAP、Active Directory 等集中认证系统；
- 支持 SMB2、SMB3 等现代协议；



# 2、Samba 优点

- 开源免费，不需要额外授权费用；
- 与 Windows 兼容性好。用户使用方便，可以直接映射为网络磁盘；
- 可以集中管理共享目录和访问权限；
- 支持 Linux 文件权限、ACL 和 Samba 权限控制；
- 支持从简单的单账号共享扩展到域账号、AD 和 LDAP；



# 3、安装 Samba

本文以 Centos7 为例（其他服务也可复用如下方法。仅下载安装samba时用的下载命令不同而已）



需求：

1. 部门之间不能互相被发现（隔离各部门共享目录。即 /data/share/neewer 与 /data/share/caigou 区分开）；
2. 只有通过账号、密码才能登录指定的部门共享目录；
3. 任何 新部门、新账号 或 共享目录 的开通创建都需要运维通过服务器来操作；



## 1. 下载安装samba

~~~bash
# Centos7
yum install -y samba samba-client policycoreutils-python

# CentOS Stream 8/9
dnf install -y samba samba-client policycoreutils-python-utils

# Ubuntu
apt update
apt install -y samba
~~~



## 2. 创建目录与系统用户

~~~bash
# 创建目录
mkdir -p /data/share/{caigou,neewer}

# 创建用户（不可登录shell）
useradd -M -s /sbin/nologin guoxiaofeng
useradd -M -s /sbin/nologin dengmin
useradd -M -s /sbin/nologin tongyaxia
useradd -M -s /sbin/nologin huhua
~~~



设置 Samba 密码

~~~bash
# 依次执行，按提示输入对应密码（密码自定义）
smbpasswd -a guoxiaofeng   		# 密码：gxf@123
smbpasswd -a dengmin       		# 密码：dm@123
smbpasswd -a tongyaxia     		# 密码：tyx@123
smbpasswd -a huhua         		# 密码：hh@123

# 启用用户
smbpasswd -e guoxiaofeng
smbpasswd -e dengmin
smbpasswd -e tongyaxia
smbpasswd -e huhua
~~~



## 3. 配置目录权限

~~~bash
# neewer：属组 neewer_group
groupadd neewer_group
usermod -aG neewer_group guoxiaofeng
usermod -aG neewer_group dengmin
usermod -aG neewer_group tongyaxia
chown -R root:neewer_group /data/share/neewer
chmod -R 2770 /data/share/neewer   # 组内可读写，其他人无权限，SGID保持组继承

# caigou：属组 caigou_group
groupadd caigou_group
usermod -aG caigou_group huhua
chown -R root:caigou_group /data/share/caigou
chmod -R 2770 /data/share/caigou
~~~

~~~bash
2770 的含义是：
- 属主/属组可读写执行，其他人无任何权限；
- 2 是 SGID，新建文件自动继承父目录属组，确保组内用户始终有权限
~~~



## 4. 修改 smb.conf

先备份配置文件：

~~~bash
cp /etc/samba/smb.conf /etc/samba/smb.conf.bak
vim /etc/samba/smb.conf
~~~



在 `[global]` 部分确保 `security = user`，然后在文件末尾追加：

> 可以删除已有的 打印机共享 [printers]、[print$]

~~~bash
[neewer]
    comment = Neewer Share
    path = /data/share/neewer
    browseable = no					# 无权限用户在网络邻居中看不到这些共享名
    writable = yes
    valid users = @neewer_group
    create mask = 0660
    directory mask = 2770

[caigou]
    comment = Caigou Share
    path = /data/share/caigou
    browseable = no
    writable = yes
    valid users = @caigou_group
    create mask = 0660
    directory mask = 2770
~~~



检查配置：

~~~bash
testparm
~~~



## 5. 启动 Samba

~~~bash
# 启动并开机自启
systemctl restart smb nmb
systemctl enable smb nmb
~~~

> 根据需要可以配置防火墙策略（仅某个网段可访问samba服务。端口为：445和139）



## 6. 测试访问

命令行操作（Windows中打开cmd终端输入命令）

~~~bash
# 使用 * 会提示输入密码，可以避免密码直接出现在命令历史中
net use Z: \\<服务器IP>\ops-share /user:[用户名] * /persistent:yes
net use Z: \\192.168.2.99\ops-share /user:[用户名] [密码] /persistent:yes
~~~



手动操作添加 Windows 映射网络驱动器：

<img src="assets\5-1.png">



最终 Windows 的 Z: 盘只会看到映射到samba文件服务器了



## 7. 修改samba用户密码

~~~bash
smbpasswd -a [用户名]				# 重置密码
smbpasswd -e [用户名]				# 更新用户信息
~~~



## 8. 问题排查

若出现如下图报错，则在cmd终端中执行如下命令：

~~~bash
# 清空所有 Windows 映射网络驱动器，再重新连接
net use * /delete /y
~~~

<img src="assets\5-2.png" align="left">



# 4、实际案例

## 1. 案例一

新增需求：采购部新增 7 名成员，需要访问共享。已知有采购主管所属组：caigou_group，需要把他们加入到该组中，但要求设置他们的权限仅上传和下裁但不可以删除文件

结论：要真正做到 “可上传、可下载，但关闭文件后不能修改或删除”，推荐给普通账号单独提供启用 Samba WORM 的共享。仅用 `chmod 2770` 无法禁止删除，因为目录写权限同时允许创建和删除。且分配新组：caigou_uploaders

~~~bash
# 1.创建用户及用户组
# 创建新组caigou_uploaders，并把用户加入新租和caigou_group组
groupadd -f caigou_uploaders

for u in cg1 cg2 cg3 cg4 cg5 cg6 cg7
do
    id "$u" >/dev/null 2>&1 || useradd -M -s /sbin/nologin "$u"
    usermod -aG caigou_group,caigou_uploaders "$u"
done
~~~

~~~bash
# 2.逐一设置密码并启用
smbpasswd -a cg1
smbpasswd -a cg2
smbpasswd -a cg3

for u in cg1 cg2 cg3 cg4 cg5 cg6 cg7
do
    smbpasswd -e "$u"
done
~~~

~~~bash
# 3.修改smb.conf配置文件
# 把主管入口限制给 huhua，再为普通账号增加一个不可删除的共享（huhua为采购主管账号）
[caigou]
    comment = Caigou Manager Share
    path = /data/share/caigou
    browseable = no
    writable = yes
    valid users = huhua						# 访问地址成员（仅采购主管）
    force group = caigou_group				# 所属组
    create mask = 0660
    directory mask = 2770

[caigou-upload]								# 设置访问路径地址
    comment = Caigou Upload Share
    path = /data/share/caigou
    browseable = no
    read only = no
    valid users = @caigou_uploaders			# 访问地址成员（所有采购新成员）
    force group = caigou_group				# 所属组
    create mask = 0660
    force create mode = 0660
    directory mask = 2770
    force directory mode = 2770

    vfs objects = worm 					   # 可正常上传文件，但后续修改、覆盖、重命名和删除会被拒绝
    worm:grace_period = 0
~~~

~~~bash
# 4.保持底层目录权限
chown -R root:caigou_group /data/share/caigou
chmod -R 2770 /data/share/caigou

# 5.检查并重载
testparm
systemctl reload smb
~~~

~~~bash
# 6.客户端连接方式
主管：\\服务器IP\caigou
普通采购账号：\\服务器IP\caigou-upload
~~~

