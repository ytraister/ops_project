# CICD

# 1、简介

**DevOps**

DevOps（Development & Operations）==是一种软件开发与运维的一体化协作理念==。它强调打破 开发团队 与 运维团队 之间的传统壁垒，通过文化转型、自动化工具链和持续反馈，实现软件的 **快速交付、高频率部署与稳定运行**。其核心价值在于提升业务响应速度，并让质量与安全贯穿整个生命周期



**CI/CD**

而 CI/CD（Continuous Integration / Continuous Delivery & Deployment）是 DevOps 理念落地的 **核心自动化实践**，涵盖从代码提交到生产上线的全流程。其中：

- **持续集成（CI）**：开发人员频繁向主干合并代码，每次合并均触发自动化构建与测试，用以快速发现集成错误；
- **持续交付（CD）**：在 CI 基础上，将验证通过的制品自动部署至预发布环境，确保任何时刻均可手动审批上线；
- **持续部署（CD）**：进一步自动化，将通过所有测试的变更直接自动发布至生产环境；



**核心流程**

Code（代码提交） > Build（构建打包） > Test（测试） > Deploy（部署）> Monitor（监控）

为了保证整体流程可以高效的完成，各个阶段都有比较常见的工具，如下图所示：

<img src="assets/1-1.png" width="80%" align="left">

1. 开发团队制定开发计划、开发周期；
2. 开发团队编写 Code ，并提交代码到版本控制工具（如：Git、SVN）；
3. 当软件发布到 Git 之后并制定好一个Git版本，代码即可通过 Maven/Gradle 工具构建成一个可运行的软件；
4. 对软件功能的测试（手动测试 + 自动化工具测试）；
5. 测试成功后，将代码发布到运维手中；
6. 运维团队会通过 Docker、K8S 等进行容器化部署软件；
7. 运维团队再通过监控软件（如：Zabbix、Prometheus）去监控整个部署情况；

以上就是整个软件的生命周期，当完成某个版本之后，后期可能还要再次迭代升级，就需要核心工具 **Jenkins** 让整个流程一直跑下去



# 2、服务器配置需求

环境准备（至少 3台服务器分工合作）

|         | IP            | 应用场景               | 安装应用                    |
| ------- | ------------- | ---------------------- | --------------------------- |
| GitLab  | 192.168.2.100 | 代码仓库               | GitLab                      |
| Jenkins | 192.168.2.101 | CICD 自动化构建        | Jenkins、Maven、Jdk、Nodejs |
| Centos  | 192.168.2.168 | 目标服务器（测试发布） | Nginx、Jdk、Docker          |



# 3、Code 阶段

在code阶段，需要将不同版本的代码存储到⼀个仓库中，常⻅的版本控制⼯具就是 **SVN** 或者 **Git**

这⾥将 ==采⽤ Git 作为版本控制⼯具，GitLab 作为远程仓库==

<img src="assets/1-2.png">

Git、GitLab 安装 （略）



# 4、Build 阶段

整个 Build 构建阶段，都会在 Jenkins中自动跑构建流程。需要下载构建工具到 Jenkins 指定目录下



构建 Java 项⽬的⼯具⼀般有两种选择，⼀个是Maven（常用），⼀个是Gradle

构建 Vue、React 项目的工具是 NPM



## 1. Java 项目工具

需要用到 **Maven、JDK** 工具

这⾥将选择 **Maven** 作为项⽬的编译⼯具。并且安装好 **JDK8**



Maven 下载地址：

https://archive.apache.org/dist/maven/maven-3/

JDK 下载地址：

https://bell-sw.com/pages/downloads/#jdk-8-lts 、https://www.oracle.com/java/technologies/downloads/



## 2. 前端 项目工具

需要用到 **NodeJS** 工具

由于前端项目可能有 Vue1、Vue2、React 等原生打包方法，他们的 NodeJS 版本也会不同

如：`Node-V12` (用于 Vue 1)、`Node-V14` (用于 Vue 2)、`Node-V18` (用于 Vue3) 等

后面将会把他们统一在 Jenkins 中下载、添加，并全局配置

NodeJS 下载地址：https://mirrors.tuna.tsinghua.edu.cn/nodejs-release/ 、https://nodejs.org/dist/



