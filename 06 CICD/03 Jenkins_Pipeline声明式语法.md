# Jenkins Pipeline 声明式语法

Pipeline 可以理解为把构建、测试、打包、部署这些操作，拆成一个个自动执行的阶段

常见流程：

```text
拉代码 -> 编译 -> 测试 -> 打包 -> 归档产物 -> 构建镜像 -> 部署
```



核心特点：

- 自动化：触发后 Jenkins 自动按脚本执行；
- 可重复：同一份 Jenkinsfile 每次按相同规则执行；
- 可视化：每个 stage 成功、失败、跳过都能在页面上看到；
- 可追踪：日志、归档产物、构建号、参数、环境变量都有记录；

Jenkins Pipeline 主要有两种写法：

- Declarative Pipeline：声明式，更适合新手和团队规范化使用；
- Scripted Pipeline：脚本式，更接近 Groovy，灵活但学习成本更高；

新手建议先掌握声明式 Pipeline



# 1、基本框架

```groovy
pipeline {
    agent any

    stages {
        stage('Build') {
            steps {
                echo 'Hello Jenkins'
            }
        }
    }
}
```

注意：

- 最外层必须是 `pipeline {}`；
- `agent` 指定在哪台 Jenkins 节点上运行；
- `stages` 里面放多个 `stage`；
- 每个 `stage` 代表一个阶段；
- `steps` 里面放真正执行的步骤，比如 `echo`、`sh`、`git`、`archiveArtifacts`；



# 2、基本语法

## 1. agent：指定运行节点

作用：指定流水线执行的节点（服务器），决定流水线在哪个设备上运行，是声明式流水线的基础配置，不可省略

~~~groovy
pipeline {
    // 场景1：任意可用节点（最常用）
    agent any 
    
    // 场景2：指定具体节点（根据节点标签匹配，需在Jenkins中提前配置节点标签）
    agent { 
    	node { 
            label 'build-node' 								// 节点标签，Jenkins中节点的标识
            customWorkspace '/opt/jenkins/workspace/demo' 	// 可选：指定当前流水线的工作空间
        } 
    }
    
    // 场景3：无节点（仅适用于不需要执行Shell命令、纯逻辑判断的场景。极少用）
    agent none
}
~~~

注意：

- 一般采用 `agent any` 居多；
- `agent none` 表示全局不分配节点，每个 `stage` 必须自己写 `agent`；
- 顶层 `agent` 作用于整条流水线、`stage` 里的 `agent` 只作用于当前阶段；



## 2. stages 和 stage：组织流水线阶段

`stages` 是阶段集合，里面包含一个或多个 `stage`。其会按照顺序 **自上而下** 依次执行

```groovy
stages {
    stage('拉代码') {
        steps {
            echo 'checkout'
        }
    }

    stage('构建') {
        steps {
            echo 'build'
        }
    }

    stage('部署') {
        steps {
            echo 'deploy'
        }
    }
}
```

建议按真实流程拆分 stage：

- Checkout / 拉代码
- Build / 构建
- Test / 测试
- Package / 打包
- Archive / 归档
- Docker Build / 构建镜像
- Deploy / 部署



注意：

- 不要把所有命令都塞进一个 stage；
- stage 名称要让人一眼看懂失败发生在哪一步；
- 一个 `stage` 通常放一个清晰的目标；



## 3. stage 下可以放什么

一个 `stage` 常见结构如下：

```groovy
stage('Example') {
    // 当前阶段运行在哪个节点；可选
    agent { label 'linux-build' }

    // 当前阶段的环境变量；可选
    environment {
        APP_ENV = 'test'
    }

    // 当前阶段用到的工具；可选
    tools {
        jdk 'jdk17'
        maven 'maven3'
    }

    // 当前阶段的选项；可选
    options {
        timeout(time: 10, unit: 'MINUTES')
        retry(2)
    }

    // 是否执行当前阶段；可选
    when {
        expression { params.ACTION == 'build' }
    }

    // 人工确认；可选
    input {
        message '确认继续执行吗？'
        ok '确认'
    }

    // 当前阶段真正执行的步骤；【常用】
    steps {
        echo 'hello'
        sh 'mvn clean package'
    }

    // 当前阶段结束后的处理；可选
    post {
        success {
            echo '当前 stage 成功'
        }
        failure {
            echo '当前 stage 失败'
        }
        always {
            echo '当前 stage 结束'
        }
    }
}
```

