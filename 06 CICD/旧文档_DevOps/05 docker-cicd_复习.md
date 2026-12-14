devops 是 cicd 的进阶，是一个 方法论，拉近 开发与运维 的工作关联



# git 安装



# gitlab 安装

~~~~
vim docker-compose.yml
~~~~

~~~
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



# 安装 jdk1.8、maven 插件

解压 jdk1.8、maven 到 /usr/local 目录下

配置 maven 信息，vim /usr/local/maven/conf/settings.xml

1. 添加 maven 的 阿里云镜像；
2. 配置 maven 的 jdk8编译插件；



# jenkins 安装

~~~
vim docker-compose.yml
~~~

~~~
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

jenkins 添加插件：git、publish over ssh（用于指定目标服务器可以实现远程部署）

将 jdk1.8、maven 目录拷贝到 jenkins 文件夹路径下（在 jinkins 的全局工具配置下进行添加）

在 jenkins 的系统配置下，选择 ssh server ，添加目标服务器



# jenkins 自由风格任务

1、在 gitlab 中，创建 git 仓库，将 java 代码上传至 gitlab 仓库==（java 代码下的 pom.xml 添加一个 finalName 参数，自定义包名称）==

2、jenkins 创建一个自由风格的项目，源代码仓库信息选择 git 地址

3、调用 jenkins 的 build steps 配置项，使用 maven 构建代码，maven 代码：`clean package -DskipTests`，==打包成 jar包==

4、推送 jar包 到目标服务器，而且编写 Dockerfile、docker-compose 文件，一并推送到目标服务器

~~~
# Dockerfile
FROM docker.1ms.run/library/java:8u111
COPY mytest.jar /usr/local/
WORKDIR /usr/local
CMD java -jar mytest.jar
~~~

~~~
# docker-compose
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

5、编辑 jenkins 的构建后操作，连接远程服务器，推送如上 jar包 和 docker文件，编写如下 shell 脚本，让目标服务器区执行

~~~
cd /usr/local/test/docker
mv ../target/*.jar ./
docker-compose down
docker-compose up -d --build
docker image prune -f
~~~

6、进入目标服务器 docker，即可查看到运行的状态



# jenkins 流水线任务

流水线脚本（jenkinsfile）基础语法如下（符合 yaml 格式）：

~~~groovy
pipeline {
  agent any
  environment {
    key = value
  }
  stages {					// 存放任务集合
    stage("任务1") {		  // 单个任务
      steps {			    // 具体流程步骤
        ...
      }
    }
    stage("任务2") {
      steps {
        ...
      }
    }
  }
}
~~~



流水线任务步骤：

0、选择流水线的 **pipeline script from SCM 任务**，添加 git 仓库地址，指定 jenkinsfile 脚本路径

1、拉取 git 仓库代码（选择 **check out from version control 任务**，添加 git 仓库的 SCM 地址）

2、maven 构建代码生成一个可执行的 jar 包（选择 **shell script 任务**，执行脚本：`mvn clean package -DskipTests`）

3、通过 docker 制作自定义镜像（在 git 项目代码中创建 docker 目录，存放如下文件）

~~~
FROM bellsoft/liberica-openjdk-centos
COPY mytest.jar /usr/local/
WORDIR /usr/local
CMD java -jar mytest.jar
~~~

~~~
services:
  mytest:
    build:
      context: ./
      dockerfile: Dockerfile
    image: mytest
    container_name: mytest
    ports:
      - 8080:8080
    environment:
      - TZ=Asia/Shanghai
      - JAVA_OPTS=-Xmx1024m -Xms256m -XX:+UseG1GC
    volumes:
      - ./logs:/app/logs
    restart: unless-stopped
~~~

4、通过 publish over ssh 通知目标服务器（选择 **sshPublisher 任务**，推送 jar包 和 如上的docker文件，编写如下脚本）

~~~
cd /home/java/${JOB_NAME}
mv target/*.jar .
mv docker/${targetServer}/docker-compose.yaml .
mv docker/${targetServer}/Dockerfile .
docker-compose down
docker-compose up -d --build
docker image prune -f
~~~

5、钉钉通知（添加 钉钉插件，通知 CICD 部署流程信息）

6、可选。gitlab 选择钩子 webhooks，jenkins 添加触发器，当 git 代码上传到 main 分支，触发 jenkins 打包任务

ps：对于大镜像文件，可通过 harbor 仓库进行上传和下载镜像文件