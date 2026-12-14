# 1、DevOps 介绍

基于现在的互联网现状，更推崇敏捷式开发，这样就导致项目的迭代速度更快，但是由于 开发团队 与 运维团队 的沟通问题，会导致新版本上线的时间成本很高。这又违背敏捷式开发的最初目的。

传统模式痛点：

- 开发与运维互相甩锅：“代码没问题，是服务器配置错了！”；
- 手动部署导致环境差异，测试通过的代码在生产崩溃；
- 版本发布周期长，业务需求响应慢；

那么如何让 开发团队 和 运维团队整合成一个团队，协同应对一套软件呢？这就有 **DevOps** 的诞生！！！



**DevOps** ==是一种融合软件开发（Dev）与 IT 运维（Ops）的文化与实践体系==

旨在通过自动化、协作和持续改进，快速交付高质量软件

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

<img src="assets\1-1.png" width="80%" align="left">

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

1. 开发人员对代码进行编写，编写完成后 提交代码 到 git；
2. jenkins 将git上的代码进行 拉取下来；
3. jenkins 需要对所拉取下来的软件进行构建；
4. 然后根据 手动测试 + 自动化测试 方式 测试软件；
5. 测试完成后，jenkins 将构建好的、可运行的软件，发布到生产环境上 ；
6. 生产环境基于docker，把整个软件部署上去；

核心  ==Jenkins== 需要安装相关插件（如：git、maven等），还要推送软件到服务器上。

<img src="assets\1-2.png" width="80%" align="left">



# 2、服务器配置需求

准备两台虚拟机服务器，配置及ip、环境如下：

| 配置   | ip             | 环境系统   | 安装应用             |
| ------ | -------------- | ---------- | -------------------- |
| -      | 192.168.0.109  | windows 10 | Git                  |
| 2c，4g | 192.168.10.110 | docker     | GitLab               |
| 2c，4g | 192.168.10.111 | docker     | Maven、JDK8、Jenkins |



# 3、Code 阶段工具

在code阶段，需要将不同版本的代码存储到⼀个仓库中，常⻅的版本控制⼯具就是 **SVN** 或者 **Git**。这⾥将 ==采⽤ Git 作为版本控制⼯具，GitLab 作为远程仓库==

<img src="assets/1-3.png">



## 3.1 Git 安装

https://git-scm.com（傻⽠式安装）

git 的详细用法参考 之前的 Git 文档！！！

> 后续会使用 git 来推送代码到 GitLab 仓库



## 3.2 GitLab 安装

使用 `192.168.10.110` 这台服务器。采⽤ Docker 方式安装 GitLab



~~~shell
# 确认本服务器已安装docker
[root@110 ~]# docker version
[root@110 ~]# docker-compose version

# 查看GitLab镜像
[root@110 ~]# docker search gitlab
# 拉取GitLab镜像
[root@110 ~]# docker pull gitlab/gitlab-ce
# 查看镜像
[root@110 /usr/local/docker/gitlab_docker]# docker images
REPOSITORY         TAG       IMAGE ID       CREATED       SIZE
gitlab/gitlab-ce   latest    639da235083b   2 weeks ago   3.65GB

# 创建gitlab目录
[root@110 ~]# mkdir -p /usr/local/docker/gitlab_docker

# 在该路径下准备docker-compose.yml⽂件
[root@110 /usr/local/docker/gitlab_docker]# vim docker-compose.yml
~~~

~~~yaml
services:
  gitlab:
    image: 'gitlab/gitlab-ce:latest'
    container_name: gitlab
    restart: always
    environment:
      GITLAB_OMNIBUS_CONFIG: |
        external_url 'http://192.168.10.110:8929'
        gitlab_rails['gitlab_shell_ssh_port'] = 2224
    ports:
      - '8929:8929'
      - '2224:2224'
    volumes:
      - './config:/etc/gitlab'
      - './logs:/var/log/gitlab'
      - './data:/var/opt/gitlab'
~~~

~~~shell
# 后台启动容器
[root@110 /usr/local/docker/gitlab_docker]# docker-compose up -d
WARN[0000] /usr/local/docker/gitlab_docker/docker-compose.yml: `version` is obsolete
[+] Running 2/2
 ✔ Network gitlab_docker_default  Created                  0.4s
 ✔ Container gitlab               Started                  2.0s

# 查看gitlab是否启动
[root@110 /usr/local/docker/gitlab_docker]# docker ps -al
CONTAINER ID   IMAGE                     COMMAND                  CREATED          STATUS     PORTS  NAMES
459b770e2180   gitlab/gitlab-ce:latest   "/assets/init-contai…"   24 seconds ago   Up 21 seconds (health: starting)   22/tcp, 80/tcp, 0.0.0.0:2224->2224/tcp, :::2224->2224/tcp, 443/tcp, 0.0.0.0:8929->8929/tcp, :::8929->8929/tcp   gitlab

# 查看运行日志
[root@110 /usr/local/docker/gitlab_docker]# docker-compose logs -f
~~~



等待一会（等待时长有点长...），访问 GitLab 首页

<img src="assets\1-4.png">



查看 root ⽤户初始密码

~~~shell
[root@110 /usr/local/docker/gitlab_docker]# docker exec -it gitlab cat /etc/gitlab/initial_root_password |grep  "Password:"
Password: acYcWCSmmR0z/V24LXrUi3LICEkMOexYkusCCYtnJbI=
~~~



修改 root 用户密码

<img src="assets\1-5.png">



# 4、Build 阶段工具

构建 Java 项⽬的⼯具⼀般有两种选择，⼀个是Maven，⼀个是Gradle

使用 `192.168.10.111` 这台服务器。这⾥将选择 **Maven** 作为项⽬的编译⼯具。并且安装好 **JDK8**



上传已下载好的 Mvaen、jdk 安装包，解压并进行配置安装

~~~shell
[root@111 ~]# wget https://archive.apache.org/dist/maven/maven-3/3.6.3/binaries/apache-maven-3.6.3-bin.tar.gz

[root@111 ~]# ls
anaconda-ks.cfg  apache-maven-3.6.3-bin.tar.gz  jdk-8u231-linux-x64.tar.gz

[root@111 ~]# tar zxf apache-maven-3.6.3-bin.tar.gz -C /usr/local/
[root@111 ~]# tar zxf jdk-8u231-linux-x64.tar.gz  -C /usr/local/

[root@111 ~]# cd /usr/local/
[root@111 /usr/local]# ls
apache-maven-3.6.3  bin  etc  games  include  jdk1.8.0_231  lib  lib64  libexec  sbin  share  src

[root@111 /usr/local]# mv apache-maven-3.6.3 maven
[root@111 /usr/local]# mv jdk1.8.0_231 jdk

[root@111 /usr/local]# ls
bin  etc  games  include  jdk  lib  lib64  libexec  maven  sbin  share  src
~~~



配置 Maven 信息！！！

~~~shell
[root@111 /usr/local]# cd /usr/local/maven/conf/
[root@111 /usr/local/maven/conf]# ls
logging  settings.xml  toolchains.xml
[root@111 /usr/local/maven/conf]# vim settings.xml
~~~

~~~shell
# 1.配置 Maven 的阿里云镜像
# 在158行后，插入如下命令：
<mirror>
  <id>aliyunmaven</id>
  <mirrorOf>*</mirrorOf>
  <name>aliyun</name>
  <url>https://maven.aliyun.com/repository/public</url>
</mirror>
~~~

<img src="assets\1-6.png">

~~~shell
# 2.配置 Maven 的jdk8编译插件
# 在254行，插入如下命令：
<profile>
  <id>jdk18</id>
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

# 在276行，插入如下命令：
<activeProfiles>
  <activeProfile>jdk8</activeProfile>
</activeProfiles>
~~~

<img src="assets\1-7.png">



>  配置完以上 build 阶段工具后，后续方可在 jenkins 中调用 maven、jdk



# 5、Operate 阶段工具

继续使用 `192.168.10.111` 这台服务器。目前只安装Docker即可，后续还需安装Kubenetes



## 5.1 Docker 安装

~~~shell
# 安装依赖环境
yum -y install yum-utils device-mapper-persistent-data lvm2

# 设置下载Docker的镜像源为阿⾥云
yum-config-manager --add-repo http://mirrors.aliyun.com/docker-ce/linux/centos/docker-ce.repo

# 安装docker
yum -y install docker-ce

# 安装成功后，启动Docker并设置开机自启
systemctl start docker
systemctl enable docker

# 测试安装成功
docker version
~~~



## 5.2 Docker-Compose 安装

- 下载 Docker/Compose：https://github.com/docker/compose

- 将下载好的docker-compose-Linux-x86_64⽂件移动到Linux操作系统
- 设置 docker-compose-Linux-x86_64 ⽂件权限，并移动到 `$PATH` ⽬录中

~~~shell
# 设置⽂件权限
chmod a+x docker-compose-linux-x86_64

# 移动到/usr/bin⽬录下，并重命名为docker-compose
mv docker-compose-linux-x86_64 /usr/local/bin/docker-compose

# 测试安装成功
docker-compose version
~~~



# 6、Integrate 工具