注意：

- `steps` 是最常见也是最核心的 ！！！
- `when`、`agent`、`environment`、`options` 是 `stage` 的直接子块，不要写进 `steps`；



## 4. steps：真正执行的操作

`steps` 只能出现在 `stage` 里面，里面放具体 Jenkins 步骤



### a. git：拉取代码

```groovy
steps {
    git url: 'git@gitlab.com:xxx/demo.git',
        branch: 'main',
        credentialsId: 'git-ssh'
}
```

注意：

- `url` 是仓库地址（可选 http / ssh 方式）；
- `branch` 是分支；
- `credentialsId` 是 Jenkins 凭据 ID，不要写明文账号密码；



### b. echo：输出日志

```groovy
steps {
    echo '开始构建'
    echo "当前构建号：${env.BUILD_NUMBER}"
}
```

注意：

- 单引号 `'xxx'` 不做 Groovy 变量插值；
- 双引号 `"xxx ${var}"` 才会插值；



### c. sh：执行 Shell 命令

适用于 Linux/Mac 节点

```groovy
// 单行
steps {
    sh 'ls -l'
    sh 'mvn clean package'
}

// 多行
steps {
    sh '''
        pwd
        ls -la
        mvn clean package -DskipTests
    '''
}
```

带参数写法，获取状态码：

```groovy
steps {
    script {
        def status = sh(script: 'curl -f http://test-api/health', returnStatus: true)
        echo "状态码：${status}"
    }
}
```

带参数写法，获取输出：

```groovy
steps {
    script {
        def result = sh(script: 'git rev-parse --short HEAD', returnStdout: true).trim()
        echo "当前提交：${result}"
    }
}
```



### d. bat：执行 cmd 命令

适用于 Windows 节点

```groovy
steps {
    bat 'dir'
    bat 'mvn -v'
}
```

带参数写法，获取状态码：

```groovy
steps {
    script {
        def status = bat(script: 'dir', returnStatus: true)
        echo "bat 状态码：${status}"
    }
}
```



### e. powershell：执行 PowerShell

powershell / pwsh：执行 PowerShell

```groovy
// Windows PowerShell：
steps {
    powershell 'Get-ChildItem'
}

// PowerShell Core：
steps {
    pwsh 'Get-ChildItem'
}
```

带参数写法，获取输出：

```groovy
steps {
    script {
        def output = powershell(script: 'Write-Output "hello"', returnStdout: true).trim()
        echo "PowerShell 输出：${output}"
    }
}
```



### f. archiveArtifacts：归档构建产物

默认存储路径在：xxx\\.jenkins\jobs\\<项目名称>\builds\\<构建号>\archive

```groovy
// 后端项目
steps {
    archiveArtifacts artifacts: 'target/*.jar', allowEmptyArchive: true
}

// 前端项目
steps {
    archiveArtifacts artifacts: 'dist/*', allowEmptyArchive: true
}
```

如果想先压缩再归档：

```groovy
steps {
    sh 'zip -r dist.zip dist/'
    archiveArtifacts artifacts: 'dist.zip', allowEmptyArchive: true
}
```

注意：

- `artifacts` 支持通配符；
- `allowEmptyArchive: true` 表示没有匹配文件也不让流水线失败；
- Jenkins 页面里可以从某次构建的 Artifacts 下载归档产物；



且可在 Jenkins流水线脚本顶部声明项目及归档产物的保留时间（自动清理策略）

~~~groovy
# 配置构建历史记录和产物的清理策略
options {
	buildDiscarder(
		logRotator(
			numToKeepStr: '30',				// 保留最近 30 次构建的日志和控制台输出
			artifactNumToKeepStr: '30'		// 保留最近 30 次构建所产生的归档产物（Artifacts）
		)
	)
	skipDefaultCheckout(true)				// 跳过默认的代码拉取（Checkout）步骤
}
~~~



