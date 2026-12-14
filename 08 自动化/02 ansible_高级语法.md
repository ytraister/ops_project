# Ansible 进阶

# 1、ansible 高级语法

## 1. error 处理机制

默认 ansible 在遇到 error 会立刻停止 playbook

~~~yaml
[root@localhost ~]# cat test.yml
---
- hosts: 192.168.10.111
  tasks:
    - name: start a service that does not exist.
      service:
        name: hehe							# 没有这个服务
        state: started
    - name: touch a file.
      file:
        path: /tmp/service.txt
        state: touch
~~~

当目标主机没有这个 hehe 服务时，运行的 playbook 脚本将会失败，并立刻停止！

<img src="assets\2-15.png">



那么如何忽略报错部分，继续执行后面的任务呢？ ansible 的 `ignore_errors` 语法可以帮忙

~~~yaml
# 方法一：针对某个任务忽略错误
[root@localhost ~]# cat test.yml
---
- hosts: 192.168.10.111
  tasks:
    - name: start a service that does not exist.
      service:
        name: hehe							# 没有这个服务
        state: started
      ignore_errors: true					# 针对某个任务忽略错误
    - name: touch a file.
      file:
        path: /tmp/service.txt
        state: touch
~~~

~~~yaml
# 方法二：针对playbook全局忽略错误
[root@localhost ~]# cat test.yml
---
- hosts: 192.168.10.111
  ignore_errors: true						# 针对playbook全局忽略错误
  tasks:
    - name: start a service that does not exist.
      service:
        name: hehe							# 没有这个服务
        state: started
    - name: touch a file.
      file:
        path: /tmp/service.txt
        state: touch
~~~



## 2. handlers 触发任务

当某个任务需要依赖其他任务时怎么办？

- 可以通过 handlers 定义一组任务；
- 仅当某个任务触发（==notify==）handlers 时才执行相应的任务；
- 如果有多个 notify 触发执行 handlers 任务，也仅执行一次；
- 仅当任务的执行状态为 ==changed== 时 handlers 任务才执行；
- handlers 任务在所有其他任务都执行后才执行；



案例：

通过 notify 触发执行 handlers 任务

~~~yaml
[root@localhost ~]# cat test.yml
---
- hosts: 192.168.10.111
  tasks:
    - name: create directory
      file:
        path: /tmp/parents/subdir/	# 可递归创建文件夹
        state: directory
      notify: touch file			# notify后面名称必须和handlers中的任务名称一致
  handlers:
    - name: touch file
      file:
        path: /tmp/parents/subdir/new.txt
        state: touch
# 该触发任务，仅在第一次任务的执行状态为 changed 时 handlers 任务才执行
# 而多次执行该任务时，该任务状态不再是 changed，任务不会被执行
~~~



## 3. when 条件判断

- when 可以定义判断条件，条件为真时才执行某个任务；
- 常见条件操作符有：==、!=、>、>=、<、<= ；
- 多个条件可以使用 and 或 or 分割；
- when 表达式中调用变量不要使用 {{ }} ；



案例：

1. 远程主机剩余内存不足700M则关闭 NetworkManager 服务

~~~yaml
[root@localhost ~]# cat test.yml
---
- hosts: 192.168.10.111
  tasks:
    - name: check memory size
      service:
        name: NetworkManager
        state: stopped
      when: ansible_memfree_mb < 700
~~~

可以使用 `setup` 命令远程查看下有关内存的一些信息，再去做判断限制