# 5、Jenkins

持续集成、持续部署的⼯具很多，其中 ==Jenkins 是⼀个开源的持续集成平台==

==Jenkins 涉及到将编写完的代码发布到测试环境 和 生产环境的任务，并且还涉及到构建项目等任务==

Jenkins 需要⼤量的插件保证⼯作，安装成本较⾼，使用 Docker 方式安装更高效、便捷



## 1.  Jenkins 安装

1、Docker 方式安装 Jenkins

```shell
# 拉取Jenkins镜像
docker pull jenkins/jenkins
```

```shell
# 创建jenkins目录
root@ubuntu2204:~# mkdir -p /opt/jenkins
root@ubuntu2204:~# cd /opt/jenkins/

# 创建数据卷data目录，将jenkins数据映射到此目录中，并赋予写权限
root@ubuntu2204:/opt/jenkins# mkdir data
root@ubuntu2204:/opt/jenkins# chmod -R a+w data/

# 在该路径下准备docker-compose.yaml⽂件
root@ubuntu2204:/opt/jenkins# vim docker-compose.yml
```

```yaml
# 编写docker-compose.yml
services:
  jenkins:
    image: jenkins/jenkins
    container_name: jenkins
    restart: always
    ports:
      - 8000:8080
      - 50000:50000
    volumes:
      - ./data/:/var/jenkins_home/
```

```shell
# 后台启动容器
root@ubuntu2204:/opt/jenkins# docker-compose up -d
Creating network "jenkins_default" with the default driver
Creating jenkins ... done

# 查看jenkins是否启动
root@ubuntu2204:/opt/jenkins# docker ps
CONTAINER ID   IMAGE       COMMAND          CREATED      STATUS     PORTS      NAMES
ab77c515d29b   jenkins/jenkins   "/usr/bin/tini -- /u…"   3 seconds ago   Up 3 seconds   0.0.0.0:50000->50000/tcp, [::]:50000->50000/tcp, 0.0.0.0:8000->8080/tcp, [::]:8000->8080/tcp   jenkins

# 查看运行日志
root@ubuntu2204:/opt/jenkins# docker-compose logs -f
```



由于 Jenkins 需要下载⼤量插件内容，但是由于默认下载地址下载速度较慢，需要重新设置下载地址为国内镜像站

```shell
# 编辑 data 目录下的 hudson.model.UpdateCenter.xml 文件，修改url的值
root@ubuntu2204:/opt/jenkins# vim data/hudson.model.UpdateCenter.xml
<?xml version='1.1' encoding='UTF-8'?>
<sites>
  <site>
    <id>default</id>
    <url>https://mirrors.huaweicloud.com/jenkins/update-center.json</url>
  </site>
</sites>

# 如上，替换为华为云镜像
```



重启 jenkins 后，访问 Jenkins 网址（http://192.168.2.101:8000）

```shell
docker restart jenkins
```

<img src="assets/1-3.png" align="left" width="80%">



2、查看密码并登录Jenkins

```shell
root@ubuntu2204:/opt/jenkins/data# docker exec -it jenkins /bin/bash
jenkins@ab77c515d29b:/$ cat /var/jenkins_home/secrets/initialAdminPassword
6ab84e681bfa4ddfb83a812b3a9bd0e3
```



3、选择 **推荐安装** 的插件（会自动下载 Git、SSH Build Agents等）

下载完毕设置信息进入首页（可能会出现下载失败的插件，可跳过）



4、创建第一个管理员用户（我这里创建一个 root 用户）



5、实例配置（默认就已经是 本地 Jenkins ip地址+端口号）

Welcome to Jenkins！

<img src="assets/1-4.png">



## 2. Jenkins 插件

可以到 Jenkins 主页，找到右上角的 **Manage Jenkins**，往下拉，找到 **Plugins**，在 **Available plugins** 中搜索需要下载的插件（倘若刚刚安装过程中  Git、SSH Build Agents 插件安装失败，可搜索插件重装）

> 遇到下载失败可以重新尝试下载，或者修改镜像源再重启容器试试！！！

<img src="assets/1-5.png">

必装插件：

