记录一次完整的 CICD 流水线部署流程



# 1、基本安装

实验环境

| 服务器                 | ip地址          | 安装应用                                      |
| ---------------------- | --------------- | --------------------------------------------- |
| GitLab服务器           | 192.168.100.103 | GitLab                                        |
| Jenkins服务器          | 192.168.100.104 | Docker、Jenkins、java、maven、Harbor          |
| 目标服务器（运行容器） | 192.168.100.104 | Docker（ps：测试用，所以跟Jenkins同一服务器） |



Jenkins服务器：docker 方式安装的 Jenkins服务，配置maven、jdk的安装路径

GitLab服务器：推荐使用传统方式安装



# 2、GitLab 存放项目

登录GitLab，创建一个 Java项目。项目中创建一个 docker 目录用于存放 Dockerfile、docker-compose文件用



> ps：pom.xml 添加 <finalName标签>，使得maven可打包一个名字同 <finalName标签> 定义的jar包）

~~~xml
<build>
    <finalName>mytest</finalName>		<!-- 自取。与jenkins项目名称一致即可 -->
    <plugins>
        <plugin>
...
~~~



# 3、Jenkins 创建流水线项目

Jenkins 的流水线项目，即：编写一个 Jenkinsfile 脚本。里面包含项目里的每个任务执行的内容

Jenkinsfile 流水线脚本示例：

~~~
pipeline {
	agent any
	environment {							# 全局变量
		...
	}
	stages {								# 任务合集
		stage('拉取GitLab仓库代码') {			# 任务1
			steps {
				...							# 任务具体流程
			}
		}
		stage('maven构建项目') {			 # 任务2
			steps {
				...
			}
		}
        ...
	}
}
~~~

ps：将编写好的 Jenkinsfile 文件，拷贝到 GitLab 项目中。Jenkins 构建流水线项目时，会调用该文件去执行

**本次实验需求：只有提交代码到 master 或 main 分支才触发CICD流水线部署**



## 3.1 拉取仓库代码

### 1. Jenkins 关联项目

Jenkins 创建一个流水线项目：mytest

接着创建一个流水线任务，关联 GitLab 项目

<img src="assets\3-1.png" width="80%">



如上图所示，若 GitLab 项目是公开的则不需要与 Jenkins 做关联；反之就需要与 Jenkins 做关联，操作如下：



### 2. GitLab 与 Jenkins 绑定

**使用 SSH Key密钥认证方式绑定 GitLab 与 Jenkins**

1. 进入 Jenkins 容器（100.104服务器操作）

   ```shell
   # 查看 Jenkins 容器名称或 ID
   docker ps | grep jenkins
   
   # 进入容器（以 root 用户）
   docker exec -it -u root jenkins /bin/bash
   ```

   

2. 在容器内生成 SSH 密钥

   ```shell
   # 创建 .ssh 目录（容器内）
   mkdir -p /var/jenkins_home/.ssh
   chmod 700 /var/jenkins_home/.ssh
   chown jenkins:jenkins /var/jenkins_home/.ssh
   
   # 生成 ED25519 密钥
   ssh-keygen -t ed25519 -C "jenkins@docker" -f /var/jenkins_home/.ssh/id_ed25519
   
   # 确保权限正确
   chmod 644 /var/jenkins_home/.ssh/id_ed25519
   ```

   

3. 将公钥添加到 GitLab

   ```shell
   # 复制公钥内容（从容器内）
   chmod 644 /var/jenkins_home/.ssh/id_ed25519.pub
   cat /var/jenkins_home/.ssh/id_ed25519.pub
   ```

   访问 GitLab 网址（以root用户登录），点击管理员头像，找到 ==Edit profile==，选择 ==SSH Keys==，粘贴公钥

   

4. 在容器内添加 GitLab 主机密钥

   ```shell
   ssh-keyscan -H 192.168.100.103 >> /var/jenkins_home/.ssh/known_hosts
   
   # 修正权限
   chown jenkins:jenkins /var/jenkins_home/.ssh/known_hosts
   chmod 644 /var/jenkins_home/.ssh/known_hosts
   ```

   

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

   - **仓库 URL**：git@192.168.100.103:root/mytest.git
   - **Credentials**：选择上一步添加的 SSH 私钥

   <img src="assets/1-104.png">



### 3. 拉取仓库代码脚本