### g. cleanWs：清理工作空间

```groovy
steps {
    cleanWs()
}
```

常放在 `post { always { ... } }` 里，确保无论成功失败都清理

注意：`cleanWs()` 需要 Workspace Cleanup 插件



### h. sleep：等待

```groovy
steps {
    sleep 10							// 默认时间是:秒钟
    sleep time: 10, unit: 'SECONDS'
}
```

常用于等待服务启动、等待异步任务稳定



### i. timeout：超时控制

```groovy
// 局部步骤超时
steps {
    timeout(time: 1, unit: 'MINUTES') {
        sh 'curl -f http://test-api/health'		// 接口健康检查，超时1分钟终止
    }
}

// 全局超时通常写在 options
options {
    timeout(time: 1, unit: 'HOURS')
}
```



### j. retry：失败重试

```groovy
steps {
    retry(3) {
        sh 'mvn dependency:resolve'
    }
}
```

标准 `retry` 写法是 `retry(次数) { ... }`。如果想每次失败后等待，可以组合 `sleep`：

```groovy
steps {
    retry(3) {
        sh 'mvn dependency:resolve'
        sleep 5
    }
}
```

更严谨的等待通常放进 `script` 里自己处理



还可以配合 timeout，与 retry 共用

~~~bash
# 每次重试最多 15 分钟
retry(3) {
    timeout(time: 15, unit: 'MINUTES') {
        sh 'npm run build'
    }
}

# 三次重试加起来最多 15 分钟
timeout(time: 15, unit: 'MINUTES') {
    retry(3) {
        sh 'npm run build'
    }
}
~~~



### k. dir：进入目录执行

比 `sh 'cd target && ls -la'` 更清晰

```groovy
steps {
    dir('target') {
        sh 'ls -la'
    }
}
```



### l. withEnv：临时环境变量

```groovy
steps {
    withEnv(['APP_ENV=test', 'JAVA_OPTS=-Xmx512m']) {
        sh 'echo $APP_ENV'
    }
}
```



### m. fileExists / readFile / writeFile

```groovy
steps {
    script {
        if (fileExists('pom.xml')) {
            def pom = readFile('pom.xml')
            echo "pom.xml 长度：${pom.length()}"
        }

        writeFile file: 'build-info.txt', text: "build: ${env.BUILD_NUMBER}"
    }
}
```



### n. stash / unstash：临时传递文件

跨 stage 临时传递文件

```groovy
stage('Build') {
    steps {
        sh 'mvn clean package'
        stash name: 'jar-file', includes: 'target/*.jar'
    }
}

stage('Deploy') {
    steps {
        unstash 'jar-file'
        sh 'ls -la target'
    }
}
```

`stash` 更适合临时传递，不等于长期归档。长期下载产物用 `archiveArtifacts`



## 5. script：什么时候出现

`script` 有两个容易混淆的意思



### a. `script {}`：流水线里的逻辑块

声明式流水线 的 `steps` 里面通常只能直接放 Jenkins 步骤

如果要写如下这些内容，建议放进 `script {}`：

- `def` 声明变量
- `if / else`
- `for / each`
- `try / catch`
- 复杂字符串拼接
- 读取命令输出后再判断

示例：

```groovy
steps {
    script {
        def action = params.ACTION

        if (action == 'deploy') {
            echo '执行部署'
            sh './deploy.sh'
        } else {
            echo '跳过部署'
        }
    }
}
```

`script {}` 里面也可以调用 `echo`、`sh`、`bat`、`archiveArtifacts` 等 Jenkins 步骤



### b. `script:`：步骤的命名参数

```groovy
sh(script: 'echo hello', returnStdout: true)
bat(script: 'dir', returnStatus: true)
powershell(script: 'Get-ChildItem', returnStdout: true)
```

这里的 `script:` 只是参数名，表示要执行的命令内容，不是 Groovy 代码块



# 3、其他语法

## 1. when：控制 stage 是否执行

`when` 是 `stage` 的直接子块，不能写在 `steps` 里面