- Git 插件：用于 ==远程下载代码用==；
- Git Parameter 插件：用于 ==Git 动态参数化构建，筛选分支、标签等==；
- Publish Over SSH 插件：用于 ==指定目标服务器可以实现远程部署==；
- NodeJS 插件：用于 ==管理前端环境的管理器==；
- Pipeline Utility Steps 插件：用于 ==读取 Json/Yaml/Properties 等配置文件==；
- Copy Artifact 插件：用于 ==获取当前任务历史构建的包，回滚用==；
- Blue Ocean 插件：现代化流水线界面，可用于 ==直观看出哪个Jenkins用户构建了该流水线（可选）==；



## 3. Jenkins 配置

将下载好的 **JDK**、**Maven**、**NodeJS** 等配置在 Jenkins 中的全局配置下

且 `Publish Over SSH` 插件，用于指定目标服务器可以实现远程部署

目标服务器需要有 Docker、Nginx 等环境（我这里用 2.168 服务器进行测试）

> 若 /opt/jenkins/data 目录下没有 tools 文件夹，则需 docker exec -it jenkins /bin/bash 进入容器内部创建并添加



### a. 配置 JDK

```bash
# 以 jdk-1.8 版本举例
cd /opt/jenkins/data/tools
wget https://download.bell-sw.com/java/8u232/bellsoft-jdk8u232-linux-amd64.tar.gz
tar zxf bellsoft-jdk8u232-linux-amd64.tar.gz --transform='s/jdk8u232/jdk-1.8/' -C .
rm -rf bellsoft-jdk8u232-linux-amd64.tar.gz

# 以 jdk-21 版本举例
cd /opt/jenkins/data/tools
wget https://download.oracle.com/java/21/latest/jdk-21_linux-x64_bin.tar.gz
tar zxf jdk-21_linux-x64_bin.tar.gz --transform='s/jdk-21.0.11/jdk-21/' -C .
rm -rf jdk-21_linux-x64_bin.tar.gz
```



定位到 Jenkins 主页，找到右上角的 **Manage Jenkins**，往下拉，找到 **全局工具配置**

1. **添加 JDK**： 找到 **JDK installations** 栏目，点击 **Add JDK**
   - **Name**: 填 jdk8
   - **取消勾选**：自动安装
   - **安装目录**：填写 JDK 的安装路径（如：/var/jenkins_home/tools/jdk-1.8）基于 Jenkins 容器内路径
2. **重复操作**： 再次点击 **Add JDK**，添加 jdk21

<img src="assets\1-6.png">



### b. 配置 Maven

```bash
# 以 maven-3.6 版本举例
cd /opt/jenkins/data/tools
wget https://archive.apache.org/dist/maven/maven-3/3.6.3/binaries/apache-maven-3.6.3-bin.tar.gz
tar zxf apache-maven-3.6.3-bin.tar.gz --transform='s/apache-maven-3.6.3/maven-3.6/' -C .
rm -rf apache-maven-3.6.3-bin.tar.gz

# 以 maven-3.9 版本举例
cd /opt/jenkins/data/tools
wget https://archive.apache.org/dist/maven/maven-3/3.9.12/binaries/apache-maven-3.9.12-bin.tar.gz
tar zxf apache-maven-3.9.12-bin.tar.gz --transform='s/apache-maven-3.9.12/maven-3.9/' -C .
rm -rf apache-maven-3.9.12-bin.tar.gz
```



配置 maven 信息

```bash
# 以 maven-3.6 版本举例
cd /opt/jenkins/data/tools/maven-3.6/conf
cp settings.xml settings.xml.bak
sudo vim settings.xml
```

~~~xml
# 清空不需要的注释内容
# 1.配置 Maven 的阿里云镜像
# 2.配置 Maven 的jdk8编译插件（同理jdk21也是按照如下形式，将1.8改为21即可）

<?xml version="1.0" encoding="UTF-8"?>

