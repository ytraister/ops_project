# Jira & Concluence

# 1、摘要

**JIRA**

是目前比较流行的基于 Java 架构的项目管理系统

是集项目计划、任务分配、需求管理、错误跟踪于一体的商业软件



**Confluence**

一款用于小组知识共享、管理的软件。软件主要应用范围为小组间的信息共享、文档 与 idea 的分享

软件以网站的模式呈现，每个页面均可由授权用户编辑，而页面上所有的改动都将被系统所保存



JIRA 和 Confluence 是Atlassian旗下的两款重要产品，它们可以完美配合使用：

1. **无缝集成**：
   - 可以直接在 Confluence 页面中嵌入 JIRA 问题和看板；
   - 在 JIRA 中可以直接链接到相关的 Confluence 文档；
   - 两者共享用户管理 和 权限系统；
2. **典型使用场景**：
   - 使用 JIRA 进行项目管理/问题跟踪；
   - 使用 Confluence 记录项目文档、会议记录和知识库；
   - 在 Confluence 中编写需求文档并直接链接到 JIRA 中的相关任务；
3. **数据关联**：
   - 可以在 Confluence 中创建 JIRA 问题宏，实时显示 JIRA 问题状态；
   - JIRA 的发布说明可以自动关联 Confluence 中的发布文档；



**在企业中使用 Jira + Confluence 较为常见，而且二者往往都是配套一起部署和使用**



# 2、原生方式部署

**实验环境**

| 系统       | ip              | java | mysql  | jira   | confluence | 开放端口       |
| ---------- | --------------- | ---- | ------ | ------ | ---------- | -------------- |
| centos 7.8 | 192.168.100.101 | 11   | 8.0.36 | 9.11.3 | 8.5.9      | 3306 8080 8090 |



**系统时间校验**

```shell
yum -y install ntp ntpdate
ntpdate ntp1.aliyun.com
date
```

```shell
# 定时同步
crontab -e
*/5 * * * * /usr/sbin/ntpdate ntp1.aliyun.com > /dev/null 2>&1; /sbin/hwclock -w
```



## 1. 基础环境安装

**1、安装 Java**

~~~bash
# 安装java11
yum install -y java-11-openjdk-devel

# 验证安装
java -version
~~~



**2、安装 mysql**

1. 安装

~~~bash
mkdir /opt/install
cd /opt/install

# 下载安装包
wget https://downloads.mysql.com/archives/get/p/23/file/mysql-8.0.36-linux-glibc2.17-x86_64.tar.xz

# 解压缩
tar -xf mysql-8.0.36-linux-glibc2.17-x86_64.tar.xz
mv mysql-8.0.36-linux-glibc2.17-x86_64 /usr/local/mysql-8.0.36
~~~

~~~bash
# 创建存储数据的目录和相关用户
mkdir -p /usr/local/mysql-8.0.36/data

groupadd mysql
useradd -M mysql -g mysql -s /sbin/nologin
chown -R mysql:mysql /usr/local/mysql-8.0.36
~~~

~~~bash
# 安装
/usr/local/mysql-8.0.36/bin/mysqld --user=mysql --basedir=/usr/local/mysql-8.0.36 --datadir=/usr/local/mysql-8.0.36/data/ --initialize
# 保存好最后一行的密码
# ... password is generated for root@localhost: )xxxxx
~~~



2. 修改配置文件

~~~bash
cp /etc/my.cnf /etc/my.cnf.bak
~~~

~~~bash
# vim /etc/my.cnf
[mysqld]
port = 3306
basedir=/usr/local/mysql-8.0.36
datadir=/usr/local/mysql-8.0.36/data
socket=/tmp/mysql.sock
character-set-server=utf8mb4 
collation-server=utf8mb4_bin
default-storage-engine=INNODB
max_allowed_packet=256M 
innodb_log_file_size=2GB
transaction-isolation=READ-COMMITTED
binlog_format=row
log-bin-trust-function-creators=1

[mysqld_safe]
log-error=/var/log/mysqld.log
pid-file=/var/run/mysqld/mysqld.pid
~~~



3. 初始化文件

- 初始化 log 文件，防止没有权限

~~~bash
cd /var/log/
vim mysqld.log
:wq

chmod 777 mysqld.log
chown mysql:mysql mysqld.log
~~~

- 初始化 pid 文件，防止没有权限

```shell
mkdir /var/run/mysqld
cd /var/run/mysqld
vim mysqld.pid
:wq

chmod 777 mysqld.pid
chown mysql:mysql mysqld.pid
```



4. 启动 并设置开机自启

~~~bash
/usr/local/mysql-8.0.36/support-files/mysql.server start
~~~

~~~bash
# 复制启动脚本到资源目录
cp /usr/local/mysql-8.0.36/support-files/mysql.server /etc/init.d/mysqld

# 增加mysqld服务控制脚本执行权限
chmod +x /etc/init.d/mysqld

# 将mysqld服务加入到系统服务
chkconfig --add mysqld