常见写法：

```groovy
stage('Deploy') {
    when {
        expression { params.ACTION == 'deploy' }	// 一般配合 parameters 使用（后面会提及）
    }

    steps {
        echo '执行部署'
        sh './deploy.sh'
    }
}
```

按分支执行：

```groovy
stage('Deploy Prod') {
    when {
        branch 'main'
    }

    steps {
        sh './deploy-prod.sh'
    }
}
```

多个条件：

```groovy
stage('Deploy') {
    when {
        allOf {							// 多条件表达式
            branch 'main'
            expression { params.ACTION == 'deploy' }
        }
    }

    steps {
        sh './deploy.sh'
    }
}
```

任意一个条件满足：

```groovy
stage('Deploy') {
    when {
    	anyOf {							// 任意条件表达式
        	branch 'main'
        	branch 'release'
    	}
	}

    steps {
        sh './deploy.sh'
    }
}
```

注意：

- `when` 放在 `stage` 下，通常写在 `steps` 前面；
- `when { expression { ... } }` 里可以用 `params.xxx`、`env.xxx`；
- 当使用 `agent none`，且某个 stage 有自己的 `agent`，可用 `beforeAgent true` 先判断 `when`，再申请节点；

```groovy
// Jenkins顶部 agent none 的情况下
stage('Deploy') {
    agent { label 'deploy-node' }
    when {
        beforeAgent true
        expression { params.ACTION == 'deploy' }
    }
    steps {
        sh './deploy.sh'
    }
}
```



## 2. parameters：构建参数

`parameters` 写在 `pipeline` 顶层，用来让用户构建时传参

```groovy
parameters {
    string(name: 'BRANCH', defaultValue: 'main', description: '构建分支')
    choice(name: 'ACTION', choices: ['build', 'rollback'], description: '执行动作')
    booleanParam(name: 'SKIP_TEST', defaultValue: false, description: '是否跳过测试')
    password(name: 'TOKEN', defaultValue: '', description: '敏感参数')
}
```

使用参数：

```groovy
stage('Deploy') {
    when {
        expression { params.ACTION == 'deploy' }	// 一般配合 parameters 使用
    }

    steps {
        echo "分支：${params.BRANCH}"				  // 单独使用
    	echo "动作：${params.ACTION}"
    }
}
```

注意：

- Groovy / Jenkinsfile 里用 `params.BRANCH`；
- Shell 里也可以用环境变量方式，比如 `$BRANCH`；
- 敏感内容更推荐 Jenkins 凭据，不推荐 `password` 参数长期传密码；



## 3. environment：环境变量

全局环境变量：

```groovy
pipeline {
    agent any

    environment {
        APP_NAME = 'demo-service'
        APP_ENV = 'test'
        IMAGE_NAME = 'demo/demo-service'
    }

    stages {
        stage('Print') {
            steps {
                echo "应用：${APP_NAME}"
                sh 'echo $APP_ENV'
            }
        }
    }
}
```

stage 局部环境变量：

```groovy
stage('Deploy Test') {
    environment {
        APP_ENV = 'test'
    }

    steps {
        sh 'echo $APP_ENV'
    }
}
```

在 `environment` 中引用凭据：

```groovy
environment {
    DOCKER_CRED = credentials('docker-login')
}
```

如果 `docker-login` 是 Username with password 类型，Jenkins 会自动生成：

- `DOCKER_CRED`：用户名和密码组合
- `DOCKER_CRED_USR`：用户名
- `DOCKER_CRED_PSW`：密码

示例：

```groovy
steps {
    sh '''
        echo "$DOCKER_CRED_PSW" | docker login harbor.example.com \
            -u "$DOCKER_CRED_USR" \
            --password-stdin
    '''
}
```

注意：

- 普通配置放 `environment`；
- 密码、Token、私钥放 Jenkins Credentials；
- 全局 `environment` 对所有 stage 生效；stage 内的 `environment` 只对当前 stage 生效；



## 4. tools：工具版本

`tools` 用来指定 Jenkins 已经配置好的 JDK、Maven、NodeJS 等工具

