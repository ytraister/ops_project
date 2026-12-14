# CICD 操作流程

采用 Jenkins 自由风格、流水线风格进行简单的部署讲解（以 bluetooth-light 项目为例）



# 1、环境准备

环境准备（至少 3台服务器分工合作）

|         | IP            | 应用场景               | 安装应用                    |
| ------- | ------------- | ---------------------- | --------------------------- |
| GitLab  | 192.168.2.100 | 代码仓库               | GitLab                      |
| Jenkins | 192.168.2.101 | CICD 自动化构建        | Jenkins、Maven、Jdk、Nodejs |
| Centos  | 192.168.2.168 | 目标服务器（测试发布） | Nginx、Jdk、Docker          |



Jdk 下载：https://bell-sw.com/pages/downloads/#jdk-25-lts

Maven 下载：https://archive.apache.org/dist/maven

NodeJS 下载：https://mirrors.tuna.tsinghua.edu.cn/nodejs-release

提前配置好相关 Jenkins 插件、打包工具、GitLab服务器、目标服务器安装 Nginx / Java / Docker / 数据库等



# 2、项目打包速查

## 1. Vue 前端项目

**1、环境与 Node.js 版本推断**

查看 `package.json` 中 `dependencies` 块的 "vue" 值：

- "vue"："^2.6.11"，通常搭配 **Node 10.x ~ 14.x**；
- "vue"："^3.5.13"，通常搭配 **Node 16.x ~ 20.x；**



**2、打包模式与配置**

查看根目录下的 `.env.xxx` 文件

- 核心逻辑：代码中的 `VUE_APP_XXX` 变量在打包时会被 **硬编码** 替换为文件中的实际值
- 常用命令（定义在 `package.json` 中 `scripts` 块的 ”`build`“值）：
  - `npm run build:test` -> 读取 `.env.test` 配置，打包测试环境；
  - `npm run build` -> 读取 `.env.production` 配置，打包生产环境；