持续集成、持续部署的⼯具很多，其中 ==Jenkins 是⼀个开源的持续集成平台==

==Jenkins 涉及到将编写完毕的代码发布到测试环境 和 ⽣产环境的任务，并且还涉及到了构建项⽬等任务==

Jenkins 需要⼤量的插件保证⼯作，安装成本较⾼，下⾯会基于 Docker 搭建 Jenkins



## 6.1 Jenkins 介绍

**Jenkins 是⼀个开源软件项⽬，是基于 Java 开发的⼀种持续集成⼯具**

==Jenkins 应⽤⼴泛，⼤多数互联⽹公司都采⽤ Jenkins 配合GitLab、Docker、K8s作为实现DevOps的核⼼⼯具==

Jenkins 最强⼤的就在于插件，Jenkins官⽅提供了⼤量的插件库，来⾃动化 CI/CD 过程中的各种琐碎功能

<img src="assets\1-8.png">



Jenkins 最主要的⼯作就是将 GitLab上可以构建的⼯程代码拉取并且进⾏构建，再根据流程可以选择发布到 测试环境 或是 ⽣产环境

⼀般是 GitLab 上的代码经过⼤量的测试后，确定发⾏版本，再发布到⽣产环境



CI/CD可以理解为：

- CI 过程，即是通过 Jenkins 将代码拉取、构建、制作镜像交给测试人员测试
  - 持续集成：让软件代码可以持续的集成到主干上，并自动构建 和 测试；

- CD 过程，即是通过 Jenkins 将打好标签的发行版本代码拉取、构建、制作镜像交给运维⼈员部署
  - 持续交付：让经过持续集成的代码可以进行⼿动部署；
  - 持续部署：让可以持续交付的代码随时随地的自动化部署；



<img src="assets\1-9.png">



## 6.2 Jenkins 安装

继续使用 `192.168.10.111` 这台服务器。使用 docker 方式 安装 Jenkins



~~~shell
# 拉取Jenkins镜像
docker pull jenkins/jenkins
~~~

~~~shell
# 创建gitlab目录
[root@111 ~]# mkdir -p /usr/local/docker/jenkins_docker
[root@111 ~]# cd /usr/local/docker/jenkins_docker

# 创建数据卷data目录，将jenkins数据映射到此目录中，并赋予写权限
[root@111 /usr/local/docker/jenkins_docker]# mkdir data
[root@111 /usr/local/docker/jenkins_docker]# chmod -R a+w data/

# 在该路径下准备docker-compose.yaml⽂件
[root@111 /usr/local/docker/jenkins_docker]# vim docker-compose.yaml
~~~

~~~yaml
# 编写docker-compose.yaml
version: '3.3'
services:
  jenkins:
    image: jenkins/jenkins
    container_name: jenkins
    restart: always
    ports:
      - 8080:8080
      - 50000:50000
    volumes:
      - ./data/:/var/jenkins_home/
~~~

~~~shell
# 后台启动容器
[root@111 /usr/local/docker/jenkins_docker]# docker-compose up -d
[+] Running 2/2
 ✔ Network jenkins_docker_default  Created                         0.1s
 ✔ Container jenkins               Started                         1.1s

# 查看jenkins是否启动

[root@111 /usr/local/docker/jenkins_docker]# docker ps -al
CONTAINER ID   IMAGE             COMMAND                  CREATED         STATUS         PORTS              NAMES
7a70c1f66ef6   jenkins/jenkins   "/usr/bin/tini -- /u…"   9 seconds ago   Up 8 seconds   0.0.0.0:8080->8080/tcp, :::8080->8080/tcp, 0.0.0.0:50000->50000/tcp, :::50000->50000/tcp   jenkins

# 查看运行日志
[root@111 /usr/local/docker/jenkins_docker]# docker-compose logs -f
~~~



由于 Jenkins 需要下载⼤量插件内容，但是由于默认下载地址下载速度较慢，需要重新设置下载地址为国内镜像站

~~~shell
# 编辑 data 目录下的 hudson.model.UpdateCenter.xml 文件，修改url的值
[root@111 /usr/local/docker/jenkins_docker/data]# cat hudson.model.UpdateCenter.xml
<?xml version='1.1' encoding='UTF-8'?>
<sites>
  <site>
    <id>default</id>
    <url>https://mirrors.huaweicloud.com/jenkins/updates/update-center.json</url>
  </site>
</sites>
# 如上，替换为华为云镜像：https://mirrors.huaweicloud.com/jenkins/updates/update-center.json
~~~



重启 jenkins 后，访问 Jenkins 网址（http://192.168.10.111:8080）

~~~shell
docker restart jenkins
~~~

<img src="assets\1-10.png" align="left" width="80%">

- 查看密码并登录Jenkins

~~~shell
[root@111 /usr/local/docker/jenkins_docker]# docker exec -it jenkins cat /var/jenkins_home/secrets/initialAdminPassword
8f350282a46148b885c48c9282d85345
~~~

> 不用登录 Jenkins 容器也行，因为该容器映射路径在刚刚的data目录下，往下找到secrets目录下即可

- 选择需要安装的插件（尝试下载 Git、SSH Build Agents，失败了也没关系，后面还可以在插件管理中继续下载安装）

- 下载完毕设置信息进⼊⾸⻚（可能会出现下载失败的插件，可跳过）

  - 创建第一个管理员用户（我这里创建一个 root 用户）；
  - 实例配置（默认就已经是 本地 Jenkins ip地址+端口号）；

- Welcome to Jenkins！

  <img src="assets\1-12.png">

- 根据刚刚初始化时下载插件失败，可以到 jenkins 主页，找到右上角的 **Manage Jenkins**，往下拉，找到 **Plugins**，在 **Available plugins** 中搜索需要下载的插件（Git Parameter、Publish Over SSH【必装！！！】）

  > 遇到下载失败可以重新尝试下载，或者修改镜像源再重启容器试试！！！

  <img src="assets\1-13.png">

- `Git` 插件用于 ==远程下载代码用==；

- `Publish Over SSH` 插件，用于 ==指定目标服务器可以实现远程部署==；



## 6.3 Jenkins 配置

配置前面 ==Build阶段== 下载好的 **jdk**、**Maven**（在 jenkins 中把它们配置到全局配置下）

且 `Publish Over SSH` 插件，用于指定目标服务器可以实现远程部署（目标服务器需要有docker环境，我这里还是用 `10.111` jenkins服务器进行）



~~~shell
# 首先将 jdk、maven 放置在jenkins目录下
# jenkins目录（/var/jenkins_home/） 已映射到 宿主机目录（/usr/local/docker/jenkins_docker/data） 下

[root@111 ~]# cd /usr/local/docker/jenkins_docker/data/
[root@111 /usr/local/docker/jenkins_docker/data]# mv /usr/local/jdk/ ./
[root@111 /usr/local/docker/jenkins_docker/data]# mv /usr/local/maven/ ./
~~~



- 配置 jdk

  定位到 jenkins 主页，找到右上角的 **Manage Jenkins**，往下拉，找到 **全局工具配置**，选择 ==JDK installations==，**Add JDK**，`/var/jenkins_home/jdk`

  <img src="assets\1-14.png" width="80%" align="left">

- 配置 Maven

  定位到 jenkins 主页，找到右上角的 **Manage Jenkins**，往下拉，找到 **全局工具配置**，选择 ==Maven installations==，**Add Maven**，`/var/jenkins_home/maven`

  <img src="assets\1-15.png" width="80%" align="left">

- 配置 远程部署服务器

  定位到 jenkins 主页，找到右上角的 **Manage Jenkins**，往下拉，找到 **系统配置**，往下拉，选择 ==SSH Servers==，添加如下目标服务器信息

  <img src="assets\1-16.png">

  > 在 Advanced 中，选择 `Use password authentication, or use a different key` ，输入服务器的root密码；然后创建 目标目录（/usr/local/test）；然后点击 **Test Configuration** 进行测试

  ~~~shell
  [root@111 /usr/local/docker/jenkins_docker/data]# mkdir /usr/local/test
  ~~~



# 7、CI CD入门操作

首先编写代码

使用 ==IntelliJ IDEA== 工具 编写一个简单的 **java 代码**，并模拟后续的 CI/CD 流程



创建一个新项目（Spring Boot）、使用 jdk1.8（自行下载安装windows版本）、创建一个 Spring Web 项目

因为旧版的 IDE 不支持 jdk1.8，且 Springboot3.0 后不再支持JDK1.8，所以将项目创建的 **Server URL** 替换为：https://start.aliyun.com 引用本地 jdk8 路径

<img src="assets\1-17.png">



创建一个controller（TestController）

<img src="assets\1-18.png">



在 TestController 中编写如下代码：

~~~java
package com.example.mytest.controller;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class TestController {

    @GetMapping("/test")
    public String test() {
        return "Hello Jenkins";
    }
}
~~~



若发现如上代码有报错现象，需要修改 ==pom.xml文件== 的如下内容：

~~~xml
<dependencies>
	....
	<dependency>
		<groupId>org.springframework.boot</groupId>
		<artifactId>spring-boot-starter-web</artifactId>
		<version>2.6.13</version>
	</dependency>