```groovy
tools {
    jdk 'jdk17'
    maven 'maven3'
    nodejs 'node18'
}
```

注意：

- 名称必须和 Jenkins 全局工具配置里的名称一致；
- NodeJS 需要 NodeJS 插件；
- Docker、kubectl 这类命令通常要求 agent 节点本身已经安装并配置好权限；



## 5. options：流水线选项

全局 `options`：

```groovy
options {
    timestamps()
    timeout(time: 1, unit: 'HOURS')
    buildDiscarder(logRotator(numToKeepStr: '10'))
    disableConcurrentBuilds()
    skipDefaultCheckout(true)
}
```

常用项：

- `timestamps()`：日志加时间戳；
- `timeout(...)`：超时后终止；
- `buildDiscarder(...)`：保留最近 N 次构建，避免日志和产物占满磁盘；
- `disableConcurrentBuilds()`：禁止同一个 Job 同时跑多个构建；
- `skipDefaultCheckout(true)`：跳过默认代码拉取，适合自己手动写 `git` 或 `checkout`；

stage 局部 `options`：

```groovy
stage('Build') {
    options {
        timeout(time: 15, unit: 'MINUTES')
    }

    steps {
        sh 'mvn clean package'
    }
}
```



## 6. post：构建后处理

`post` 可以放在 `pipeline` 顶层，也可以放在某个 `stage` 里面

全局 `post`：

```groovy
post {
    success {
        echo '流水线成功'
    }

    failure {
        echo '流水线失败'
    }

    unstable {
        echo '流水线不稳定'
    }

    aborted {
        echo '流水线被中止'
    }

    changed {
        echo '本次结果和上次不同'
    }

    always {
        echo '无论成功失败都会执行'
        cleanWs()
    }
}
```

stage 局部 `post`：

```groovy
stage('Test') {
    steps {
        sh 'mvn test'
    }

    post {
        always {
            junit allowEmptyResults: true, testResults: 'target/surefire-reports/*.xml'
        }
    }
}
```

注意：

- 清理工作空间常放 `post { always { cleanWs() } }`（仅清理工作空间的压缩包，但不会删除已归档的产物）；
- 归档产物可以放在构建 stage 后，也可以放在全局 `post success` 或 `post always`；
- 测试报告常放在测试 stage 的 `post always`，这样测试失败也能看到报告；



## 7. triggers：自动触发

定时构建：

```groovy
triggers {
    cron('H 2 * * *')
}
```

轮询 SCM：

```groovy
triggers {
    pollSCM('H/5 * * * *')
}
```

注意：

- GitLab/GitHub 项目更推荐 Webhook 触发；
- `cron` 适合定时任务；
- `pollSCM` 会定期检查代码变化；



## 8. input：人工确认

部署生产环境前常用：

```groovy
stage('Deploy Prod') {
    when {
        expression { params.ACTION == 'deploy' && params.ENV == 'prod' }
    }

    input {
        message '确认部署到生产环境？'
        ok '确认部署'
    }

    steps {
        sh './deploy-prod.sh'
    }
}
```

注意：

- `input` 会暂停流水线，等待人工确认；
- 生产部署建议配合 `when`、`input`、权限控制一起使用；



## 9. parallel：并行阶段

```groovy
stage('Parallel Test') {
    parallel {
        stage('Unit Test') {
            steps {
                sh 'mvn test'
            }
        }

        stage('Lint') {
            steps {
                sh 'npm run lint'
            }
        }
    }
}
```

适合互不依赖的检查任务，可以节省构建时间；



## 10. sshPublisher

需提前安装插件：Publish Over SSH Plugin，还要在 Jenkins 中配置目标服务器的远程登录凭证

 `sshPublisher ` 相比较 `sshagent` 的好处在于可以使用其插件自带的传输文件方法，将文件传输到远程服务器，不用编写像 scp 脚本那样用原生方式传输、而且也可以远程执行命令



语法格式如下：

~~~groovy
sshPublisher(
    publishers: [
        sshPublisherDesc(
            configName: xxx,				// 在Jenkins中配置的服务器名称
            transfers: [
                sshTransfer(...)			// 可执行远程命令、传输文件等
            ]
        )
    ]
)
~~~