定位到流水线语法，操作如下，并生成流水线脚本（按照需求：只拉取 master 或 main 中的代码）

<img src="assets/3-4.png">

```ruby
pipeline {
  agent any
  stages {
    stage('拉取GitLab仓库代码') {
	  steps {
		checkout scmGit(
          branches: [
            [name: '*/master'], 
            [name: '*/main']], 
          extensions: [],
          userRemoteConfigs: [
            [credentialsId: 'docker_ssh', url: 'git@192.168.100.103:root/mytest.git']
          ]
        )
	  }
	}
  }
}
```



## 3.2 maven构建项目

### 1. maven使用

提前安装好 maven，接着需要在 Jenkins 的设置中添加好 maven 的安装路径，构建代码时用



### 2. maven构建项目脚本

创建一个 shell 命令的流水线语法，输入shell命令，并生成流水线脚本：

```ruby
pipeline {
  agent any
  stages {
    ...
	stage('maven构建项目') {
	  steps {
		sh '/var/jenkins_home/maven/bin/mvn clean package -DskipTests'
	  }
	}
  }
}
```

```shell
# maven构建成功后，jenkins容器项目内部会创建一个target目录，里面会存放一个mytest.jar包
[root@master jenkins]# docker exec -it jenkins /bin/bash
jenkins@18939a7090f6:/$ cd /var/jenkins_home/
jenkins@18939a7090f6:~$ cd workspace/
jenkins@18939a7090f6:~/workspace$ ls
mytest  mytest@script  mytest@tmp
jenkins@18939a7090f6:~/workspace$ cd mytest
jenkins@18939a7090f6:~/workspace/mytest$ ls
Jenkinsfile  README.md  docker  pom.xml  src  target  test
jenkins@18939a7090f6:~/workspace/mytest$ ls target/
classes            generated-test-sources  maven-status  mytest.jar.original
generated-sources  maven-archiver          mytest.jar    test-classes
```



## 3.3 制作自定义镜像

需求还是：**只有提交代码到 master 或 main 分支才触发CICD流水线部署**



在 GitLab 项目中创建 docker目录，里面主要存放 Dockerfile、docker-compose文件，由于打包镜像、运行用

考虑到以后的项目中，需要将 ==容器服务== 部署到 **多个服务器环境** 中（比如：开发环境、测试环境、生产环境）

还得考虑同一个服务，发在多个服务器环境中，可能会有一些配置不同。比如：服务路径，或者启动和关闭开关等



因此，规划如下：

```shell
docker	  
├── dev							# 环境1：dev
│   ├── docker-compose.yaml
│   └── Dockerfile
├── uat							# 环境2：uat
│   ├── docker-compose.yaml
│   └── Dockerfile
└── pro							# 环境3：pro		
    ├── docker-compose.yaml
    └── Dockerfile
```

通过编写 **Jenkinsfile** 文件，来告知 ==容器服务器== 需要部署到哪套环境下。并使用docker目录下的哪些配置去调用



特殊：在 docker 目录下的环境目录中，若因为发到不同环境的机器上可能会有些配置不同，可再创建多个目录文件保存，根据需要进行配置或替换。

示例：

```shell
docker	  
├── dev							# 环境1：dev
│   ├── docker-compose.yaml		# 主要配置1
│   ├── Dockerfile				# 主要配置2
│   ├── test1					# 测试配置1
│   │   ├── docker-compose.yaml
│   │   └── Dockerfile
│   └── test2					# 测试配置2
│       ├── docker-compose.yaml
│       └── Dockerfile
├── uat							# 环境2：uat
│   ...
```



### 1. 编写 Dockerfile

在 GitLab 项目中创建 docker目录，里面存放 Dockerfile、docker-compose文件，由于打包镜像、运行用



根据前面的 **多环境部署问题**。

假设目前项目需要运行在 ==dev== 开发环境中，编写 docker/dev/Dockerfile 文件如下：

```yaml
# 创建自定义镜像
FROM bellsoft/liberica-openjdk-centos
COPY mytest.jar /usr/local/
WORKDIR /usr/local
CMD java -jar mytest.jar
```



### 2. 编写 docker-compose.yaml

在 GitLab 项目中创建 docker目录，里面存放 Dockerfile、docker-compose文件，由于打包镜像、运行用



根据前面的 **多环境部署问题**。

假设目前项目需要运行在 ==dev== 开发环境中，编写 docker/dev/docker-compose.yaml 文件如下：