# 检查mysqld服务是否已经生效
chkconfig --list mysqld

# 可以执行如下命令查看mysql运行情况
service mysqld status

# 重启命令
service mysqld restart
~~~



5. 数据库配置

- 建立 mysql 链接文件

~~~bash
ln -s /usr/local/mysql-8.0.36/bin/mysql /usr/bin
~~~

- 登录 mysql 并修改管理员密码

~~~bash
mysql -uroot -p'-MZQDifu:06q'

# 这里测试环境，所以密码设置比较简单，实际生产环境密码请设置复杂一点。
ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY 'xxxpass!2026';
FLUSH PRIVILEGES;
~~~



## 2. Jira 安装

**1、创建 jiradb 数据库，和 jirauser 用户**

~~~bash
mysql -uroot -p'xxxpass!2026';

-- 创建jiradb库
CREATE DATABASE jiradb CHARACTER SET utf8 COLLATE utf8_bin;

-- 这里mysql和jira是在同一个服务器，所以使用了localhost，如果不在同一个服务器，可以使用 % 来代替localhost
CREATE USER 'jira'@'localhost' IDENTIFIED BY 'jirapass!2026';

-- 给权限
GRANT ALL PRIVILEGES ON jiradb.* TO 'jira'@'localhost' WITH GRANT OPTION;

-- 刷新一下
FLUSH PRIVILEGES;

-- 查看是否授权成功
SHOW GRANTS FOR jira@localhost;

-- 退出
exit;
~~~



**2、下载并安装**

~~~bash
cd /opt/install

# 下载 jira
wget https://product-downloads.atlassian.com/software/jira/downloads/atlassian-jira-software-9.11.3-x64.bin

# 下载 mysql-connector 驱动
wget https://downloads.mysql.com/archives/get/p/3/file/mysql-connector-j-8.0.33.tar.gz
tar -xf mysql-connector-j-8.0.33.tar.gz
~~~

~~~bash
# 安装 jira
chmod +x atlassian-jira-software-9.11.3-x64.bin

./atlassian-jira-software-9.11.3-x64.bin
# 一直回车即可，有个地方需要输入一下y
~~~



**3、配置**

- 配置data目录

```shell
cd /opt/atlassian/jira
mkdir data
vim atlassian-jira/WEB-INF/classes/jira-application.properties

# 修改如下：
jira.home = /opt/atlassian/jira/data
```

- 添加 mysql-connector 驱动

```shell
cp /opt/install/mysql-connector-j-8.0.33/mysql-connector-j-8.0.33.jar /opt/atlassian/jira/lib/
```

- 创建jira用户，给定jira权限

```shell
sudo useradd -r -s /bin/nologin jira
sudo chown -R jira:jira /opt/atlassian/jira/data
sudo chmod -R 750 /opt/atlassian/jira/data
```



**4、配置 systemd 服务**

```shell
# 之前安装已启动了，手动关闭启动它
ls /etc/init.d | grep jira
service jira stop
rm -rf /etc/init.d/jira

# 配置systemd服务文件
sudo vim /etc/systemd/system/jira.service
```

```shell
[Unit]
Description=Atlassian JIRA
After=syslog.target network.target

[Service]
Type=forking
User=jira
Group=jira
Environment="JAVA_HOME=/usr/lib/jvm/java-11-openjdk-11.0.23.0.9-2.el7_9.x86_64"
Environment="JIRA_HOME=/opt/atlassian/jira/data"
PIDFile=/opt/atlassian/jira/work/catalina.pid
ExecStart=/opt/atlassian/jira/bin/start-jira.sh
ExecStop=/opt/atlassian/jira/bin/stop-jira.sh
TimeoutStartSec=300
Restart=on-failure 
RestartSec=30s
LimitNOFILE=65536

[Install]
WantedBy=multi-user.target
```

```shell
# 重新加载配置文件
systemctl daemon-reload

# 启动
systemctl start jira
# 查看状态
systemctl status jira
# 设置开机自启
systemctl enable jira
```



**5、访问配置**

- 访问服务 `http://服务器ip:8080`，如有需要，可以设置语言为中文；

- 点击 **我将设置它自己**，然后 **下一步** ；

- 配置数据库，这里面的配置可根据实际情况配置，然后点击 **测试连接**，测试成功之后点击 **下一步**；

  <img src="assets\29-1.png" width="80%" align="left">

- 设置 **标题** 和 **URL**（URL 自动根据本机地址生成的，一般不需要修改，除非需要自定义端口）；

  <img src="assets\29-2.png" width="80%" align="left">