</dependencies>

<plugins>
    ....
	<plugin>
		<groupId>org.apache.maven.plugins</groupId>
		<artifactId>maven-compiler-plugin</artifactId>
		<version>3.8.1</version>
		<configuration>
			<source>1.8</source>
			<target>1.8</target>
			<encoding>UTF-8</encoding>
		</configuration>
	</plugin>
</plugins>

# ps：若 <plugin> 标签下有 <configuration> 标签，且有 <skip>true</skip>。则需要把 <skip>true</skip> 删除（大概在第59行）！！！
# 否则就算后面jar文件打包完成后，在docker下运行会报错！！！
~~~



保存后，更改 ==运行/调试配置== ，更改为使用 **Spring Boot** 运行代码。进行本地测试，浏览器输入：http://localhost:8080/test

<img src="assets\1-19.png">

<img src="assets\1-20.png">



## 7.1 CI 持续集成

### 1. 推送代码到GitLab

<img src="assets\1-33.png">



1. 创建一个 Git 仓库

<img src="assets\1-21.png">



2. 创建项目成功后，拷贝如下 git config（Git local setup） 信息，在 java 代码的终端进行初始化 git 操作

~~~shell
# git仓库初始化操作
# git config --local user.name xxx
# git config --local user.email xxx
git init
git config --local user.name "Administrator"
git config --local user.email "gitlab_admin_b7ac40@example.com"
~~~

<img src="assets\1-22.png" width="80%" align="left">



3. 使用 IDE 将编写好的代码上传至 远程 gitlab 上

- 拷贝 gitlab 上的 mytest 项目的 url 链接：http://192.168.10.110:8929/root/mytest.git

- 在 IDE 中，找到项目文件夹，右键选择 ==Git==，继续选择 ==管理远程==，**添加 Git 远程**

<img src="assets\1-23.png">



- 然后，在 IDE 中，找到项目文件夹，右键选择 ==Git==，选择 ==提交目录==，**提交**（选择 **更改** 提交项目内容，编写 commit **注释** 信息，点击 **提交**）

<img src="assets\1-26.png" align="left" width="80%">



- 最后，在 IDE 中，找到项目文件夹，右键选择 ==Git==，选择 ==推送==，**将当前目录内容推送到远程 master** （可能需要生成一个 **Access tokens**，在gitlab中生成）

> ps：我这里生成的 token 是：
>
> glpat-QC_fsi9dAxxx

<img src="assets\1-24.png" width="80%" align="left">



- 推送成功后，方可在 **gitlab** 上查看到项目内容了

<img src="assets\1-25.png">



### 2. jenkins 拉取远代码

<img src="assets\1-34.png">



1. 在 Jenkins 中，==创建一个项目（New Item）==，选择 ==Freestyle project==，然后在项目配置中的 **General** ，找到 **源码管理** ，选择 ==Git==（因为我的项目是公开的，所以在 pull 拉取代码时可以不用配置 密码、ssh密钥等）

<img src="assets\1-27.png" width="80%" align="left">

<img src="assets\1-28.png" width="80%" align="left">



2. 接着选择 **Build Now** ，Jenkins 就会从 gitlab 中拉取代码了

<img src="assets\1-29.png" width="70%" align="left">

<img src="assets\1-30.png" width="90%" align="left">

如上图所示，jenkins 会将代码拉取成功，并保存到 `/var/jenkins_home/workspace/mytest` 目录下

~~~shell
[root@111 ~]# docker exec -it jenkins ls /var/jenkins_home/workspace
mytest

[root@111 ~]# docker exec -it jenkins ls /var/jenkins_home/workspace/mytest
pom.xml  src
~~~



### 3. 如果GitLab项目是私有的

如果 GitLab 项目是私有的，那么需要配置 SSH Key密钥认证 或者 Token

这里推荐使用 SSH Key密钥认证，Token会涉及过期问题（不建议采用）



1. 进入 Jenkins 容器

   ~~~shell
   # 查看 Jenkins 容器名称或 ID
   docker ps | grep jenkins
   
   # 进入容器（以 root 用户）
   docker exec -it -u root jenkins /bin/bash
   ~~~

   

2. 在容器内生成 SSH 密钥

   ~~~shell
   # 创建 .ssh 目录（容器内）
   mkdir -p /var/jenkins_home/.ssh
   chmod 700 /var/jenkins_home/.ssh
   chown jenkins:jenkins /var/jenkins_home/.ssh
   
   # 生成 ED25519 密钥
   ssh-keygen -t ed25519 -C "jenkins@docker" -f /var/jenkins_home/.ssh/id_ed25519
   
   # 确保权限正确
   chmod 600 /var/jenkins_home/.ssh/id_ed25519
   ~~~

   

3. 将公钥添加到 GitLab

   ~~~shell
   # 复制公钥内容（从容器内）
   chmod 644 /var/jenkins_home/.ssh/id_ed25519.pub
   cat /var/jenkins_home/.ssh/id_ed25519.pub
   ~~~

   访问 GitLab 网址（以root用户登录），点击管理员头像，找到 ==Edit profile==，选择 ==SSH Keys==，粘贴公钥

   

4. 在容器内添加 GitLab 主机密钥

   ~~~shell
   ssh-keyscan -H 192.168.100.103 >> /var/jenkins_home/.ssh/known_hosts
   
   # 修正权限
   chown jenkins:jenkins /var/jenkins_home/.ssh/known_hosts
   chmod 644 /var/jenkins_home/.ssh/known_hosts
   ~~~

   

5. 测试远程连接是否成功

   ~~~shell
   ssh -T git@192.168.100.103
   ~~~

   

6. 在 Jenkins 界面配置 SSH 私钥

   - 进入 Jenkins → **系统管理** → **凭据管理** → **System** → **全局凭据** → **Add Credentials**；
   - 选择类型：**SSH Username with private key**
     - **Username**：git
     - **Private Key**：粘贴容器里 `/var/jenkins_home/.ssh/id_ed25519` 的内容（通过 `cat` 命令获取）

   

7. 修改 Jenkins 任务配置（如上的 mytest 项目，选择 ==Configure==）

   - **仓库 URL**：git@192.168.10.110:8929:root/mytest.git
   - **Credentials**：选择上一步添加的 SSH 私钥

   <img src="assets\1-104.png">



### 4. 使用 maven 构建 jar包

让 Jenkins 使用 maven 将拉取下来的代码 `pom.xml`、`src` 构建成 ==target 目录== 下的 jar包

<img src="assets\1-35.png">



1. 返回到 **mytest 项目**，选择 ==Configuration==，往下拉，找到 ==Build Steps==，选择 ==**Invoke top-level Maven targets**（调用顶层 maven 构建）==，选择 maven

   maven代码编写为：`clean package -DskipTests` ，表示使用maven进行打包构建，且跳过测试！！！

<img src="assets\1-31.png" width="80%" align="left">



2. 继续点击 **Build Now**，构建时间会稍长（因为第一次构建需要初始化本地仓库，下载构建依赖等）

   <img src="assets\1-32.png">

   

3. 回到 10.111主机，进入到 jenkins 容器内部，可以发现出现了 ==target== 目录，且该目录下有 ==jar包==

   ~~~shell
   [root@111 ~]# docker exec -it jenkins bash
   jenkins@5e01abe764e4:/$ cd /var/jenkins_home/workspace/mytest/
   
   jenkins@5e01abe764e4:~/workspace/mytest$ ls
   pom.xml  src  target
   
   jenkins@5e01abe764e4:~/workspace/mytest$ cd target/
   
   jenkins@5e01abe764e4:~/workspace/mytest/target$ ls
   classes  generated-sources  generated-test-sources  maven-archiver  maven-status  mytest-0.0.1-SNAPSHOT.jar  test-classes
   ~~~



### 5. 推送 jar包 到目标服务器

把 maven 构建好的 jar包 推送到目标服务器上

<img src="assets\1-36.png">



1. 返回到 **mytest 项目**，选择 ==Configuration==，往下拉，找到 ==Post-build Actions==，选择 ==**Send build artifacts over SSH**（连接目标服务器）==，选择 test

（test 服务器，即 10.111 这台 jenkins 服务器。前面 ==6.3 jenkins 配置== 指定了连接目标服务器的基本参数信息，且配置了目标目录：/usr/local/test）



<img src="assets\1-37.png" width="80%" align="left">