<settings xmlns="http://maven.apache.org/SETTINGS/1.2.0"
          xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
          xsi:schemaLocation="http://maven.apache.org/SETTINGS/1.2.0 https://maven.apache.org/xsd/settings-1.2.0.xsd">
  <mirrors>
    <mirror>
	  <id>aliyunmaven</id>
	  <mirrorOf>*</mirrorOf>
	  <name>aliyun</name>
	  <url>https://maven.aliyun.com/repository/public</url>
    </mirror>
  </mirrors>

  <profiles>
    <profile>
	  <id>jdk8</id>
	  <activation>
	    <activeByDefault>true</activeByDefault>
	    <jdk>1.8</jdk>
	  </activation>
	  <properties>
	    <maven.compiler.source>1.8</maven.compiler.source>
	    <maven.compiler.target>1.8</maven.compiler.target>
	    <maven.compiler.compilerVersion>1.8</maven.compiler.compilerVersion>
	  </properties>
    </profile>
  </profiles>

  <activeProfiles>
    <activeProfile>jdk8</activeProfile>
  </activeProfiles>
</settings>
~~~



定位到 Jenkins 主页，找到右上角的 **Manage Jenkins**，往下拉，找到 **全局工具配置**

**添加 Maven**： 找到 **Maven installations** 栏目，点击 **Add Maven**

- **Name**: 填 maven3.6
- **取消勾选**：自动安装
- **安装目录**：填写 Maven 的安装路径（如：/var/jenkins_home/tools/maven-3.6）基于 Jenkins 容器内路径



### c. 配置 NodeJS

首先，安装关于 Jenkins 的 NodeJS 插件，地址：https://plugins.jenkins.io/nodejs/

| **环境类型**    | **框架版本**        | **核心构建工具**   | **推荐版本**           | **关键依赖处理**                              |
| ------------------- | ------------------- | ------------------ | ------------------------------ | ---------------------------------------------- |
| **现代 H5/Web** | **Vue 3.x**         | **Vite 6.x / 7.x** | **Node 20.x / 22.x (LTS)**  | 必须使用高版本 Node，否则报 `crypto.hash` 错误 |
| **主流中台**    | **Vue 3.x**         | **Vite 4.x / 5.x** | **Node 18.x / 20.x**       | 比较稳定的组合，兼容性最强                     |
| **经典项目**    | **Vue 2.7**         | **Webpack 4/5**    | **Node 16.x / 18.x**       | 需开启 `--legacy-peer-deps`                    |
| **遗留项目**    | **Vue 2.6 / Vue 1** | **Webpack 3/4**    | **Node 14.x / 16.x**       | 往往需要特定的 `Sass/Less` 旧版本              |



添加 NodeJS

```bash
# 以 NodeJS 18 版本举例
cd /opt/jenkins/data/tools
wget https://nodejs.org/dist/v18.20.1/node-v18.20.1-linux-x64.tar.gz
tar zxf node-v18.20.1-linux-x64.tar.gz --transform='s/node-v18.20.1-linux-x64/node-v18/' -C .
rm -rf node-v18.20.1-linux-x64.tar.gz

# 以 NodeJS 20 版本举例
cd /opt/jenkins/data/tools
wget https://nodejs.org/dist/v20.20.0/node-v20.20.0-linux-x64.tar.gz
tar zxf node-v20.20.0-linux-x64.tar.gz --transform='s/node-v20.20.0-linux-x64/node-v20/' -C .
rm -rf node-v20.20.0-linux-x64.tar.gz
```

定位到 Jenkins 主页，找到右上角的 **Manage Jenkins**，往下拉，找到 **全局工具配置**

1. **添加 NodeJS**： 找到 **NodeJS** 栏目，点击 **Add NodeJS**
   - **Name**: 填 node18
   - **取消勾选**：自动安装
   - **安装目录**：填写 NodeJS 的安装路径（如：/var/jenkins_home/tools/node-v18）
2. **重复操作**： 再次点击 **Add NodeJS**，添加 `node16` 、 `node20` 等



### d. 配置 目标服务器

可根据需要，如果有多套环境，可以添加多台目标服务器（比如：开发、测试、生产等）



定位到 Jenkins 平台，选择 ==系统管理==，选择 **系统配置**，往下拉找到 **SSH Server**，添加目标服务器环境

- 目标服务器的 **Remote Directory** 地址需要存在（==需要自行创建==。后续文章将以 / 根目录作为测试）！！！
- 使用密码登录，选择 **Use password authentication, or use a different key**
- 配置完后，点击右边的 **Test Configuration**，测试成功后，点击 **Save**

<img src="assets\1-7.png">



### e. 配置 GitLab