- 添加许可证，这里根据 **服务器ID**（可 jira 官网申请试用许可证）；

  <img src="assets\29-3.png" width="80%" align="left">

  ```shell
  # 以下是使用破解的方法破解许可证，实际环境建议使用正版购买许可证
  
  # 1.下载 atlassian-agent.jar(破解用)，上传到/opt/install
  # 安装包见 /install 目录
  
  # 2.配置agent
  mv atlassian-agent.jar /opt/atlassian/
  chmod 644 /opt/atlassian/atlassian-agent.jar
  
  vim /opt/atlassian/jira/bin/setenv.sh
  # 文件末尾加入这行
  export JAVA_OPTS="-javaagent:/opt/atlassian/atlassian-agent.jar ${JAVA_OPTS}"
  
  
  # 3.生成的许可证信息，直接复制于jira页面提交即可
  cd /opt/atlassian/
  java -jar atlassian-agent.jar -p jira -m aaa@bbb.com -n my_name -o https://zhile.io -s BZZ7-4RTO-PGN2-6LHW
  
  # 参数介绍
  # -p jira(安装的是jira产品)，具体的可以根据-p进行参考
  # -m aaa@bbb.com(随意写) -n my_name(随意写)
  # -o https://zhile.io (随意写)
  # -s BW1O-L7IF-RF5I-2IGL (即jira显示的服务器ID)
  java -jar atlassian-agent.jar -p jira -m test@abc.com -n jiratest -o https://zhile.io -s BV87-PUKZ-PXY8-OBRD
  
  # 若生成的破解许可证无效，可以重新生成几个或者重启jira再试试
  ```

- 设置管理员（jira 和 confluence 最好设置相同的管理员账号和密码）；

  <img src="assets\29-4.png" width="80%" align="left">

- 设置邮箱通知（这里作为演示，就不使用）；

- 设置使用语言（根据自己实际情况设置，这里我设置成中文）；

- 设置管理员头像（pass）；

- 然后就配置完成了；

- 可以创建一个新项目；

- 然后在右上角的设置图标 - 应用程序 可以看到许可证信息了；

  <img src="assets\29-5.png">

  

## 3. Confluence 安装

confluence 官网下载地址：https://www.atlassian.com/zh/software/confluence/download-archives



**1、创建 confluencedb 数据库，和 confluenceuser 用户**

```mysql
# 创建confluence数据库、创建对应账户并授权
mysql -uroot -p<数据库登录密码>

-- 创建confluence库
CREATE DATABASE confluencedb CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;

-- 这里mysql和jira是在同一个服务器，所以使用了localhost，如果不在同一个服务器，可以使用 % 来代替localhost
CREATE USER 'confluenceuser'@'localhost' IDENTIFIED BY 'test123456';

-- 给完整的权限
GRANT ALL PRIVILEGES ON confluencedb.* TO 'confluenceuser'@'localhost' WITH GRANT OPTION;

-- 刷新一下
FLUSH PRIVILEGES;

-- 查看是否授权成功
SHOW GRANTS FOR confluenceuser@localhost;

-- 退出
exit;
```



**2、下载并添加相关配置**

```shell
cd /opt/install

wget https://www.atlassian.com/software/confluence/downloads/binary/atlassian-confluence-8.5.9.tar.gz
tar zxf atlassian-confluence-8.5.9.tar.gz
mv atlassian-confluence-8.5.9 ../atlassian/confluence

cd /opt/atlassian/confluence
mkdir data
vim confluence/WEB-INF/classes/confluence-init.properties

# 添加如下：
confluence.home=/opt/atlassian/confluence/data
```

```shell
# 添加mysql-connector驱动
cp /opt/install/mysql-connector-j-8.0.33/mysql-connector-j-8.0.33.jar /opt/atlassian/confluence/confluence/WEB-INF/lib/
```



**3、配置 systemd 服务**

```shell
sudo vim /etc/systemd/system/confluence.service
```

```shell
[Unit]
Description=Atlassian Confluence
After=syslog.target network.target

[Service]
Type=forking
User=root
Group=root
Environment="JAVA_HOME=/usr/lib/jvm/java-11-openjdk-11.0.23.0.9-2.el7_9.x86_64"
Environment="JRE_HOME=/usr/lib/jvm/java-11-openjdk-11.0.23.0.9-2.el7_9.x86_64"
ExecStart=/opt/atlassian/confluence/bin/start-confluence.sh
ExecStop=/opt/atlassian/confluence/bin/stop-confluence.sh
PIDFile=/opt/atlassian/confluence/work/catalina.pid
Restart=on-failure
RestartSec=30s

[Install]
WantedBy=multi-user.target
```

```shell
# 重新加载配置文件
systemctl daemon-reload

# 启动
systemctl start confluence
# 查看状态
systemctl status confluence
# 设置开机自启
systemctl enable confluence
```



**4、访问配置**

- 访问服务 `http://服务器ip:8090`，如有需要，可以设置语言为中文；

- 点击 **产品安装**，然后 **下一步** ；