## 11. 回滚操作

前提是需要安装 **Copy Artifact** 插件。且依赖于构建产物已创建（参考： **f. archiveArtifacts：归档构建产物**）

该插件会将构建好的包（即 **产物**。默认路径在：xxx\\.jenkins\jobs\\<项目名称>\builds\\<构建号>\archive），拷贝到当前项目的工作空间中，然后再去操作 推送构建产物 到 远程服务器上，从而达到回滚的效果

~~~groovy
// 从当前 Job 的历史构建中复制归档产物到当前工作空间
copyArtifacts(
	projectName: env.JOB_NAME,				// 表示 从当前任务 自己的历史构建中拿文件
	selector: [
		$class: 'SpecificBuildSelector',	// 指定某个特定的构建号
		buildNumber: xxx					// 具体构建号（可以是通过脚本定义的一个变量进行引用）
	],
	filter: xxx,							// 只复制符合该名称/通配符的文件（即构建产物的名称）
	fingerprintArtifacts: true				// 建立文件追踪链路（可追溯文件是哪次构建、哪次提交的）
)
~~~



实际案例参考

~~~groovy
stage('4. 回滚') {
	when { expression { params.ACTION == 'rollback' } }
	steps {
		script {
			// 获取回滚构建号（一般在全局变量声明，由用户输入）
			def rollbackBuild = (params.ROLLBACK_BUILD ?: '').trim()
			if (!rollbackBuild.isInteger() || rollbackBuild.toInteger() <= 0) {
				error("❌ 回滚构建号无效：${rollbackBuild}")
			}
			
			// 构建回滚ZIP文件名
			def rollbackZipName = "${env.SITE_NAME}_${rollbackBuild}.7z"
			echo "从构建 #${rollbackBuild} 获取归档文件：${rollbackZipName}"
			
			// 从当前 Job 的历史构建中复制归档产物到当前工作空间
			copyArtifacts(
				projectName: env.JOB_NAME,
				selector: [
                	$class: 'SpecificBuildSelector',
                    buildNumber: rollbackBuild
                ],
				filter: rollbackZipName,
				fingerprintArtifacts: true
			)
			
			// 检查回滚文件是否存在
			if (!fileExists(rollbackZipName)) {
				error("❌ 构建 #${rollbackBuild} 中找不到归档文件：${rollbackZipName}")
			}
			echo "✅ 找到回滚文件: ${rollbackZipName}"
		}
	}
}
~~~



# 4、要点总结

1. 声明式流水线最外层必须是 `pipeline {}`；
2. `agent` 决定在哪个 Jenkins 节点运行；
3. `stages` 负责组织阶段，`stage` 负责单个阶段；
4. `steps` 里面放真正执行的命令和步骤；
5. 复杂 Groovy 逻辑放进 `script {}`；
6. `when` 放在 `stage` 下，不放在 `steps` 里；
7. `parameters` 写在顶层，用 `params.xxx` 读取；
8. 普通配置放 `environment`，敏感信息放 Jenkins Credentials；
9. Linux 用 `sh`，Windows 用 `bat` 或 `powershell`；
10. 手动拉代码时，可配合 `skipDefaultCheckout(true)`；
11. 构建产物用 `archiveArtifacts`，测试报告用 `junit`；
12. 收尾清理用 `post { always { cleanWs() } }`；
13. 部署生产环境建议加 `when` 和 `input`；
14. 不要把密码、Token、SSH Key 明文写进 Jenkinsfile；



# 5、案例演示

需求：前端 Node 项目构建、Docker 镜像推送、按参数部署

适用场景：

- Git 仓库里是一个前端项目，例如 Vue/React；
- Jenkins 构建节点是 Linux；
- Jenkins 已配置 NodeJS 工具；
- Jenkins 已安装 Docker，并且当前节点有权限执行 Docker；
- Jenkins 凭据中已创建：
  - `git-ssh`：Git 拉代码凭据；
  - `docker-login`：Docker 仓库账号密码；
  - `deploy-ssh`：部署服务器 SSH 凭据；