>  只需要设置 Source files 参数配置。指定该 target/*.jar 文件路径，表示需要将路径下的 jar包 复制到服务器中



2. 继续点击 **Build Now**，可以在 终端控制台上 看到一个文件已推送成功

<img src="assets\1-38.png">

~~~shell
[root@111 ~]# cd /usr/local/test/
[root@111 /usr/local/test]# ls
target
[root@111 /usr/local/test]# ls target/
mytest-0.0.1-SNAPSHOT.jar
~~~



### 6. 将jar包运行在docker环境

<img src="assets\1-39.png">

需要先将当前 jar包，生成一个自定义镜像（docker file生成自定义镜像），再到 java代码中编写docker file文件



1. 在 java代码下的 pom.xml 添加一个 ==finalName== 参数，自定义一个 jar包名称

~~~xml
# 定位到 build 标签，添加 finalName 参数
<build>
  <finalName>mytest</finalName>
  <plugins>
    ...
  </plugins>
</build>
~~~



2. 到国内镜像源网站，找到配有 jdk8 环境的镜像， 作为 jar包的基础镜像

这里找到的是 毫秒镜像里的 java镜像（https://1ms.run/r/library/java），选择的是 java:8u111 镜像包



3. 在 java 代码中，新建一个 docker 目录，编写如下内容：

~~~dockerfile
# Dockerfile 自定义镜像

# 使用国内java基础镜像包
FROM docker.1ms.run/library/java:8u111
# 拷贝当前目录下的jar包到指定路径
COPY mytest.jar /usr/local/
# 工作目录
WORKDIR /usr/local
# 运行自定义镜像
CMD java -jar mytest.jar
~~~

~~~dockerfile
# docker-compose 管理dockerfile自定义镜像
services:
  mytest:
    build:
      context: ./
      dockerfile: Dockerfile
    image: mytest:v1.0.0
    container_name: mytest
    ports:
      - 8081:8080
~~~



4. 将写好的代码（pom.xml、dockerfile、docker-compose）重新上传到 gitlab 中

- 在 IDE 中，找到项目文件夹，右键选择 ==Git==，选择 ==提交目录==，**提交**（选择 **更改** 提交项目内容，编写 commit **注释** 信息，点击 **提交并推送**，点击 **推送**）

<img src="assets\1-40.png">



5. 重新编辑构建后操作

在 Jenkins 返回到 **mytest 项目**，选择 ==Configuration==，往下拉，找到 ==Post-build Actions==，选择 ==**Send build artifacts over SSH**（连接目标服务器）==，选择 test

> - 设置 Source files 参数配置。指定 target/\*.jar 、docker/\* 文件路径，表示需要将路径下的 jar包、docker文件等 复制到服务器中
>
>   **这里的填写传输文件的相对路径（位于/var/jenkins_home/workspace/项目名称/下的目录）**
>
>   
>
> - 添加如下 shell 脚本，让目标服务器执行以下命令：
>   - cd 到 docker目录下，关闭已启动的 docer-compose 程序；
>   - 启动 docker-compose，构建自定义容器；
>   - 删除 docker image下名称为 none 的镜像；

~~~shell
cd /usr/local/test/docker
mv ../target/*.jar ./
docker-compose down
docker-compose up -d --build
docker image prune -f
~~~

<img src="assets\1-41.png">



6. 继续点击 **Build Now**，可以在 10.111 这台test服务器上看到 docker文件已传送过来，且 ==mytest 自定义容器== 已经启动起来了

~~~shell
[root@111 /usr/local/test]# ls
docker  target
[root@111 /usr/local/test]# ls docker/
docker-compose.yml  Dockerfile  mytest.jar

[root@111 /usr/local/test]# docker images
REPOSITORY                    TAG       IMAGE ID       CREATED          SIZE
mytest                        v1.0.0    d3f9bbf8b413   14 seconds ago   661MB
jenkins/jenkins               latest    96d89d20bbd7   7 days ago       479MB
docker.1ms.run/library/java   8u111     d23bdf5b1b1b   8 years ago      643MB

[root@111 /usr/local/test]# docker ps
CONTAINER ID   IMAGE             COMMAND                  CREATED          STATUS          PORTS                  NAMES
949ec0506f39   mytest:v1.0.0     "/bin/sh -c 'java -j…"   27 seconds ago   Up 24 seconds   0.0.0.0:8081->8080/tcp, :::8081->8080/tcp                                                  mytest
5e01abe764e4   jenkins/jenkins   "/usr/bin/tini -- /u…"   38 hours ago     Up 14 hours     0.0.0.0:8080->8080/tcp, :::8080->8080/tcp, 0.0.0.0:50000->50000/tcp, :::50000->50000/tcp   jenkins
~~~



7. 浏览器访问：http://192.168.10.111:8081/test 

<img src="assets\1-42.png">



## 7.2 CD 持续交付/部署

程序代码在经过多次集成操作到达最终可以交付，持续交付整体流程 和 持续集成类似，不过需要选取指定的发⾏版本！！！



1. 设置项⽬参数化构建（前面安装了 Git Parameter 插件）

在 Jenkins 返回到 **mytest 项目**，选择 ==Configuration==，往下拉，找到 ==General==，选择 ==**This project is parameterized**（参数化构建过程）==，选择 Git Parameter

给起一个名称 “tag” ，后续将使用该 “tag” 去指定 git项目中的 Tag 标签去构建或回滚代码！！！

<img src="assets\1-43.png" width="80%" align="left">



2. 设置构建前操作

在 maven 构建前，让 Jenkins 对项目代码进行 tag 标签的选择

- 在 Jenkins 返回到 **mytest 项目**，选择 ==Configuration==，往下拉，找到 ==Build Steps==，选择 ==Add build step==，选择 ==**Execute shell**（执行shell命令）==，输入 `git checkout $tag`  ；

- 然后把 **Execute shell** 拖动到 **Invoke top-level Maven targets** 前面位置；

<img src="assets\1-44.png" align="left" width="80%">



3. 给项⽬添加 tag 版本

回到 gitlab 中，给项目（mytest）添加 tag 标签

<img src="assets\1-45.png" width="80%" align="left">



4. 更改代码中的内容，重新提交到 gitlab 上。然后在 gtilab 中给项目打新的 tag 标签（v2.0.0）

<img src="assets\1-46.png">

<img src="assets\1-47.png">



5. 基于 Parameter 构建任务，任务发布到⽬标服务器

可以发现，原本构建的 **Build Now**，被改为了 **Build with Parameters**，且有 tag 标签进行选择构建

<img src="assets\1-48.png">



尝试构建 v2.0.0 版本，重新浏览 http://192.168.10.111:8081/test ，也可在 docker 中发现 v2.0. 0的镜像也存在了

<img src="assets\1-49.png">

<img src="assets\1-50.png">



至此，一个基础的 CI/CD 流程就演示完了！！！



# 8、集成 Sonar Qube

Sonar Qube是⼀个开源的代码分析平台，⽀持Java、Python、PHP、JavaScript、CSS等25种以上的语⾔，可以检测出重复代码、代码漏洞、代码规范和安全性漏洞的问题。

Sonar Qube可以与多种软件整合进⾏代码扫描，⽐如Maven，Gradle，Git，Jenkins等，并且会将代码检测结果推送回Sonar Qube并且提供的UI界⾯上显示出来

官网：https://www.sonarsource.com/zh



Sonar Qube在7.9版本中已经放弃了对MySQL的⽀持，并且建议在商业环境中采⽤PostgreSQL，那么安装Sonar Qube时需要依赖PostgreSQL

这⾥会 在 10.111 服务器中 安装 Sonar Qube 的⻓期⽀持版本8.9



## 8.1 Sonar Qube 安装

镜像搜索地址：https://hub.docker.com

~~~shell
[root@111 ~]# docker pull postgres:17.5-alpine3.22
[root@111 ~]# docker pull sonarqube:lts-community

[root@111 ~]# docker images
REPOSITORY                    TAG               IMAGE ID       CREATED        SIZE
mytest                        v2.0.0            052458380cc6   2 hours ago    661MB
mytest                        v1.0.0            d3f9bbf8b413   12 hours ago   661MB
jenkins/jenkins               latest            96d89d20bbd7   7 days ago     479MB
sonarqube                     lts-community     f278edc6e11b   8 days ago     604MB
postgres                      17.5-alpine3.22   deedec4d7fe4   5 weeks ago    279MB
docker.1ms.run/library/java   8u111             d23bdf5b1b1b   8 years ago    643MB
~~~



设置 sysctl.conf ⽂件信息

~~~shell
# 修改内存最大限制为 262144
# 添加如下：vm.max_map_count = 262144
[root@111 ~]# vi /etc/sysctl.conf

[root@111 ~]# sysctl -p
vm.max_map_count = 262144
~~~



创建 sonarqube 目录，编写 docker-compose.yml 文件，且运行

~~~shell
[root@111 ~]# mkdir -p /usr/local/docker/sonarqube_docker
[root@111 ~]# cd /usr/local/docker/sonarqube_docker
[root@111 /usr/local/docker/sonarqube_docker]# vim docker-compose.yml
~~~

~~~yaml
services:
  db:
    image: postgres:17.5-alpine3.22
    container_name: db
    restart: always
    ports:
      - 5432:5432
    networks:
      - sonarnet
    environment:
      POSTGRES_USER: sonar
      POSTGRES_PASSWORD: sonar
  sonarqube:
    image: sonarqube:lts-community
    container_name: sonarqube
    restart: always
    depends_on:
      - db
    ports:
      - 9000:9000
    networks:
      - sonarnet
    environment:
      SONAR_JDBC_URL: jdbc:postgresql://db:5432/sonar
      SONAR_JDBC_USERNAME: sonar
      SONAR_JDBC_PASSWORD: sonar
networks:
  sonarnet:
    driver: bridg
~~~

~~~shell
[root@111 /usr/local/docker/sonarqube_docker]# docker-compose up -d
[+] Running 3/3
 ✔ Network sonarqube_docker_sonarnet  Created                                             0.1s
 ✔ Container db                       Started                                             1.6s
 ✔ Container sonarqube                Started                                             2.7s
 
[root@111 /usr/local/docker/sonarqube_docker]# docker ps
CONTAINER ID   IMAGE                      COMMAND                  CREATED              STATUS              PORTS    NAMES
298c0adf8484   sonarqube:lts-community    "/opt/sonarqube/dock…"   About a minute ago   Up About a minute   0.0.0.0:9000->9000/tcp, :::9000->9000/tcp    sonarqube
9f2836d7a350   postgres:17.5-alpine3.22   "docker-entrypoint.s…"   About a minute ago   Up About a minute   0.0.0.0:5432->5432/tcp, :::5432->5432/tcp    db
17017a50bf74   mytest:v2.0.0              "/bin/sh -c 'java -j…"   3 hours ago          Up 3 hours          0.0.0.0:8081->8080/tcp, :::8081->8080/tcp   mytest
5e01abe764e4   jenkins/jenkins            "/usr/bin/tini -- /u…"   2 days ago           Up 4 hours          0.0.0.0:8080->8080/tcp, :::8080->8080/tcp, 0.0.0.0:50000->50000/tcp, :::50000->50000/tcp   jenkins
~~~

<img src="assets\1-51.png">

<img src="assets\1-52.png">



安装中文插件

在 Sonar Qube 页面，导航栏找到 **Administration**，选择 **Marketplace**，往下拉，在 **Plugins** 中输入 ==chinese==，点击上面的 **i understand ... **后，即可安装

<img src="assets\1-53.png">

安装完成后，点击该页面的弹窗窗口中的 ==Restart Server==，重启服务后即可



## 8.2 Sonar Qube 基本使用

Sonar Qube的使⽤⽅式很多，==Maven==可以整合，也可以采⽤ ==sonar-scanner== 的⽅式，再查看Sonar Qube的检测效果



**Sonar-scanner 代码检测**

1、下载Sonar-scanner：https://binaries.sonarsource.com/?prefix=Distribution/sonar-scanner-cli/ 选择 linux 版本即可



2、解压并配置sonar服务端信息

~~~shell
# 安装unzip解压插件
[root@111 ~]# yum -y install unzip

# 解压压缩包
[root@111 ~]# unzip sonar-scanner-cli-7.1.0.4889-linux-x64.zip
[root@111 ~]# mv sonar-scanner-7.1.0.4889-linux-x64 sonar-scanner
[root@111 ~]# mv sonar-scanner /usr/local/docker/jenkins_docker/data/

# 配置sonarQube服务端地址，修改conf下的sonar-scanner.properties
[root@111 ]# cd /usr/local/docker/jenkins_docker/data/sonar-scanner/conf/
[root@111 /usr/local/docker/jenkins_docker/data/sonar-scanner/conf]# ls
sonar-scanner.properties
[root@111 /usr/local/docker/jenkins_docker/data/sonar-scanner/conf]# cp sonar-scanner.properties sonar-scanner.properties.bak
[root@111 /usr/local/docker/jenkins_docker/data/sonar-scanner/conf]# vim sonar-scanner.properties
~~~

~~~shell
sonar.host.url=http://192.168.10.111:9000	# 指定本机ip地址+sonar端口号
sonar.sourceEncoding=UTF-8
sonar.login=admin							# 可写可不写，不写的话可到sonar中使用Administration的令牌token替代，如下图所示
sonar.password=password						# 可写可不写，不写的话可到sonar中使用Administration的令牌token替代，如下图所示
~~~

<img src="assets\1-54.png">



3、执⾏命令检测代码

~~~shell
[root@111 ]# cd /usr/local/docker/jenkins_docker/data/workspace/mytest
[root@111 ]# /usr/local/docker/jenkins_docker/data/sonar-scanner/bin/sonar-scanner -Dsonar.sources=./ -Dsonar.projectname=linux-mytest -Dsonar.projectKey=linux-mytest -Dsonar.java.binaries=target/ -Dsonar.login=sqa_d4fdf447a3956c64a310f19c3f9bec375e36d971

# -Dsonar.sources 指定要检测的代码源文件位置
# -Dsonar.projectname 指定项目名称（可随机命名,测试用）
# -Dsonar.projectKey 指定项目标识（可同projectname一样）
# -Dsonar.java.binaries 指定编译过后的内容在哪
# -Dsonar.login 指定sonar令牌（可用于替代用户名密码登录）
~~~



4、查看 SonarQube 界⾯检测结果

<img src="assets\1-55.png">



## 8.3 Jenkins 集成 Sonar Qube

<img src="assets\1-56.png">



jenkins 通过 maven 进行打包后，再通过Sonar Qube 实现代码检测。而实现 Sonar Qube 代码扫描需要先下载整合插件



### 1. 下载 Sonar Qube 插件

<img src="assets\1-57.png">



### 2. 配置 Sonar Qube 系统信息

> ps：sonarqube令牌前面已经出现了！！！

<img src="assets\1-58.png">



### 3. 配置 Sonar-Scanner 信息

指定 Sonar-Scanner 在 jenkins 中的家目录

<img src="assets\1-59.png">



### 4. 配置任务的 Sonar-scanner

在项目（mytest）配置中，找到 **build 构建**，在 ==maven== 构建步骤后添加 ==Sonar-scanner==

~~~shell
sonar.projectname=${JOB_NAME}
sonar.projectKey=${JOB_NAME}
sonar.source=./
sonar.java.binaries=target/
# ${JOB_NAME} 指的是项目名称，即：mytest
# sonar.source 指定源码位置（workspace下的mytest目录），即：/var/jenkins_home/workspace/mytest
# sonar.java.binarie 指的是编译过后的内容在哪，即：/var/jenkins_home/workspace/mytest/target/
~~~



### 5. 构建任务

需要删除原先测试时执行过的 sonar qube 的代码测试内容

~~~
[root@111 /usr/local/docker/jenkins_docker/data/workspace/mytest]# ls -al
total 8
drwxr-xr-x 7 1000 1000  110 Jul 16 18:42 .
drwxr-xr-x 3 1000 1000   20 Jul 15 12:19 ..
drwxr-xr-x 2 1000 1000   50 Jul 16 10:45 docker
drwxr-xr-x 8 1000 1000  162 Jul 16 18:45 .git
-rw-r--r-- 1 1000 1000  395 Jul 15 12:19 .gitignore
-rw-r--r-- 1 1000 1000 2726 Jul 16 00:46 pom.xml
drwxr-xr-x 2 root root   48 Jul 16 18:45 .scannerwork
drwxr-xr-x 4 1000 1000   30 Jul 15 12:19 src
drwxr-xr-x 8 1000 1000  183 Jul 16 10:46 target

[root@111 /usr/local/docker/jenkins_docker/data/workspace/mytest]# rm -rf .scannerwork
~~~



在 Jenkins 界面中，找到项目（mytest），开始执行构建

<img src="assets\1-60.png">





# 9. 集成 Harbor

前⾯在部署项目时，主要采用 Jenkins 推送 jar包 到指定服务器，再通过脚本命令让目标服务器对当前 jar 进行部署，这种方式在项目较多时，每个目标服务器都需要将 jar包 制作成自定义镜像再通过 docker 进行启动，重复操作比较多，会降低项目部署时间。

我们可以通过 Harbor 作为私有的 Docker镜像仓库。让 Jenkins 统⼀将项目打包并制作成 Docker 镜像发布到 Harbor仓库中，只需要通知目标服务，让目标服务统⼀去 Harbor仓库上拉取镜像并在本地部署即可。

Docker官方提供了Registry镜像仓库，但是Registry的功能相对简陋。

Harbor是VMware公司提供的⼀款镜像仓库，提供了权限控制、分布式发布、强⼤的安全扫描与审查机制等功能。

<img src="assets\1-61.png">



## 9.1 Harbor 安装

~~~shell
# 下载 Harbor 安装包
wget https://github.com/goharbor/harbor/releases/download/v2.3.4/harbor-offline-installer-v2.3.4.tgz

# 拖拽到Linux并解压
tar -zxf harbor-offline-installer-v2.3.4.tgz -C /usr/local/

# 拷贝一份harbor.yml配置
cd /usr/local/harbor
cp harbor.yml.tmpl harbor.yml
~~~



修改 Harbor 配置文件

~~~shell
vim harbor.yml
~~~

<img src="assets\1-62.png" width="80%" align="left">



启动 Harbor

~~~shell
# Harbor 会以docker的方式运行
[root@111 /usr/local/harbor]# ./install.sh

[root@111 /usr/local/harbor]# docker ps
CONTAINER ID   IMAGE                                COMMAND                  CREATED         STATUS  PORTS  NAMES
1d585cffe555   goharbor/nginx-photon:v2.3.4         "nginx -g 'daemon of…"   8 seconds ago   ...     :::    nginx
7d214d23bf82   goharbor/harbor-jobservice:v2.3.4    "/harbor/entrypoint.…"   8 seconds ago   ...	 ...    harbor-jobservice
7679556eee07   goharbor/harbor-core:v2.3.4          "/harbor/entrypoint.…"   8 seconds ago   ...     ...    harbor-core
...
5e01abe764e4   jenkins/jenkins                      "/usr/bin/tini -- /u…"   3 days ago      Up 26 minutes                     0.0.0.0:8080->8080/tcp, :::8080->8080/tcp, 0.0.0.0:50000->50000/tcp, :::50000->50000/tcp   jenkins
~~~



设置 Harbor 开机自启

> ps：执行完前面的 ./install.sh 命令后，在 /usr/loca/harbor 目录下会生成 docker-compose.yml 配置文件

```shell
# 创建一个 systemd 服务文件
vim /etc/systemd/system/harbor.service
[Unit]
Description=harbor
After=docker.service systemd-networkd.service systemd-resolved.service
Requires=docker.service
Documentation=http://github.com/vmware/harbor
[Service]
Type=simple
Restart=on-failure
RestartSec=5
ExecStart=/usr/local/bin/docker-compose -f  /usr/local/harbor/docker-compose.yml up
ExecStop=/usr/local/bin/docker-compose -f  /usr/local/harbor/docker-compose.yml down
[Install]
WantedBy=multi-user.target
```

```shell
sudo systemctl daemon-reload
sudo systemctl enable harbor
sudo systemctl start harbor
```



重启宿主机后，访问 Harbor：http://192.168.10.111:80（用户名：admin、密码：Harbor12345）

<img src="assets\1-63.png">



创建一个项目仓库（repo，后期将会把镜像传送到此仓库项目）

<img src="assets\1-64.png">



## 9.2 Harbor 基本使用

**一、Harbor 基本使用演练，将本地 docker mytest项目镜像推送到 Harbor 中**

1. 修改镜像名称

   ~~~shell
   # 镜像名称要求：harbor地址:端口号/仓库项目名称/镜像名称:版本
   [root@111 /usr/local/harbor]# docker tag 666 192.168.10.111:80/repo/mytest:v1.0.0
   [root@111 /usr/local/harbor]# docker images
   REPOSITORY                      TAG        IMAGE ID       CREATED        SIZE
   192.168.10.111:80/repo/mytest   v1.0.0     66651efeba25   10 hours ago   661MB
   mytest                          v1.0.0     66651efeba25   10 hours ago   661MB
   mytest                          v2.0.0     052458380cc6   24 hours ago   661MB
   jenkins/jenkins                 latest     96d89d20bbd7   8 days ago     479MB
   ...
   ~~~

   

2. 需要配置 /etc/docker/daemon.json 文件，添加目标 Harbor 镜像仓库地址，并重启 docker

   ~~~shell
   [root@111 /usr/local/harbor]# cat /etc/docker/daemon.json
   {
     "registry-mirrors": [
       ...
     ],
     "insecure-registries": ["192.168.10.111:80"]
   }
   
   [root@111 /usr/local/harbor]# systemctl daemon-reload
   [root@111 /usr/local/harbor]# systemctl restart docker
   ~~~

   

3. 设置登录仓库信息

   ~~~shell
   [root@111 ~]# docker login -u admin -p Harbor12345 192.168.10.111:80
   WARNING! Using --password via the CLI is insecure. Use --password-stdin.
   WARNING! Your password will be stored unencrypted in /root/.docker/config.json.
   Configure a credential helper to remove this warning. See
   https://docs.docker.com/engine/reference/commandline/login/#credentials-store
   
   Login Succeeded
   ~~~

   

4. 推送镜像到Harbor

   ~~~shell
   [root@111 ~]# docker push 192.168.10.111:80/repo/mytest:v1.0.0
   ~~~



5. 访问 http://192.168.10.111:80

<img src="assets\3-8.png">



**二、Harbor 基本使用演练，将 Harbor 中的镜像拉取到本地服务器**

在目标服务器上操作

1. 跟传统⽅式⼀样，不过需要先配置 /etc/docker/daemon.json ⽂件

   ~~~shell
   [root@111 /usr/local/harbor]# cat /etc/docker/daemon.json
   {
     "registry-mirrors": [
       ...
     ],
     "insecure-registries": ["192.168.10.111:80"]
   }
   
   [root@111 /usr/local/harbor]# systemctl daemon-reload
   [root@111 /usr/local/harbor]# systemctl restart docker
   
   # 由于我的目标服务器还是10.111服务器，所以不再配置daemon.json，跳过此步骤~
   ~~~

   

2. 拉取镜像

   ~~~shell
   # 删除已存在的镜像
   [root@111 ~]# docker rmi 666 -f
   Untagged: 192.168.10.111:80/repo/mytest:v1.0.0
   Untagged: 192.168.10.111:80/repo/mytest@sha256:f82454cd276fe86dd7594ed16a070e37186f26716b23e7c881dd917a73395bac
   Untagged: mytest:v1.0.0
   Deleted: sha256:66651efeba255938c592da5fff3c46596cf1a3644f670a6099b23e2c672584aa
   
   # 拉取镜像
   [root@111 ~]# docker pull 192.168.10.111:80/repo/mytest:v1.0.0
   
   # 查看镜像
   [root@111 ~]# docker images
   REPOSITORY                      TAG         IMAGE ID       CREATED        SIZE
   192.168.10.111:80/repo/mytest   v1.0.0      66651efeba25   10 hours ago   661MB
   mytest                          v2.0.0      052458380cc6   25 hours ago   661MB
   jenkins/jenkins                 latest      96d89d20bbd7   8 days ago     479MB
   ...
   ~~~



## 9.3 Jenkins 容器使用 Docker

接下来，==打算在 Jenkins 容器内部运行宿主机的 Docker，去执行构建镜像、发布镜像到 harbor 等操作==。而这些操作，都需要使用到 docker 命令。

即：Jenkins 容器内部必须要有 docker 可执行文件权限才行。



1. 设置宿主机 docker.sock 权限

   ~~~shell
   [root@111 ~]# cd /var/run/
   
   [root@111 /var/run]# ll |grep docker.sock
   srw-rw----  1 root docker    0 Jul 17 11:16 docker.sock
   
   [root@111 /var/run]# chown root:root docker.sock
   [root@111 /var/run]# chmod o+rw docker.sock
   
   [root@111 /var/run]# ll |grep docker.sock
   srw-rw-rw-  1 root root    0 Jul 17 11:16 docker.sock
   ~~~

   

2. 添加数据卷

   ~~~shell
   [root@111 /var/run]# cd /usr/local/docker/jenkins_docker/
   [root@111 /usr/local/docker/jenkins_docker]# ls
   data  docker-compose.yml
   [root@111 /usr/local/docker/jenkins_docker]# vim docker-compose.yml
   ~~~

   ~~~yaml
   services:
     jenkins:
       image: jenkins/jenkins
       container_name: jenkins
       restart: always
       ports:
         - 8080:8080
         - 50000:50000
       volumes:
         - ./data/:/var/jenkins_home/
         - /usr/bin/docker:/usr/bin/docker
         - /var/run/docker.sock:/var/run/docker.sock
         - /etc/docker/daemon.json:/etc/docker/daemon.json
   ~~~

   ~~~shell
   [root@111 /usr/local/docker/jenkins_docker]# docker-compose up -d
   [+] Running 1/1
    ✔ Container jenkins  Started  
   ~~~

   > 将 docker 命令、docke.sock文件、daemon.json文件都添加到 jenkins 容器内部即可

   

3. 测试

   ~~~shell
   [root@111 /usr/local/docker/jenkins_docker]# docker exec -it jenkins bash
   jenkins@6e3e7713bdf8:/$ docker version
   Client: Docker Engine - Community
    Version:           26.1.4
    API version:       1.45
   ...
   
   jenkins@6e3e7713bdf8:/$ docker images
   REPOSITORY                      TAG          IMAGE ID       CREATED        SIZE
   192.168.10.111:80/repo/mytest   v1.0.0       66651efeba25   13 hours ago   661MB
   mytest                          v2.0.0       052458380cc6   28 hours ago   661MB
   jenkins/jenkins                 latest       96d89d20bbd7   8 days ago     479MB
   ...
   ~~~



## 9.4 jenkins 构建并推送

jenkins 实现 制作自定义镜像 并 推送到 harbor



演示步骤如下：

1. **修改 java代码为 v3.0.0版本，再推送到 gitlab**

   - 删除 java代码 中 docker目录下的 docker-compose.yml 文件

     <img src="assets\1-66.png">

     

   - 修改 java代码为 v3.0.0版本

     <img src="assets\1-67.png">

     

   - 推送到 gitlab 

     <img src="assets\1-68.png">

     

   - 在 gitlab 上打上新的 tag 标签（让 Jenkins 可以根据标签来构建新的代码）

     <img src="assets\1-70.png" width="60%" align="left">



2. **删除 jenkins 里 mytest项目中的 构建后操作，在构建操作中添加 ==执行shell== 指令**

在 jenkins 主页，找到 **mytest 项目**，选择 ==Configuration==，往下拉，找到 ==构建后操作==，删除已有的 **Send build artifacts over SSH（连接目标服务器）**

<img src="assets\1-69.png" width="60%" align="left">



往上拉，找到 ==Build Step==，点击 ==增加构建步骤==，选择 **执行shell**，编写如下代码：

~~~shell
cp target/*.jar docker/
docker build -t mytest:$tag docker/
docker login -u admin -p Harbor12345 192.168.10.111:80
docker tag mytest:$tag 192.168.10.111:80/repo/mytest:$tag
docker push 192.168.10.111:80/repo/mytest:$tag
# 同前面 <7.1-5，将jar包运行在docker环境> 只不过换成以 jenkins 容器的方式来执行docker的build命令
~~~



3. **测试**

<img src="assets\1-71.png" width="70%" align="left">

~~~
[root@111 /usr/local/docker/sonarqube_docker]# docker images
REPOSITORY                      TAG         IMAGE ID       CREATED          SIZE
192.168.10.111:80/repo/mytest   v3.0.0      ccd009221b98   14 minutes ago   661MB
192.168.10.111:80/repo/mytest   v1.0.0      66651efeba25   17 hours ago     661MB
...
~~~

<img src="assets\1-72.png">



## 9.5 通知目标服务器拉取 Harbor

Jenkins 需要告知目标服务器拉取哪个镜像，可以编写一个脚本，传递这些参数：==harbor地址、harbor仓库名、镜像名称、镜像版本== 和 ==端口号==

> ps：这里我配置的 目标服务器 也是 当前 jenkins 服务器（10.111），所以下面的脚本会在当前 jenkins 服务器运行起来



1、编写如下脚本：

~~~shell
harbor_addr=$1
harbor_repo=$2
project=$3
version=$4
host_port=$5
container_port=$6
# 因为java代码里的port写的是8080，所以这里docker运行时需要映射端口才行（需要两个端口，一个宿主机映射端口、一个容器启动占用端口）

# 告知拉取哪个镜像
# 镜像形式如：192.168.10.111:80/repo/mytest:v3.0.0
imageName=$harbor_addr/$harbor_repo/$project:$version
echo $imageName

# 判断当前服务器是否正在运行容器，如果有需要 stop + rm
containerId=`docker ps -a |grep ${project} |awk '{print $1}'`
echo $containerId

if [ "$containerId" != "" ]; then
  docker stop $containerId
  docker rm $containerId
fi

# 如果当前服务器已经存在当前镜像，需要 rmi
tag=`docker images |grep ${project} |awk '{print $2}'`
echo $tag

if [[ "$tag" =~ "$version" ]]; then
  docker rmi $imageName
fi

# 拉取 harbor 上的镜像
docker login -u admin -p Harbor12345 $harbor_addr
docker pull $imageName

# 将拉取下来的镜像运行成容器
docker run -d -p $host_port:$container_port --name $project $imageName

echo "SUCCESS"
~~~

最终，让 jenkins 发送通知到目标服务器，去执行上述脚本（并传参）即可。



2、测试

~~~shell
[root@111 ~]# chmod +x deploy.sh

[root@111 ~]# mv deploy.sh /usr/bin/

[root@111 ~]# ./deploy.sh 192.168.10.111:80 repo mytest v3.0.0 8081 8080
192.168.10.111:80/repo/mytest:v3.0.0
8b933c8b2988
8b933c8b2988
8b933c8b2988
v3.0.0 v3.0.0 v1.0.0 v2.0.0
Untagged: 192.168.10.111:80/repo/mytest:v3.0.0
Untagged: 192.168.10.111:80/repo/mytest@sha256:4e8543f699064ff2a1ea9342de83af282f8c21d074710e2a8f0da034684fed81
WARNING! Using --password via the CLI is insecure. Use --password-stdin.
WARNING! Your password will be stored unencrypted in /root/.docker/config.json.
Configure a credential helper to remove this warning. See
https://docs.docker.com/engine/reference/commandline/login/#credentials-store

Login Succeeded
v3.0.0: Pulling from repo/mytest
Digest: sha256:4e8543f699064ff2a1ea9342de83af282f8c21d074710e2a8f0da034684fed81
Status: Downloaded newer image for 192.168.10.111:80/repo/mytest:v3.0.0
192.168.10.111:80/repo/mytest:v3.0.0
ef9c7b1fb8159d80acc27be374867595644495849f32fd21db93b6e8725f793d
SUCCESS

[root@111 ~]# docker images
REPOSITORY                      TAG               IMAGE ID       CREATED        SIZE
192.168.10.111:80/repo/mytest   v3.0.0            ccd009221b98   7 hours ago    661MB
mytest                          v3.0.0            ccd009221b98   7 hours ago    661MB
192.168.10.111:80/repo/mytest   v1.0.0            66651efeba25   24 hours ago   661MB
mytest                          v2.0.0            052458380cc6   38 hours ago   661MB
jenkins/jenkins                 latest            96d89d20bbd7   9 days ago     479MB
...

[root@111 ~]# docker ps
CONTAINER ID   IMAGE                                  COMMAND                  CREATED          STATUS        PORTS NAMES
ef9c7b1fb815   192.168.10.111:80/repo/mytest:v3.0.0   "/bin/sh -c 'java -j…"   30 seconds ago   Up 22 seconds           0.0.0.0:8081->8081/tcp, :::8081->8081/tcp                                                  mytest
0e5f5632d2a7   sonarqube:lts-community                "/opt/sonarqube/dock…"   7 hours ago      Up 7 hours              0.0.0.0:9000->9000/tcp, :::9000->9000/tcp                                                  sonarqube
6c4b5c17d955   postgres:17.5-alpine3.22               "docker-entrypoint.s…"   7 hours ago      Up 7 hours              0.0.0.0:5432->5432/tcp, :::5432->5432/tcp                                                  db
6e3e7713bdf8   jenkins/jenkins                        "/usr/bin/tini -- /u…"   10 hours ago     Up 10 hours             0.0.0.0:8080->8080/tcp, :::8080->8080/tcp, 0.0.0.0:50000->50000/tcp, :::50000->50000/tcp   jenkins
~~~



3、在 Jenkins 中，设置通知

部署项⽬需要通过 Jenkins 的 Publish Over SSH 插件，让目标服务器执⾏上面的脚本



- 在 jenkins 主页，找到 **mytest 项目**，选择 ==Configuration==，找到 ==General==，在 ==参数化构建过程== 中，选择 ==添加参数==，选择 **字符参数**，添加如下两个端口：

<img src="assets\1-73.png" width="80%" align="left">



- 在 jenkins 主页，找到 **mytest 项目**，选择 ==Configuration==，往下拉，找到 ==构建后操作==，添加 **Send build artifacts over SSH（连接目标服务器）**

  添加如下脚本命令：

  ~~~shell
  deploy.sh 192.168.10.111:80 repo ${JOB_NAME} $tag $host_port $container_port
  ~~~

  <img src="assets\1-75.png" width="80%" align="left">



- 开始构建

  <img src="assets\1-74.png" width="80%" align="left">

  <img src="assets\1-76.png">

  <img src="assets\1-77.png">



# 10. Jenkins 流水线

之前采用 Jenkins 的自由风格构建的项目，每个步骤流程都要通过不同的方式设置，并且构建过程中整体流程是不可见的，⽆法确认每个流程花费的时间，并且问题不方便定位问题。

而 Jenkins 的 Pipeline 可以让项目的发布整体流程可视化，明确执⾏的阶段，可以快速的定位问题。

并且整个项目的生命周期可以通过⼀个 Jenkinsfile 文件管理，而且 Jenkinsfile ⽂件是可以放在项目中维护。

所以 Pipeline 相对自由风格或者其他的项目风格更容易操作。



## 10.1 构建 Jenkins 流水线任务

### 1. 构建一个 流水线 任务

<img src="assets\1-78.png">



- 生成脚本测试

<img src="assets\1-79.png">





- 构建后查看视图

<img src="assets\1-80.png">

### 2. 关于流水线脚本

- 流水线基础语法

  ~~~groovy
  // 所有脚本命令包含在 pipeline{} 中
  pipeline {
      // 指定任务在哪个节点执行（jenkins支持分布式集群部署，any表示在任意jenkins节点中运行。也可以指定在某个几点运行）
      agent any
  
  	// 配置全局变量环境
  	environment {
  		// 指定变量名 = 变量值
  		key = value
  	}
  	
  	// 存放所有任务的集合
      stages {
      	// 单个任务
          stage('任务1') {
          	// 实现任务的具体流程
              steps {
                  echo 'do something 1'
              }
          }
          // 单个任务
          stage('任务2') {
          	// 实现任务的具体流程
              steps {
                  echo 'do something 2'
              }
          }
          ...
      }
  }
  ~~~

  

- 编写例子测试（根据前面的 自由风格构建项目，编写一个脚本大纲）

  ~~~groovy
  pipeline {
      agent any
  
      stages {
          stage('拉取Git仓库代码') {
              steps {
                  echo '拉取Git仓库代码 - SUCCESS'
              }
          }
          stage('通过maven构建项目') {
              steps {
                  echo '通过maven构建项目 - SUCCESS'
              }
          }
          stage('通过SonarQube做代码质量检测') {
              steps {
                  echo '通过SonarQube做代码质量检测 - SUCCESS'
              }
          }
          stage('通过Docker制作自定义镜像') {
              steps {
                  echo '通过Docker制作自定义镜像 - SUCCESS'
              }
          }
          stage('将自定义镜像推送到Harbor') {
              steps {
                  echo '将自定义镜像推送到Harbor - SUCCESS'
              }
          }
          stage('通过Publish Over SSH通知目标服务器') {
              steps {
                  echo '通过Publish Over SSH通知目标服务器 - SUCCESS'
              }
          }
      }
  }
  ~~~

  <img src="assets\1-81.png">

  

- 补充：涉及到特定脚本，Jenkins 给予了充⾜的提示，可以⾃动⽣成命令。在 ==流水线 配置== 中点击 ==流水线语法==，可以生成 **特定的流水线脚本**

  <img src="assets\1-82.png">



### 3. Jenkinsfile 实现

Jenkinsfile ⽅式需要将脚本内容编写到项⽬中的 Jenkinsfile ⽂件中，每次构建会⾃动拉取项⽬并且获取项⽬中 Jenkinsfile ⽂件对项⽬进⾏构建



- 准备 Jenkinsfile

  定位到 ==gitlab== - ==mytest== 项目中，点击 ==new file== ，命名为 **Jenkinsfile**（必须的），拷贝前面的 **流水线脚本** 到此处

  <img src="assets\1-83.png">

- 配置 pipeline

  在 Jenkins 流水线项目中，选择 ==Configuration==，定位到 ==流水线==，选择 ==Pipeline script from SCM==，SCM 选择 **git仓库**

  <img src="assets\1-84.png">

  

- 测试效果（jenkins首先会去 Git 中拉取 Jenkinsfile 文件，再进行文件中的流水线操作）

  <img src="assets\1-85.png">



## 10.2 Jenkins 流水线任务实现

### 1. 参数化构建

添加参数化构建，⽅便选择不的项⽬版本

<img src="assets\1-86.png" width="80%" align="left">



### 2. 拉取 Git 代码

通过 流水线语法生成 流水线代码的脚本

<img src="assets\1-87.png">

~~~
# 将*/main更改为标签${tag}
checkout scmGit(branches: [[name: '${tag}']], extensions: [], userRemoteConfigs: [[url: 'http://192.168.10.110:8929/root/mytest.git']])
~~~