```yaml
# 管理Dockerfile自定义镜像（image与ports的值，后面流水线脚本中会用全局变量替换修改）
version: '3.3'
services:
  mytest:
    image:
    container_name: mytest
    ports:
    environment:
      - TZ=Asia/Shanghai
      - JAVA_OPTS=-Xmx1024m -Xms256m -XX:+UseG1GC
    volumes:
      - ./logs:/app/logs
    restart: unless-stopped
    #networks:
    #depends_on:
```



### 3. 添加多个服务器环境

定位到 Jenkins 平台，选择 ==系统管理==，选择 **系统配置**，往下拉找到 **SSH Server**，添加如上所说的三个环境

<img src="assets/3-5.png">



### 4. 编写 shell 命令

让 Jenkins 服务器在容器内进行打包，制作出自定义镜像

默认 Jenkins 生成的项目目录在：==/var/jenkins_home/workspace/<项目名称>== 路径下（包含GitLab下载的内容）

~~~shell
mkdir -p run
cp target/*.jar run/
cp docker/${targetServer}/docker-compose.yml run/
cp docker/${targetServer}/Dockerfile run/
docker build -t ${JOB_NAME}:${tag} run/
# ${targetServer} 指：多个服务器环境的Name值，可定义为全局变量，再根据需求进行替换
# ${JOB_NAME} 指：当前Jenkins流水线项目的项目名称
# ${tag} 指：自定义打包的标签（可以是latest、v1、v2.0.0等）
~~~



### 5. Jenkins 容器使用 Docker

要想在 Jenkins 容器内部运行宿主机的 Docker，去执行构建镜像、以及后面的发布镜像等操作，都需要使用到 docker 命令。==即：Jenkins 容器内部必须要有 docker 可执行文件权限才行==



1. 设置宿主机 docker.sock 权限

   ```shell
   [root@111 ~]# cd /var/run/
   
   [root@111 /var/run]# ll |grep docker.sock
   srw-rw----  1 root docker    0 Jul 17 11:16 docker.sock
   
   [root@111 /var/run]# chown root:root docker.sock
   [root@111 /var/run]# chmod o+rw docker.sock
   
   [root@111 /var/run]# ll |grep docker.sock
   srw-rw-rw-  1 root root    0 Jul 17 11:16 docker.sock
   ```

   

2. 添加数据卷

   ```shell
   [root@111 /var/run]# cd /home/docker/jenkins/
   [root@111 /home/docker/jenkins]# ls
   data  docker-compose.yml
   [root@111 /home/docker/jenkins]# vim docker-compose.yml
   ```

   ```yaml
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
   ```

   ```shell
   [root@111 /home/docker/jenkins]# docker-compose restart
   [+] Restarting 1/1
    ✔ Container jenkins  Started
   ```

   > 将 docker 命令、docke.sock文件、daemon.json文件都添加到 jenkins 容器内部即可

   

3. 测试

   ```shell
   [root@111 /home/docker/jenkins]# docker exec -it jenkins bash
   jenkins@28039ba66787:/$ docker version
   Client: Docker Engine - Community
    Version:           26.1.4
    API version:       1.45
   ...
   
   jenkins@28039ba66787:/$ docker images
   REPOSITORY                      TAG          IMAGE ID       CREATED        SIZE
   jenkins/jenkins                 latest       96d89d20bbd7   8 days ago     479MB
   
   # 尝试在Jenkins容器内部，运行前面的shell命令。确保命令准确无误且Jenkins可以使用docker命令
   jenkins@28039ba66787:/$ cd /var/jenkins_home/workspace/mytest
   jenkins@28039ba66787:~/workspace/mytest$ ls
   Jenkinsfile  README.md  docker  pom.xml  src  target
   jenkins@28039ba66787:~/workspace/mytest$ mkdir run
   jenkins@28039ba66787:~/workspace/mytest$ cp target/*.jar run/
   jenkins@28039ba66787:~/workspace/mytest$ cp docker/dev/docker-compose.yml run/
   jenkins@28039ba66787:~/workspace/mytest$ cp docker/dev/Dockerfile run/
   jenkins@28039ba66787:~/workspace/mytest$ 
   jenkins@28039ba66787:~/workspace/mytest$ docker build -t mytest:v1 run/
   DEPRECATED: The legacy builder is deprecated and will be removed in a future release.
               Install the buildx component to build images with BuildKit:
               https://docs.docker.com/go/buildx/
   
   Sending build context to Docker daemon  17.57MB
   Step 1/4 : FROM bellsoft/liberica-openjdk-centos:21.0.3-x86_64
   21.0.3-x86_64: Pulling from bellsoft/liberica-openjdk-centos
   2d473b07cdd5: Pull complete 
   dfcd50710423: Pull complete 
   Digest: sha256:d4499bdfde8ce16a9b41a2f51c3d286a91d7a64d0ada007dd5cb86b96bac576e
   Status: Downloaded newer image for bellsoft/liberica-openjdk-centos:21.0.3-x86_64
    ---> cf2a6a5e1fd2
   Step 2/4 : COPY mytest.jar /usr/local/
    ---> 96b0a7fd0c19
   Step 3/4 : WORKDIR /usr/local
    ---> Running in e485052e1dd4
    ---> Removed intermediate container e485052e1dd4
    ---> 4f125e647a3e
   Step 4/4 : CMD java -jar mytest.jar
    ---> Running in 438ea744667a
    ---> Removed intermediate container 438ea744667a
    ---> f34e24fae96d
   Successfully built f34e24fae96d
   Successfully tagged mytest:v1
   jenkins@28039ba66787:~/workspace/mytest$ 
   jenkins@28039ba66787:~/workspace/mytest$ docker images
   REPOSITORY                       TAG           IMAGE ID      CREATED         SIZE
   mytest                           v1            f34e24fae96d  4 seconds ago   341MB
   jenkins/jenkins                  latest        5b0720e3f4d7  7 days ago      480MB
   bellsoft/liberica-openjdk-centos 21.0.3-x86_64 cf2a6a5e1fd2  16 months ago   324MB
   ```



### 6. 制作自定义镜像脚本

创建一个 shell 命令的流水线语法，输入刚刚的 shell 命令，并生成流水线脚本：

> 根据需要进行修改流水线脚本（比如：使用全局变量引用、指定目录执行命令等）

~~~groovy
pipeline {
  agent any
  environment {
    tag = 'latest'
	targetServer = 'dev'			// 部署的目标环境(dev、uat、pro 中的其一)
	// dockerDir1 = 'test1'			// docker文件目录1
	// dockerDir2 = 'test2'			// docker文件目录2
    // 若docker文件存放到test1目录下，定义docker/dev/test1路径，如下代码的18、19行
  }
  stages {
    ...
    stage('制作自定义镜像') {
	  steps {
	    sh '''mkdir -p run
			cp target/*.jar run/
			cp docker/${targetServer}/docker-compose.yml run/
			cp docker/${targetServer}/Dockerfile run/
			# cp docker/${targetServer}/${dockerDir1}/docker-compose.yml .
			# cp docker/${targetServer}/${dockerDir1}/Dockerfile .
			docker build -t ${JOB_NAME}:${tag} run/
			docker image prune -f'''
        echo "制作自定义镜像 ${JOB_NAME}:${tag} 成功"
	  }
    }
  }
}
~~~



## 3.4 推送自定义镜像到远程仓库

可以通过 Harbor 作为私有的 Docker 镜像仓库。让 Jenkins 统⼀将项目打包并制作成 Docker 镜像发布到 Harbor仓库中，只需要通知目标服务，让目标服务统⼀去 Harbor仓库上拉取镜像并在本地部署即可



运行 Harbor 镜像仓库地址：http://192.168.100.104:80（默认用户名：admin、密码：Harbor12345）

> 我这里将 Harbor 继续安装在 Jenkins服务器中（100.104）

<img src="assets/1-63.png">



创建一个项目仓库（repo，后期将会把镜像传送到此仓库项目）

<img src="assets/1-64.png">



### 1. Harbor 基本使用

**一、将本地项目镜像推送到 Harbor 中**

1. 修改镜像名称

   ```shell
   [root@jenkins harbor]# docker images
   REPOSITORY                        TAG            IMAGE ID      CREATED       SIZE
   mytest                            v1             f34e24fae96d  1 days ago    341MB
   jenkins/jenkins                   latest         5b0720e3f4d7  7 days ago    480MB
   bellsoft/liberica-openjdk-centos  21.0.3-x86_64  cf2a6a5e1fd2  16 months ago 324MB
   
   # 镜像名称要求：harbor地址:端口号/仓库项目名称/镜像名称:版本
   [root@jenkins harbor]# docker tag f34 192.168.100.104:80/repo/mytest:v1
   
   [root@jenkins harbor]# docker images
   REPOSITORY                        TAG            IMAGE ID      CREATED      SIZE
   192.168.100.104:80/repo/mytest    v1             f34e24fae96d  1 days ago   341MB
   mytest                            v1             f34e24fae96d  1 days ago   341MB
   jenkins/jenkins                   latest         5b0720e3f4d7  7 days ago   480MB
   ```

   

2. 需要配置 /etc/docker/daemon.json 文件，添加目标 Harbor 镜像仓库地址，并重启 docker

   ```shell
   [root@jenkins harbor]# vim /etc/docker/daemon.json
   {
     "registry-mirrors": [
       ...
     ],
     "insecure-registries": ["192.168.100.104:80"]
   }
   
   [root@jenkins harbor]# systemctl daemon-reload
   [root@jenkins harbor]# systemctl restart docker
   ```

   

3. 设置登录仓库信息

   ```shell
   [root@jenkins harbor]# docker login -uadmin -pHarbor12345 192.168.100.104:80
   WARNING! Using --password via the CLI is insecure. Use --password-stdin.
   WARNING! Your password will be stored unencrypted in /root/.docker/config.json.
   Configure a credential helper to remove this warning. See
   https://docs.docker.com/engine/reference/commandline/login/#credentials-store
   
   Login Succeeded
   ```

   

4. 推送镜像到Harbor

   ```shell
   [root@jenkins docker]# docker push 192.168.100.104:80/repo/mytest:v1
   The push refers to repository [192.168.100.104:80/repo/mytest]
   ef3f0d1b0a0a: Pushed 
   20aa3b9792b7: Pushed 
   174f56854903: Pushed 
   v1: digest: sha256:a45dc49c25845358bda8afb... size: 954
   ```



5. 访问 http://192.168.100.104:80

<img src="assets\3-8.png" width="80%">



**二、将 Harbor 中的镜像拉取到本地服务器**

在目标服务器上操作，使用 `docker pull` 命令拉取Harbor仓库里的镜像（我的目标服务器还是104所以不演示）

> 同样的，首先需要配置  /etc/docker/daemon.json 文件，添加目标 Harbor 镜像仓库地址，并重启 docker



### 2. 推送镜像到Harbor脚本

编写 shell 命令（将前面 Jenkins 容器内部制作好的自定义镜像推送到远程仓库 Harbor）：

~~~shell
docker login -u admin -p Harbor12345 192.168.100.104:80
docker tag mytest:latest 192.168.100.104:80/repo/mytest:latest
docker push 192.168.100.104:80/repo/mytest:latest
~~~



通过脚本执⾏ 推送镜像到 Harbor 的命令，需要声明环境变量进行调用！！！

创建一个 shell 命令的流水线语法，输入上面的 shell 命令，并生成流水线脚本：

~~~groovy
pipeline {
  agent any
  environment {
    tag = 'latest'
	harborAddress = '192.168.100.104:80'
    harborRepo = 'repo'
	harborUser = 'admin'
	harborPasswd = 'Harbor12345'
  }

  stages {
    ...
    stage('将自定义镜像推送到Harbor') {
      steps {
		sh '''docker login -u ${harborUser} -p ${harborPasswd} ${harborAddress}
docker tag ${JOB_NAME}:${tag} ${harborAddress}/${harborRepo}/${JOB_NAME}:${tag}
docker push ${harborAddress}/${harborRepo}/${JOB_NAME}:${tag}
docker images |grep mytest |awk '{print $3}' |xargs docker rmi -f'''
        echo "推送自定义镜像 ${JOB_NAME}:${tag} 到 Harbor 仓库成功"
		echo "Harbor 仓库：${harborAddress}"
      }
    }
  }
}
~~~



## 3.5 通知目标服务器部署项目

创建一个 SSH Publisher 通知目标服务器部署项目的流水线语法，操作如下：

1. 发送 Jenkins 项目中的 run目录（前面已创建）到 目标服务器；
2. 将 docker-compose.yaml 里的 **image值** 修改为 远程Harbor仓库地址里的镜像包，**ports值** 添加端口；
3. 调用远程命令，让目标服务器执行 docker-compose 命令；

~~~shell
# shell命令如下（如下第五行用于去除文件中可能出现的不规则换行符）：
cd /home/java/${JOBE_NAME}
sed -i 's/image:.*/image: 192.168.100.104\/repo\/mytest:v1/' docker-compose.yml
sed -i '/ports:/a\      - 8081:8080' docker-compose.yml
sed -i 's/\r//g' docker-compose.yml
docker login -u ${harborUser} -p ${harborPasswd} ${harborAddress} 
docker-compose down
docker-compose up -d 8081:8080
docker image prune -f
~~~