如果 GitLab 项目是私有的，那么需要配置 SSH Key密钥认证 或者 Token

这里推荐使用 SSH Key密钥认证，Token会涉及过期问题（不建议采用）



1、进入 Jenkins 容器

```bash
# 进入容器（以 root 用户）
root@ubuntu2204:~# docker exec -it -uroot jenkins /bin/bash
```



2、在容器内生成 SSH 密钥

```bash
# 1、创建 .ssh 目录、生成 ED25519 密钥
root@285471d034d4:/var/jenkins_home# mkdir -p /var/jenkins_home/.ssh
root@285471d034d4:/var/jenkins_home# ssh-keygen -t ed25519 -C "jenkins@docker" -f /var/jenkins_home/.ssh/id_ed25519 -N ""
Generating public/private ed25519 key pair.
Your identification has been saved in /var/jenkins_home/.ssh/id_ed25519
Your public key has been saved in /var/jenkins_home/.ssh/id_ed25519.pub
The key fingerprint is:
xxx

# 2、添加 GitLab 主机密钥
root@285471d034d4:/var/jenkins_home# ssh-keyscan -p 2033 -H 192.168.2.100 >> /var/jenkins_home/.ssh/known_hosts

# 3、确保权限正确
# Jenkins 任务（Pipeline/Job）通常是以 jenkins 用户身份运行的
root@285471d034d4:/var/jenkins_home# chown -R jenkins:jenkins /var/jenkins_home/.ssh
root@285471d034d4:/var/jenkins_home# chmod 700 /var/jenkins_home/.ssh
root@285471d034d4:/var/jenkins_home# chmod 600 /var/jenkins_home/.ssh/id_ed25519
root@285471d034d4:/var/jenkins_home# chmod 644 /var/jenkins_home/.ssh/id_ed25519.pub
root@285471d034d4:/var/jenkins_home# chmod 644 /var/jenkins_home/.ssh/known_hosts

# 4、将公钥添加到 GitLab
# 访问GitLab网址（以root用户登录），点击管理员头像，找到Edit profile，选择SSH Keys，粘贴如下公钥
root@285471d034d4:/var/jenkins_home# cat /var/jenkins_home/.ssh/id_ed25519.pub
ssh-ed25519 xxx jenkins@docker

# 5、测试远程连接是否成功
root@285471d034d4:/var/jenkins_home# su - jenkins
jenkins@285471d034d4:~$ ssh -T git@192.168.2.100 -p 2033
Welcome to GitLab, @root!

# ps：若是新增ssh对接新的gitlba项目。可以将如上的ssh目录修改为ssh1来测试
# 假设：ssh -i /var/jenkins_home/.ssh1/id_ed25519 -p 2033 git@192.168.2.168
```



3、在 Jenkins 界面配置 SSH 私钥

- 进入 Jenkins → **系统管理** → **凭据** → **系统** → **全局凭据** → **Add Credentials**
- 选择类型：**SSH Username with private key**
  - **ID**：gitlab_sshkey
  - **Username**：git
  - **Private Key**：粘贴容器里 /var/jenkins_home/.ssh/id_ed25519 的内容（通过 `cat` 命令获取）



### f. 安装基础软件

安装如 zip、unzip 等软件，方便 Jenkins 通过流水线调用压缩软件对项目源码进行 压缩/解压缩

~~~
docker exec -it jenkins bash
apt-get update
apt-get install -y zip unzip
~~~



## 4. Jenkins 自由风格部署

详细部署流程，参考 CICD 操作流程



## 5. Jenkins 流水线部署

详细部署流程，参考 CICD 操作流程



# 6、目标服务器

目标服务器需根据业务情况，安装对应的部署环境（如：部署 Java后端应用、Vue前端应用，甚至 Docker）



## 1. 后端

1、安装 Java 环境

JDK 下载地址：

https://bell-sw.com/pages/downloads/#jdk-8-lts、https://www.oracle.com/java/technologies/downloads/

自行下载 Java 应用，按照如下命令配置环境变量：

```bash
vim /etc/profile

# Java Environment
export JAVA_HOME=/usr/local/jdk-1.8
export CLASSPATH=.:$JAVA_HOME/lib/dt.jar:$JAVA_HOME/lib/tools.jar
export PATH=$PATH:$JAVA_HOME/bin
```