<img src="assets\1-88.png">



### 3. 构建代码

通过脚本执⾏ mvn 的构建命令

~~~shell
# maven的构建代码
/var/jenkins_home/maven/bin/mvn clean package -DskipTests
~~~

<img src="assets\1-89.png" width="80%" align="left">

~~~groovy
pipeline {
    agent any

    stages {
		...
        stage('通过maven构建项目') {
            steps {
                sh '/var/jenkins_home/maven/bin/mvn clean package -DskipTests'
            }
		...
}
~~~



保存 Jenkinsfile文件，在 Jenkins 中重新构建。发现打包成功，有 target 目录存在

<img src="assets\1-90.png">



### 4. 代码质量检测

通过脚本执⾏ sonar-scanner 的代码质量检测命令

<img src="assets\1-91.png">

~~~groovy
pipeline {
    agent any

    stages {
        ...
        stage('通过SonarQube做代码质量检测') {
            steps {
                sh '/var/jenkins_home/sonar-scanner/bin/sonar-scanner -Dsonar.sources=./ -Dsonar.projectName=${JOB_NAME} -Dsonar.projectKey=${JOB_NAME} -Dsonar.java.binaries=./target -Dsonar.login=sqa_d4fdf447a3956c64a310f19c3f9bec375e36d971'
            }
        }
        ...
}
// -Dsonar.sources 指定要检测的代码源文件位置
// -Dsonar.projectname 指定项目名称（可随机命名,测试用）
// -Dsonar.projectKey 指定项目标识（可同projectname一样）
// -Dsonar.java.binaries 指定编译过后的内容在哪
// -Dsonar.login 指定sonar令牌（可用于替代用户名密码登录）
~~~



保存 Jenkinsfile文件，在 Jenkins 中重新构建。发现 SonarQube 中，有 检测到新的项目 test

<img src="assets\1-92.png">



### 5. 制作自定义镜像

通过脚本执⾏ 制作自定义镜像 的命令

<img src="assets\1-93.png">

~~~groovy
pipeline {
    agent any

    stages {
        ...
        stage('通过Docker制作自定义镜像') {
            steps {
                sh '''mv ./target/*.jar ./docker/
docker build -t ${JOB_NAME}:${tag} ./docker/'''
            }
        }
        ...
}
~~~



保存 Jenkinsfile文件，在 Jenkins 中重新构建。发现 `docer images` 中存在新的自定义镜像

> ps：如果遇到 jenkins 内部 docker 命令权限问题，那就是 docker.sock 文件的权限还不是root权限，修改如下，重启 jenkins 即可
>
> ~~~shell
> [root@111 ~]# cd /var/run
> [root@111 /var/run]# chown root:root docker.sock
> [root@111 /var/run]# chmod o+rw docker.sock
> [root@111 /var/run]# docker restart jenkins
> ~~~

<img src="assets\1-94.png">



### 6. 推送镜像到 Harbor

通过脚本执⾏ 推送镜像到 Harbor 的命令，需要声明环境变量进行调用！！！

<img src="assets\1-95.png">

~~~groovy
pipeline {
    agent any

    environment {
        harborAddress = '192.168.10.111:80'
        harborUser = 'admin'
        harborPasswd = 'Harbor12345'
        harborRepo = 'repo'
    }

    stages {
        ...
        stage('将自定义镜像推送到Harbor') {
            steps {
                sh '''docker login -u ${harborUser} -p ${harborPasswd} ${harborAddress}
docker tag ${JOB_NAME}:${tag} ${harborAddress}/${harborRepo}/${JOB_NAME}:${tag}
docker push ${harborAddress}/${harborRepo}/${JOB_NAME}:${tag}'''
            }
        }
        ...
    }
}
~~~



保存 Jenkinsfile文件，在 Jenkins 中重新构建。发现 Harbor 仓库中存在新的 test项目 镜像

<img src="assets\1-96.png">



### 7. 通知目标服务器部署项目

通过执⾏ SSH Publisher 通知目标服务器部署项目的命令

<img src="assets\1-97.png">

~~~groovy
pipeline {
    agent any

    environment {
        harborAddress = '192.168.10.111:80'
        harborUser = 'admin'
        harborPasswd = 'Harbor12345'
        harborRepo = 'repo'
    }

    stages {
        ...
        stage('通过Publish Over SSH通知目标服务器') {
            steps {
                sshPublisher(publishers: [sshPublisherDesc(configName: 'test', transfers: [sshTransfer(cleanRemote: false, excludes: '', execCommand: "deploy.sh $harborAddress $harborRepo $JOB_NAME $tag $host_port $container_port", execTimeout: 120000, flatten: false, makeEmptyDirs: false, noDefaultExcludes: false, patternSeparator: '[, ]+', remoteDirectory: '', remoteDirectorySDF: false, removePrefix: '', sourceFiles: '')], usePromotionTimestamp: false, useWorkspaceInPromotion: false, verbose: false)])
            }
        }
    }
}
// 注意：上面代码中的 execCommand: 'deploy.sh...$container_port' 部分，单引号要改为双引号才行
~~~



在 jenkins 主页，找到 流水线 **test 项目**，选择 ==Configuration==，找到 ==General==，在 ==参数化构建过程== 中，选择 ==添加参数==，选择 **字符参数**，添加如下两个端口：

<img src="assets\1-73.png" width="80%" align="left">



保存 Jenkinsfile文件，在 Jenkins 中重新构建（注意给 host_port 参数，换一个端口号，如：8082。因为8081被前面的自由风格项目给占用了）

<img src="assets\1-98.png">

<img src="assets\1-99.png">



## 10.3 Jenkins流水线整合钉钉

<img src="assets\1-100.png">

在程序部署成功后，可以通过钉钉的机器人及时向群众发送部署的最终结果通知



- 安装插件

  <img src="assets\1-101.png">

  

- 钉钉内部创建群组并构建机器人（略）

  最终获取到Webhook信息：https://oapi.dingtalk.com/robot/send?access_token=xxx

  > ps：需要设置关键字，如：部署（稍后在 Jenkins 系统配置钉钉通知那里需要用到）

  

- Jenkins 系统配置添加钉钉通知，然后记得重启 Jenkins 服务器

  <img src="assets\1-102.png">

  

- Jenkinsfile 中追加流水线配置

  ```groovy
  pipeline {
      agent any
  
      environment {
          harborAddress = '192.168.10.111:80'
          harborUser = 'admin'
          harborPasswd = 'Harbor12345'
          harborRepo = 'repo'
      }
  
      stages {
  		...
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
  // 钉钉通知请求需要使用post进行发送，格式为：dingtalk{}
  ```
  
- 测试（略）

  <img src="assets\1-103.png">