~~~shell
[root@localhost ~]# ansible all -m setup |grep mem
	"ansible_memfree_mb": 304, 
	"ansible_memory_mb": {
	"ansible_memtotal_mb": 1819,
~~~



2. 判断操作系统，如果是 RedHat 8，则创建测试文件

~~~yaml
[root@localhost ~]# cat test.yml
---
- hosts: 192.168.10.111
  tasks:
    - name: touch a file
      file:
        path: /tmp/when.txt
        state: touch
      when: >
        ansible_distribution == "CentOS"
          and
        ansible_distribution_major_version == "8"
# ps： >符号支持多行输入，不保留换行符
~~~

依然可以使用 `setup` 命令远程查看下有关描述的一些信息，再去做判断限制

~~~shell
[root@localhost ~]# ansible all -m setup |grep distribution
	"ansible_distribution": "CentOS", 
	"ansible_distribution_file_parsed": true, 
	"ansible_distribution_file_path": "/etc/redhat-release", 
	"ansible_distribution_file_variety": "RedHat", 
	"ansible_distribution_major_version": "7", 
	"ansible_distribution_release": "Core", 
	"ansible_distribution_version": "7.9",
~~~



## 4. block 任务块

使用 block 可以将多个任务合并为一个组

~~~yaml
[root@localhost ~]# cat test.yml
---
- hosts: 192.168.10.111
  tasks:
    - name: define a group of tasks.
      block:
        - name: install httpd
          yum:
            name: httpd
            state: present
        - name: start httpd
          service:
            name: httpd
            state: started
            enabled: yes
      when: ansible_distribution == "CentOS"                                         
~~~



block 中还有两个参数可用：

- **rescue**：定义 block 任务执行失败时要执行的其他任务；
- **always**：定义无论 block 任务是否成功，都要执行的任务；

~~~yaml
[root@localhost ~]# cat test.yml
---
- hosts: 192.168.10.111
  tasks:
    - block:
        - name: touch a file test1.txt
          file:
            path: /tmp/test1.txt
            state: touch
      rescue:
        - name: touch a file test2.txt
          file:
            path: /tmp/test2.txt
            state: touch
      always:
        - name: touch a file test3.txt
          file:
            path: /tmp/test3.txt
            state: touch
~~~



**block也可作为 错误处理机制**

- **`block`**：定义 **可能出错的任务组**（如：部署操作）
- **`rescue`**：仅当 `block` 中 **任何任务失败 **时执行（用于回滚/告警）
- **`always`**：无论成功或失败 **都执行**（如：清理临时文件）



执行流程：

1. 若任务失败 → 触发 `rescue`（回滚+通知） → 执行 `always`
2. 若全部成功 → 跳过 `rescue` → 执行 `always`



## 5. loop 循环

很多任务都在用相同的模块？使用 loop 循环避免重复



案例：

1. 循环创建多个文件夹

~~~yaml
[root@localhost ~]# cat test.yml
---
- hosts: 192.168.10.111
  tasks:
    - name: mkdir multi directory.
      file:
        path: /tmp/{{item}}				# 注意！item是关键字，不能修改成其他
        state: directory
      loop:
        - School
        - Legend
        - Life
~~~

2. 循环创建多个用户（item是关键词，用户对loop进行循环）

~~~yaml
[root@localhost ~]# cat test.yml
---
- hosts: 192.168.10.111
  tasks:
    - name: create multi user.
      user:
        name: "{{item.iname}}"
        password: "{{item.ipass |password_hash('sha512')}}"
      loop:
        - {iname: 'term', ipass: '123456'}
        - {iname: 'amy', ipass: '654321'}
~~~



# 2、ansible vault

使用 `ansible-vault` 可以加密、解密 **敏感数据**

`encrypt`（加密）、`decrypt`（解密）、`view`（查看）



~~~shell
[root@localhost ~]# echo 123456 > data.txt

[root@localhost ~]# ansible-vault encrypt data.txt 		# 加密
New Vault password: 									# 加密时要自定义密码进行加密
Confirm New Vault password: 
Encryption successful

[root@localhost ~]# cat data.txt
$ANSIBLE_VAULT;1.1;AES256
66393166633933...
37623465353135...

[root@localhost ~]# ansible-vault view data.txt 		# 查看加密内容
Vault password: 										# 需要输入刚刚自定义的加密密码
123456
~~~



- 可以使用 `ansible-vault rekey` 修改加密的密码

~~~shell
[root@localhost ~]# ansible-vault rekey data.txt 		# 修改加密密码
Vault password: <旧密码>
New Vault password: <新密码>
Confirm New Vault password: <确认新密码>
Rekey successful

[root@localhost ~]# ansible-vault view data.txt 		# 查看加密内容
Vault password: 
123456
~~~



- 加密、解密每次都需要输入密码很麻烦，可以将密码写入到文件来调用

~~~shell
[root@localhost ~]# echo "this is secret data" > data.txt		# 需要加密的敏感数据
[root@localhost ~]# echo 123456 > pass.txt						# 加密的密码

[root@localhost ~]# ansible-vault encrypt --vault-id=pass.txt data.txt 		# 加密
Encryption successful

[root@localhost ~]# cat data.txt 
$ANSIBLE_VAULT;1.1;AES256
3663623138353037...
3730663532353961...

[root@localhost ~]# ansible-vault decrypt --vault-id=pass.txt data.txt 		# 解密
Decryption successful

[root@localhost ~]# cat data.txt 
this is secret data
~~~



- 传送敏感数据到远程数据

~~~shell
[root@localhost ~]# echo "this is secret data" > data.txt 
[root@localhost ~]# echo 123456 > pass.txt 

[root@localhost ~]# ansible-vault encrypt --vault-id=pass.txt data.txt 
Encryption successful

[root@localhost ~]# ansible all -m copy --vault-id=pass.txt -a "src=data.txt dest=/tmp/ mode=0600"
~~~

<img src="assets\2-16.png">



- playbook 调用敏感数据（账户名、密码等） 

这里 playbook剧本 没有引用 pass.txt 密码文件，而是使用 `ask-vault-pass` 询问密码进行解密操作

~~~shell
[root@localhost ~]# cat var.yml
iname: cloud
ipass: '123456'

[root@localhost ~]# ansible-vault encrypt var.yml 		# 加密
New Vault password: 									# 加密时要自定义密码进行加密
Confirm New Vault password: 
Encryption successful

[root@localhost ~]# cat vault.yml 						# 编辑playbook
---
- hosts: 192.168.10.111
  vars_files: var.yml
  tasks:
    - name: include vault data, create user.
      user:
        name: "{{iname}}"
        password: "{{ipass |password_hash('sha512')}}"

[root@localhost ~]# ansible-playbook --ask-vault-pass vault.yml	  # playbook调用敏感数据
Vault password: 								              # 输入刚刚加密时自定义的密码
...
~~~

<img src="assets\2-17.png">



# 3、ansible roles应用

在实际生产环境中，为了实现不同的功能，会编写大量的 playbook 文件。而且每个 playbook 还可能会调用其他文件（如变量文件）对于海量的、无规律的文件，管理起来非常痛苦！

然而 Ansible 从 1.2版本 开始支持 `Roles`。==Roles 是管理 ansible文件的 **一种规范目录结构**==

Roles会按照标准的规范，自动到特定的 目录 和 文件 中读取数据



比如创建了一个名称为：`user.example 的 Role`

其标准的目录结构如下所示：

<img src="assets\2-18.png">

- **defualts/main.yml**：定义变量的缺省值，优先级较低；
- **files目录**：存储静态文件的目录；
- **handlers/main.yml**：定义 handlers；
- **meta/main.yml**：写作者、版本等描述信息；
- **README.md**：整个角色（role）的描述信息；
- **tasks/main.yml**：定义任务的地方；
- **templates目录**：存放动态数据文件的地方（模板文件）；
- **tests目录**：`inventory` (测试清单)【通常里面只写 `localhost`】、`test.yml` (测试剧本)【仅在本机测试】
- **vars/main.yml**：定义变量，优先级高；



> ps：解释 tests 目录

<img src="assets\2-19.png">



## 1. 创建 role 角色

`ansible-galaxy` 命令可以创建、管理自己的 roles

~~~shell
[root@localhost ~]# mkdir roles

# 创建一个Role（名称为issue），该 Role 的目的是使用模板修改远程主机的 /etc/issue 文件
[root@localhost ~]# ansible-galaxy init roles/issue
- Role roles/issue was created successfully

# 查看目录结构
[root@localhost ~]# tree roles/issue/
roles/issue/
├── defaults
│   └── main.yml
├── files
├── handlers
│   └── main.yml
├── meta
│   └── main.yml
├── README.md
├── tasks
│   └── main.yml
├── templates
├── tests
│   ├── inventory			# 测试清单（一般填 localhost，指向 ansible 本地）
│   └── test.yml			# 测试剧本（仅在 ansible 本地跑一遍流程。即：调试的作用）
└── vars
    └── main.yml
~~~



## 2. 修改 role

~~~yaml
# 1、定义issue文件的模板文件
[root@localhost ~]# vim roles/issue/templates/issue.j2
This is the system {{ansible_hostname}}
Today's date is {{ansible_date_time.date}}
Contact to {{admin}}									# 调用自定义变量


# 2、定义变量文件
[root@localhost ~]# vim roles/issue/vars/main.yml 
---
# vars file for roles/issue
admin: yoyo@tedu.cn										# 自定义变量内容


# 3、修改任务文件，任务文件中不需要tasks关键字。且Role的各个文件之间相互调用不需要写路径
[root@localhost ~]# vim roles/issue/tasks/main.yml 
---
# tasks file for roles/issue
- name: delever issue file
  template:
    src: issue.j2
    dest: /etc/issue/issue.j2
~~~



## 3. 调用 role

在 playbook 中调用 role

- 方法一：在 role 相同目录下创建一个 playbook 调用；

~~~yaml
[root@localhost ~]# ls
anaconda-ks.cfg  issue.yml  roles					# playbook文件需要和Role在同一目录下

[root@localhost ~]# cat issue.yml 					# 编辑playbook，调用issue规则
---
- hosts: 192.168.10.111
  roles:
    - issue
#   - role2											# 支持加载多个role

[root@localhost ~]# ansible-playbook issue.yml 		# 在 playbook 中调用role
~~~



- 方法二：在 ansible.cfg 设置 roles_path=路径；

~~~shell
[root@localhost ~]# cat /etc/ansible/ansible.cfg
[defaults]
roles_path = /root/roles			   # roles文件存放的位置（默认在/etc/ansible/roles）

[root@localhost ~]# cat /tmp/issue.yml # 配完roles路径后，playbook文件无需在roles同一路径下
---
- hosts: 192.168.10.111
  roles:
    - issue							   # 编辑playbook，调用issue规则
#   - role2							   # 支持加载多个role

[root@localhost ~]# ansible-playbook /tmp/issue.yml
~~~



## 4. ansible-galaxy

==Ansible Galaxy== 是官方提供的一个共享 roles 平台

官网地址：https://galaxy.ansible.com（公共Roles仓库）



~~~shell
# 联网搜索roles
[root@localhost ~]# ansible-galaxy search "httpd"

# 查看roles基本信息
[root@localhost ~]# ansible-galaxy info acandid.httpd
Role: acandid.httpd
	description: Install httpd and ssl.
    commit: 623f857845c91ea2d7ea70f04bdbe07eab494d3e
	commit_message: Update README.md
	created: 2023-05-08T20:19:08.884946Z
	download_count: 1255
	github_branch: master
	github_repo: httpd
	github_user: acandid
	id: 398
	imported: 2019-05-17T21:34:52.742478-04:00
	modified: 2023-10-29T18:44:33.939592Z
	path: (u'/root/roles',)
	upstream_id: 40493
	username: acandid

# 下载roles到特定目录
[root@localhost ~]# ansible-galaxy install acandid.httpd -p /root/roles/
- downloading role 'httpd', owned by acandid
- downloading role from https://github.com/acandid/httpd/archive/master.tar.gz
- extracting acandid.httpd to /root/roles/acandid.httpd
- acandid.httpd (master) was installed successfully

# 列出本地有哪些roles
[root@localhost ~]# ansible-galaxy list -p roles/
# /root/roles
- issue, (unknown version)
- acandid.httpd, master
~~~



下载 roles 的方法：

使用 `ansible-galaxy install` 或者 编写 `requirements.yml` 文件

~~~shell
[root@localhost ~]# cat requirements.yml
# 格式一：直接从 Ansible Galaxy 官网下载
- src: acandid.httpd

# 格式二：从某个git服务器下载
- src: http://gitlab.com/xxx/xxx.git
  scm: git
  version: 56e00a54
  name: nginx-acme

# 格式三：下载tar包，支持http、https、file等
- src: http://example.com/myrole.tar
  name: myrole
  
[root@localhost ~]# ansible-galaxy install -r requirements.yml -p /root/roles/
- downloading role 'httpd', owned by acandid
- downloading role from https://github.com/acandid/httpd/archive/master.tar.gz
- extracting acandid.httpd to /root/roles/acandid.httpd
- acandid.httpd (master) was installed successfully
~~~



# 4、Ansible面试考点

1、请描述Ansible的工作流程和核心组件？

Ansible 采用无代理架构，核心分为：

1. **控制节点**：运行 Playbook，通过 SSH 协议推送任务
2. **Inventory**：定义目标主机分组（如：`[webservers]`）
3. **模块**：原子操作单元（如：`yum`, `copy`）
4. **Playbook**：YAML 格式的任务剧本

案例：当执行 `ansible-playbook deploy.yml` 时，Ansible 会解析 Playbook，通过 SSH 在目标机按顺序执行模块，并收集返回结果



2、什么情况下该用 Ad-hoc 命令而不是 Playbook？

Ad-hoc 适合 **临时简单任务**，如：快速检查服务状态

~~~shell
ansible webservers -m service -a "name=httpd state=started"
~~~



Playbook 适合 **复杂、可重复的运维场景**，如：自动化部署

~~~yaml
- hosts: webservers  
  tasks:  
    - name: Ensure Apache is installed  
      yum: name=httpd state=latest  
    - name: Start Apache  
      service: name=httpd enabled=yes state=started			# 同行缩写
~~~



3、如果同一变量在 `group_vars`、`host_vars ` 和 Playbook 中定义，哪个优先级最高？

Ansible变量优先级从低到高依次为：

1. Inventory 变量
2. `group_vars`
3. `host_vars`
4. Playbook中 `vars`
5. 命令行 `-e` 传递的变量（最高）

案例：通过 `ansible-playbook deploy.yml -e "app_version=1.2"` 可覆盖其他位置的 `app_version` 定义



4、如何管理云环境中的动态主机？

使用 **动态 Inventory 脚本** 对接云厂商API（比如：创建一个 dynamic_inventory.sh 文件）

~~~shell
#!/bin/bash  
# AWS EC2动态获取主机
aws ec2 describe-instances --query 'Reservations[*].Instances[*].PublicIpAddress' --output text  
~~~

配置 `ansible.cfg`：

~~~shell
[defaults]  
inventory = ./dynamic_inventory.sh
~~~

优势：自动发现节点，无需手动维护 Inventory 文件



关于阿里云 ecs 可以参考：https://help.aliyun.com/zh/ansible/use-dynamic-inventory



5、为什么修改Nginx配置后，Handler 有时不会触发重启？

Handler 仅在 **任务状态为changed** 时触发，且在所有普通任务执行完后 **一次性执行**

案例：

~~~yaml
tasks:  
  - name: Update config  
    template: src=nginx.conf.j2 dest=/etc/nginx/nginx.conf  
    notify: Restart Nginx  					# 只有配置文件变化时才触发  

handlers:  
  - name: Restart Nginx  
    service: name=nginx state=restarted  
~~~



6、如何用 Role 实现可复用的 MySQL 部署？

标准Role结构：

~~~bash
roles/mysql/  
├── defaults/    	# 低优先级变量  
├── tasks/       	# 主任务文件  
├── templates/   	# 配置文件模板  
└── handlers/    	# 处理器  
~~~

在 Playbook 中调用：

~~~yaml
- hosts: dbservers  
  roles:  
    - role: mysql  
      vars:  
        mysql_port: 3307  		# 覆盖默认变量  
~~~



7、如何在 Playbook 中实现优雅的错误恢复？

使用 `block` + `rescue` + `always ` 结构：

~~~bash
tasks:
  - block:
      - name: Deploy risky update
        command: /opt/app/update.sh
    rescue:
      - name: Rollback on failure
        git: repo=git://example.com/app.git dest=/opt/app version=v1.0
    always:
      - name: Notify result
        slack: msg="Deployment {{ 'failed' if failed else 'succeeded' }}"
~~~

- **`block`**：定义 **可能出错的任务组**（如：部署操作）
- **`rescue`**：仅当 `block` 中 **任何任务失败 **时执行（用于回滚/告警）
- **`always`**：无论成功或失败 **都执行**（如：清理临时文件）

执行流程：

1. 若任务失败 → 触发 `rescue`（回滚+通知） → 执行 `always`
2. 若全部成功 → 跳过 `rescue` → 执行 `always`



8、如何加速对1000台主机的任务执行？

1. **开启流水线**：`ansible.cfg` 中设置 `pipelining=True ` 减少SSH连接

2. **使用异步任务**：

   ~~~bash
   - command: /opt/long_running.sh  
     async: 300  			# 超时时间  
     poll: 0     			# 不等待结果
   ~~~

3. **分片执行**：`--limit` 参数分批操作

4. **Fact缓存**：配置 `fact_caching=jsonfile` 减少收集开销



9、如何安全地管理数据库密码？

使用 **Ansible Vault** 加密变量文件

~~~bash
ansible-vault create secrets.yml  		# 创建加密文件  
~~~

内容示例：

~~~
db_password: !vault |  
$ANSIBLE_VAULT;1.1;AES256  
623133653966623430613934643361633837643737646136336536343531313...  
~~~

运行时解密：

~~~bash
ansible-playbook deploy.yml --ask-vault-pass
~~~

最佳实践：将密码文件与 Playbook 分离存储



10、如何扩展 Ansible 功能？

可用 Python 开发自定义模块：

~~~python
#!/usr/bin/python  
from ansible.module_utils.basic import *  

def main():  
    module = AnsibleModule(argument_spec={})  
    module.exit_json(changed=True, msg="Hello World")  

if __name__ == '__main__':  
    main()  
~~~

保存为 `library/my_module.py`，Playbook 中直接调用：

~~~
- name: Test custom module  
  my_module:
~~~

**关键点**：必须实现 `exit_json()` / `fail_json()`方法



# 5、综合案例



## 1. 自动化部署Web集群

（ansible 服务器作为 master）



项目要求：

准备好另外4台服务器。ansible 服务器创建 Role，通过 role 完成项目（可能需要多个 role）

- 部署 nginx 调度器（node1）；
- 部署 2台LNMP 服务器（node2、node3），实现动态页面展示；
- 部署 MariaDB 数据库（node4）；



1、首先配置这几台设备的主机登录认证方式，这里使用 公钥认证

~~~shell
# 配置ssh密钥、传输公钥
ssh-keygen						# 需配置ssh密钥存放路径、设置密码保护
ssh-copy-id -i /root/.ssh/id_rsa.pub root@192.168.10.111
ssh-copy-id -i /root/.ssh/id_rsa.pub root@192.168.10.112
ssh-copy-id -i /root/.ssh/id_rsa.pub root@192.168.10.113
ssh-copy-id -i /root/.ssh/id_rsa.pub root@192.168.10.114

[root@localhost ~]# cat /etc/ansible/hosts
# node1
[nginx]
192.168.10.111

# node2、node3
[web]
192.168.10.[112:113]

# node4
[db]
192.168.10.114
~~~



2、创建 LNMP Role

~~~shell
[root@localhost ~]# cd /etc/ansible/roles/

[root@localhost /etc/ansible/roles]# ansible-galaxy init lnmp
- Role lnmp was created successfully

[root@localhost /etc/ansible/roles]# ls lnmp/
defaults  files  handlers  meta  README.md  tasks  templates  tests  vars
# files目录存放静态文件、nginx安装包
# templates目录存放html模板文件（用于lnmp服务器展示页面用）
# tasks目录存放任务代码
~~~



3、在files目录中，拷贝nginx源码文件、编写nginx源码编译安装脚本

~~~shell
[root@localhost /etc/ansible/roles]# cd lnmp/files/

[root@localhost /etc/ansible/roles/lnmp/files]# ls
install_nginx.sh  nginx-1.16.1.tar.gz

[root@localhost /etc/ansible/roles/lnmp/files]# cat install_nginx.sh
#!/bin/bash
conf="/usr/local/nginx/conf/nginx.conf"
yum -y install gcc pcre-devel openssl-devel make		# 安装相关必要软件
cd /tmp/
tar zxf nginx-1.16.1.tar.gz
cd nginx-1.16.1
./configure --with-http_ssl_module						# 编译
make && make install									# 安装

# 修改nginx.conf配置文件
sed -i '65,71s/#//' $conf					     # 定位到65-71行，取消注释，开启动态页面服务
sed -i '/SCRIPT_FILENAME/d' $conf				 # 删除含有 “SCRIPT_FILENAME” 的这一行
sed -i 's/fastcgi_params/fastcgi.conf' $conf	 # 将fastcgi_params，修改为fastcgi.conf
~~~

<img src="assets\2-20.png">



4、在template目录中，使用template模块，把模板网页文件拷贝到node3、node4。目的是实现html页面的动态展示

~~~shell
[root@localhost /etc/ansible/roles/lnmp]# cat templates/index.html 
Welcome to {{ansible_hostname}} on {{ansible_all_ipv4_addresses}}
~~~



5、编写 task 任务代码

~~~yaml
[root@localhost /etc/ansible]# cd roles/lnmp/tasks/

[root@localhost /etc/ansible/roles/lnmp/tasks]# cat main.yml 
---
# tasks file for lnmp
- name: copy nginx-1.16.1.tar.gz to webserver.
  copy:
    src: nginx-1.16.1.tar.gz
    dest: /tmp/
- name: install nginx through shell script.
  script: install_nginx.sh						# 使用script模块，调用nginx源码安装脚本；
  args:
    creates: /usr/local/nginx/sbin/nginx		# 使用creates命令，文件不存在时则创建
- name: copy index.html to webserver.
  template:
    src: index.html
    dest: /usr/local/nginx/html/index.html
- name: install php
  yum:											# 使用yum模块，安装php、db软件；
    name:
      - php
      - php-fpm
      - php-mysql
      - mariadb-devel
- name: run all service
  block:
    - service:									# 使用service模块，启动服务；
        name: php-fpm
        state: started
    - shell: /usr/local/nginx/sbin/nginx
      args:
        creates: /usr/local/nginx/logs/nginx.pid	# 使用creates命令，nginx没启动时创建
~~~



6、编写 playbook文件

~~~shell
# 记得查看ansible的ansible.cfg文件中，rooles_pat_path的地址是不是/etc/ansible/roles 这样playbook文件不用跟roles在同一目录下
[root@localhost /etc/ansible]# cat lnmp.yml 
---
- hosts: web					# web服务器（node2、node3）
  roles:
    - lnmp						# 执行roles里的lnmp规则
~~~



7、执行 playbook文件 并 测试

~~~shell
# tee ansible.log用于将playbook执行过程进行输出（因为ansible没有log日志存储，报错需自查）
[root@localhost /etc/ansible]# ansible-playbook lnmp.yml |tee ansible.log
~~~

<img src="assets\2-21.png">

~~~shell
# 进入到node3服务器进行查看 playbook 执行的结果是否成功
[root@node3 ~]# ls /usr/local/nginx/				# 查看nginx
client_body_temp  conf  fastcgi_temp  html  logs  proxy_temp  sbin  scgi_temp  uwsgi_temp

[root@node3 ~]# ss -nutlp |grep :80					# 查看端口
tcp    LISTEN     0      128       *:80                    *:*                   users:(("nginx",pid=725,fd=6),("nginx",pid=724,fd=6))

[root@node3 ~]# rpm -q php							# 查看php是否安装成功
php-5.4.16-48.el7.x86_64

[root@node3 ~]# rpm -q php-fpm
php-fpm-5.4.16-48.el7.x86_64

[root@node3 ~]# cat /usr/local/nginx/html/index.html 	# 查看index.html是否使用模板文件
Welcome to node3 on [u'192.168.10.113']
~~~



8、创建 Nginx Role

~~~shell
[root@localhost /etc/ansible]# ansible-galaxy init roles/proxy
- Role roles/proxy was created successfully

[root@localhost /etc/ansible]# cd roles/proxy/

[root@localhost /etc/ansible/roles/proxy]# ls
defaults  files  handlers  meta  README.md  tasks  templates  tests  vars
~~~



9、在files目录中，编写nginx源码编译安装脚本

~~~yaml
# 拷贝前面lnmp规则的files下的文件到proxy规则的files下
[root@localhost /etc/ansible/roles/proxy]# cp ../lnmp/files/* files/

[root@localhost /etc/ansible/roles/proxy]# ls files/
install_nginx.sh  nginx-1.16.1.tar.gz

# 稍作修改脚本内容
[root@localhost /etc/ansible/roles/proxy]# cat files/install_nginx.sh 
#!/bin/bash
conf="/usr/local/nginx/conf/nginx.conf"
yum -y install gcc pcre-devel openssl-devel make
cd /tmp/
tar zxf nginx-1.16.1.tar.gz
cd nginx-1.16.1
./configure --with-http_ssl_module
make && make install

# 在Nginx配置文件中匹配到http开头的行后，追加定义一个名为webs的负载均衡组，包含两个后端服务器
sed -i '/^http/a upstream webs { \n server 192.168.10.112;\n server 192.168.10.113;\n }\n' $conf
# 在Nginx配置文件的第49行插入反向代理指令，将所有请求转发到名为webs的upstream服务器组
sed -i '49i proxy_pass http://webs;' $conf
/usr/local/nginx/sbin/nginx						# 启动nginx
~~~



10、编写 task 任务代码、playbook文件

~~~yaml
[root@localhost /etc/ansible/roles/proxy]# cat tasks/main.yml 
---
# tasks file for roles/proxy
- name: copy source file to node1
  copy:
    src: nginx-1.16.1.tar.gz
    dest: /tmp/
- name: install nginx.
  script: install_nginx.sh						# 使用script模块，调用nginx源码安装脚本；
  args:
    creates: /us/local/nginx/sbin/nginx			# 使用creates命令，nginx没启动时创建

[root@localhost /etc/ansible/roles/proxy]# cd ../../

[root@localhost /etc/ansible]# cat proxy.yml
- hosts: nginx
  roles:
    - proxy

- hosts: db
  tasks:
    - name: install mariadb server.
      yum:
        name:
          - mariadb
          - mariadb-server
          - mariadb-devel
    - name: run mariadb server
      service:
        name: mariadb
        state: started
~~~



11、执行 playbook文件 并 测试

~~~shell
# tee ansible.log用于将playbook执行过程进行输出（因为ansible没有log日志存储，报错需自查）
[root@localhost /etc/ansible]# ansible-playbook proxy.yml |tee ansible.log
~~~

<img src="assets\2-22.png">

~~~shell
# 查询nginx代理服务器是否正常启动
[root@localhost /etc/ansible]# ansible nginx -m shell -a "ss -lntup |grep :80"

# 访问nginx代理服务器，nginx使用轮询方式展示访问结果（动态显示）
[root@localhost /etc/ansible]# curl http://192.168.10.111
Welcome to node2 on [u'192.168.10.112']

[root@localhost /etc/ansible]# curl http://192.168.10.111
Welcome to node3 on [u'192.168.10.113']

# 访问node4（db服务器）是否正常启动 mariadb服务
[root@localhost /etc/ansible]# ansible db -a "systemctl status mariadb"
~~~

<img src="assets\2-23.png">

至此，该案例项目完成！



## 2. 阿里云ECS自动化部署平台

项目描述：

设计并实现了一套自动化运维方案，通过 Ansible 与 阿里云SDK 结合，完成从云服务器（ECS）创建到应用部署的全流程自动化。主要功能包括：资源动态管理、标准化部署、异常处理与回滚



项目结构

~~~
project/
├── inventories/
│   ├── aliyun_ecs.py          # 动态Inventory脚本
│   └── group_vars/
│       └── all.yml            # 全局变量
├── library/
│   └── ali_ecs.py             # 自定义阿里云模块
├── roles/
│   ├── nginx/
│   │   ├── tasks/
│   │   │   └── main.yml
│   │   ├── templates/
│   │   │   └── nginx.conf.j2  # Jinja2模板
│   │   └── handlers/
│   │       └── main.yml
│   └── zabbix/
│       └── tasks/
│           └── main.yml
├── playbooks/
│   ├── deploy.yml             # 主部署Playbook
│   └── rollback.yml           # 回滚Playbook
└── vars/
    ├── secrets.yml            # 加密变量
    └── settings.yml           # 公共变量
~~~





- 动态资源管理（阿里云API + Ansible Inventory）

  - 使用 **阿里云Python SDK** 动态获取ECS实例信息（如IP、标签）
  - 编写 **动态Inventory脚本**，按业务标签（如`web`/`db`）自动分组主机
  - 通过 **Jinja2模板** 生成主机变量（如SSH端口、部署路径）

  

  动态Inventory脚本（inventories/aliyun_ecs.py）

  ~~~python
  #!/usr/bin/env python3
  import json
  from aliyunsdkcore.client import AcsClient
  from aliyunsdkecs.request.v20140526.DescribeInstancesRequest import DescribeInstancesRequest
  
  # 初始化客户端
  client = AcsClient(
      os.getenv('ALIYUN_AK'),
      os.getenv('ALIYUN_SK'),
      'cn-hangzhou'
  )
  
  def get_instances():
      request = DescribeInstancesRequest()
      request.set_PageSize(100)
      response = client.do_action_with_exception(request)
      return json.loads(response)['Instances']['Instance']
  
  def generate_inventory():
      inventory = {
          "_meta": {"hostvars": {}},
          "web": {"hosts": [], "vars": {"ansible_user": "ecs-user"}},
          "db": {"hosts": [], "vars": {"ansible_user": "admin"}}
      }
      
      for instance in get_instances():
          ip = instance['PublicIpAddress']['IpAddress'][0]
          for tag in instance['Tags']['Tag']:
              if tag['TagKey'] == 'role':
                  inventory[tag['TagValue']]['hosts'].append(ip)
                  inventory['_meta']['hostvars'][ip] = {
                      'private_ip': instance['InnerIpAddress']['IpAddress'][0]
                  }
      
      print(json.dumps(inventory))
  
  if __name__ == '__main__':
      generate_inventory()
  ~~~

  

- 标准化应用部署（Ansible Playbook）

  - 编写 **模块化Playbook**，完成Nginx/Tomcat安装、配置、服务启动
  - 使用 **template模块** 动态生成配置文件（如 `nginx.conf.j2`）
  - 通过 **Handler机制** 实现配置变更后自动重启服务

  

  模板文件（roles/nginx/templates/nginx.conf.j2）

  ~~~jinja2
  # {{ ansible_managed }}
  worker_processes {{ ansible_processor_vcpus }};
  
  events {
      worker_connections {{ worker_connections }};
  }
  
  http {
      server {
          listen {{ nginx_port }};
          server_name {{ server_name }};
          root {{ web_root }};
          
          {% if enable_ssl %}
          ssl_certificate /etc/ssl/{{ ssl_cert }};
          ssl_certificate_key /etc/ssl/{{ ssl_key }};
          {% endif %}
          
          location /status {
              stub_status;
          }
      }
  }
  ~~~

  

  任务文件（roles/nginx/tasks/main.yml）

  ~~~yaml
  - name: Install EPEL repo
    yum: 
      name: epel-release 
      state: present
    when: ansible_os_family == "RedHat"
  
  - name: Install Nginx
    package:
      name: nginx
      state: latest
  
  - name: Configure Nginx
    template:
      src: nginx.conf.j2
      dest: /etc/nginx/nginx.conf
    notify: Restart Nginx
  
  - name: Deploy index.html
    copy:
      content: "Hello from {{ inventory_hostname }}"
      dest: /usr/share/nginx/html/index.html
  ~~~

  

  主部署Playbook（playbooks/deploy.yml）

  ~~~yaml
  ---
  - hosts: localhost
    tasks:
      - name: Provision ECS instances
        ali_ecs:
          image_id: "{{ image_id }}"
          instance_type: "{{ instance_type }}"
          count: "{{ instance_count }}"
          tags:
            role: "{{ deploy_role }}"
        register: ecs_info
  
  - hosts: "tag_role_{{ deploy_role }}"
    vars_files:
      - ../vars/settings.yml
      - ../vars/secrets.yml
    roles:
      - role: nginx
        when: deploy_role == "web"
      - role: zabbix
        
    rescue:
      - name: Rollback on failure
        include_tasks: ../playbooks/rollback.yml
        
    always:
      - name: Send notification
        slack:
          token: "{{ slack_token }}"
          msg: "Deployment to {{ deploy_role }} {% if ansible_failed %}failed{% else %}succeeded{% endif %}"
  ~~~

  

- 监控与故障处理（Zabbix API + 异常回滚）

  - 调用 **Zabbix API** 自动注册新主机到监控系统。
  - 设计 **block/rescue/always** 流程

  

  监控集成（roles/zabbix/tasks/main.yml）

  ~~~yaml
  - name: Ensure Zabbix agent is installed
    yum: name=zabbix-agent state=present
  
  - name: Configure Zabbix agent
    template:
      src: zabbix_agentd.conf.j2
      dest: /etc/zabbix/zabbix_agentd.conf
    notify: Restart Zabbix Agent
  
  - name: Register host to Zabbix server
    uri:
      url: "http://zabbix.example.com/api_jsonrpc.php"
      method: POST
      body:
        jsonrpc: "2.0"
        method: "host.create"
        params:
          host: "{{ inventory_hostname }}"
          interfaces: [{
            "type": 1,
            "main": 1,
            "useip": 1,
            "ip": "{{ private_ip }}",
            "dns": "",
            "port": "10050"
          }]
          groups: [{"groupid": "2"}]
          templates: [{"templateid": "10104"}]
      headers:
        Content-Type: "application/json"
      status_code: 200
      timeout: 30
    register: zabbix_result
    until: zabbix_result.status == 200
    retries: 3
    delay: 10
  ~~~

  

  回滚Playbook（playbooks/rollback.yml）

  ~~~yaml
  - name: Get previous version
    command: git rev-parse HEAD~
    register: prev_commit
    delegate_to: localhost
  
  - name: Rollback code
    git:
      repo: "{{ code_repo }}"
      dest: "{{ deploy_path }}"
      version: "{{ prev_commit.stdout }}"
    
  - name: Clean failed deployment
    file:
      path: "{{ item }}"
      state: absent
    loop:
      - /tmp/deploy.lock
      - /var/tmp/partial_upload
  
  - name: Record failure
    lineinfile:
      path: /var/log/deploy_errors.log
      line: "FAILED: {{ ansible_date_time.iso8601 }} - Role {{ deploy_role }}"
  ~~~



- 关键配置文件

  全局变量（inventories/group_vars/all.yml）

  ~~~yaml
  # Nginx配置
  nginx_port: 80
  worker_connections: 1024
  web_root: /usr/share/nginx/html
  
  # 监控配置
  zabbix_server: zabbix.example.com
  monitoring_groups:
    - Linux servers
    - Web Servers
  ~~~

  

  加密变量（vars/secrets.yml）

  ~~~yaml
  $ANSIBLE_VAULT;1.1;AES256
  623133653966623430613934643361633837643737646136336536343531313...
  ~~~



- 部署执行流程

  初始化环境

  ~~~shell
  export ALIYUN_AK='your-access-key'
  export ALIYUN_SK='your-secret-key'
  ansible-playbook playbooks/deploy.yml -e "deploy_role=web instance_count=3"
  ~~~

  监控部署过程

  ~~~
  tail -f /var/log/ansible.log
  ~~~

  验证部署

  ~~~
  ansible web -m uri -a "url=http://localhost/status return_content=yes"
  ~~~

  

- 考点：

  - **动态Inventory的实现原理？**

    脚本需输出 JSON 格式的 Inventory 结构，Ansible 通过解析该结果获取主机列表

  - **动态Inventory脚本的输出格式是什么？**

    需返回JSON格式，包含主机组与IP列表，例如：（Ansible会解析该JSON动态生成Inventory）

    ~~~json
    {"web": {"hosts": ["1.1.1.1"], "vars": {"ansible_user": "root"}}}  
    ~~~

    

  - **`notify`和`handler`的执行机制？**

    ~~~yaml
    tasks:
      - template: src=file.conf.j2 dest=/etc/file.conf
        notify: Restart Service  				# 仅在文件内容变化时触发
    handlers:
      - name: Restart Service
        systemd: name=service state=restarted
    ~~~

  - **如何保证Playbook的幂等性？**

    关键点：

    - 使用Ansible核心模块（如`yum`、`systemd`）的幂等特性
    - 避免直接使用`command`/`shell`模块执行非幂等命令

  - **如何处理敏感信息（如AK/SK）？**

    ~~~shell
    ansible-vault encrypt vars/secrets.yml  				# 加密存储
    ansible-playbook deploy.yml --ask-vault-pass  			# 运行时解密
    ~~~

  - **若部署中途失败，如何设计回滚机制？**

    ~~~yaml
    - block:
        - name: Deploy new version
          command: /opt/deploy.sh
      rescue:
        - name: Rollback
          git: repo=git@example.com/app.git dest=/opt/app version=v1.0
      always:
        - name: Cleanup
          file: path=/tmp/deploy.lock state=absent
    ~~~