<img src="assets\3-9.png">



拷贝生成的流水线脚本，复制到 GitLab 项目中的 Jenkinsfile 文件

~~~groovy
pipeline {
  agent any
  environment {
    targetServer = 'dev'		// 部署的目标环境(dev、uat、pro 中的其一)
    tag = 'latest'
	harborAddress = 'http://192.168.100.104:80'
	harborRepo = 'repo'
    targetPort = '8081'			// 宿主机映射端口
    containerPort = '8080'		// 容器使用端口
  }
  
  stages {
    ...
    stage('通知目标服务器部署项目') {
	  steps {
	    sshPublisher(
		  publishers: [
		    sshPublisherDesc(
			  configName: env.targetServer, 
			  transfers: [
			    sshTransfer(
				  cleanRemote: false, 
				  excludes: '', 
				  execCommand: """
		cd /home/java/${JOB_NAME}
		sed -i 's/image:.*/image: ${harborAddress}\\/${harborRepo}\\/${JOB_NAME}:${tag}/' docker-compose.yml
		sed -i '/ports:/a\\      - ${targetPort}:${containerPort}' docker-compose.yml
        sed -i 's/\r//g' docker-compose.yml
		docker login -u ${harborUser} -p ${harborPasswd} ${harborAddress} 
		docker-compose down
		docker-compose up -d
		docker image prune -f""",
				  execTimeout: 120000,
				  flatten: false,
				  makeEmptyDirs: false,
				  noDefaultExcludes: false,
				  patternSeparator: '[, ]+',
				  remoteDirectory: '${JOB_NAME}',
				  remoteDirectorySDF: false,
				  removePrefix: 'run/',
				  sourceFiles: 'run/*'
			    )
			  ], 
			  usePromotionTimestamp: false,
			  useWorkspaceInPromotion: false,
			  verbose: false
		    )
		  ]
	    )
	    echo "已成功部署 ${JOB_NAME} 到 ${targetServer} 环境中"
	  }
    }
  }
}
~~~