- 添加许可证，这里根据 **服务器ID**（可 jira 官网申请试用许可证）；

  <img src="assets\29-6.png" width="80%" align="left">

  ```shell
  # 以下是使用破解的方法破解许可证，实际环境建议使用正版购买许可证
  
  # 1.下载 atlassian-agent.jar(破解用)，上传到/opt/install
  # 安装包见 /install 目录
  
  # 2.配置agent
  mv atlassian-agent.jar /opt/atlassian/
  chmod 644 /opt/atlassian/atlassian-agent.jar
  
  vim /opt/atlassian/confluence/bin/setenv.sh
  # 文件末尾加入这行
  export JAVA_OPTS="-javaagent:/opt/atlassian/atlassian-agent.jar ${JAVA_OPTS}"
  
  # 3.生成的许可证信息，直接复制于jira页面提交即可
  cd /opt/atlassian/
  java -jar atlassian-agent.jar -p conf -m test@abc.com -n conftest -o https://zhile.io -s BR1X-UTUQ-4WZH-WS5M
  
  # 若生成的破解许可证无效，可以重新生成几个或者重启jira再试试
  ```

- 设置你的数据库，选择 **我自己的数据库**；

- 设置您的数据库（通过连接字符串、数据库url、输入用户名、密码）；

  <img src="assets\29-7.png" width="80%" align="left">

- 加载内容，选择 **示范站点**；

  <img src="assets\29-8.png" width="80%" align="left">

- 配置系统管理员账户（选择 **在Confluence中管理用户和组**，后期可以手动再配置与 Jira 连接 ）；

  <img src="assets\29-9.png" width="80%" align="left">

- 配置系统管理员账户（jira 和 confluence 最好设置相同的管理员账号和密码）；

  <img src="assets\29-10.png" width="80%" align="left">

- 设置成功！

- 创建空间（可以为每个团队创建一个空间）；

  <img src="assets\29-11.png" width="50%" align="left">

  <img src="assets\29-12.png">



## 4. Jira 和 Confluence 交互

### a. Confluence 关联 Jira

> ps：jira 和 confluence 最好设置相同的管理员账号和密码



- 登录 confluence 管理员账号下；

- 依次点击右上角的 **设置** > **用户管理** > 点击左侧最下面的 **管理** 中的 **应用程序链接** -> **创建链接**；

  <img src="assets\29-13.png" width="60%" align="left">

- 然后添加 jira 的url地址，根据提示进行添加配置即可（提示中会跳到 jira 界面里，相继添加 confluence 的地址）

  <img src="assets\29-14.png" width="50%" align="left">

  <img src="assets\29-15.png">

- 链接成功后，可在web界面中来回切换 jira 或 confluence 应用

  <img src="assets\29-16.png" width="50%" align="left">



### b. Crowd 安装

**Atlassian Crowd 的作用** 是管理来自多个目录（如：Active Directory、LDAP 等）的用户，并在一个位置控制应用身份验证权限。

它为用户提供一组统一的用户名和密码，以便他们可以轻松登录所有需要访问的应用程序。

此外，Crowd 还与 Jira、Confluence 和 Bitbucket 等所有 Atlassian 产品无缝集成，提供单点登录 (SSO) 体验。



**1、创建 crowddb 数据库，和 crowduser 用户**

```mysql
# 创建confluence数据库、创建对应账户并授权
mysql -uroot -p<数据库登录密码>

-- 创建confluence库
CREATE DATABASE crowddb CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;

-- 这里mysql和jira是在同一个服务器，所以使用了localhost，如果不在同一个服务器，可以使用 % 来代替localhost
CREATE USER 'crowduser'@'localhost' IDENTIFIED BY 'test123456';

-- 给完整的权限
GRANT ALL PRIVILEGES ON crowddb.* TO 'crowduser'@'localhost' WITH GRANT OPTION;

-- 刷新一下
FLUSH PRIVILEGES;

-- 查看是否授权成功
SHOW GRANTS FOR crowduser@localhost;

-- 退出
exit;
```



**2、下载并并添加相关配置**

```shell
cd /opt/install
wget https://www.atlassian.com/software/crowd/downloads/binary/atlassian-crowd-5.1.3.tar.gz
tar zxf atlassian-crowd-5.1.3.tar.gz -C /opt/atlassian/
mv /opt/atlassian/atlassian-crowd-5.1.3 /opt/atlassian/crowd

cd /opt/atlassian/crowd
mkdir data
vim crowd-webapp/WEB-INF/classes/crowd-init.properties

# 修改如下：
crowd.home=/opt/atlassian/crowd/data
```

```shell
# 添加 mysql-connector 驱动
cp /opt/install/mysql-connector-j-8.0.33/mysql-connector-j-8.0.33.jar /opt/atlassian/crowd/crowd-webapp/WEB-INF/lib/
```



**3、添加用户权限**

```shell
# 创建crowd用户，给定crowd权限
useradd -r -s /bin/nologin crowd
chown -R crowd:crowd /opt/atlassian/crowd /opt/atlassian/crowd/data
chmod -R 755 /opt/atlassian/crowd/apache-tomcat/work
```



**4、配置 systemd 服务**

```shell
sudo vi /etc/systemd/system/crowd.service
```