~~~json
# 以 package.json 文件为例，参数配置如下：
{
  "name": "fruit_project",
  "version": "0.1.0",
  "private": true,
  "scripts": {
    "dev": "vue-cli-service serve",
    "serve": "vue-cli-service serve",
    "build": "vue-cli-service build",
    "build:deploy": "vue-cli-service build && npm run deploy",
    "build:test": "vue-cli-service build --mode test",
~~~



## 2. SpringBoot 后端项目

**1. 工具版本查看**

查看 `pom.xml` 文件：

- JDK 版本：搜索 `<java.version>`；
- Maven 版本：通常不限制（除非有 `maven-enforcer-plugin`），建议使用 **Maven 3.6.x +** 最佳兼容；
- Spring Boot 版本：搜索 `<parent>` 标签下的 `<version>`；



**2. 打包模式与配置**

查看 `pom.xml` 文件：

- 核心变量：`${spring.profiles.active}` 或 `<activatedEnvironment>`
- 资源过滤：Maven 会根据指定的 Profile，动态包含（Include）对应的 `/src/main/resources` 目录下的`application-${env}.yml | .properties` 或 `config/${env}/` 文件夹下的配置文件
- 常用命令：
  - `mvn clean package -P"${ENV}" -DskipTests`
  - **原理**：通过 `-P` 激活对应的 `<profile>`，从而将变量传递给资源过滤器，实现分环境打包，并跳过测试



# 3、Jenkins 自由风格部署

## 1. Web项目

创建一个 自由风格 项目，打算以 Web 项目（bluetooth-light-web）为例。该项目是 Vue2版本，使用 Node-V14 编译



1、给项目命名，如：test。然后进入到 **Configure** 配置项



2、添加 GitLab

修改 Jenkins 任务配置（如上的 test 项目，选择 ==Configure==）

- **仓库 URL**：ssh://git@192.168.2.100:2033/js/bluetooth-light-web.git（克隆 GitLab 里的 SSH 项目地址）；
- **Credentials**：选择已配置好的 GitLab 私钥；
- **指定分支**：根据项目代码主要存放在哪个分支进行选择（比如我这里是 main 分支。默认是master分支）；

<img src="assets/2-1.png">



3、添加环境

选择 **Provide Node & npm bin/ folder to PATH**，勾选 **Nodejs版本**，其他默认即可



4、构建步骤

选择 **执行 Shell**，输入如下代码（Vue2项目较老，打包方式较麻烦）：

```bash
# 1、只要脚本中任何一行出错，立即停止执行
set -e

# 2、将下载源切换到国内镜像 & 跳过 SSL 证书校验
npm config set registry https://registry.npmmirror.com
npm config set strict-ssl false

# 3、如果上次构建留下了坏掉的依赖，或者 package-lock.json 里的版本与当前环境冲突，会导致安装报错
# 删除重拉
rm -rf node_modules package-lock.json
npm cache clean --force

# 4、在安装依赖时，忽略依赖冲突
npm install --legacy-peer-deps

# 5、打包
npm run build

# 6. 打包归档 (标准化处理)
if [ -d "dist" ]; then
    # 进入 dist 目录打包，确保压缩包解压后直接是文件，没有多余的层级
    cd dist
    tar -zcvf ../dist.tar.gz .
    cd ..
    echo "构建成功: dist.tar.gz 已生成。"
else
    echo "错误: 未找到 dist 目录，构建可能已失败！"
    exit 1
fi
```

默认打包完成后，会存在 Jenkins 的 **/var/jenkins_home/workspace/项目名称/dist** 路径下

这个 `dist` 文件夹里包含了所有的 `index.html`、JS、CSS 和图片。不需要 Node.js 环境 即可运行



5、构建后操作

添加目标服务器，将打包好的 Vue项目，发送到目标服务器的目录下。再执行相关命令进行运行

<img src="assets/2-2.png">

```bash
cd /home/test/${JOB_NAME}
tar -zxvf dist.tar.gz
rm -f dist.tar.gz
sudo firewall-cmd --zone=public --add-port=80/tcp --permanent
sudo firewall-cmd --reload
sudo tee /etc/nginx/conf.d/${JOB_NAME}.conf << 'EOF'
server {
    listen 80;
    server_name localhost;

    location / {
        root /home/test/${JOB_NAME};
        index index.html index.htm;
        try_files $uri $uri/ /index.html;
    }
}
EOF
sudo nginx -t && sudo systemctl restart nginx
```

因为部署的是一个 web项目，所以 **目标服务器** 需要配置好 Nginx 环境来运行该项目内容（自行提前安装好）

以上这种写法，会直接写入到目标服务器 nginx.conf 配置文件里。更加自动化！！！



6、开始构建

点击 **立即构建**，在 **控制台输出** 界面，可看出目前执行的步骤，哪里有报错可以根据提示进行处理。直至成功为止

<img src="assets/2-3.png">



7、验证

查看 **控制台输出** 界面，确保最后出现 ==“Finished: SUCCESS”==，且构建结果显示绿色（表示成功）

<img src="assets/2-4.png">

然后到目标服务器上（我这里是2.168），cd 到文件路径（比如：**/home/test/项目名称**）查看文件是否传输成功

再手动运行 `nginx -t、nginx -s reload` 检测 Nginx 命令并重载 Nginx 配置。最后访问 192.168.2.168:80 即可

```bash
[root@localhost ~]# ls /home/test/test/
bitbug_favicon.ico  index.html  login_pic_logo.ico  logo.png  static  template.xlsx ...

[root@localhost /etc/nginx/conf.d]# nginx -t
nginx: the configuration file /etc/nginx/nginx.conf syntax is ok
nginx: configuration file /etc/nginx/nginx.conf test is successful

[root@localhost /etc/nginx/conf.d]# nginx -s reload
```



## 2. Springboot项目

创建一个 自由风格 项目，打算以 JAVA-Springboot 项目（bluetooth-light-server）为例



1、给项目命名，如：bluetooth-light-server。然后进入到 **Configure** 配置项



2、添加 GitLab（略）



3、目标服务器安装 Java

Jdk 下载：https://bell-sw.com/pages/downloads/#jdk-25-lts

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



4、构建步骤（使用 Maven 构建 jar 包）

让 Jenkins 使用 maven 将拉取下来的代码 `pom.xml`、`src` 构建成 ==target 目录== 下的 jar包



找到 ==Build Steps==，选择 ==**Invoke top-level Maven targets**（调用顶层 maven 构建）==，选择 maven

maven 代码编写为：`clean package -P<项目环境> -DskipTests` ，表示: 使用maven进行打包构建并跳过测试

<img src="assets/2-5.png">

> ps：构建成功后，一般在 **/var/jenkins_home/workspace/项目名称** 下，出现 ==target== 目录，该目录下有 ==jar包==



5、构建后操作

添加目标服务器，将打包好的 jar 包，发送到目标服务器的目录下。再执行相关命令进行运行

<img src="assets/2-6.png">

```bash
cd /home/test/${JOB_NAME}
mv *.jar ${JOB_NAME}.jar
sudo firewall-cmd --zone=public --add-port=8080/tcp --permanent
sudo firewall-cmd --reload
nohup /usr/local/jdk-1.8/bin/java -server -Xms512m -Xmx1024m -XX:+HeapDumpOnOutOfMemoryError -Dloader.path=lib -jar ${JOB_NAME}.jar --server.port=8080 > nohup.out 2>&1 &
```



6、开始构建

点击 **立即构建**，在 **控制台输出** 界面，可看出目前执行的步骤，哪里有报错可以根据提示进行处理。直至成功为止



7、验证

可通过 `tail -f nohup.out` 查看 jar包 运行状态

> ps：要注意，目标服务器是否需要安装 数据库 / Redis 等服务



# 4、Jenkins 流水线语法

创建一个 流水线 项目，打算以 Web 项目（bluetooth-light-web）为例

选择 **流水线**，选择 ==Pipeline script==，开始编写【流水线语法】

> ps：不懂 **流水线语法** 的话，下方有个 【流水线语法】 的指导操作。进去可以根据需求来生成【流水线语法格式】



举例：

1、拉取 GitLab 代码的话，使用 `git: Git`，添加相关内容，然后点击【生成流水线脚本】

<img src="assets/2-7.png">

2、编写脚本的话，使用 `sh: Shell Script`，然后点击【生成流水线脚本】

3、将打包文件传输到目标服务器的话，使用 `sshPublisher: Send build artifacts over SSH`



流水线基本流程：

```groovy
pipeline {
    agent any
    stages {
        stage('步骤1') {
            steps {
                echo '拉取Git仓库代码'
            }
        }
        stage('步骤2') {
            steps {
                echo '编译打包'
            }
        }
        stage('步骤3') {
            steps {
                echo '推送到目标服务器'
            }
        }
        stage('步骤4') {
            steps {
                echo '运行发布'
            }
        }
        ...
    }
}
```



# 5、Jenkins 流水线原生部署

以 Web 项目（bluetooth-light-web）为例。流水线流程如下：

1、拉取 GitLab 代码

2、npm打包成 dist.tar.gz

3、推送到目标服务器进行解压、部署 Nginx

```nginx
# 提前编写好 nginx，比如：
server {
	listen 8080;
	server_name localhost;
	location / {
		root /service/web;
		index index.html index.htm;
		try_files $uri $uri/ /index.html;
	}
}
```



**构建流水线任务**

~~~groovy
pipeline {
    agent any
    
    tools {
        nodejs "node14"
    }
    
    environment {
        GIT_BRANCH = 'main'
        GIT_CRED_ID = 'gitlab_sshkey'
        GIT_URL = 'ssh://git@192.168.2.100:2033/js/bluetooth-light-web.git'
        
        ENV = 'test'
        DEPLOY_SERVER = '192.168.2.168'
        PRODUCT_NAME = 'bluetooth_light_web'
        TAR_NAME = 'dist.tar.gz' 
    }

    stages {
        stage('1、拉取代码') {
            steps {
                git branch: "${GIT_BRANCH}", 
                    credentialsId: "${GIT_CRED_ID}", 
                    url: "${GIT_URL}"
            }
        }
        
        stage('2、编译打包') {
            steps {
                sh '''
                    set -e
                    npm -v
                    #npm config set registry https://registry.npmmirror.com
                    #npm ci
                    
                    # 对于编译缓存慢的，可改为如下配置在jenkins缓存中拉取
                    node -v
                    echo "npm cache: $(npm config get cache)"
					npm ci --prefer-offline --no-audit --no-fund --cache /var/jenkins_home/.npm --registry https://registry.npmmirror.com
                    
                    echo "开始执行打包指令: npm run build:${ENV}"
                    npm run build:${ENV}
                    
                    if [ -d "dist" ]; then
                        cd dist && tar -zcvf ../${TAR_NAME} . && cd ..
                        echo "构建成功: ${TAR_NAME} 已生成"
                    else
                        echo "错误: dist目录缺失！"
                        exit 1
                    fi
                '''
            }
        }
        
        stage('3、推送到远程') {
            steps {
                sshPublisher(publishers: [
                    sshPublisherDesc(
                        configName: "${DEPLOY_SERVER}",
                        transfers: [
                            sshTransfer(
                                sourceFiles: "${env.TAR_NAME}",
                                remoteDirectory: "${PRODUCT_NAME}/"
                            )
                        ]
                    )
                ])
            }
        }
        
        stage('4、远程部署') {
            steps {
                sshPublisher(publishers: [
                    sshPublisherDesc(
                        verbose: true,
                        configName: "${DEPLOY_SERVER}",
                        transfers: [
                            sshTransfer(
                                execTimeout: "120000",
                                execCommand: """
    set -e
    cd /home/${PRODUCT_NAME}
    mkdir -p bak
    TIME_STAMP=\$(date +%Y%m%d_%H%M%S)
    cp "${env.TAR_NAME}" "bak/${env.TAR_NAME}_\${TIME_STAMP}.bak"
    tar -zxvf ${env.TAR_NAME} --overwrite
    rm -f ${env.TAR_NAME}
                                    
    [ -f /etc/profile ] && source /etc/profile
    [ -f ~/.bash_profile ] && source ~/.bash_profile
    if nginx -t; then
        systemctl reload nginx || systemctl restart nginx
	else
        echo "❌ Nginx 配置检查失败，不执行重启操作！"
        exit 1
    fi

    cd bak
    ls -t *.bak 2>/dev/null | tail -n +8 | xargs -r rm -f
    """
                            )
                        ]
                    )    
                ])
            }
        }
    }

    post {
        success {
            echo "✅ 流水线执行成功！前端已成功部署至 ${DEPLOY_SERVER}"
        }
        failure {
            echo "❌ 流x线执行失败，请检查各阶段日志"
        }
    }
}
~~~



# 6、Jenkins 流水线Docker 部署

以 Java-Springboot 项目（bluetooth-light-server）为例。流水线流程如下：

1、拉取 GitLab 代码

2、maven打包成 jar包

3、目标服务器先创建好 bak 目录

4、推送到目标服务器，运行 deploy.sh 脚本（目标服务器自动打包、运行）

​	 目标服务器本身编写好 Dockerfile、docker-compose.yml、deploy.sh 文件

```yaml
# 提前编写好 Dockerfile，比如：
FROM eclipse-temurin:8u462-b08-jdk-alpine
EXPOSE 10010
ENV TZ=PRC
RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone
ARG JAR_FILE=xxx.jar
ADD ${JAR_FILE} app.jar
COPY lib/ /lib
CMD ["sh","-c","java $JAVA_OPT $DEBUG_OPT -jar /app.jar"]
```

```yaml
# 提前编写好 docker-compose.yml，比如：
services:
  web-s:
    build:
      context: .
      dockerfile: Dockerfile
    image: web-s-image:latest
    container_name: web-s
    ports:
      - "8082:10010"			# 业务端口
      - "10011:10011"			# 远程调试端口(根据业务可选)
    environment:
      - "JAVA_OPTS=-server
        -Xms256m -Xmx512m
        -XX:+HeapDumpOnOutOfMemoryError
        -XX:HeapDumpPath=/app/dumps/
        -Djava.awt.headless=true
        -Xdebug -Xnoagent
        -Djava.compiler=NONE
        -Xrunjdwp:transport=dt_socket,server=y,suspend=n,address=10011"		# 根据业务可选
    volumes:
      - ./logs:/app/logs
      - ./dumps:/app/dumps
    restart: always
```

```bash
# 提前编写好 deploy.sh，比如：
#!/bin/bash
echo "开始执行 web-server 项目"

docker compose up -d --build
docker image prune -f
```



**构建流水线任务**

~~~groovy
pipeline {
    agent any
	
	tools {
		maven "maven3.6"
		jdk "jdk8"
	}
	
	environment {
		GIT_BRANCH = 'master'
        GIT_CRED_ID = 'gitlab_sshkey'
		GIT_URL = 'ssh://git@192.168.2.100:2033/java/bluetooth-light-server.git'
		
		ENV='test'
		DEPLOY_SERVER = '192.168.2.168'
		PRODUCT_NAME = 'bluetooth_light'
	}

    stages {
		stage('1、拉取代码') {
			steps {
				git branch: "${GIT_BRANCH}",
					credentialsId: "${GIT_CRED_ID}",
					url: "${GIT_URL}"
			}
		}

		stage('2、编译打包') {
			steps {
				sh "mvn clean package -P${ENV} -DskipTests"
			}
			post {
				success {
					script {
						def jarFile = findFiles(glob: 'target/*.jar')
						if (jarFile.length >0) {
							env.JAR_NAME = jarFile[0].name
							echo "构建成功，生成文件：${env.JAR_NAME}"
						} else {
							error "未找到生成的jar文件"
						}
					}
					// 打包成功后归档
					archiveArtifacts artifacts: "target/${env.JAR_NAME}", followSymlinks: false
				}
			}
		}

		stage('3、推送到远程') {
			steps {
				sshPublisher(publishers: [
					sshPublisherDesc(
						configName: "${DEPLOY_SERVER}",
						transfers: [
							sshTransfer(
								sourceFiles: "target/${env.JAR_NAME},target/lib/*",
								remoteDirectory: "${PRODUCT_NAME}/",
								removePrefix: 'target/'
							)
						]
					)
				])
			}
		}
		
		stage('5、远程部署') {
			steps {
				sshPublisher(publishers: [
					sshPublisherDesc(
						verbose: true,
						configName: "${DEPLOY_SERVER}",
						transfers: [
							sshTransfer(
								execTimeout: "120000",
								execCommand: """
									set -e
									cd /home/${PRODUCT_NAME}
									source /etc/profile
									chmod +x deploy.sh
										
									# 仅针对 deploy 模式备份（回滚包通常不需要再次备份） 
									mkdir -p bak
                                    TIME_STAMP=\$(date +%Y%m%d_%H%M%S)
									cp "${env.JAR_NAME}" "bak/${env.JAR_NAME}_\${TIME_STAMP}.bak"
										
									./deploy.sh
									cd bak
									ls -t *.bak 2>/dev/null |tail -n +8 |xargs -r rm -f
								"""
							)
						]
					)	
				])
			}
		}
    }
	
	post {
        success {
            echo "✅ 流水线执行成功！服务已部署到 ${DEPLOY_SERVER}"
        }
        failure {
            echo "❌ 流水线执行失败，请检查日志"
        }
    }
}
~~~



# 7、补充1：流水线整合钉钉

当流水线有报错时，可通过最后 【post】 里的 【failure】 进行报警输出（看需要。不是必要安装）



**1、安装 DingTalk 插件**

搜索 DingTalk 插件进行安装，然后重启 Jenkins 服务器

<img src="assets/2-8.png">



**2、钉钉内部创建群组并构建机器人（略）**

最终获取到Webhook信息：https://oapi.dingtalk.com/robot/send?access_token=xxx

> ps：需要设置关键字，如：【部署】（稍后在 Jenkins 系统配置钉钉通知那里需要用到）



**3、Jenkins 系统配置添加钉钉通知，然后记得重启 Jenkins 服务器**

<img src="assets/2-9.png">



**4、Jenkinsfile 中追加流水线配置**

```groovy
    post {
        failure {
            script {
				echo "发布失败，向群组发送钉钉通知"
            	def duration = currentBuild.durationString.replace(' and counting', '')
            	dingtalk (
            		robot: 'Jenkins-dingding',
                	type: 'MARKDOWN',
                	title: "fail: ${JOB_NAME}",
                	text: [''' ### ❌ 构建失败！！！\n
                		- 失败项目：${JOB_NAME}\n
                		- 部署环境：${env.DEPLOY_ENV}\n
                    	- 版本标签：${env.APP_TAG}\n
                    	- 持续时间：${duration}\n
                    	- 详细信息：${env.BUILD_URL}''']
            	)
            }
		}
    }
```



# 8、补充2：流水线添加触发器

添加 Webhook 触发器（看需要。不是必要安装）

可设置当代码提交到 某个指定分支 或者 打标签 时，Jenkins会自动构建项目，将最新的提交代码构建并打包部署



**1、安装 GitLab 插件**

搜索 GitLab 插件进行安装，然后重启 Jenkins 服务器

<img src="assets/2-10.png">



**2、配置 WebHooks 通知**

》开启 Jenkins 的自动构建

1. 找到流水线项目 --> 配置 --> 构建触发器（Triggers）--> 选择 【Build when a change is pushed to GitLab】

   ==记录下图划线的发送请求路径==

<img src="assets/2-11.png">

2. 继续往下拉，找到 **高级**，生成一个 ==secret密钥==，操作如下图所示：

<img src="assets/2-12.png">



》设置 Gitlab 的 Webhooks

1. 新版本中 Gitlab 默认不允许向本地网络发送webhook请求，需要进行以下配置

   <img src="assets/2-13.png" width="80%">

   <img src="assets/2-14.png">

2. 定位到项目的设置，选择 ==webhooks==，**Add new webhook**

<img src="assets/2-15.png" width="70%">

3. 填写具体的 ==Jenkins url、secret密钥、触发条件==

   ```bash
   ^(master|main)$			# 表示推送特定的master或main分支才触发cicd构建流程
   ```

<img src="assets/2-16.png">



》测试 Webhooks

1. 查看 GitLab 配置好的项目webhooks是否生效，可点击右侧的 ==Test==，测试不同的触发任务是否成功构建CICD

<img src="assets/2-17.png">

2. 在需要时开启，不需要时可以暂时关闭 Webhooks



# 9、补充3：其他操作流程

更严谨、更规范、更符合项目要求的 Jenkins CICD流水线参考 每个组/项目 里的完整操作流程