## 3.6 钉钉通知 CICD 流程

在程序部署成功后，可通过钉钉机器人及时向相关钉钉成员发送部署的最终结果通知



### 1. 插件安装

- 安装插件（搜索：==DingTalk==）

<img src="assets/1-101.png">



- 钉钉内部创建群组并构建机器人（略）

  最终获取到 Webhook信息：https://oapi.dingtalk.com/robot/send?access_token=xxx

  > ps：需要设置关键字，如：部署（稍后在 Jenkins 系统配置钉钉通知那里需要用到）



- Jenkins 系统配置添加钉钉通知，然后记得重启 Jenkins 服务器

  <img src="assets/1-102.png">



### 2. 钉钉通知脚本

Jenkinsfile 中追加流水线配置

~~~groovy
pipeline {
  agent any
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
            text: [
              "### ✅ 构建成功",
              "- **项目**: ${JOB_NAME}",
              "- **环境**: ${targetServer}",
              "- **版本**: ${tag}",
              "- **持续时间**: ${currentBuild.durationString}.replace('and counting', '').trim()"
            ]
		  )
		}
        failure {
		  dingtalk (
			robot: 'Jenkins-dingding',
			type:'MARKDOWN',
			title: "fail: ${JOB_NAME}",
			text: [
              "### ❌ 构建失败",
              "- **项目**: ${JOB_NAME}",
              "- **环境**: ${targetServer}",
              "- **版本**: ${tag}",
              "- **持续时间**: ${currentBuild.durationString}.replace('and counting', '').trim()",
              "- **请检查构建日志**"
            ]
		  )
		}
	  }
	}
  }
}
// 钉钉通知请求需要使用post进行发送，格式为：dingtalk{}
~~~