```shell
[Unit]
Description=Atlassian Crowd
After=syslog.target network.target

[Service]
Type=forking
User=crowd
Group=crowd
Environment="JAVA_HOME=/usr/lib/jvm/java-11-openjdk-11.0.23.0.9-2.el7_9.x86_64"
Environment="CROWD_HOME=/opt/atlassian/crowd/data"
PIDFile=/opt/atlassian/crowd/apache-tomcat/work/catalina.pid
WorkingDirectory=/opt/atlassian/crowd/apache-tomcat/bin
ExecStart=/opt/atlassian/crowd/start_crowd.sh
ExecStop=/opt/atlassian/crowd/stop_crowd.sh
TimeoutStartSec=300
Restart=on-failure
RestartSec=30s
LimitNOFILE=65536

[Install]
WantedBy=multi-user.target
```

```shell
# 重新加载配置文件
systemctl daemon-reload

# 启动
systemctl start crowd
# 查看状态
systemctl status crowd
# 设置开机自启
systemctl enable crowd
```



**5、访问配置**

- 访问服务 `http://服务器ip:8095`；

- 点击 **Set Up Crowd**，进入下一步；

- 添加许可证，这里根据 **服务器ID**（可 jira 官网申请试用许可证）；

  ```shell
  # 以下是使用破解的方法破解许可证，实际环境建议使用正版购买许可证
  
  # 1.下载 atlassian-agent.jar(破解用)，上传到/opt/install
  # 安装包见 /install 目录
  
  # 2.配置agent
  mv atlassian-agent.jar /opt/atlassian/
  chmod 644 /opt/atlassian/atlassian-agent.jar
  
  vim /opt/atlassian/crowd/apache-tomcat/bin/setenv.sh
  # 文件末尾加入这行
  export JAVA_OPTS="-javaagent:/opt/atlassian/atlassian-agent.jar ${JAVA_OPTS}"
  
  
  # 3.生成的许可证信息，直接复制于jira页面提交即可
  cd /opt/atlassian/
  java -jar atlassian-agent.jar -p crowd -m test@abc.com -n crowdtest -o https://crowdtest.com -s BVPF-HOLS-3MYR-1Y27
  
  # 若生成的破解许可证无效，可以重新生成几个或者重启crowd再试试
  ```

- 进入到 **Crowd installation**，选择 **New installation**；

  <img src="assets\29-17.png" align="left">

- 数据库配置；

  <img src="assets\29-18.png">

- 配置 **Option**；

  <img src="assets\29-19.png" width="80%" align="left">

- 配置 **内部目录**（用于存放内部用户的目录）；

  <img src="assets\29-20.png" width="80%" align="left">

- 配置管理员账号（建议设置跟 jira、confluence 不同的管理员账户，如：root）；

- 安装其他拓展应用（pass，不安装）；



### c. Crowd 配置用户同步

通过此方法集成后，用户、组以及用户和组的关系都在 Crowd 系统中存储，但各个系统的权限仍由各系统控制，也可在 Jira 和 Confluence 中添加和删除用户



1、在Crowd中，将其它系统中的用户、组以及用户和组的关系同样在Crowd中创建一份

- 比如本例以 Jira 和 Confluence 与 Crowd 集成为例，Jira 和 Confluence 的环境如下：
  - jira 默认有2个组：jira-administrators、jira-software-users，Jira 默认管理员admin都属于这2个组；
  - confluence 默认也有两个组：confluence-administrators、confluence-users，confluence 默认管理员admin都属于这2个组；



- 在Crowd中，添加上面的所有用户、组以及用户和组的关系

  - 添加组（依次创建上面4个组）：

    <img src="assets\29-21.png" width="90%" align="left">

  - 添加用户（添加admin用户，与 Jira、Confluence 同步）：

    <img src="assets\29-22.png" width="60%" align="left">

  - 设置用户和组的关系（将 admin 添加到前面创建的4个组中）：

    <img src="assets\29-23.png" width="60%" align="left">

- 这样，在 Crowd中创建了 admin 用户，而且关联到 Jira、Confluence 的组中



**2、在Crowd中，添加 Application（供 Jira 和 Confluence 的连接)**

- 添加 Jira 连接通道

  <img src="assets\29-24.png" width="80%" align="left">

  <img src="assets\29-25.png" align="left">

  

- 添加 Confluence 连接通道

  同上模仿操作即可。



**3、在 Jira 中，配置 Jira 用户和组 来自Crowd**

- 在 Jira 中，建一个 Crowd 类型的用户目录

  【Jira 后台】>【用户管理】>【用户目录】里添加个 Crowd 类型的用户目录

  <img src="assets\29-26.png" width="40%" align="left">

  <img src="assets\29-27.png" width="80%" align="left">

- 在 Jira 中，同步用户目录并将顺序调为第一

  <img src="assets\29-28.png" width="70%" align="left">

- 在 Jira 中，禁用 Jira 内部用户目录

  <img src="assets\29-29.png" align="left">



**4、在 Confluence 中，配置 Confluence 用户和组 来自Crowd**

