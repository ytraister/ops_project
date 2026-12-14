# Neewer_home

CICD 自动化部署 **neewer_home** 项目（====。皆由 **Docker** 方式部署的环境）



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

本文以 **neewer_home** 项目为例，采用 “原生方式、Docker方式” 的自动化部署

已知 **neewer_home** 项目有如下三个子项目：

1. 



**流程介绍**

1. 选择操作类型：**deploy、rollback**（若选回滚，需输入回滚的构建号）；
2. 开始跑流水线代码：
   1. 拉取代码：拉取 master/main 分支；
   2. 编译打包：使用 Maven + JDK 或 Nodejs 对源码进行编译打包成 jar包 或 dist包；
   3. 推送包：找到打包好的 jar包 或 dist包（压缩成 dist.tar.gz），远程推送到目标服务器指定目录下；
   4. 远程执行脚本：停止已有服务，备份 jar包 或 dist包，启动服务；
3. 若选择了回滚。Jenkins 只执行上面的第 4 步（其会在 jobs目录下找到需要回滚的包，然后推送到远程）；



# 3、原生方式自动化发布







# 4、Docker自动化发布



## 1. neewer-home-voice 智能语音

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
		jdk "jdk8"
	}
	
	environment {
		GIT_BRANCH = 'test'
        GIT_CRED_ID = 'gitlab_sshkey'
		GIT_URL = 'ssh://git@192.168.2.100:2033/java/neewer-home-voice.git'
		
		ENV='test'
		DEPLOY_SERVER = '192.168.2.168'
		COMPOSE_DIR = '/service/voice'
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
						error "【错误】：Jar文件异常，大小为 ${sizeBytes} bytes"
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
            echo "✅ 流水线执行成功！ neewer-home-voice 服务已部署到 ${DEPLOY_SERVER}"
        }
        failure {
            echo "❌ 流水线执行失败，请检查日志"
        }
    }
}
~~~