# 4、完整的流水线脚本

==运维== 只需要根据需求修改：Jenkinsfile、docker目录下的 Dockerfile、docker-compose.yaml 文件即可

优化 Jenkinsfile 文件如下：

~~~groovy
pipeline {
  agent any
  environment {
    targetServer = 'dev'                    // 部署目标环境(dev、uat、pro)
    tag = 'latest'
    harborAddress = '192.168.100.104:80'
    harborRepo = 'repo'
    harborUser = 'admin'
    harborPasswd = 'Harbor12345'
    targetPort = '8081'
    containerPort = '8080'
  }

  stages {
    stage('拉取GitLab仓库代码') {
      steps {
        script {
          try {
            checkout scmGit(
              branches: [
                [name: '*/master'], 
                [name: '*/main']
              ], 
              userRemoteConfigs: [
                [credentialsId: 'docker_ssh', url: 'git@192.168.100.103:root/mytest.git']
              ]
            )
          } catch (Exception e) {
            currentBuild.result = 'FAILURE'
            error "Git拉取失败: ${e.getMessage()}"
          }
        }
      }
    }

    stage('maven构建项目') {
      steps {
        script {
          try {
            sh "/var/jenkins_home/maven/bin/mvn clean package -DskipTests"
          } catch (Exception e) {
            currentBuild.result = 'FAILURE'
            error "Maven 构建失败: ${e.getMessage()}"
          }
        }
      }
    }

    stage('制作自定义镜像') {
      steps {
        script {
          try {
            sh '''
              mkdir -p run
              cp target/*.jar run/
              cp docker/${targetServer}/docker-compose.yml run/
              cp docker/${targetServer}/Dockerfile run/
              docker build -t ${JOB_NAME}:${tag} run/
              docker image prune -f
            '''
            echo "制作自定义镜像 ${JOB_NAME}:${tag} 成功"
          } catch (Exception e) {
            currentBuild.result = 'FAILURE'
            error "镜像制作失败: ${e.getMessage()}"
          }
        }
      }
    }

    stage('将自定义镜像推送到Harbor') {
      steps {
        script {
          try {
            sh """
              docker login -u ${harborUser} -p ${harborPasswd} ${harborAddress} || { echo "Harbor登录失败"; exit 1; }
              docker tag ${JOB_NAME}:${tag} ${harborAddress}/${harborRepo}/${JOB_NAME}:${tag}
              docker push ${harborAddress}/${harborRepo}/${JOB_NAME}:${tag} || { echo "镜像推送失败！"; exit 1; }
              docker images | grep ${JOB_NAME} | awk '{print \$3}' | xargs docker rmi -f
            """
            echo "推送自定义镜像 ${JOB_NAME}:${tag} 到 Harbor 仓库成功"
          } catch (Exception e) {
            currentBuild.result = 'FAILURE'
            error "镜像推送失败: ${e.getMessage()}"
          }
        }
      }
    }

    stage('通知目标服务器部署项目') {
      steps {
        script {
          sshPublisher(
            failOnError: true,		// 让Jenkins识别 sshPublisher 失败并标记 stage 失败
            publishers: [
              sshPublisherDesc(
                configName: env.targetServer,
                transfers: [
                  sshTransfer(
                    execCommand: """
                      set -e		# 遇到任何命令失败立即退出
                      cd /home/java/${JOB_NAME}
                      sed -i 's|image:.*|image: ${harborAddress}/${harborRepo}/${JOB_NAME}:${tag}|' docker-compose.yml
                      sed -i '/ports:/a\\\\      - ${targetPort}:${containerPort}' docker-compose.yml
                      sed -i 's/\\r//g' docker-compose.yml
                      docker login -u ${harborUser} -p ${harborPasswd} ${harborAddress}
                      docker-compose down || true
                      docker-compose up -d 
                      sleep 5
                      if docker-compose ps | grep "Up"; then
                        echo "✅ 容器启动成功"
                        echo "已成功部署 ${JOB_NAME} 到 ${targetServer} 环境中"
                      else
                        echo "❌ 容器启动失败"
                        docker-compose logs
                        exit 1
                      fi
                      docker image prune -f
                    """,
                    execTimeout: 120000,
                    flatten: false,
                    makeEmptyDirs: false,
                    noDefaultExcludes: false,
                    patternSeparator: '[, ]+',
                    remoteDirectory: '${JOB_NAME}',
                    remoteDirectorySDF: false,
                    removePrefix: 'run/',
                    sourceFiles: 'run/*'
                  )
                ],
                usePromotionTimestamp: false,
                useWorkspaceInPromotion: false,
                verbose: true
              )
            ]
          )
        }
      }
    }
  }

  post {
    always {
      echo "构建结果: ${currentBuild.result}"
    }
    failure {
      script {
        def duration = currentBuild.durationString.replace('and counting', '').trim()
        def failureMessage = []
      
        failureMessage.add("### ❌ 构建失败")
        failureMessage.add("- **项目**: ${JOB_NAME}")
        failureMessage.add("- **环境**: ${targetServer}")
        failureMessage.add("- **版本**: ${tag}")
        failureMessage.add("- **构建号**: #${currentBuild.number}")
        failureMessage.add("- **请查看构建日志以查明原因**")

        // 失败，钉钉通知
        dingtalk(
          robot: 'Jenkins-dingding',
          type: 'MARKDOWN',
          title: "❌ FAILED: ${JOB_NAME}",
          text: failureMessage
        )
      }
    }
    success {
      script {
        def duration = currentBuild.durationString.replace('and counting', '').trim()
        def successMessage = []

        successMessage.add("### ✅ 构建成功")
        successMessage.add("- **项目**: ${JOB_NAME}")
        successMessage.add("- **环境**: ${targetServer}")
        successMessage.add("- **版本**: ${tag}")
        successMessage.add("- **持续时间**: ${duration}")
        successMessage.add("- **构建号**: #${currentBuild.number}")

        // 成功，钉钉通知
        dingtalk(
          robot: 'Jenkins-dingding',
          type: 'MARKDOWN',
          title: "✅ SUCCESS: ${JOB_NAME}",
          text: successMessage
        )
      }
    }
  }
}
~~~