- 在 Confluence 中，建一个 Crowd 类型的用户目录

  【Confluence后台】>【用户&安全】>【用户目录】里添加个Crowd类型的用户目录

  <img src="assets\29-30.png" width="40%" align="left">

  <img src="assets\29-31.png" align="left">

- 在 Confluence 中，同步用户目录并将顺序调为第一（同 Jira 操作步骤）

- 在 Confluence 中，禁用 Confluence 内部用户目录（同 Jira 操作步骤）



5、可尝试在 Crowd 中创建新的用户，并在 Jira 和 Confluence 中 **同步** 用户目录后，查看用户信息

<img src="assets\29-32.png">



### d. Crowd 配置SSO单点登录

以上步骤已经完成了 Jira、Confluence 与 Crowd 的用户集成，但还没实现 SSO 单点登录（即登录 Jira 后访问Confluence 时也自动登录了，反过来也一样）。

在没设置单点登录之前现在他们虽然是用一套用户，但是 Jira 和 Confluence 会互t的，只能登录一个系统

接下来实现单点登录：



1、复制 Crowd 安装目录下的 /client/conf/crowd.properties 到下面对应程序目录

```shell
cd /opt/atlassian/crowd/
cp client/conf/crowd.properties ../jira/atlassian-jira/WEB-INF/classes/crowd.properties
cp client/conf/crowd.properties ../confluence/confluence/WEB-INF/classes/crowd.properties
```



2、修改 crowd.properties 配置文件如下：

- ```
  vim /opt/atlassian/jira/atlassian-jira/WEB-INF/classes/crowd.properties
  ```

<img src="assets\29-33.png" align="left">



- ```
  vim /opt/atlassian/confluence/confluence/WEB-INF/classes/crowd.properties
  ```

<img src="assets\29-34.png" align="left">



3、修改 seraph-config.xml 配置文件如下：

```shell
vim /opt/atlassian/jira/atlassian-jira/WEB-INF/classes/seraph-config.xml
# 95行取消注释
# 100行进行注释
```

<img src="assets\29-35.png" align="left">



```shell
vim /opt/atlassian/confluence/confluence/WEB-INF/classes/seraph-config.xml
# 52行取消注释
# 47行进行注释
```

<img src="assets\29-36.png" align="left">



4、重启 Jira 和 Confluence，至此完成单点登录，可以登录 Jira，然后打开 Confluence 看看是否为自动登录



# 3、Docker方式部署

服务器配置至少满足 4核 + 16G内存 + 200G存储，且采用 Docker方式安装，运行与管理更方便

| 系统   | IP            | Mysql | Jira   | Confluence |
| ------ | ------------- | ----- | ------ | ---------- |
| Docker | 192.168.2.109 | 8.0   | 11.3.7 | 10.2.13    |

```bash
mkdir -p /opt/atlassian/{jira,confluence,mysql,agent}
cd /opt/atlassian

# 下载 MySQL 驱动包
wget -O agent/mysql-connector.jar https://repo1.maven.org/maven2/com/mysql/mysql-connector-j/8.0.33/mysql-connector-j-8.0.33.jar

# 下载 atlassian-agent.jar 许可证破解包（找v1.3.1版本）
# 将 atlassian-agent.jar 放入到 /opt/atlassian/agent/ 目录下
# 用 unzip -t 检查一下该包有没有问题
unzip -t agent/atlassian-agent.jar

# 赋予目录对应权限，防止容器内 Java 进程因 UID 限制无法写入数据
chmod -R 777 /opt/atlassian/jira
chmod -R 777 /opt/atlassian/confluence
chmod -R 777 /opt/atlassian/agent
```



## 1. 环境准备

Docker、docker-compose 安装教程（略）



**项目路径**

```bash
/opt/atlassian/
├── /agent
|	├── atlassian-agent.jar		# 许可证破解包
|	└── mysql-connector.jar		# mysql驱动包
├── /confluence
├── /jira
├── /mysql
└── docker-compose.yml
```

