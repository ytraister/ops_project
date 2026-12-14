# Ansible

简单来说，**Ansible** 是一款开源的 **自动化运维工具**，主要用于配置管理、应用部署和任务自动化

主要用于远程多台新服务器的初始化配置居多，可以通过命令批量对远程多台新服务器进行配置操作



核心特点：

- **无代理（Agentless）**： 

这是它最大的优势。你不需要在被管理的服务器上安装任何客户端软件。只要你的机器能通过 **SSH** 连上目标服务器，就能直接管理；

- **简单易懂（YAML 语法）**： 

它的配置文件（Playbooks）采用 YAML 语言编写，即使不是资深程序员也能快速上手；

- **幂等性（Idempotency）**：

这是一个专业术语，意思是：无论你执行同一个任务多少次，结果都是一样的。如果服务器已经是你想要的状态，Ansible 就不动它；如果不是，Ansible 才会执行修改。这保证了运维的安全性和稳定性；



# 1、ansible 安装

以 CentOS 举例

~~~shell
wget -O /etc/yum.repos.d/epel.repo http://mirrors.aliyun.com/repo/epel-7.repo
yum -y install ansible
~~~



# 2、ansible 命令模式

ansible 的命令行模式有：**ad-hoc模式、playbook剧本模式**

 

1、ansible 的纯命令格式（ad-hoc 模式）：

~~~shell
# 格式：
ansible <主机名> -<指定模块参数> <模块名> -<指定模块的执行动作参数> <批量执行的操作>

# 举例
ansible chaoge -m command -a "hostname"
~~~

<img src="assets\2-1.png">



2、ansible 的 playbook 剧本模式（后面会提及）



# 3、ansible 主机登录认证

ansible 批量管理主机有两种方式：

- 公钥认证

- 传统的密码认证



## 1. ssh 密钥认证

~~~shell
# 配置ssh密钥、传输公钥
ssh-keygen						# 需配置ssh密钥存放路径、设置密码保护
ssh-copy-id -i /root/.ssh/id_rsa.pub root@<需要远程配置访问的ip>

# ssh连接测试
ssh root@<需要远程配置访问的ip>
~~~

<img src="assets\2-2.png">

下方举例：

~~~shell
# 编辑 /etc/ansible/hosts 文件，将需要远程配置访问的ip添加进去，并做测试
[root@localhost ~]# cat /etc/ansible/hosts
192.168.10.111

[root@localhost ~]# ansible 192.168.10.111 -m command -a "hostname"
[root@localhost ~]# ansible 192.168.10.111 -m ping
~~~

<img src="assets\2-3.png">



## 2. 传统密码认证

需要在 ansible 主机清单配置文件语法，参数如下：

| 参数             | 参数类型 | 参数说明                        |
| ---------------- | -------- | ------------------------------- |
| ansible_host     | 主机地址 | 远程主机ip                      |
| ansible_port     | 主机端口 | 设置ssh连接端口，默认22         |
| ansible_user     | 主机用户 | ssh远程连接的用户身份，默认root |
| ansible_password | 用户密码 | 指定ssh远程主机密码             |



格式如下：

vim /etc/ansible/hosts

~~~shell
# 案例一：
# 同一组连续ip+公共变量 设置 ansible 的密码认证
[test:vars]
ansible_port=ssh端口号
ansible_password='远程的服务器root密码'

[test]
192.168.1.[1:7]

------------------------------------------------------------------------------------------

# 案例二：
# 单独操作某主机 设置ansible的密码认证
[web]
192.168.1.120 ansible_port=ssh端口号 ansible_password='远程的服务器root密码'
~~~



还需要进行如下操作：

如果你是在内网环境（192.168.1.x），可以关闭这个安全检查，让 Ansible 直接连接

vi /etc/ansible/ansible.cfg

~~~bash
# 找到并取消注释以下行：
host_key_checking = False
~~~

如果不是内网环境，建议还是使用 ssh密钥方式进行连接



## 3. 云主机连接

通过公钥认证方式进行连接两台云主机设备



我的 阿里云ECS服务器 安装了 `ansible`，需要访问亚马逊的EC2

首先尝试在阿里云ECS用 `ssh` 访问亚马逊EC2是否成功

接着，拷贝亚马逊EC2的安全密钥（我这里是取名为 `aws.pem` 文件），将该密钥上传至阿里云ECS上（我这里放在/root/.ssh/aws.pem）

<img src="assets\2-4.png" width="80%">

然后，在阿里云ECS，配置主机清单配置文件（/etc/ansible/hosts），添加如下：

