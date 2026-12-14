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



## 3.3 打包镜像并运行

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

~~~yaml
# 创建自定义镜像
FROM bellsoft/liberica-openjdk-centos
COPY mytest.jar /usr/local/
WORKDIR /usr/local
CMD java -jar mytest.jar
~~~



### 2. 编写 docker-compose.yaml

在 GitLab 项目中创建 docker目录，里面存放 Dockerfile、docker-compose文件，由于打包镜像、运行用



根据前面的 **多环境部署问题**。

假设目前项目需要运行在 ==dev== 开发环境中，编写 docker/dev/docker-compose.yaml 文件如下：

~~~yaml
# 管理Dockerfile自定义镜像
version: '3.3'
services:
  mytest:
    build:
      context: ./
      dockerfile: Dockerfile
    image: mytest:latest
    container_name: mytest
    ports:
      - 8081:8080
    environment:
      - TZ=Asia/Shanghai
      - JAVA_OPTS=-Xmx1024m -Xms256m -XX:+UseG1GC
    volumes:
      - ./logs:/app/logs
    restart: unless-stopped
~~~



### 3. 添加多个服务器环境

定位到 Jenkins 平台，选择 ==系统管理==，选择 **系统配置**，往下拉找到 **SSH Server**，添加如上所说的三个环境

<img src="assets/3-5.png">



### 4. 打包镜像并运行脚本

在 Jenkins 项目中，创建一个 sshPublisher 流水线脚本，操作如下：

<img src="assets\3-7.png">



然后，生成流水线脚本。根据需要进行修改流水线脚本（比如：使用全局变量引用、指定目录执行命令等）

编辑 GitLab 项目中的 Jenkinsfile 文件，修改如下：

~~~groovy
pipeline {
  agent any
  environment {
	targetServer = 'dev'			// 部署的目标环境(dev、uat、pro 中的其一)
	homeDir = '/home/java/'			// 部署的目标环境的java目录（6.1中已配置）
	// dockerDir1 = 'test1'			// docker文件目录1
	// dockerDir2 = 'test2'			// docker文件目录2
	// 若docker文件存放到test1目录下，定义docker/dev/test1路径，如下代码的17、18行
}
~~~

~~~groovy
stage('打包镜像到目标服务器并运行') {
  steps {
	script {
	  sshPublisher(
		publishers: [
		  sshPublisherDesc(
			configName: env.targetServer, 
			transfers: [
			  sshTransfer(
				cleanRemote: false, 
				excludes: '', 
				execCommand: """
				  cd ${homeDir}/${JOB_NAME}
				  mv target/*.jar .
				  mv docker/${targetServer}/docker-compose.yml .
				  mv docker/${targetServer}/Dockerfile .
				  # mv docker/${targetServer}/${dockerDir1}/docker-compose.yml .
				  # mv docker/${targetServer}/${dockerDir1}/Dockerfile .
				  docker-compose down
				  docker-compose up -d --build
				  docker image prune -f
				""",
				execTimeout: 120000,
				flatten: false,
				makeEmptyDirs: false,
				noDefaultExcludes: false,
				patternSeparator: '[, ]+',
				remoteDirectory: '${JOB_NAME}',
				remoteDirectorySDF: false,
				removePrefix: '',
				sourceFiles: 'target/*.jar docker/**/*'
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
~~~

测试：

<img src="assets/3-6.png">



## 3.4 钉钉通知 CICD 流程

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
~~~



# 4、完整的流水线脚本

运维只需要根据需求修改：Jenkinsfile、docker目录下的 Dockerfile、docker-compose.yaml 文件即可

~~~groovy
pipeline {
  agent any
  environment {
	targetServer = 'dev'			// 部署的目标环境(dev、uat、pro 中的其一)
	homeDir = '/home/java/'			// 部署的目标环境的java目录（之前在jenkins已配置）
	// dockerDir1 = 'docker/${targetServer}/test1'	// docker文件目录1
	// dockerDir2 = 'docker/${targetServer}/test2'	// docker文件目录2
  }
  stages {
	stage('拉取GitLab仓库代码') {
	  steps {
		checkout scmGit(
		  branches: [
			[name: '*/master'],
			[name: '*/main']
		  ],
		  extensions: [],
		  userRemoteConfigs: [
			[credentialsId: 'gitlab_sshkey', url: 'git@192.168.100.103:root/mytest.git']
		  ]
		)
	  }
	}
		
	stage('maven构建项目') {
	  steps {
		sh '/var/jenkins_home/maven/bin/mvn clean package -DskipTests'
	  }
	}
		
	stage('推送jar包到目标服务器并运行') {
	  steps {
		script {
		  sshPublisher(
			publishers: [
			  sshPublisherDesc(
				configName: env.targetServer, 
				transfers: [
				  sshTransfer(
					cleanRemote: false, 
					excludes: '', 
					execCommand: """
					  cd ${homeDir}/${JOB_NAME}
					  mv target/*.jar .
					  mv docker/${targetServer}/docker-compose.yml .
					  mv docker/${targetServer}/Dockerfile .
					  docker-compose down
					  docker-compose up -d --build
					  docker image prune -f
					""",
					execTimeout: 120000,
					flatten: false,
					makeEmptyDirs: false,
					noDefaultExcludes: false,
					patternSeparator: '[, ]+',
					remoteDirectory: '${JOB_NAME}',
					remoteDirectorySDF: false,
					removePrefix: '',
					sourceFiles: 'target/*.jar docker/**/*'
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
~~~



# 5、自动化构建

开发在master分支 或者 main分支上提交代码后，Jenkins会自动构建项目，将最新的提交点代码构建并打包部署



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

<img src="assets/2-31.png">



- 测试 Webhooks

1. 查看 GitLab 配置好的项目webhooks是否生效，可点击右侧的 ==Test==，测试不同的触发任务是否成功构建CICD

<img src="assets/2-32.png">