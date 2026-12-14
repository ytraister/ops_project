# Neewer_studio

CICD 自动化部署 **neewer_studio** 项目（==Java-springboot、Vue2、Vue3、PHP==。皆由 **Docker** 方式部署的环境）



**手动部署 VS 自动化部署**

- 旧方案：手动操作费时费力（需手动打包、手动拷贝到远程进行发布等）、多项目部署易混淆出错；
- 新方案：一键部署、减少人工、减少出错、可自动回滚、报错可在控制台查看；



**简单展示**

按照下文后续编写的 Jenkins 流水线脚本配置，可实现如下自动化：

1、可选操作类型：**deploy、rollback**（若选回滚，输入**回滚构建号**。Jenkins 流水线每次触发会有唯一构建号）

2、如果选了 **deploy** 类型：

- 正常执行基本流水线（跳过回滚操作），编译打包后推送文件到目标服务器进行部署

<img src="assets/2-1.png">

3、如果选了 **rollback** 类型：

- 根据回滚构建号，Jenkins 会自动找到对应的打包文件进行回滚部署

<img src="assets/2-2.png">

- 当要回滚时，选完 **rollback** 类型后，下面要填构建号，就是如图左下角的编号（可回滚到过去部署过的环境）

<img src="assets/2-3.png" width="70%">



4、查看流水线部署详情：

如下图所示，点击指定项目的指定构建号（如下图#3）

即可查看对应的部署流程（Console Output、Pipeline Overview）

<img src="assets/2-4.png">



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

本文以 **neewer_studio** 项目为例，采用 “原生方式、Docker方式” 的自动化部署

已知 **neewer_studio** 项目有如下三个子项目：

1. app_server（Java + 静态页面项目）；
2. bluetooth_light（Java + Vue项目）；
3. neewer_view（Java + Vue项目）；
4. user_server（Java项目）；
5. php（PHP项目）；
6. community（Vue项目）；



**流程介绍**

1. 选择操作类型：**deploy、rollback**（若选回滚，需输入回滚的构建号）；
2. 开始跑流水线代码：
   1. 拉取代码：拉取 master/main 分支；
   2. 编译打包：使用 Maven + JDK 或 Nodejs 对源码进行编译打包成 jar包 或 dist包；
   3. 推送包：找到打包好的 jar包 或 dist包（压缩成 dist.tar.gz），远程推送到目标服务器指定目录下；
   4. 远程执行脚本：停止已有服务，备份 jar包 或 dist包，启动服务；
3. 若选择了回滚。Jenkins 只执行上面的第 4 步（其会在 jobs目录下找到需要回滚的包，然后推送到远程）；



# 3、核心项目 - 后端



## 1. app_server

源码地址：http://192.168.2.100:8000/java/neewerapp-server



deploy.sh

运行脚本如下（其他项目也参考如下脚本执行，只要修改 SERVICE_NAME 即可）：

~~~
#!/bin/bash
set -e

SERVICE_NAME="app_server"

docker compose up -d --build --force-recreate
sleep 3

STATUS=$(docker compose ps "${SERVICE_NAME}" --format "{{.Status}}")

if [[ "$STATUS" == *"Exited"* ]] || [[ "$STATUS" == *"restarting"* ]]; then
    echo "【警告】: 检测到后端容器 [${SERVICE_NAME}] 在拉起后发生闪退或处于无限重启状态！"
    docker compose ps "${SERVICE_NAME}"
    echo ""
    echo "正在打印崩溃日志："
    docker compose logs --tail=50 "${SERVICE_NAME}"
    exit 3
fi

docker image prune -f
docker compose ps
~~~



完整流水线