~~~
[aws]
ec2-<你EC2公网ip地址>.eu-north-1.compute.amazonaws.com ansible_user=ec2-user ansible_ssh_private_key_file=/root/.ssh/aws.pem
~~~

访问测试，`ansible aws -m ping`

<img src="assets\2-5.png">



# 4、ansible 核心内容（模块学习）

可以先 `ansible-doc -l |grep xxx` 查看需要用到的模块，再 `ansible-doc -s <具体的模块名>` 查看相关用法

~~~shell
[root@master ~]# ansible-doc -l |grep ping
win_ping                                                      A windows ver...
postgresql_ping                                               Check remote ...
net_ping                                                      Tests reachab...
ping                                                          Try to connec...
...

[root@master ~]# ansible-doc -s ping
- name: Try to connect to host, verify a usable python and return `pong' on success
 ping:
  data:# Data to return for the `ping' return value. If this parameter is set to `crash', the module will cause an exception.
~~~



## 1. ping

~~~shell
# 测试连通性
[root@master ~]# ansible all -m ping
<主机1名称> | SUCCESS => {
    "ansible_facts": {
        "discovered_interpreter_python": "/usr/bin/python3"
    }, 
    "changed": false, 
    "ping": "pong"
}
<主机2名称> | SUCCESS => {
...
~~~



## 2. command

command 模块是 ansible 默认的模块，也就是默认就指定了 `-m command`

~~~shell
# 只支持简单命令执行
ansible <主机组> -m command -a "<需要批量执行的命令>"

# 注意：使用command模块执行远程命令，命令不得用变量($HOME)、不得出现特殊符号(<、>、|、:、&)
~~~



举例一：

~~~shell
# 远程查看主机名
ansible all -m command -a "hostname"
ansible all -a "hostname"
 
# 远程查看主机内存
ansible all -a “free -m"
 
# 远程创建文件、查看文件
ansible all -a "touch /tmp/test.html"
ansible all -a "cat /tmp/test.html"

# 远程获取机器负载
ansible all -a "uptime"
 
# 关闭告警信息
ansible all -a "touch /tmp/test2.html warn=false"
 
# 在所有机器上创建其他用户
ansible all -a "useradd suntang"
~~~



使用command提供的专有命令

| **选项参数**        | **选项说明**                                                 |
| ------------------- | ------------------------------------------------------------ |
| **free_form(必须)** | 参数信息中可以输入任何系统命令，实现远程管理                 |
| **chdir**           | 在执行命令之前，通过cd命令进入指定目录                       |
| **creates**         | 定义一个文件是否存在，若不存在，则运行相应命令；若存在则跳过 |
| **removes**         | 定义一个文件是否存在，若存在，则运行相应命令；若不存在则跳过 |



案例一：

》练习 chdir

1. 备份 /var/log 日志目录，需要先进入根目录

 ~~~shell
# shell脚本是这样编写的：
cd / && tar -zcf /opt/log.tgz /var/log

# ansible脚本是这样编写的：
ansible all -a "tar zcf /opt/log.tgz /var/log chdir=/"
ansible all -a "ls -l /opt"
 ~~~

2. 在/opt下创建test.log

~~~shell
ansible all -a "touch test.log chdir=/opt"
~~~



案例二：

》练习 removes

备份 /etc 下所有文件到 /backup_config/etc.tgz

~~~shell
# 若执行下面这条命令，会因为目标目录不存在而报错
ansible all -a "tar -zcf /backup_config/etc.tgz etc chdir=/"

# 因此需要做判断：
ansible all -a "tar -zcf /backup_config/etc.tgz etc chdir=/ removes=/backup_config"
# 若目标目录不存在，这个命令不会对目标机器产生任何修改，将显示绿色结果。所以要先创建好目录再执行命令
~~~



## 3. shell（万能模块）

在 ansible 中使用 shell 模块，等同于在目标机器上执行一个普通的 shell 脚本

如果想使用 ansible 提供的状态功能，记录每次执行命令的结果，就必须使用专有的模块，否则无法使用该功能！

 ~~~shell
# 远程过滤ssh进程信息
ansible all -m shell -a "ps -ef |grep ssh"

# 远程获取时间信息，且写入到文件中
ansible all -m shell -a "date > /root/1.log"
 ~~~



案例：

》远程执行复杂 linux 命令。通过一条命令，做如下事情：

1. 创建文件夹；
2. 生成sh脚本文件（查看主机名）；
3. 赋予脚本可执行权限；
4. 执行脚本；
5. 忽略warning信息；

~~~shell
ansible test -m shell -a "mkdir /0224/; echo 'hostname' > /0224/hostname.sh; chmod +x /0224/hostname.sh; /0224/hostname.sh; warn=false"
~~~



**小结：**shell 命令别过度依赖，那就等于用 ansible 远程帮你执行了个普通的 shell命令；应该多去琢磨其他模块，如文件模块、拷贝模块、脚本模块、定时模块、yum模块等等



## 4. copy

copy 模块是 ==远程推送数据模块==，==只能把数据推送到远程主机节点，无法拉取数据到本地==

既然是文件拷贝，可用参数也就是 ==围绕文件属性==

| **参数名**         | <span style="display:inline-block;width:80px">是否必须</span> | <span style="display:inline-block;width:60px">默认值</span> | **选项** | **说明**                                                     |
| ------------------ | ------------------------------------------------------------ | ----------------------------------------------------------- | -------- | ------------------------------------------------------------ |
| **src**            | no                                                           |                                                             |          | 用于定位ansible执行的机器上的文件，需要绝对路径。如果拷贝的是文件夹，那么文件夹会整体拷贝，如果结尾是”/“，那么只有文件夹内的东西被拷贝过去，一切的感觉很像rsync |
| **content**        | no                                                           |                                                             |          | 用来替换src，用于将指定文件的内容拷贝到远程文件内            |
| **dest**           | yes                                                          |                                                             |          | 用于定位远程节点上的文件，需要绝对路径。如果src指向的是文件夹，这个参数也必须是指向文件夹 |
| **backup**         | no                                                           | no                                                          | yes/no   | 备份远程节点上的原始文件，在拷贝之前，如果发生什么意外，原始文件还能使用 |
| **directory_mode** | no                                                           |                                                             |          | 这个参数只能用于拷贝文件夹时，文件夹内新建的文件会被拷贝。而老旧的不会被拷贝 |
| **follow**         | no                                                           | no                                                          | yes/no   | 当拷贝的文件夹内有link存在的时候，那么拷贝过去的也会有link   |
| **force**          | no                                                           | yes                                                         | yes/no   | 默认为yes，会覆盖远程内容不一样的文件（可能文件名一样）。如果是no，如果远程有这个文件，就不会拷贝文件 |
| **group**          | no                                                           |                                                             |          | 设定一个群组拥有拷贝到远程节点的文件权限                     |
| **mode**           | no                                                           |                                                             |          | 等同于chmod，参数可以用”u+rwx or u=rw,g=r,o=r“               |
| **owner**          | no                                                           |                                                             |          | 设定一个用户拥有拷贝到远程节点的文件权限                     |

使用 copy 模块会记录文件属性、文件的md值，得到了文件的唯一校验值

如果重复copy，会判断文件内容是否发生变化，若未发生变化，则不做处理，提升批量管理的效率



案例：

1. 简单发送文件

~~~shell
# src 、dest的使用	（ps：src基于ansible主机、dest基于目标主机）
ansible all -m copy -a "src=/root/anaconda-ks.cfg dest=/tmp/a.cfg"
~~~

<img src="assets\2-6.png" width="80%">



2. 发送文件且指定文件属性

~~~shell
# 权限改为600 修改为www用户（要求目标机器存在该用户）
ansible all -a "useradd www"
ansible all -m copy -a "src=/root/anaconda-ks.cfg dest=/tmp/b.cfg mode=600 owner=www group=www"
ansible all -a "ls -l /tmp/"
~~~



3. 发送文件且先做好备份

~~~shell
# 使用backup参数，防止覆盖远程文件，丢失备份，提前备份该目标机器的数据

# 首先修改本地文件（/root/anaconda-ks.cfg），再拷贝测试
ansible all -m copy -a "src=/root/anaconda-ks.cfg dest=/tmp/b.cfg backup=yes"
ansible all -a "ls -l /tmp/"
~~~

<img src="assets\2-7.png">



4. 指定数据写入到远程文件中

~~~shell
# 使用content参数，添加文字信息，覆盖其原有的文件内容
ansible all -m copy -a "content='hello world' dest=/tmp/b.cfg"
ansible all -a "cat /tmp/b.cfg"

# 注意：像这样的覆盖操作，最好还是使用backup参数更加适合！！！！
~~~

<img src="assets\2-8.png">



5. 关于文件、文件夹的拷贝区别

~~~shell
# 复制文件夹（注意结尾斜杠）。使用src、dest 以及分隔符的添加

# 远程拷贝/tmp/下的所有内容到目标机器
ansible all -m copy -a "src=/tmp/ dest=/tmp/"

# 远程拷贝/tmp整个目录到目标机器
ansible all -m copy -a "src=/tmp dest=/tmp/"
~~~

<img src="assets\2-9.png">



## 5. file

file 模块主要用于创建文件、目录数据，以及对现有的文件、目录权限进行修改

file 模块官方文档： https://docs.ansible.com/ansible/latest/collections/ansible/builtin/file_module.html#file-module

copy 模块 与 file模块 的区别：

- copy 模块：src（**管理机器上**）        	、dest（**目标机器上**）；
- file 模块：   src（**目标机器上的文件**）、dest（**目标机器上的文件**）；



案例：

~~~shell
# 1.远程创建文件（state参数、path参数）
ansible all -m file -a "path=/tmp/file1.txt state=touch"

# 2.创建文件夹（state参数、path参数）	可递归创建文件夹
ansible all -m file -a "path=/tmp/file state=directory"

# 3.创建文件并设定权限（state参数、path参数、owner参数、group参数）
ansible all -m file -a "path=/tmp/file2.txt state=touch mode=600 owner=www group=www"

# 4.创建软连接文件（state参数、src参数、dest参数）
# 给服务器上的/etc/hosts文件，添加软连接到/tmp/hosts文件
ansible all -m file -a "src=/etc/hosts dest=/opt/hosts state=link"
 
# 5.修改已存在文件/文件夹的属性
ansible all -m file -a "path=/tmp/file1.txt mode=666 owner=www group=www"
ansible all -m file -a "path=/tmp/file owner=www group=www"
~~~



## 6. script

把本地脚本传输 到 远程节点上并运行脚本

比起shell模块， script模块功能更强大。==管理机本地有一份脚本，就可以在所有机器上运行==



案例：

1. 准备一段脚本 echo_server_info.sh（且不需要给定执行权限）

~~~shell
#!/bin/bash
echo "$(hostname)" >> /tmp/server_info.log
echo "$(uptime)" >> /tmp/server_info.log
echo "$(free -m)" >> /tmp/server_info.log
~~~

2. 远程在目标机器执行脚本

~~~shell
ansible all -m script -a "/root/echo_server_info.sh"
ansible all -a "cat /tmp/server_info.log"
~~~



## 7. cron

cron模块 跟 crontab 的区别在于有具体的参数信息指定：分时日月周



cron模块 参数信息如下（可以先大概了解这些参数，然后再结合后面的示例去理解）：

- **minute参数**：用于设置计划任务中分钟设定位的值。比如：minute=5；当不使用此参数时，默认值为 `'*'`；
- **hour参数**：用于设置计划任务中小时设定位的值。比如：hour=1；当不使用此参数时，默认值为 `'*'`；
- **day参数**：用于设置计划任务中日设定位的值。当不使用此参数时，默认值为 `'*'`；
- **month参数**：用于设置计划任务中月设定位的值。当不使用此参数时，默认值为 `'*'`；
- **weekday参数**：用于设置计划任务中周设定位的值。当不使用此参数时，默认值为 `'*'`；
- **special_time参数**：类似计划任务的时间设定格式为 `@reboot` 或者 `@hourly`，==这种@开头的时间设定格式则需要使用special_time参数进行设置。==special_time参数的可用值有：reboot(重启后)、yearly(每年)、annually(每年，同yearly)、monthly(每月)、weekly(每周)、daily(每天)、hourly(每时)；
- **user参数**：用于设置当前计划任务属于哪个用户。当不使用此参数时，默认为管理员用户；
- **job参数**：用于指定计划的任务中需要 ==实际执行的命令或者脚本==。比如：echo test 命令；
- **name参数**：用于设置计划任务的名称，计划任务的名称会在注释中显示。当不指定计划任务的名称时，ansible会默认为计划任务中加入注释，注释内容为：`#Ansible: None`；假设指定计划任务的名称为test，那么注释内容为：`#Ansible: test`。一台机器中计划任务的名称应该具有唯一性，方便日后根据名称修改或删除计划任务；
- **state参数**：当计划任务有名称时，可根据名称修改或删除对应的任务。当删除计划任务时，需要将state值设置为 `absent`；
- **disabled参数**：当计划任务有名称时，可==根据名称使对应的任务 “失败”（注释掉对应的任务）==。注意！使用此参数时，除了需要指定任务的名称，还需要同时指定任务的job以及任务的时间设定，而且任务的时间设定必须和对应任务完全相同，否则在注释任务的同时，任务的时间设定会被修改，除非你确定这样做；
- **backup参数**：若此参数的值设置为yes，那么当修改或删除对应的计划任务时，==会先对计划任务进行备份，然后再对计划任务进行修改或删除==。cron模块会在远程主机的/tmp目录下创建备份文件，以crontab开头并随机加入一些字符，具体的备份文件名称会在返回信息的 backup_file 字段中看到，推荐将此参数设置为yes；



案例：

1. 添加 ntpdate 定时任务

添加每5分钟执行一次 和 阿里云时间同步

~~~shell
# crontab的写法（命令：crontab -e）
*/5 * * * * ntpdate -u ntp.aliyun.com

# cron模块的写法：
ansible all -m cron -a "name=ntp_aliyun minute=*/5 job='ntpdate -u ntp.aliyun.com'"

# 其中，name 指定定时任务名称、minute 指定分钟时间、job 指定定时任务执行的命令
~~~

<img src="assets\2-10.png" width="90%">



2. 修改指定名称的定时任务

~~~shell
# 改成每天晚上11点半执行阿里云时间同步（在原来的基础上修改）
ansible all -m cron -a "name=ntp_aliyun minute=30 hour=23 job='ntpdate -u ntp.aliyun.com'"
~~~



3. 删除定时任务

~~~shell
ansible all -m cron -a "name=ntp_aliyun state=absent"
# state参数：当计划任务有名称时，可以根据名称修改或删除对应的任务
# 当删除计划任务时，需要将state的值设置为absent
~~~



## 8. group

对组的管理，也就是查找、创建、删除



语法：

| **模块参数** | **参数描述**                                        |
| ------------ | --------------------------------------------------- |
| **name**     | 创建指定的组名                                      |
| **gid**      | 组的gid                                             |
| **state**    | absent，移除远程主机的组；present，创建远程主机的组 |



案例：

~~~shell
# 创建ss组，gid=1234（name、gid参数）
ansible all -m group -a "name=ss gid=1234"

# 查看是否创建成功组
ansible all -a "cat /etc/group" |grep 1234

# 删除组（name、gid、state参数）
ansible all -m group -a "name=ss state=absent"
~~~



## 9. user

user模块语法参数：

| **模块参数**    | **参数描述**                                |
| --------------- | ------------------------------------------- |
| **create_home** | 创建家目录，设置no则不创建家目录            |
| **group**       | 创建用户组                                  |
| **name**        | 创建用户名字                                |
| **password**    | 创建用户密码                                |
| **uid**         | 创建用户的uid                               |
| **shell**       | 用户登录解释器                              |
| **state**       | absent（删除用户）present（默认参数，创建） |
| **expires**     | 账户过期时间                                |



案例：

~~~shell
# 创建ss1用户，uid为8888
ansible all -m user -a "name=ss1 uid=8888"

# 创建用户cc，uid、gid为1777，没有家目录，不允许登录
ansible all -m group -a "name=cc gid=1777"
ansible all -m user -a "name=cc uid=1777 group=1777 create_home=no shell=/sbin/nologin"
# 注意！需要先拥有该用户组，否则报错
~~~

<img src="assets\2-11.png">



## 10. yum

yum模块 其实就是在远程节点上安装、升级、卸载RPM包以及管理yum仓库



官网文档示例用法：

https://docs.ansible.com/ansible/latest/collections/ansible/builtin/yum_module.html#examples

 

案例：

~~~shell
# 安装net-tools最新版本（latest参数也可用于升级软件包）
ansible all -m yum -a "name=net-tools state=latest"
 
# 卸载net-tools软件
ansible all -m yum -a "name=net-tools state=absent"
 
# 安装rsync服务
ansible all -m yum -a "name=rsync state=installed"
ansible all -m shell -a "rpm -qa rsync"         # 检查rsync
~~~



## 11. systemd

若用 systemctl 管理程序的话，可以使用 systemd 模块控制程序启/停、reload、开机自启、status

 

主要参数：

- **daemon_reload**：在执行任何其他操作之前运行守护进程重新加载，以确保 systemd 已经读取其他更改；

- **enabled**：服务是否开机自启 yes | no 。enabled 和 state 至少要有一个被定义；

- **masked**：是否将服务设置为 masked 状态，被 mask 的服务将无法启动；

- **name**：必选项，服务名称；

- **no_block(2.3版本后增加)**：不要同步等待操作请求完成；

- **state**：对当前服务执行启动，停止、重启、重新加载等操作（started，stopped，restarted，reloaded）；

- **user**：使用服务的调用者运行 systemctl，而不是系统的服务管理者；



案例：

安装、启动nginx服务

~~~shell
# 安装nginx服务
ansible all -m yum -a "name=nginx state=installed"
 
# 启动服务
ansible all -m systemd -a "name=nginx state=started"
 
# 查询状态，这里ansible未直接提供status参数，可以借助command模块查询
ansible all -a "systemctl status nginx"
 
# 停止nginx服务
ansible all -m systemd -a "name=nginx state=stopped"
 
# 设置nginx开机自启
ansible all -m systemd -a "name=nginx state=started enabled=yes"
 
# 关闭开机自启、且停止服务
ansible all -m systemd -a "name=nginx state=stopped enabled=no"
~~~



## 12. mount

挂载

官网文档示例用法

https://docs.ansible.com/ansible/latest/collections/ansible/posix/mount_module.html

 

参数：

- **mounted**：挂载设备且写入 fstab；
- **present**：仅写入 fstab 不挂载；
- **absent**：卸载且删除 fstab 记录；
- **umounted**：只卸载不删除 fstab 记录；



## 13. archive

==属于远程压缩，而不是在本地直接压缩==

支持压缩类型：gz（默认）、bz2、tar、xz、zip ，具体还可以使用 `format` 参数指定



官网文档示例用法

https://docs.ansible.com/ansible/latest/collections/community/general/archive_module.html



案例：

~~~shell
# 压缩/etc配置文件到指定路径
ansible all -m archive -a "path=/etc dest=/tmp/etc.tgz"
ansible all -a "ls /tmp -l"
ansible all -a "file /tmp/etc.tgz"
 
# 压缩/var/log为zip类型到指定路径
ansible all -m archive -a "path=/var/log dest=/tmp/log.zip format=zip"
ansible all -a "file /tmp/log.zip"
~~~



## 14. unarchive

==属于远程解压缩，而不是在本地直接解压缩==

 

官网文档示例用法

https://docs.ansible.com/ansible/latest/collections/ansible/builtin/unarchive_module.html

 

案例：

1. 解压缩 etc.tgz 到指定目录（远程解压）

~~~shell
# remote_src远程数据源
# 指定目录必须存在（file模块 + 指定path + state为目录参数 用于新建目录）
ansible all -m file -a "path=/tmp/etc_file state=directory"

# 解压缩（remote_src=yes参数表示存档文件已在远程系统上，而不是 Ansible 控制器本地文件）
ansible all -m unarchive -a "src=/tmp/etc.tgz dest=/tmp/etc_file/ remote_src=yes"

# 查看
ansible all -a "ls /tmp/etc_file/etc/"
~~~



2. 将管理机（ansible主机）本地的压缩文件，解压到远程机器上

~~~shell
# 在本地ansible主机，生成etc.tgz数据
cd / && tar -zcf /tmp/etc.tgz etc

# 远程解压到远程机器上
ansible all -m unarchive -a "src=/tmp/etc.tgz dest=/tmp/"

# 检查
ansible all -a "ls /tmp/etc/"
~~~



# 5、ansible 剧本命令（playbook）

- 将经常需要执行的任务写入一个文件（剧本）；
- 剧本中可以包含多个任务；
- 剧本写后，随时可以调用剧本来执行相关的任务命令；
- playbook 剧本要求按照 YAML 格式编写；
- ==适合执行周期性== 经常执行的复杂任务；
- 使用 `ansible-playbook xxx.yml` 来执行剧本脚本命令；



举例：

编写一个简单的ping剧本命令

~~~yaml
---
- hosts: 192.168.10.111
  tasks:
    - name: this is my first playbook
      ping:
~~~

<img src="assets\2-12.png">



> 注意：
>
> - hosts 由一个或多个组或主机组成（也可以是 ip 地址），逗号分隔；
> - tasks 由一个或多个任务组成，多个任务按顺序执行；
> - 可以使用 -f 选项自定义并发量；

~~~yaml
[root@localhost ~]# ansible-playbook test.yml
---
- hosts: test, webserver
  tasks:
    - name: This is my first playbook
      ping:
    - name: Run a shell command
      shell: touch ~/shell.txt
[root@localhost ~]# ansible-playbook test.yml -f 5
~~~



在一份 Playbook 中，可以有多个 Play、多个 Task 和 多个 Module

<img src="assets\2-13.png">



案例：

1. 编写playbook创建系统账户、账户属性、设置密码（花括号外面必须有双引号）

~~~shell
---
- hosts: 192.168.10.111
  tasks:
    - name: Add the user johnd
      user:
        name: johnd
        uid: 1040
        group: daemon
        password: "{{ '123' | password_hash('sha512')}}"
~~~

2. 安装软件、安装组包、升级软件

~~~yaml
---
- hosts: 192.168.10.111
  tasks:
    - name: install a list of software        	# 多个软件安装用数组的形式（加-符号）
      yum:
        name:
          - httpd
          - mariadb
          - mariadb-server
    - name: install a group of software    		# 安装组包
      yum:
        name: "@Development tools"
    - name: update software            			# 升级软件
      yum:
        name: '*'
        state: latest
~~~

3. 使用 debug 模块可以显示变量的值，可以辅助排错

~~~yaml
---
- hosts: 192.168.10.111
  tasks:
    - debug:
        var: ansible_all_ipv4_addresses
    - debug:
        msg: "主机名称是：{{ansible_hostname}}" 
    - debug:
        msg: "总内存大小：{{ansible_memtotal_mb}}"
~~~



# 6、ansible 变量定义

根据优先级排序的其中一部分变量（如下所示变量从上到下，优先级由低到高）

~~~bash
- Inventory 变量				# ----低
- Host Facts 变量
- Register 变量
- Playbook 变量
- Playbook 提示变量
- 变量文件
- 命令行变量					  # ----高
~~~



1、**Inventory 变量**

在主机清单配置文件中定义变量

~~~yaml
[root@localhost ~]# cat /etc/ansible/hosts
[test]
node1 myvar1="hello world" myvar2="content"

[proxy]
node2

[webserver]
node[3:4]

[webserver:vars]
yourname="john"
~~~



如同前面设置 ansible 密码认证定义的 ssh端口 和 远程服务器 root 密码那样

在 playbook 剧本中使用 `shell模块` 输出定义好的变量

~~~yaml
[root@localhost ~]# cat test.yml
---
- hosts: test
  tasks:
    - name: create a file with var
      shell: echo {{myvar1}} > /tmp/{{myvar2}}
- hosts: webservber
  tasks:
    - name: create a user with var
      user:
        name: "{{yourname}}"
~~~



2、**Host Facts 变量**

可以直接调用 ansible 收集的系统信息

~~~yaml
[root@localhost ~]# cat test.yml
---
- hosts: test
  tasks:
    - name: Use facts info
      copy:
        content: "{{ansible_hostname}}: {{ansible_bios_version}}"
        dest: /tmp/facts.txt
~~~



3、**Register 变量**

 可以将某个命令的执行结果保存至变量中

~~~yaml
[root@localhost ~]# cat test.yml
---
- hosts: test
  tasks:
    - name: save shell result to a variable
      shell: hostname
      register: myvar
    - name: print the variable's value through debug
      debug:
        msg: "{{myvar}}"			# 再用debug模块回显定义的变量myvar的值
~~~



4、**Playbook 变量**

使用 `vars` 关键词可以在 playbook 内定义变量

~~~yaml
[root@localhost ~]# cat test.yml
---
- hosts: test
  vars:
    iname: heal
    ipass: '123456'						# 注意密码必须是字符串，也需要引号
  tasks:
    - name: Use avariables create user
      user:
        name: "{{iname}}"
        password: "{{ipass |password_hash('sha512')}}"
~~~



5、**Playbook 提示变量**

根据提示输入变量的值

~~~yaml
[root@localhost ~]# cat test.yml
---
- hosts: test
  vars_prompt:
    - name: iname
      prompt: "请输入用户名"
      private: no						# 回显用户名
    - name: ipasswd
      prompt: "请输入密码"
      private: yes						# 不显示密码
  tasks:
    - name: Create a user
      user:
        name: "{{iname}}"
        password: "{{ipasswd |password_hash('sha512')}}"
~~~

<img src="assets\2-14.png">



6、**变量文件**

单独定义一个变量文件，在 playbook 中用 vars_files 调用该文件

~~~yaml
[root@localhost ~]# cat variables.yml
---
iname: cloud
ipass: '123456'

[root@localhost ~]# cat test.yml
---
- hosts: test
  vars_files: variables.yml
  tasks:
    - name: create user
      user:
        name: "{{iname}}"
        password: "{{ipass |password_hash('sha512')}}"
~~~



7、**命令行变量 **

执行 ansible-playbook 命令时使用 `-e` 参数定义变量

~~~yaml
[root@localhost ~]# cat test.yml
---
- hosts: test
  tasks:
    - name: create user
      user:
        name: "{{iname}}"
        password: "{{ipass |password_hash('sha512')}}"
        
[root@localhost ~]# ansible-playbook test.yaml -e iname="rose" -e ipass="123456"
~~~



# 7、ansible 模块应用

## 1. firewalld 模块

使用 firewalld 模块 设置防火墙策略

~~~yaml
[root@localhost ~]# cat test.yml
---
- hosts: 192.168.10.111
  tasks:
    - name: install firewalld
      yum:
        name: firewalld
        state: present
    - name: run firewalld
      service:
        name: firewalld
        state: started
        enabled: yes
    - name: set firewalld rule
      firewalld:
        port: 80/tcp
        permanent: yes				# 永久开启
        immediate: yes				# 立即开启
        state: enabled
~~~



## 2. template 模块

操作类似拷贝，但可以利用 Jinja2 模板引擎读取并修改变量内容



案例：

1. 给 webserver 主机拷贝首页，每个主机内容不同

~~~yaml
[root@localhost ~]# cat index.html
Welcome to {{ansible_hostname}} on {{ansible_ens33.ipv4.address}}.
# 模板文件中调用变量不需要双引号

[root@localhost ~]# cat test.yml
---
- hosts: 192.168.10.111
  tasks:
    - name: use template copy index.html to webserver.
      template:
        src: ~/index.html
        dest: /tmp/index.html
~~~

<img src="assets\2-14-1.png">



2. 拷贝自定义变量

~~~yaml
[root@localhost ~]# cat test.j2
{{welcome}} {{iname}} ...

[root@localhost ~]# cat test.yml
---
- hosts: 192.168.10.111
  vars:
    welcome: "hello"
    iname: "jack"
  tasks:
    - name: use template copy a file to remote host.
      template:
        src: ~/test.j2
        dest: /tmp/
~~~

<img src="assets\2-14-2.png">



## 3. 细讲 template 模块

Ansible 的 `template` 模块非常灵活，除了替换 HTML 文件（如 `index.html`）中的变量外，还可以用于多种配置文件、脚本和系统文件的动态生成。以下是两个典型应用场景及完整代码示例：



**场景 1：动态生成 Nginx 虚拟主机配置**

**需求**：根据不同的域名和端口生成 Nginx 配置

**文件结构**：

~~~bash
playbook/
├── templates/
│   └── nginx_vhost.j2    		# Jinja2 模板文件
├── vars/
│   └── web.yml           		# 变量定义文件
└── deploy_nginx.yml      		# Playbook
~~~

**① 模板文件** `templates/nginx_vhost.j2`

~~~jinja2
# 动态生成 Nginx 虚拟主机配置
server {
    listen {{nginx_port}};
    server_name {{server_name}};

    location / {
        root {{web_root}};
        index index.html;
    }

    # 根据变量决定是否开启 HTTPS 重定向
    {% if enable_ssl %}
    listen 443 ssl;
    ssl_certificate /etc/ssl/certs/{{ssl_cert}};
    ssl_certificate_key /etc/ssl/private/{{ssl_key}};
    {% endif %}
}
~~~

**② 变量文件** `vars/web.yml`

~~~yaml
nginx_port: 80
server_name: "example.com"
web_root: "/var/www/html"
enable_ssl: true
ssl_cert: "example.crt"
ssl_key: "example.key"
~~~

**③ Playbook** `deploy_nginx.yml`

~~~yaml
---
- hosts: webservers
  vars_files:
    - vars/web.yml
  tasks:
    - name: 生成 Nginx 配置
      template:
        src: templates/nginx_vhost.j2
        dest: /etc/nginx/sites-available/{{server_name}}.conf
      notify: 重启 Nginx					# 需要和handlers方法的name值一致

  handlers:
    - name: 重启 Nginx
      service:
        name: nginx
        state: restarted
# handlers方法的使用看下一章节：ansible高级语法
~~~



**场景 2：动态生成系统服务文件**

**需求**：为不同环境生成 Systemd 服务配置

**文件结构**：

~~~
playbook/
├── templates/
│   └── my_service.j2     		# Jinja2 模板文件
├── vars/
│   └── prod.yml          		# 生产环境变量
└── deploy_service.yml    		# Playbook
~~~

**① 模板文件** `templates/my_service.j2`

~~~jinja2
[Unit]
Description={{ service_description }}
After=network.target

[Service]
User={{ service_user }}
ExecStart={{ service_exec }} {% for arg in service_args %} {{ arg }} {% endfor %}
Restart={{ restart_policy }}

[Install]
WantedBy=multi-user.target
~~~

**② 变量文件** `vars/prod.yml`

~~~yaml
service_description: "My Production Service"
service_user: "appuser"
service_exec: "/opt/app/bin/start.sh"
service_args: ["--port=8080", "--log-level=debug"]
restart_policy: "always"
~~~

**③ Playbook** `deploy_service.yml`

~~~yaml
---
- hosts: prod_servers
  vars_files:
    - vars/prod.yml
  tasks:
    - name: 生成 Systemd 服务文件
      template:
        src: templates/my_service.j2
        dest: /etc/systemd/system/my_service.service
      notify: 重载 Systemd

  handlers:
    - name: 重载 Systemd
      systemd:
        daemon_reload: yes
~~~