- 若暂时不做 Docker / 部署，可先删除 Docker 和 Deploy 相关 stage只。保留 Checkout、Install、Build、Archive

```groovy
pipeline {
    agent {
        label 'linux-build'
    }

    tools {
        nodejs 'node18'
    }

    options {
        timestamps()					 	// 在控制台日志的每行前显示时间
        timeout(time: 1, unit: 'HOURS')	 	// 负责限制执行时间，整个流水线共用一个时间上限
        buildDiscarder(
			logRotator(
				numToKeepStr: '10',			// 保留最近 10 条构建记录、日志和构建信息
				artifactNumToKeepStr: '10'	// 保留最近 10 个构建中的归档产物
			)
		)
        disableConcurrentBuilds()		 	// 不允许同一个 Job 的多个构建同时运行
        skipDefaultCheckout(true)		 	// 跳过 Jenkins 默认的代码检出动作
    }

    parameters {
        string(name: 'BRANCH', defaultValue: 'main', description: '构建分支')
        choice(name: 'ACTION', choices: ['build', 'deploy'], description: '执行动作')
        choice(name: 'DEPLOY_ENV', choices: ['test', 'prod'], description: '部署环境')
        booleanParam(name: 'SKIP_INSTALL', defaultValue: false, description: '是否跳过 npm install')
    }

    environment {
        APP_NAME = 'frontend-demo'
        GIT_URL = 'git@gitee.com:xxx/frontend-demo.git'
        GIT_CREDENTIALS_ID = 'git-ssh'
        DOCKER_REGISTRY = 'harbor.example.com'
        DOCKER_IMAGE_NAME = 'demo/frontend-demo'
        DOCKER_CRED = credentials('docker-login')
        NPM_CONFIG_REGISTRY = 'https://registry.npmmirror.com/'
    }

    stages {
        stage('Checkout') {
            steps {
                echo "拉取分支：${params.BRANCH}"

                git url: "${GIT_URL}",
                    branch: "${params.BRANCH}",
                    credentialsId: "${GIT_CREDENTIALS_ID}"

                script {
                    env.GIT_COMMIT_SHORT = sh(
                        script: 'git rev-parse --short HEAD',	// 获取代码提交的短SHA值
                        returnStdout: true
                    ).trim()

                    env.IMAGE_TAG = "${env.BUILD_NUMBER}-${env.GIT_COMMIT_SHORT}"
                    echo "镜像标签：${env.IMAGE_TAG}"		// 镜像tag 由构建号 + 短SHA值组成
                }
            }
        }

        stage('Install') {
            when {			// when只影响它所在的stage。其他没有when条件的stage，都会正常执行
                expression { return !params.SKIP_INSTALL }
            }
            // params.SKIP_INSTALL在开头定义的值为false。因此非false为true。所以会执行install

            steps {
                sh '''
                    npm cache clean --force
                    npm install --legacy-peer-deps
                '''
            }
        }

        stage('Build') {
            steps {
                timeout(time: 15, unit: 'MINUTES') {	// 仅对当前stage下的超时时间处理
                    sh '''
                        npm run build
                        ls -la dist/
                    '''
                }
            }
        }

        stage('Archive') {
            steps {							//dist/**可以递归匹配 dist 目录下的所有内容
                archiveArtifacts artifacts: 'dist/**', allowEmptyArchive: false
            }
        }

        stage('Docker Build') {
            steps {
                sh '''
                    docker build \
                        -t ${DOCKER_REGISTRY}/${DOCKER_IMAGE_NAME}:${IMAGE_TAG} \
                        .
                '''
            }
        }

        stage('Docker Push') {
            steps {
                sh '''
                    echo "$DOCKER_CRED_PSW" | docker login ${DOCKER_REGISTRY} \
                        -u "$DOCKER_CRED_USR" \
                        --password-stdin

                    docker push ${DOCKER_REGISTRY}/${DOCKER_IMAGE_NAME}:${IMAGE_TAG}
                '''
            }
        }

        stage('Deploy Prod') {
            when {
                beforeAgent true	// 单独解释（看脚本末尾解释）
                expression { params.ACTION == 'deploy' && params.DEPLOY_ENV == 'prod' }
            }

            input {
                message '确认部署到生产环境？'
                ok '确认部署'		// 暂停流水线，等待人工确认。点击 “确认部署” 才会继续执行steps
            }

            steps {
                echo "部署到生产环境：${APP_NAME}:${IMAGE_TAG}"
                sshagent(credentials: ['deploy-ssh']) {			// 使用指定的 SSH 凭据
    				sh '''
        			ssh -o StrictHostKeyChecking=no deploy@10.0.0.20 "
            			set -e
            			docker pull ${DOCKER_REGISTRY}/${DOCKER_IMAGE_NAME}:${IMAGE_TAG}
            			docker rm -f ${APP_NAME} || true
            			docker run -d \
                			--name ${APP_NAME} \
                			-p 80:80 \
                			${DOCKER_REGISTRY}/${DOCKER_IMAGE_NAME}:${IMAGE_TAG}
       			 	"
    				'''
				}
            }
        }
    }

    post {
        success {
            echo "流水线成功：${APP_NAME} #${env.BUILD_NUMBER}"
        }

        failure {
            echo "流水线失败：${APP_NAME} #${env.BUILD_NUMBER}"
        }

        unstable {
            echo "流水线不稳定：${APP_NAME} #${env.BUILD_NUMBER}"
        }

        aborted {
            echo "流水线被中止：${APP_NAME} #${env.BUILD_NUMBER}"
        }

        always {
            echo '流水线结束，清理工作空间'
            cleanWs(
        		deleteDirs: true,				// 同时删除目录及目录中的文件
        		disableDeferredWipeout: true,	// 禁用延迟清理，当前构建结束时立即删除
        		notFailBuild: true				// 清理失败时不让构建变成失败
    		)
        }
    }
}

// 134行 beforeAgent true 解释：
// 1、beforeAgent true：先判断 when，再分配 “本阶段自己的 agent” 去执行
// 2、若 when 条件不满足，本阶段会跳过，也不必为它单独分配 agent
// 3、由于本阶段没有单独写 agent，而是沿用流水线顶层 agent，所以它不会跳过整条流水线对顶层 agent 的分配
// 以上 beforeAgent true、when 的使用可参考：【3、其他语法：1. when：控制 stage 是否执行】
```