拷贝以上代码到 GitLab项目中的 Jenkinsfile中，且确保项目中的 docker 目录有 docker-compose、Dockerfile



点击 Jenkins 流水线项目的构建进行测试，查看流水线进程、查看 Harbor仓库镜像包、查看容器运行情况

<img src="assets\3-10.png">

<img src="assets\3-11.png">

<img src="assets\3-12.png">



# 5、自动化构建

开发在 master分支 或者 main分支上提交代码后，Jenkins会自动构建项目，将最新的提交点代码构建并打包部署



## 5.1 安装 GitLab 插件

搜索 GitLab 插件进行安装，然后重启 Jenkins 服务器

<img src="assets/2-25.png">



## 5.2 WebHooks 通知

- 开启 Jenkins 的自动构建

1. 找到流水线项目 ---> 配置 ---> 构建触发器（Triggers）---> 选择 ==Build when a change is pushed to GitLab==

   记录下图划线的发送请求路径

<img src="assets/2-26.png">

2. 继续往下拉，找到 **高级**，生成一个 ==secret密钥==，操作如下图所示：

<img src="assets/2-27.png">



- 设置 Gitlab 的 Webhooks

1. 新版本中 Gitlab 默认不允许向本地网络发送webhook请求，需要进行以下配置

   <img src="assets/2-28.png" width="80%">

   <img src="assets/2-29.png">

