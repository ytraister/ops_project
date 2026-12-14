# 客服工单

CICD 自动化部署 **客服工单** 项目（==Java-springboot项目 + vue3==。皆由 **Docker** 方式部署的环境）



**手动部署 VS 自动化部署**

- 旧方案：手动操作费时费力（需手动打包、手动拷贝到远程进行发布等）、多项目部署易混淆出错；
- 新方案：一键部署、减少人工、减少出错、可自动回滚、报错可在控制台查看；



**简单展示**

按照下文后续编写的 Jenkins 流水线脚本配置，可实现如下自动化：

1、可选操作类型：**deploy、rollback**（若选回滚，输入**回滚构建号**。Jenkins 流水线每次触发会有唯一构建号）

2、如果选了 **deploy** 类型：

- 正常执行基本流水线（跳过回滚操作），编译打包后推送文件到目标服务器进行部署

<img src="assets\2-1.png">

3、如果选了 **rollback** 类型：

- 根据回滚构建号，Jenkins 会自动找到对应的打包文件进行回滚部署

<img src="assets\2-2.png">

- 当要回滚时，选完 **rollback** 类型后，下面要填构建号，就是如图左下角的编号（可回滚到过去部署过的环境）

<img src="assets\2-3.png">



4、查看流水线部署详情：

如下图所示，点击指定项目的指定构建号（如下图#3）

即可查看对应的部署流程（Console Output、Pipeline Overview）

<img src="assets\2-4.png">



# 1、基础环境

| 系统                        | IP            | 应用场景           |
| --------------------------- | ------------- | ------------------ |
| GitLab（CentOS）            | 192.168.2.100 | 代码仓库           |
| Jenkins（Docker）           | 192.168.2.101 | CICD 自动化工具    |
| Java服务器（CentOS/Docker） | 192.168.2.168 | 目标服务器（测试） |



1、GitLab 服务器：

作为 开发上传代码仓库 和 Jenkins 下拉代码仓库用



2、Jenkins 服务器

采用 Docker 方式部署 Jenkins。所有打包流程都在 Jenkins 中构建、打包

然后再由 Jenkins 推送打包文件到目标服务器去解压缩、运行、发布



3、目标服务器

使用任意 Linux 系统作为 目标服务器，将运行 Docker环境 部署 Java、Nginx 等服务



# 2、运行前准备

本文以 **客服工单** 项目为例，采用 Docker方式 的自动化部署

已知 **客服工单** 项目有如下三个子项目：

1. 客服中台（customer-server。Java项目）；
2. 访客端（customer-visitor。Vue项目）；
3. 客服端（chatagent。Vue项目）；



## 1. 流程介绍

1. 选择操作类型：**deploy、rollback**（若选回滚，需输入回滚的构建号）；
2. 开始跑流水线代码：
   1. 拉取代码：拉取 master/main 分支；
   2. 编译打包：使用 Maven + JDK 或 Nodejs 对源码进行编译打包成 jar包 或 dist包；
   3. 推送包：找到打包好的 jar包 或 dist包（压缩成 dist.tar.gz），远程推送到目标服务器指定目录下；
   4. 远程执行脚本：停止已有服务，备份 jar包 或 dist包，启动服务；
3. 若选择了回滚。Jenkins 只执行上面的第 4 步（其会在 jobs目录下找到需要回滚的包，然后推送到远程）；



## 2. 构建后归档（回滚用）

1、jar包 或 dist包 构建完成后，会存储在 Jenkins 内部，方便回滚时找到该文件并复用；

存放路径：**/var/jenkins_home/jobs/项目名/builds/构建号/archive/target/xxx**（基于 Jenkins 容器内部）

实际路径：**/opt/jenkins/data/jobs/项目名/builds/构建号/archive/target/xxx** ，如下图所示：

<img src="assets\2-5.png">



2、配置 **归档文件** 的 “生命周期”。仅保留近 30个归档文件，Jenkins会自动删除，防止存储撑爆；

在项目管理页面手动设置：