这个案例对应的学习点：

- `parameters` 控制分支、动作、环境和是否跳过安装依赖；
- `environment` 存普通配置，`credentials()` 引用 Docker 凭据；
- `git` 使用 Jenkins 凭据拉代码，不在脚本里写账号密码；
- `script` 用来生成动态镜像标签；
- `when` 控制测试环境/生产环境部署 stage 是否执行；
- `input` 给生产部署加人工确认；
- `archiveArtifacts` 归档前端 `dist` 目录；
- `post always` 做收尾清理；



# 6、练习建议

先不要一上来写 Docker、部署、K8s。建议按下面顺序练：

1. 只写 `agent + stages + stage + steps + echo`；
2. 加 `sh` 或 `bat`，确认节点命令能跑；
3. 加 `git`，确认凭据和分支能拉代码；
4. 加 `mvn/package/npm build`，确认能生成产物；
5. 加 `archiveArtifacts`，确认页面能下载产物；
6. 加 `parameters` 和 `when`，练习按参数跳过/执行 stage；
7. 加 `post`，练习失败后清理、归档、测试报告；
8. 最后再加 Docker、部署、通知等生产能力；



# 7、参考资料

- [Jenkins 官方文档：Pipeline Syntax](https://www.jenkins.io/doc/book/pipeline/syntax/)
- [Jenkins 官方文档：Using a Jenkinsfile](https://www.jenkins.io/doc/book/pipeline/jenkinsfile/)
- [CSDN：Jenkins 流水线 Pipeline 声明式语法基础入门----上](https://blog.csdn.net/soso678/article/details/160257344)
- [CSDN：Jenkins 流水线 Pipeline 声明式语法基础入门----下](https://blog.csdn.net/soso678/article/details/160258206)