~~~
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
		jdk "jdk8"
	}
	
	environment {
		GIT_BRANCH = 'master'
        GIT_CRED_ID = 'gitlab_sshkey'
		GIT_URL = 'ssh://git@192.168.2.100:2033/java/neewerapp-server.git'
		
		ENV='dev'
		DEPLOY_SERVER = '192.168.2.168'
		COMPOSE_DIR = '/service/app/app_server'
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
				//sh "mvn clean package -P${ENV} -DskipTests"
			}
			post {
				success {
					script {
						def jarFile = findFiles(glob: 'target/*.jar')
						if (jarFile.length >0) {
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
						error "【错误】：待推送文件不存在：${jarPath}"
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
						error "【错误】：文件大小异常，大小为 ${sizeBytes} bytes"
					}
					echo "待推送文件：${env.JAR_NAME}"
					echo "文件大小：${sizeHuman} (${sizeBytes} bytes)"
				}
			
				sshPublisher(publishers: [
					sshPublisherDesc(
						configName: "${DEPLOY_SERVER}",
						transfers: [
							sshTransfer(
								sourceFiles: "target/${env.JAR_NAME},target/lib/*",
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
					if (params.ROLLBACK_BUILD == '') { error "回滚操作必须输入构建号！" }
					sh "rm -rf target/*.jar"
					
					copyArtifacts(
					    projectName: "${JOB_NAME}",
						selector: specific(params.ROLLBACK_BUILD),
						filter: "target/*.jar"
					)				
					def jarFile = findFiles(glob: 'target/*.jar')
					if (jarFile.length >0) {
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
	mkdir -p backup
	if [ ! -f "${env.JAR_NAME}" ]; then
		echo "【错误】：未在服务器上找到待部署的 Jar 包：${env.JAR_NAME}"
		exit 2
	fi
	TIME_STAMP=\$(date +%Y%m%d_%H%M%S)
	if [ "${params.ACTION}" == "deploy" ]; then
		cp "${env.JAR_NAME}" "backup/${env.JAR_NAME}_\${TIME_STAMP}.bak"
	fi

	# 运行deploy.sh脚本
	source /etc/profile
	chmod +x deploy.sh
	./deploy.sh

	# 清理备份文件
	cd backup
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
            echo "✅ 流水线执行成功！ 服务已部署到 ${DEPLOY_SERVER}"
        }
        failure {
            echo "❌ 流水线执行失败，请检查日志"
        }
    }
}
~~~



## 2. bluetooth_light

源码地址：http://192.168.2.100:8000/java/bluetooth-light-server



完整流水线

~~~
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
		jdk "jdk8"
	}
	
	environment {
		GIT_BRANCH = 'master'
        GIT_CRED_ID = 'gitlab_sshkey'
		GIT_URL = 'ssh://git@192.168.2.100:2033/java/bluetooth-light-server.git'
		
		ENV='test'
		DEPLOY_SERVER = '192.168.2.168'
		COMPOSE_DIR = '/service/app/bluetooth_light'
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
				//sh "mvn clean package -P${ENV} -DskipTests"
			}
			post {
				success {
					script {
						def jarFile = findFiles(glob: 'target/*.jar')
						if (jarFile.length >0) {
							env.JAR_NAME = jarFile[0].name
							echo "构建成功，生成文件：${env.JAR_NAME}"
						} else {
							error "【错误】：未找到生成的jar文件"
						}
					}
					// 打包成功后归档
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
						error "【错误】：待推送文件不存在：${jarPath}"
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
						error "【错误】：文件大小异常，大小为 ${sizeBytes} bytes"
					}
					echo "待推送文件：${env.JAR_NAME}"
					echo "文件大小：${sizeHuman} (${sizeBytes} bytes)"
				}
			
				sshPublisher(publishers: [
					sshPublisherDesc(
						configName: "${DEPLOY_SERVER}",
						transfers: [
							sshTransfer(
								sourceFiles: "target/${env.JAR_NAME},target/lib/*",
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
					if (params.ROLLBACK_BUILD == '') { error "回滚操作必须输入构建号！" }
					sh "rm -rf target/*.jar"
					
					copyArtifacts(
					    projectName: "${JOB_NAME}",
						selector: specific(params.ROLLBACK_BUILD),
						filter: "target/*.jar"
					)				
					def jarFile = findFiles(glob: 'target/*.jar')
					if (jarFile.length >0) {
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
	mkdir -p backup
	if [ ! -f "${env.JAR_NAME}" ]; then
		echo "【错误】：未在服务器上找到待部署的 Jar 包：${env.JAR_NAME}"
		exit 2
	fi
	TIME_STAMP=\$(date +%Y%m%d_%H%M%S)
	if [ "${params.ACTION}" == "deploy" ]; then
		cp "${env.JAR_NAME}" "backup/${env.JAR_NAME}_\${TIME_STAMP}.bak"
	fi

	# 运行deploy.sh脚本
	source /etc/profile
	chmod +x deploy.sh
	./deploy.sh

	# 清理备份文件
	cd backup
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
            echo "✅ 流水线执行成功！服务已部署到 ${DEPLOY_SERVER}"
        }
        failure {
            echo "❌ 流水线执行失败，请检查日志"
        }
    }
}
~~~



## 3. neewer_view

源码地址：http://192.168.2.100:8000/java/neewer-view



完整流水线

~~~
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
		jdk "jdk8"
	}
	
	environment {
		GIT_BRANCH = 'master'
        GIT_CRED_ID = 'gitlab_sshkey'
		GIT_URL = 'ssh://git@192.168.2.100:2033/java/neewer-view.git'
		
		ENV = 'test'
		DEPLOY_SERVER = '192.168.2.168'
		COMPOSE_DIR = '/service/app/neewer_view'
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
                //sh "mvn clean package -P${ENV} -DskipTests"
			}
			post {
				success {
					script {
						def jarFile = findFiles(glob: 'target/*.jar')
						if (jarFile.length >0) {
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
						error "【错误】：待推送文件不存在：${jarPath}"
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
						error "【错误】：文件大小异常，大小为 ${sizeBytes} bytes"
					}
					echo "待推送文件：${env.JAR_NAME}"
					echo "文件大小：${sizeHuman} (${sizeBytes} bytes)"
				}
			
				sshPublisher(publishers: [
					sshPublisherDesc(
						configName: "${DEPLOY_SERVER}",
						transfers: [
							sshTransfer(
								sourceFiles: "target/${env.JAR_NAME},target/lib/*",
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
					if (params.ROLLBACK_BUILD == '') { error "回滚操作必须输入构建号！" }
					sh "rm -rf target/*.jar"
					
					copyArtifacts(
						projectName: "${JOB_NAME}",
						selector: specific(params.ROLLBACK_BUILD),
						filter: "target/*.jar"
					)				
					def jarFile = findFiles(glob: 'target/*.jar')
					if (jarFile.length >0) {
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
	mkdir -p backup
	if [ ! -f "${env.JAR_NAME}" ]; then
		echo "【错误】：未在服务器上找到待部署的 Jar 包：${env.JAR_NAME}"
		exit 2
	fi
	TIME_STAMP=\$(date +%Y%m%d_%H%M%S)
	if [ "${params.ACTION}" == "deploy" ]; then
		cp "${env.JAR_NAME}" "backup/${env.JAR_NAME}_\${TIME_STAMP}.bak"
	fi

	# 运行deploy.sh脚本
	source /etc/profile
	chmod +x deploy.sh
	./deploy.sh

	# 清理备份文件
	cd backup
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
            echo "✅ 流水线执行成功！服务已部署到 ${DEPLOY_SERVER}"
        }
        failure {
            echo "❌ 流水线执行失败，请检查日志"
        }
    }
}
~~~



## 4. user_server

源码地址：http://192.168.2.100:8000/java/neewer-user-server



完整流水线

~~~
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
		jdk "jdk8"
	}
	
	environment {
		GIT_BRANCH = 'master'
        GIT_CRED_ID = 'gitlab_sshkey'
		GIT_URL = 'ssh://git@192.168.2.100:2033/java/neewer-user-server.git'
		
		ENV = 'test'
		DEPLOY_SERVER = '192.168.2.168'
		COMPOSE_DIR = '/service/app/user_server'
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
                //sh "mvn clean package -P${ENV} -DskipTests"
			}
			post {
				success {
					script {
						def jarFile = findFiles(glob: 'target/*.jar')
						if (jarFile.length >0) {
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
						error "【错误】：待推送文件不存在：${jarPath}"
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
						error "【错误】：文件大小异常，大小为 ${sizeBytes} bytes"
					}
					echo "待推送文件：${env.JAR_NAME}"
					echo "文件大小：${sizeHuman} (${sizeBytes} bytes)"
				}
			
				sshPublisher(publishers: [
					sshPublisherDesc(
						configName: "${DEPLOY_SERVER}",
						transfers: [
							sshTransfer(
								sourceFiles: "target/${env.JAR_NAME},target/lib/*",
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
					if (params.ROLLBACK_BUILD == '') { error "回滚操作必须输入构建号！" }
					sh "rm -rf target/*.jar"
					
					copyArtifacts(
						projectName: "${JOB_NAME}",
						selector: specific(params.ROLLBACK_BUILD),
						filter: "target/*.jar"
					)				
					def jarFile = findFiles(glob: 'target/*.jar')
					if (jarFile.length >0) {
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
	mkdir -p backup
	if [ ! -f "${env.JAR_NAME}" ]; then
		echo "【错误】：未在服务器上找到待部署的 Jar 包：${env.JAR_NAME}"
		exit 2
	fi
	TIME_STAMP=\$(date +%Y%m%d_%H%M%S)
	if [ "${params.ACTION}" == "deploy" ]; then
		cp "${env.JAR_NAME}" "backup/${env.JAR_NAME}_\${TIME_STAMP}.bak"
	fi

	# 运行deploy.sh脚本
	source /etc/profile
	chmod +x deploy.sh
	./deploy.sh

	# 清理备份文件
	cd backup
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
            echo "✅ 流水线执行成功！服务已部署到 ${DEPLOY_SERVER}"
        }
        failure {
            echo "❌ 流水线执行失败，请检查日志"
        }
    }
}
~~~



# 4、核心项目 - 前端

生产环境默认打包方式为 prd，测试环境暂时以 test 为主（若下拉失败，跟开发再确认）



## 1. bluetooth_light-web

源码地址：http://192.168.2.100:8000/js/bluetooth-light-web



下方代码仅在第一次构建打包时编写如下：（补全vue2老旧项目的必要依赖）

```
set -e
npm -v
npm config set registry https://registry.npmmirror.com
npm config set strict-ssl false
                    
# 强力清理可能存在的旧冲突缓存（可选，更稳妥）
rm -rf node_modules package-lock.json
npm cache clean --force
                    
# 关键点：绕过老旧包的依赖冲突检查、补齐Vue2/Vue CLI老项目需要的webpack4组合
npm install --legacy-peer-deps
npm install webpack@4.47.0 mini-css-extract-plugin@0.9.0 --save-dev --legacy-peer-deps
```



完整流水线

~~~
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
        nodejs "node14"
    }
    
    environment {
        GIT_BRANCH = 'main'
        GIT_CRED_ID = 'gitlab_sshkey'
        GIT_URL = 'ssh://git@192.168.2.100:2033/js/bluetooth-light-web.git'
        
        ENV = 'test'
        DEPLOY_SERVER = '192.168.2.168'
        TAR_NAME = 'bluetoothlight-web.tar.gz'
        VUE_DIR = '/service/app/bluetooth_light/web/platform'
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
                    npm cache clean --force
					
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
    mkdir -p backup
    if [ ! -f "${env.TAR_NAME}" ]; then
        echo "【错误】：未在服务器上找到待解压文件：${env.TAR_NAME}"
		exit 2
    fi
    TIME_STAMP=\$(date +%Y%m%d_%H%M%S)
    if [ "${params.ACTION}" == "deploy" ]; then
        cp "${env.TAR_NAME}" "backup/${env.TAR_NAME}_\${TIME_STAMP}.bak"
    fi
    tar -xvf ${env.TAR_NAME} --no-same-owner --overwrite -C .
    rm -f ${env.TAR_NAME}
                                    
    # 更新Nginx配置
    [ -f /etc/profile ] && source /etc/profile
    [ -f ~/.bash_profile ] && source ~/.bash_profile
    if nginx -t; then
        systemctl reload nginx || systemctl restart nginx
	else
        echo "【错误】：Nginx 配置检查失败，不执行重启操作！"
        exit 1
    fi

    # 清理备份文件
    cd backup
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
            echo "✅ 流水线执行成功！ 已成功部署至 ${DEPLOY_SERVER}"
        }
        failure {
            echo "❌ 流水线执行失败，请检查各阶段日志"
        }
    }
}
~~~



## 2. neewer_view-web

源码地址：http://192.168.2.100:8000/js/neewer-view-web



完整流水线

~~~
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
        GIT_BRANCH = 'main'
        GIT_CRED_ID = 'gitlab_sshkey'
        GIT_URL = 'ssh://git@192.168.2.100:2033/js/neewer-view-web.git'
        
        ENV = 'prd'
        DEPLOY_SERVER = '192.168.2.168'
        TAR_NAME = 'neewerviewt-web.tar.gz'
		VUE_DIR = '/service/app/neewer_view/html/neewer-mic-h5'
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
                        projectName: "${JOB_NAME}",
                        selector: specific(params.ROLLBACK_BUILD),
                        filter: "${env.TAR_NAME}"
                    )
                    
                    if (fileExists(env.TAR_NAME)) {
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
    mkdir -p backup
	if [ ! -f "${env.TAR_NAME}" ]; then
        echo "【错误】：未在服务器上找到待解压文件：${env.TAR_NAME}"
		exit 2
    fi
    TIME_STAMP=\$(date +%Y%m%d_%H%M%S)
    if [ "${params.ACTION}" == "deploy" ]; then
        cp "${env.TAR_NAME}" "backup/${env.TAR_NAME}_\${TIME_STAMP}.bak"
    fi
    tar -xvf ${env.TAR_NAME} --no-same-owner --overwrite -C .
    rm -f ${env.TAR_NAME}
                 
	# 更新Nginx配置
    [ -f /etc/profile ] && source /etc/profile
    [ -f ~/.bash_profile ] && source ~/.bash_profile
    if nginx -t; then
        systemctl reload nginx || systemctl restart nginx
	else
        echo "【错误】：Nginx 配置检查失败，不执行重启操作！"
        exit 1
    fi

    cd backup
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
            echo "✅ 流水线执行成功！已成功部署至 ${DEPLOY_SERVER}"
        }
        failure {
            echo "❌ 流x线执行失败，请检查各阶段日志"
        }
    }
}
~~~



# 5、社区项目

测试环境服务器：120.77.54.37



项目目录

```bash
/service/app/community
├── h5/
|	└── ne-studio-community-h5/		# h5项目目录
├── nsmicro-admin/
|	└── dist/						# admin后台项目目录
├── deploy.sh						# 更新php项目脚本
└── nsmicro-main/					# php项目目录
```



## 1. nsmicro

PHP 项目

源码地址：http://192.168.2.100:8000/php/nsmicro



deploy.sh

~~~bash
#!/bin/bash
set -e

BASE_DIR="/service/app/community"
ZIP_FILE="community.zip"

cd "$BASE_DIR"
if [ ! -f "$ZIP_FILE" ];then
  echo "【错误】：在 $BASE_DIR 下未找到 $ZIP_FILE 文件！"
  exit 1
fi

echo "[Step 1] 正在宿主机解压 $ZIP_FILE ..."
unzip -o "$ZIP_FILE" -d nsmicro-main/
echo "解压完成"

echo "[Step 2] 正在向 php84 容器投送优化命令..."
docker exec php84 /bin/bash -lc '
  cd /service/app/community/nsmicro-main
  php artisan optimize
'

echo "部署完成！"
~~~



完整流水线

```groovy
// nsmicro-main_测试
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

    environment {
        GIT_BRANCH = 'main'
        GIT_CRED_ID = 'gitlab_sshkey'
        GIT_URL = 'ssh://git@192.168.2.100:2033/php/nsmicro.git'

        DEPLOY_SERVER = '120.77.54.37'
        COMPOSE_DIR = '/service/app/community'
        PHP_PACKAGE = 'community.zip'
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

        stage('2、源码压缩') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                sh """
                    rm -f "${PHP_PACKAGE}"
                    zip -q -r "${PHP_PACKAGE}" . -x ".git/*" -x "${PHP_PACKAGE}"
                """

                archiveArtifacts artifacts: "${PHP_PACKAGE}", followSymlinks: false
            }
        }

        stage('3、推送到远程服务器') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
				script {
					if (!fileExists("${PHP_PACKAGE}")) {
						error "【错误】：待推送文件不存在：${PHP_PACKAGE}"
					}
					def sizeBytes = sh(
						script: "stat -c%s '${PHP_PACKAGE}'",
						returnStdout: true
					).trim()
					def sizeHuman = sh(
						script: "du -h '${PHP_PACKAGE}' | cut -f1",
						returnStdout: true
					).trim()
					
					if (sizeBytes.toLong() <= 0) {
						error "【错误】：文件大小异常，大小为 ${sizeBytes} bytes"
					}
					echo "待推送文件：${PHP_PACKAGE}"
					echo "文件大小：${sizeHuman} (${sizeBytes} bytes)"
				}
				
                sshPublisher(publishers: [
                    sshPublisherDesc(
                        configName: "${DEPLOY_SERVER}",
                        transfers: [
                            sshTransfer(
                                sourceFiles: "${PHP_PACKAGE}",
                                remoteDirectory: "${COMPOSE_DIR}"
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
					if (params.ROLLBACK_BUILD == '') { error "回滚操作必须输入构建号！" }
					sh "rm -f ${PHP_PACKAGE}"
					
					copyArtifacts(
					    projectName: "${JOB_NAME}",
						selector: specific(params.ROLLBACK_BUILD),
						filter: "${PHP_PACKAGE}"
					)
					
					def zipFile = findFiles(glob: "${PHP_PACKAGE}")
					if (zipFile.length >0) {
						env.JAR_NAME = zipFile[0].name
						echo "已找回构建号 ${params.ROLLBACK_BUILD} 的文件：${env.JAR_NAME}"
					} else {
						error "【错误】：未找到回滚文件"
					}
				}

                sshPublisher(publishers: [
                    sshPublisherDesc(
                        configName: "${DEPLOY_SERVER}",
                        transfers: [
                            sshTransfer(
                                sourceFiles: "${PHP_PACKAGE}",
                                remoteDirectory: "${COMPOSE_DIR}"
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
	# 运行deploy.sh脚本
	cd ${env.COMPOSE_DIR}
	source /etc/profile
	chmod +x deploy.sh
	./deploy.sh
	
	# 备份文件
	mkdir -p backup
	TIME_STAMP=\$(date +%Y%m%d_%H%M%S)
	if [ "${params.ACTION}" == "deploy" ]; then
		cp "${PHP_PACKAGE}" "backup/${PHP_PACKAGE}_\${TIME_STAMP}.bak"
	fi
	
	cd backup
	ls -t ${PHP_PACKAGE}_*.bak 2>/dev/null | tail -n +8 | xargs -r rm -f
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
            echo "✅ 流水线执行成功！PHP 服务已部署到 ${DEPLOY_SERVER} ${COMPOSE_DIR}/nsmicro-main"    
        }
        failure {
            echo "❌ 流水线执行失败，请检查日志"
        }
    }
}
```



## 2. community-admin

源码地址：http://192.168.2.100:8000/front/nsmicroadmin



完整流水线

```groovy
// nsmicro-admin_测试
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
        GIT_BRANCH = 'main'
        GIT_CRED_ID = 'gitlab_sshkey'
        GIT_URL = 'ssh://git@192.168.2.100:2033/front/nsmicroadmin.git'
        
        ENV = 'test'
        DEPLOY_SERVER = '120.77.54.37'
        TAR_NAME = 'community.tar.gz'
        VUE_DIR = '/service/app/community/nsmicro-admin'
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
    mkdir -p backup
    if [ ! -f "${env.TAR_NAME}" ]; then
        echo "【错误】：未在服务器上找到待解压文件：${env.TAR_NAME}"
		exit 2
    fi
    TIME_STAMP=\$(date +%Y%m%d_%H%M%S)
    if [ "${params.ACTION}" == "deploy" ]; then
        cp "${env.TAR_NAME}" "backup/${env.TAR_NAME}_\${TIME_STAMP}.bak"
    fi
    tar -xvf ${env.TAR_NAME} --no-same-owner --overwrite -C dist/
    rm -f ${env.TAR_NAME}
                                    
    # 更新Nginx配置
    [ -f /etc/profile ] && source /etc/profile
    [ -f ~/.bash_profile ] && source ~/.bash_profile
    if nginx -t; then
        systemctl reload nginx || systemctl restart nginx
	else
        echo "【错误】：Nginx 配置检查失败，不执行重启操作！"
        exit 1
    fi

    # 清理备份文件
    cd backup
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
            echo "✅ 流水线执行成功！ 已成功部署至 ${DEPLOY_SERVER} ${VUE_DIR}/dist"
        }
        failure {
            echo "❌ 流水线执行失败，请检查各阶段日志"
        }
    }
}
```



## 3. community-h5

源码地址：http://192.168.2.100:8000/ne-fronts/ne-studio-community-h5



完整流水线

```groovy
// nsmicro-h5_测试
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
        nodejs "node22"
    }
    
    environment {
        GIT_BRANCH = 'master'
        GIT_CRED_ID = 'gitlab_sshkey'
        GIT_URL = 'ssh://git@192.168.2.100:2033/ne-fronts/ne-studio-community-h5.git'
        
        ENV = 'test'
        DEPLOY_SERVER = '120.77.54.37'
        TAR_NAME = 'h5.tar.gz'
        VUE_DIR = '/service/app/community/h5'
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
    mkdir -p backup
    if [ ! -f "${env.TAR_NAME}" ]; then
        echo "【错误】：未在服务器上找到待解压文件：${env.TAR_NAME}"
		exit 2
    fi
    TIME_STAMP=\$(date +%Y%m%d_%H%M%S)
    if [ "${params.ACTION}" == "deploy" ]; then
        cp "${env.TAR_NAME}" "backup/${env.TAR_NAME}_\${TIME_STAMP}.bak"
    fi
    tar -xvf ${env.TAR_NAME} --no-same-owner --overwrite -C ne-studio-community-h5/
    rm -f ${env.TAR_NAME}
                                    
    # 更新Nginx配置
    [ -f /etc/profile ] && source /etc/profile
    [ -f ~/.bash_profile ] && source ~/.bash_profile
    if nginx -t; then
        systemctl reload nginx || systemctl restart nginx
	else
        echo "【错误】：Nginx 配置检查失败，不执行重启操作！"
        exit 1
    fi

    # 清理备份文件
    cd backup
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
            echo "✅ 流水线执行成功！ 已成功部署至 ${DEPLOY_SERVER} ${VUE_DIR}/ne-studio-community-h5"
        }
        failure {
            echo "❌ 流水线执行失败，请检查各阶段日志"
        }
    }
}
```



# 6、补充

原生 Java项目部署 CICD 流水线发布流程



以 bluetooth_light 项目举例（仅 **stage('5、远程部署')** 稍微有点差异，运行脚本不同。./template.sh 是开发的脚本 ）

~~~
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
		jdk "jdk8"
	}
	
	environment {
		GIT_BRANCH = 'master'
        GIT_CRED_ID = 'gitlab_sshkey'
		GIT_URL = 'ssh://git@192.168.2.100:2033/java/bluetooth-light-server.git'
		
		ENV = 'test'
		DEPLOY_SERVER = '192.168.2.168'
		COMPOSE_DIR = '/service/app/bluetooth_light'
		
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
                //sh "mvn clean package -P${ENV} -DskipTests"
			}
			post {
				success {
					script {
						def jarFile = findFiles(glob: 'target/*.jar')
						if (jarFile.length >0) {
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
		
		
		
		stage('4、回滚') {
			when { expression { params.ACTION == 'rollback' } }
			steps {
				script {
					if (params.ROLLBACK_BUILD == '') { error "回滚操作必须输入构建号！" }
					sh "rm -rf target/*.jar"
					
					copyArtifacts(
						projectName: "${JOB_NAME}",
						selector: specific(params.ROLLBACK_BUILD),
						filter: "target/*.jar"
					)				
					def jarFile = findFiles(glob: 'target/*.jar')
					if (jarFile.length >0) {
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
	
	cd ${env.COMPOSE_DIR}
	source /etc/profile
	chmod +x template.sh
	./template.sh stop || true
		
	# 仅针对 deploy 模式备份（回滚包通常不需要再次备份） 
	mkdir -p backup
	if [ ! -f "${env.JAR_NAME}" ]; then
		echo "【错误】：未在服务器上找到待部署的 Jar 包：${env.JAR_NAME}"
		exit 2
	fi
	TIME_STAMP=\$(date +%Y%m%d_%H%M%S)
	if [ "${params.ACTION}" == "deploy" ]; then
		cp "${env.JAR_NAME}" "backup/${env.JAR_NAME}_\${TIME_STAMP}.bak"
	fi
	
	./template.sh start
	cd backup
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
            echo "✅ 流水线执行成功！服务已部署到 ${DEPLOY_SERVER}"
        }
        failure {
            echo "❌ 流水线执行失败，请检查日志"
        }
    }
}
~~~