1. 进入 Jenkins 任务，点击左侧的 **“配置” (Configure)**；
2. 勾选 **“丢弃旧的构建” (Discard old builds)**；
3. **策略 (Strategy)** 默认选择 `Log Rotation`；
4. **保持构建的最大数量 (Max # of builds to keep)**：输入 `30`；
5. 点击 “保存”；

<img src="assets\2-6.png">



# 3、Docker自动化发布

**目标服务器_项目目录**

~~~bash
/service/neewer-customer-service/
├── bak/								# 备份目录
├── deploy.sh							# docker执行脚本
├── docker-compose.yml
├── Dockerfile
├── nginx-config						# nginx配置目录
│	├── conf.d
│	└── nginx.conf
├── ssl									# https证书文件
└── vue-dist							# 前端项目
	├── bak
	├── agent							# 客服端
	└── customerchat					# 访客端
~~~



**提前准备如下执行/配置文件**

deploy_nginx.sh

~~~bash
#!/bin/bash
set -e

COMPOSE_DIR="/service/neewer-customer-service"
cd "$COMPOSE_DIR"

set +e
CONTAINER_EXIST=$(docker compose ps --format json |grep -i "nginx")
set -e

if [ -n "$CONTAINER_EXIST" ];then
  echo "正在校验 Nginx 配置文件语法..."
  if docker compose exec -t nginx nginx -t; then
    docker compose exec -t nginx nginx -s reload
  else
    echo "【警告】Nginx配置文件语法有误，拒绝重载！"
    exit 1
  fi
else
  echo "【错误】Nginx容器未运行，无法刷新前端内容！"
  exit 1
fi

sleep 1
echo ""
docker compose ps
~~~



deploy.sh

~~~bash
#!/bin/bash
set -e

# 后台静默构建镜像、拉起新容器
docker compose up -d --build --force-recreate
sleep 3

STATUS=$(docker compose ps customerservice --format "{{.Status}}")
if [[ "$STATUS" == *"Exited"* ]] || [[ "$STATUS" == *"restarting"* ]]; then
    echo "【警告】: 检测到后端容器在拉起后发生闪退或处于无限重启状态！"
    docker compose ps customerservice
    echo ""
    echo "正在打印崩溃日志："
    docker compose logs --tail=50 customerservice
    exit 3
fi

docker image prune -f
docker compose ps

# 当Dockerfile编译镜像阶段失败，新容器不会产生，且旧容器依旧在线运行
# 当新容器已产生并，遇到端口冲突、配置文件损坏导致 Java 程序闪退，则输出报错内容
~~~



Dockerfile

~~~bash
FROM eclipse-temurin:21-jdk
ENV TZ=Asia/Shanghai
RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone
WORKDIR /app
COPY customerservice-backend-0.0.1-SNAPSHOT.jar app.jar
EXPOSE 9003
ENTRYPOINT ["java", "-jar", "app.jar"]
~~~



docker-compose.yml

~~~yaml
services:
  customerservice:
    build: .
    container_name: customerservice
    ports:
      - "9003:8080"
    volumes:
      - ./uploads:/app/uploads
    networks:
      - customerservice-network
    restart: always

  nginx:
    image: nginx:latest
    container_name: customerservice-nginx
    ports:
      - "8080:80"
      - "8088:443"
    volumes:
      - ./nginx-config/conf.d:/etc/nginx/conf.d:ro
      - ./ssl:/etc/nginx/ssl:ro
      - ./vue-dist/agent:/usr/share/nginx/html/agent:ro
      - ./vue-dist/customerchat:/usr/share/nginx/html/customerchat:ro
    depends_on:
      - customerservice
    networks:
      - customerservice-network
    restart: always

networks:
  customerservice-network:
    driver: bridge
~~~



conf.d/test.conf 配置文件：略



## 1. 客服中台

源码地址：http://192.168.2.100:8000/java/customer-server



完整流水线

~~~groovy
pipeline {
    agent any

    parameters {
        choice(
            name: 'ACTION',
            choices: ['deploy', 'rollback'],
            description: '操作类型'
        )
        string(
            name: 'ROLLBACK_BUILD',
            defaultValue: '',
            description: '要回滚的构建号（例如：11）'
        )
    }
    
    tools {
        maven "maven3.9"
        jdk "jdk21"
    }
    
    environment {
        GIT_BRANCH = 'master'
        GIT_CRED_ID = 'gitlab_sshkey'
        GIT_URL = 'ssh://git@192.168.2.100:2033/java/neewer-customer-service.git'
        
        ENV = 'test'
        DEPLOY_SERVER = '192.168.2.168'
        PRODUCT_NAME = 'customer-server'
        COMPOSE_DIR = '/service/neewer-customer-service'
    }

    stages {
        stage('1、拉取代码') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                git branch: "${GIT_BRANCH}",
                    credentialsId: "${GIT_CRED_ID}",
                    url: "${GIT_URL}"
            }
        }

        stage('2、编译打包') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
				sh "mvn clean install -U -P${env.ENV} -DskipTests"
                //sh "mvn clean compile package -DskipTests -P${env.ENV} -f pom.xml"
            }
            post {
                success {
                    script {
                        def jarFile = findFiles(glob: 'target/*.jar')
                        if (jarFile.length > 0) {
                            env.JAR_NAME = jarFile[0].name
                            echo "构建成功，生成文件：${env.JAR_NAME}"
                        } else {
                            error "【错误】：未找到生成的jar文件"
                        }
                    }
                    // 打包成功后归档，以便后续回滚阶段调用
                    archiveArtifacts artifacts: "target/${env.JAR_NAME}", followSymlinks: false
                }
            }
        }

        stage('3、推送到远程') {
			when { expression { params.ACTION == 'deploy' } }
			steps {
				script {
					def jarPath = "target/${env.JAR_NAME}"
					if (!fileExists(jarPath)) {
						error "【错误】：待推送 jar 不存在：${jarPath}"
					}
				
					def sizeBytes = sh(
						script: "stat -c%s '${jarPath}'",
						returnStdout: true
					).trim()
					def sizeHuman = sh(
						script: "du -h '${jarPath}' | cut -f1",
						returnStdout: true
					).trim()
				
					if (sizeBytes.toLong() <= 0) {
						error "【错误】：Jar 文件大小异常，大小为 ${sizeBytes} bytes"
					}
					echo "待推送 Jar：${env.JAR_NAME}"
					echo "Jar 文件大小：${sizeHuman} (${sizeBytes} bytes)"
				}
			
				sshPublisher(publishers: [
					sshPublisherDesc(
						configName: "${DEPLOY_SERVER}",
						transfers: [
							sshTransfer(
								sourceFiles: "target/${env.JAR_NAME}",
								remoteDirectory: "${env.COMPOSE_DIR}",
								removePrefix: 'target/'
							)
						]
					)
				])
			}
		}
        
        stage('4、回滚') {
            when { expression { params.ACTION == 'rollback' } }
            steps {
                script {
                    if (params.ROLLBACK_BUILD == '') { error "回滚必须输入构建号！" }
                    sh "rm -rf target/*.jar"
                    
                    copyArtifacts(
                        projectName: "${env.JOB_NAME}",
                        selector: specific(params.ROLLBACK_BUILD),
                        filter: "target/*.jar"
                    )                
                    def jarFile = findFiles(glob: 'target/*.jar')
                    if (jarFile.length > 0) {
                        env.JAR_NAME = jarFile[0].name
                        echo "已找回构建号 ${params.ROLLBACK_BUILD} 的文件：${env.JAR_NAME}"
                    } else {
                        error "【错误】：未找到回滚文件"
                    }
                }
                // 推送回滚文件
                sshPublisher(publishers: [
                    sshPublisherDesc(
                        configName: "${DEPLOY_SERVER}",
                        transfers: [
                            sshTransfer(
                                sourceFiles: "target/${env.JAR_NAME}",
                                remoteDirectory: "${env.COMPOSE_DIR}",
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

	# 部署后端内容
	cd ${env.COMPOSE_DIR}
	mkdir -p bak
	if [ ! -f "${env.JAR_NAME}" ]; then
		echo "【错误】：未在服务器上找到待部署的 Jar 包：${env.JAR_NAME}"
		exit 2
	fi
	TIME_STAMP=\$(date +%Y%m%d_%H%M%S)
	if [ "${params.ACTION}" == "deploy" ]; then
		cp "${env.JAR_NAME}" "bak/${env.JAR_NAME}_\${TIME_STAMP}.bak"
	fi

	# 运行deploy.sh脚本
	source /etc/profile
	chmod +x deploy.sh
	./deploy.sh

	# 清理备份文件
	cd bak
	ls -t ${env.JAR_NAME}_*.bak 2>/dev/null | tail -n +8 | xargs -r rm -f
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
            echo "✅ 流水线执行成功！后端 [${env.PRODUCT_NAME}] 已成功部署到 ${DEPLOY_SERVER}"
        }
        failure {
            echo "❌ 流水线执行失败，请检查日志"
        }
    }
}
~~~



## 2. 访客端

源码地址：http://192.168.2.100:8000/js/customer-visitor



完整流水线

~~~groovy
pipeline {
    agent any
    
    parameters {
        choice(
            name: 'ACTION',
            choices: ['deploy', 'rollback'],
            description: '操作类型'
        )
        string(
            name: 'ROLLBACK_BUILD',
            defaultValue: '',
            description: '要回滚的构建号（例如：11）'
        )
    }
    
    tools {
        nodejs "node20"
    }
    
    environment {
        GIT_BRANCH = 'master'
        GIT_CRED_ID = 'gitlab_sshkey'
        GIT_URL = 'ssh://git@192.168.2.100:2033/js/customer-visitor.git'
        
        ENV = 'test'
        DEPLOY_SERVER = '192.168.2.168'
        PRODUCT_NAME = 'customerchat'
        TAR_NAME = 'customerchat.tar.gz'
        VUE_DIR = '/service/neewer-customer-service/vue-dist'
    }

    stages {
        stage('1、拉取代码') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                git branch: "${GIT_BRANCH}", 
                    credentialsId: "${GIT_CRED_ID}", 
                    url: "${GIT_URL}"
            }
        }
        
        stage('2、编译打包') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                sh '''
                    set -e
                    npm -v
                    npm config set registry https://registry.npmmirror.com
                    npm ci
					
					if [ "${ENV}" = "prd" ]; then
						echo "检测到生产环境，执行标准打包: npm run build"
						npm run build
					else
						echo "检测到非生产环境，执行分支打包: npm run build:${ENV}"
						npm run build:${ENV}
					fi
                    
                    if [ -d "dist" ]; then
                        cd dist && tar -zcvf ../${TAR_NAME} . && cd ..
                        echo "构建成功: ${TAR_NAME} 已生成"
                    else
                        echo "【错误】：dist目录缺失！"
                        exit 1
                    fi
                '''
            }
            post {
                success {
					// 打包成功后归档，以便后续回滚阶段调用
                    archiveArtifacts artifacts: "${env.TAR_NAME}", followSymlinks: false
                }
                failure {
                    echo "【错误】：打包阶段失败！请检查代码/依赖/Node版本"
                }
            }
        }
        
        stage('3、推送到远程') {
			when { expression { params.ACTION == 'deploy' } }
			steps {
				script {
					def tarPath = env.TAR_NAME

					if (!fileExists(tarPath)) {
						error "【错误】：待推送文件不存在：${tarPath}"
					}

					def sizeBytes = sh(
						script: "stat -c%s '${tarPath}'",
						returnStdout: true
					).trim()

					def sizeHuman = sh(
						script: "du -h '${tarPath}' | cut -f1",
						returnStdout: true
					).trim()

					if (sizeBytes.toLong() <= 0) {
						error "【错误】：文件大小异常，大小为 ${sizeBytes} bytes"
					}

					echo "待推送文件：${tarPath}"
					echo "文件大小：${sizeHuman} (${sizeBytes} bytes)"
				}

				sshPublisher(publishers: [
					sshPublisherDesc(
						configName: "${env.DEPLOY_SERVER}",
						transfers: [
							sshTransfer(
								sourceFiles: "${env.TAR_NAME}",
								remoteDirectory: "${env.VUE_DIR}"
							)
						]
					)
				])
			}
		}
        
        stage('4、回滚') {
            when { expression { params.ACTION == 'rollback' } }
            steps {
                script {
                    if (params.ROLLBACK_BUILD == '') { error "回滚必须输入构建号！" }
                    sh "rm -f ${env.TAR_NAME}"
                    
                    copyArtifacts(
                        projectName: "${env.JOB_NAME}",
                        selector: specific(params.ROLLBACK_BUILD),
                        filter: "${env.TAR_NAME}"
                    )
                    
                    if (fileExists("${env.TAR_NAME}")) {
                        echo "已找回构建号 ${params.ROLLBACK_BUILD} 的文件：${env.TAR_NAME}"
                    } else {
                        error "【错误】：未找到对应回滚文件"
                    }
                }
                sshPublisher(publishers: [
                    sshPublisherDesc(
                        configName: "${env.DEPLOY_SERVER}",
                        transfers: [
                            sshTransfer(
                                sourceFiles: "${env.TAR_NAME}",
                                remoteDirectory: "${env.VUE_DIR}"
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
                        configName: "${env.DEPLOY_SERVER}",
                        transfers: [
                            sshTransfer(
                                execTimeout: "120000",
                                execCommand: """
	set -e
                                    
    # 部署前端内容
    cd ${env.VUE_DIR}
    mkdir -p bak ${env.PRODUCT_NAME}
    if [ ! -f "${env.TAR_NAME}" ]; then
        echo "【错误】：未在服务器上找到待解压文件：${env.TAR_NAME}"
		exit 2
    fi
    TIME_STAMP=\$(date +%Y%m%d_%H%M%S)
    if [ "${params.ACTION}" == "deploy" ]; then
        cp "${env.TAR_NAME}" "bak/${env.TAR_NAME}_\${TIME_STAMP}.bak"
    fi
    tar -xvf ${env.TAR_NAME} --no-same-owner --overwrite -C ${env.PRODUCT_NAME}/
    rm -f ${env.TAR_NAME}
                                    
    # 更新Nginx配置
    cd ..
    chmod +x deploy_nginx.sh
	./deploy_nginx.sh

    # 清理备份文件
    cd ${env.VUE_DIR}/bak
    ls -t ${env.TAR_NAME}_*.bak 2>/dev/null | tail -n +8 | xargs -r rm -f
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
            echo "✅ 流水线执行成功！前端 [${env.PRODUCT_NAME}] 已成功部署至 ${DEPLOY_SERVER}"
        }
        failure {
            echo "❌ 流水线执行失败，请检查各阶段日志"
        }
    }
}
~~~



## 3. 客服端

源码地址：http://192.168.2.100:8000/js/chatagent



完整流水线

~~~groovy
pipeline {
    agent any
    
    parameters {
        choice(
            name: 'ACTION',
            choices: ['deploy', 'rollback'],
            description: '操作类型'
        )
        string(
            name: 'ROLLBACK_BUILD',
            defaultValue: '',
            description: '要回滚的构建号（例如：11）'
        )
    }
    
    tools {
        nodejs "node20"
    }
    
    environment {
        GIT_BRANCH = 'master'
        GIT_CRED_ID = 'gitlab_sshkey'
        GIT_URL = 'ssh://git@192.168.2.100:2033/js/chatagent.git'
        
        ENV = 'test'
        DEPLOY_SERVER = '192.168.2.168'
        PRODUCT_NAME = 'agent'
        TAR_NAME = 'agent.tar.gz'
        VUE_DIR = '/service/neewer-customer-service/vue-dist'
    }

    stages {
        stage('1、拉取代码') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                git branch: "${GIT_BRANCH}", 
                    credentialsId: "${GIT_CRED_ID}", 
                    url: "${GIT_URL}"
            }
        }
        
        stage('2、编译打包') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                sh '''
                    set -e
                    npm -v
                    npm config set registry https://registry.npmmirror.com
                    npm ci
					
					if [ "${ENV}" = "prd" ]; then
						echo "检测到生产环境，执行标准打包: npm run build"
						npm run build
					else
						echo "检测到非生产环境，执行分支打包: npm run build:${ENV}"
						npm run build:${ENV}
					fi
                    
                    if [ -d "dist" ]; then
                        cd dist && tar -zcvf ../${TAR_NAME} . && cd ..
                        echo "构建成功: ${TAR_NAME} 已生成"
                    else
                        echo "【错误】：dist目录缺失！"
                        exit 1
                    fi
                '''
            }
            post {
                success {
					// 打包成功后归档，以便后续回滚阶段调用
                    archiveArtifacts artifacts: "${env.TAR_NAME}", followSymlinks: false
                }
                failure {
                    echo "【错误】：打包阶段失败！请检查代码/依赖/Node版本"
                }
            }
        }
        
        stage('3、推送到远程') {
			when { expression { params.ACTION == 'deploy' } }
			steps {
				script {
					def tarPath = env.TAR_NAME

					if (!fileExists(tarPath)) {
						error "【错误】：待推送文件不存在：${tarPath}"
					}

					def sizeBytes = sh(
						script: "stat -c%s '${tarPath}'",
						returnStdout: true
					).trim()

					def sizeHuman = sh(
						script: "du -h '${tarPath}' | cut -f1",
						returnStdout: true
					).trim()

					if (sizeBytes.toLong() <= 0) {
						error "【错误】：文件大小异常，大小为 ${sizeBytes} bytes"
					}

					echo "待推送文件：${tarPath}"
					echo "文件大小：${sizeHuman} (${sizeBytes} bytes)"
				}

				sshPublisher(publishers: [
					sshPublisherDesc(
						configName: "${env.DEPLOY_SERVER}",
						transfers: [
							sshTransfer(
								sourceFiles: "${env.TAR_NAME}",
								remoteDirectory: "${env.VUE_DIR}"
							)
						]
					)
				])
			}
		}
        
        stage('4、回滚') {
            when { expression { params.ACTION == 'rollback' } }
            steps {
                script {
                    if (params.ROLLBACK_BUILD == '') { error "回滚必须输入构建号！" }
                    sh "rm -f ${env.TAR_NAME}"
                    
                    copyArtifacts(
                        projectName: "${env.JOB_NAME}",
                        selector: specific(params.ROLLBACK_BUILD),
                        filter: "${env.TAR_NAME}"
                    )
                    
                    if (fileExists("${env.TAR_NAME}")) {
                        echo "已找回构建号 ${params.ROLLBACK_BUILD} 的文件：${env.TAR_NAME}"
                    } else {
                        error "【错误】：未找到对应回滚文件"
                    }
                }
                sshPublisher(publishers: [
                    sshPublisherDesc(
                        configName: "${env.DEPLOY_SERVER}",
                        transfers: [
                            sshTransfer(
                                sourceFiles: "${env.TAR_NAME}",
                                remoteDirectory: "${env.VUE_DIR}"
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
                        configName: "${env.DEPLOY_SERVER}",
                        transfers: [
                            sshTransfer(
                                execTimeout: "120000",
                                execCommand: """
	set -e
                                    
    # 部署前端内容
    cd ${env.VUE_DIR}
    mkdir -p bak ${env.PRODUCT_NAME}
    if [ ! -f "${env.TAR_NAME}" ]; then
        echo "【错误】：未在服务器上找到待解压文件：${env.TAR_NAME}"
		exit 2
    fi
    TIME_STAMP=\$(date +%Y%m%d_%H%M%S)
    if [ "${params.ACTION}" == "deploy" ]; then
        cp "${env.TAR_NAME}" "bak/${env.TAR_NAME}_\${TIME_STAMP}.bak"
    fi
    tar -xvf ${env.TAR_NAME} --no-same-owner --overwrite -C ${env.PRODUCT_NAME}/
    rm -f ${env.TAR_NAME}
                                    
    # 更新Nginx配置
    cd ..
    chmod +x deploy_nginx.sh
	./deploy_nginx.sh

    # 清理备份文件
    cd ${env.VUE_DIR}/bak
    ls -t ${env.TAR_NAME}_*.bak 2>/dev/null | tail -n +8 | xargs -r rm -f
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
            echo "✅ 流水线执行成功！前端 [${env.PRODUCT_NAME}] 已成功部署至 ${DEPLOY_SERVER}"
        }
        failure {
            echo "❌ 流水线执行失败，请检查各阶段日志"
        }
    }
}
~~~