2. 定位到项目的设置，选择 ==webhooks==，**Add new webhook**

<img src="assets/2-30.png" width="70%">

3. 填写具体的 ==Jenkins url、secret密钥、触发条件==

   ~~~shell
   ^(master|main)$			# 表示推送特定的master或main分支才触发cicd构建流程
   ~~~

<img src="assets/2-31.png">



- 测试 Webhooks

1. 查看 GitLab 配置好的项目webhooks是否生效，可点击右侧的 ==Test==，测试不同的触发任务是否成功构建CICD

<img src="assets/2-32.png">

2. 在需要时开启，不需要时可以暂时关闭 Webhooks



- 还可以根据需要：判断文件是否存在，存在才执行流水线脚本、不存在不执行（与自动化里的分支不冲突）

~~~groovy
pipeline {
  agent any
  stages {
    stage('Check for cicd.yaml') {
      steps {
        script {
          if (!fileExists('cicd.yaml')) {
            echo "⚠️ 没有 cicd.yaml 文件，跳过构建"
            currentBuild.result = 'NOT_BUILT'
            // 用 error 可以直接终止构建
            error("没有 cicd.yaml，终止构建")
          }
        }
      }
    }
  }
}
// ps：如果开启了Webhooks，虽然跳过了构建，但是Jenkins流水线项目里的构建号还是会持续进行
~~~