```bash
source /etc/profile
java -version
```

2、其他后端环境安装（如：Mysql、Redis等）（略）

3、详细部署流程，参考 CICD 操作流程



## 2. 前端

1、安装 Nginx 环境

默认 nginx 配置文件在：/etc/nginx/nginx.conf

```bash
# 采用 yum方式安装
yum -y install nginx
systemctl start nginx
systemctl enable nginx

# 测试配置与加载配置
nginx -t
nginx -s reload
```

2、详细部署流程，参考 CICD 操作流程。根据策略，对前后端应用进行路由转发



## 3. Docker

安装 Docker环境（略）

详细部署流程，参考 CICD 操作流程



# 7、补充

## 1. 基于角色的权限控制

需求：新建 Jenkins 用户，但仅限于访问主控制台界面、操作测试服务器的CICD部署（即：只读 + 只执行测试流水线）



1、新建 Jenkins 用户

进入 **系统管理** > **安全** > **管理用户**，添加新用户（如：app_admin）



2、授权全局策略

进入 **系统管理** >  **安全** > **全局安全配置**，在 **授权策略** 中，选择 **项目矩阵授权策略**

添加用户权限，给 root 用户勾选 “所有” 权限、给测试账号只勾选 “全局的只读” 权限

<img src="assets\1-8.png">



3、分配指定流水线策略

进入 某个流水线 任务中，选择 **Configuare**，在 **General** 中，选择 **启用项目安全** 中的 **Inherit permissions from parent ACL**。给指定的 Jenkins 用户给予权限（如：任务中的构建、取消、只读权限）

<img src="assets\1-9.png">



## 2. 回滚报错权限问题

原因是：Jenkins 安全防线（Permission Matrix）拦截了跨任务复制

Jenkins 在较新的版本中引入了极其严格的安全机制。当启用了 项目矩阵或 Role-based 授权后（即：补充1里的角色权限控制），Jenkins 为了防止恶意脚本通过 `copyArtifacts` 窃取其他项目的机密产物，**默认不允许任何任务随意去复制别人的产物，即使当前运行任务的人是 root 也不行**

这是因为 `copyArtifacts` 在运行时，使用的是 **系统级别的 System 身份** 去校验项目间的互信关系，而不是直接用当前登录的 `root` 权限去强行读取

<img src="assets\1-10.png">

```
Unable to find project for artifact copy: 168_neewer-customer-chatagent
This may be due to incorrect project name or permission settings; see help for project name in job configuration.
```



解决方法：

1、登录 Jenkins 的root账号，进入 **项目流水线任务** 主页；

2、点击左侧的 **Configure** > 定位到 **General**；

3、勾选名为 **Permission to Copy Artifacts** 的选项，在输入框中填入 “当前项目名称”，然后保存即可；

<img src="assets\1-11.png">



## 3. 关于SSH_Publish明文密钥

SSH_Publish 用于连接远程目标服务器，并传输文件用的插件

但在 **Jenkins 的 系统管理 》系统配置 》SSH Servers 》添加目标服务器 **密钥登录时，它是明文展示的！很危险！



因此改为 Path to key 方式，指定密钥文件位置来进行连接（以 neewerhome 测试服务器举例）

~~~
# Jenkins的docker部署有映射本地磁盘（容器内：/var/jenkins_home/ 等价于 /opt/jenkins/data）
cd /opt/jenkins/data

# 输入目标服务器密钥
vim .ssh/neewerhome-test

docker exec -u root jenkins \
  chown jenkins:jenkins \
  /var/jenkins_home/.ssh/neewerhome-test

docker exec -u root jenkins \
  chmod 600 \
  /var/jenkins_home/.ssh/neewerhome-test

# 查看文件是否属于jenkins:jenkins、是否600执行权限
ls -lh .ssh/

# 测试ssh连接
docker exec -it -u jenkins jenkins \
  ssh -i /var/jenkins_home/.ssh/neewerhome-test \
  -o IdentitiesOnly=yes \
  root@目标服务器IP
~~~



然后 Jenkins 页面中只填（如下图所示）：

```
Path to key：
/var/jenkins_home/.ssh/neewerhome-test
```

<img src="assets\1-12.png" width="80%">