```yaml
# docker-compose.yml
services:
  atlassian-db:
    image: mysql:8.0
    container_name: atlassian-db
    restart: always
    command: 
      - --transaction-isolation=READ-COMMITTED
      - --character-set-server=utf8mb4
      - --collation-server=utf8mb4_bin
      - --max-allowed-packet=268435456
      - --innodb-log-file-size=2147483648
      - --log-bin-trust-function-creators=1
    environment:
      MYSQL_ROOT_PASSWORD: xxxpass!2026
      MYSQL_DEFAULT_AUTHENTICATION_PLUGIN: mysql_native_password
    volumes:
      - /opt/atlassian/mysql:/var/lib/mysql
    network_mode: host

  jira:
    image: atlassian/jira-software:11.3.7
    container_name: jira
    restart: always
    depends_on:
      - atlassian-db
    environment:
      - JVM_MINIMUM_MEMORY=2048m
      - JVM_MAXIMUM_MEMORY=4096m
      - JAVA_OPTS=-javaagent:/var/atlassian/application-data/agent/atlassian-agent.jar -Datlassian.upm.signature.check.disabled=true
    volumes:
      - /opt/atlassian/jira:/var/atlassian/application-data/jira
      - /opt/atlassian/agent:/var/atlassian/application-data/agent
      - /opt/atlassian/agent/mysql-connector.jar:/opt/atlassian/jira/atlassian-jira/WEB-INF/lib/mysql-connector.jar
    network_mode: host

  confluence:
    image: atlassian/confluence:10.2.13
    container_name: confluence
    restart: always
    depends_on:
      - atlassian-db
    environment:
      - JVM_MINIMUM_MEMORY=2048m
      - JVM_MAXIMUM_MEMORY=4096m
      - JAVA_OPTS=-javaagent:/var/atlassian/application-data/agent/atlassian-agent.jar -Datlassian.upm.signature.check.disabled=true
    volumes:
      - /opt/atlassian/confluence:/var/atlassian/application-data/confluence
      - /opt/atlassian/agent:/var/atlassian/application-data/agent
      - /opt/atlassian/agent/mysql-connector.jar:/opt/atlassian/confluence/confluence/WEB-INF/lib/mysql-connector.jar
    network_mode: host
```

> 容器部署时网络一定要选择 host主机模式，避免Confluence底层的 **「网络回源/自我请求」** 机制作怪（丢包）



**启动容器**

在 `/opt/atlassian` 目录下执行命令拉起服务

```bash
docker compose up -d
```



## 2. 配置MySQL

等待约 10 秒钟 MySQL 完全启动后，可以使用容器内命令行直接连入 MySQL：

```bash
# 使用刚才在 Compose 里设置的 root_password_here 登录
docker exec -it atlassian-db mysql -uroot -p'xxxpass!2026'
```

```mysql
-- 1. 创建 Jira 库与专用账号
CREATE DATABASE jiradb CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;
CREATE USER 'jira'@'%' IDENTIFIED WITH mysql_native_password BY 'jiradb_pass!2026';
GRANT ALL PRIVILEGES ON jiradb.* TO 'jira'@'%';

-- 2. 创建 Confluence 库与专用账号
CREATE DATABASE confluencedb CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;
CREATE USER 'confluence'@'%' IDENTIFIED WITH mysql_native_password BY 'confdb_pass!2026';
GRANT ALL PRIVILEGES ON confluencedb.* TO 'confluence'@'%';

-- 刷新生效并退出
FLUSH PRIVILEGES;
EXIT;
```



## 3. 基础系统激活

分别访问 `http://<服务器IP>:8080` (Jira) 、 `http://<服务器IP>:8090` (Confluence)

1、连接数据库时，需要分别操作如下：

- **Jira**：选择 ==MySQL==，主机填：localhost，端口 3306，数据库名填 jiradb，用户名填 jira，对应设置的密码；

  <img src="assets\29-37.png" width="85%" align="left">

- **Confluence**：选择 ==MySQL==，==By connection string==，URL默认会生成（附上数据库名称：confluencedb）,然后再输入用户名 confluence，以及对应设置的密码 即可；

<img src="assets\29-38.png" width="85%" align="left">

2、来到License页面，复制网页上的 **Server ID**，在宿主机执行以下命令算号，将生成的 Key 贴回网页即可完成激活：

```bash
# Jira算号
docker exec -it jira java -jar /var/atlassian/application-data/agent/atlassian-agent.jar -d -m test@test.com -n Test -o Test -p jira -s "你的Jira-Server-ID"

# Confluence算号
docker exec -it confluence java -jar /var/atlassian/application-data/agent/atlassian-agent.jar -d -m test@test.com -n Test -o Test -p conf -s "你的Confluence-Server-ID"

# 记得记住这两个Server-ID！！！ 后续破解应用插件也要用到！！！
# 如果忘记了。可在 系统界面的 设置 > 一般配置 > 管理 找到 系统信息，查看其服务器ID
```

<img src="assets\29-39.png" width="80%" align="left">

3、完成初始化步骤后，在右上角的设置图标 - 应用程序 可以看到许可证信息：

<img src="assets\29-40.png">



## 4. 存储与备份

**Jira 的存储路径**

- **容器内路径**：`/var/atlassian/application-data/jira`
- **宿主机路径**： `/opt/atlassian/jira`
- **主要子目录说明**：
  - `/opt/atlassian/jira/data/attachments/`：**所有工单的附件**（最重要，占空间最大）
  - `/opt/atlassian/jira/caches/`：系统索引（如果搜索搜不到，通常要清理这里）

**Confluence 的存储路径**

- **容器内路径**：`/var/atlassian/application-data/confluence`
- **宿主机路径**：👉 `/opt/atlassian/confluence`
- **主要子目录说明**：
  - `/opt/atlassian/confluence/attachments/`：**所有知识库页面的附件、图片**（最重要）
  - `/opt/atlassian/confluence/index/`：搜索索引



Jira 和 Confluence **默认都会自动开启本地定时备份**，它们各自的机制和路径如下：

**Jira 的自动备份**

- **是否自动**：默认开启。每天凌晨 2 点左右，Jira 会自动将所有数据（不含附件，仅包含数据库结构和文本数据）打包成一个 `.xml.gz` 的压缩包
- **宿主机备份路径**：`/opt/atlassian/jira/export/backups`



**Confluence 的自动备份**

- **是否自动**：默认开启。每天凌晨 2 点，Confluence 会自动将全量数据（包含数据库文本，**但不包含附件**）打包备份
- **宿主机备份路径**： `/opt/atlassian/confluence/backups`
- *注意：Confluence 会默认保留最近 5 次的备份，旧的会自动循环删除*



无论是 Jira 还是 Confluence 的默认自动 XML 备份，**都不会备份上传的图片、PDF、Word 等附件**！

备份建议：

**备份数据库**：用 `docker exec atlassian-db mysqldump ...` 导出数据库的 `.sql` 文件

**备份附件和配置文件**：直接把宿主机的 `/opt/atlassian/jira` 和 `/opt/atlassian/confluence` 目录打包



## 5. Crowd安装

**Atlassian Crowd** 是用来管理来自多个目录（如：AD域，LDAP 等）的用户，并在一个位置控制应用身份验证权限

它为用户提供一组统一的用户名和密码，以便他们可以轻松登录所有需要访问的应用程序

此外，Crowd 还与 Jira、Confluence 和 Bitbucket 等所有 Atlassian 产品无缝集成，提供单点登录 (SSO) 体验



关于 Docker方式部署安装 Crowd，后续查资料补充。主要用法可参考前面 **原生安装的 Crowd安装** 介绍



# 4、安装应用插件

1、**直接网页安装**：进入系统的 `管理 -> 应用/插件管理 -> 查找新应用`，直接在搜索框搜你想要的插件（比如： *ScriptRunner* 或 *Draw*），点击 **In-app Purchase** 或 **Try it free**，它就会自动下载并安装到你的系统中；



2、**插件激活（算号）**：因为是收费插件，安装完后网页会提示 “许可证无效” 或 “需要输入 Key”。此时只需要获取该插件的 **App Key**（在已安装插件列表展开就能看到，比如 `com.onresolve.jira.plugin.Plugins2Chrono`）；

<img src="assets\29-41.png">



3、**命令行生成插件 Key**：

```
# 以在 Jira 中激活 ScriptRunner 插件为例：

# 原生方式安装的生成插件key
cd /opt/atlassian/
java -jar atlassian-agent.jar -p <插件的App Key> -m test@abc.com -n Test -o Test -s <你的Jira-Server-ID> 


# Docker方式安装的生成插件key
# 在宿主机运行以下命令（依然用原来的 Server ID，只需要改 -p 参数为插件的 App Key）
docker exec -it jira java -jar /var/atlassian/application-data/agent/atlassian-agent.jar \
  -d \
  -m test@test.com \
  -n Test \
  -o Test \
  -p com.onresolve.jira.plugin.Plugins2Chrono \  # <- 这里填插件的App Key
  -s "你的Jira-Server-ID"                       	# <- 这里依然填Jira的Server ID
```



4、**填入网页**：把生成的这串长密钥，直接复制粘贴到网页上该插件的 `License Key` 输入框里点击保存，插件就变成永久激活状态了。后续升级插件也直接在网页点 “更新” 即可；



# 5、补充

## 1. PDF导出字体格式

解决 Confluence 导出PDF格式文件不显示中文解决办法



可从网上搜索字体进行下载（推荐 SimSun.ttf），然后使用管理员账号登陆 Confluence，选择 **设置** > **一般配置** 找到 **PDF导出语言支持** ，选择下载好的的 .ttf 字体文件进行安装即可

安装后，导出的pdf文件里的中文就能正常显示了

<img src="assets\29-42.png">



## 2. Confluence预览中文附件出现乱码

自行下载字体（推荐 SimSun.ttf）

```bash
# 创建目录
docker exec -it confluence /bin/bash
mkdir /usr/share/fonts/chinese
exit

# 挂载字体
docker cp <宿主机字体路径> <容器ID>:/usr/share/fonts/chinese

# 刷新字体缓存
docker exec -it -u 0 <容器ID> fc-cache -fv
```

```bash
# 进入容器内部
docker exec -it confluence /bin/bash

# 清空缓存文件
rm -rf /var/atlassian/application-data/confluence/viewfile/*
rm -rf /var/atlassian/application-data/confluence/thumbnails/*
rm -rf /var/atlassian/application-data/confluence/shared-home/dcl-document/*
rm -rf /var/atlassian/application-data/confluence/shared-home/dcl-document_hd/*
rm -rf /var/atlassian/application-data/confluence/shared-home/dcl-thumbnail/*
```

```bash
# 重启服务
docker compose restart confluence
```

