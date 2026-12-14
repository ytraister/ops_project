# GitLab CI/CD

GitLab CI/CD 可以理解成一条自动化流水线：

1. 把代码推到 GitLab；
2. GitLab 按 `.gitlab-ci.yml` 的规则发起任务；
3. Runner 接任务并执行命令；
4. 产出结果可以是测试报告、Docker 镜像、JAR 包、部署动作；



# 1、Runner

Runner 是真正干活的机器

`.gitlab-ci.yml` 负责 “定义任务”，Runner 负责 “执行任务”

Runner 不是写在 YAML 里就自动出现的，必须先安装，再注册到 GitLab 项目里

GitLab 官方建议 Runner 安装在 **独立服务器** 上，不要和 GitLab 主服务混在一起



## 1. 安装 Runner

可安装在多个环境（Linux、Windows、MacOS、Docker、K8s、GoogleCloud等）



以 Linux 环境为例

Debian / Ubuntu：

~~~bash
curl -L "https://packages.gitlab.com/install/repositories/runner/gitlab-runner/script.deb.sh" -o script.deb.sh
sudo bash script.deb.sh
sudo apt install gitlab-runner -y
~~~

RHEL / CentOS / Rocky / Alma / Fedora：

~~~bash
curl -L "https://packages.gitlab.com/install/repositories/runner/gitlab-runner/script.rpm.sh" -o script.rpm.sh
sudo bash script.rpm.sh
sudo yum install gitlab-runner -y
~~~



## 2. 注册 Runner

~~~bash
gitlab-runner register
~~~

跟着提示一步步输入：

- GitLab实例地址：比如 `https://gitlab.com/` 或者 你的私有实例地址
- Runner令牌：在GitLab项目的「Settings → CI/CD → Runners」里获取
- Runner描述：随便填个好认的名字，比如「Docker Build Runner」
- Runner标签：用来指定哪些 CI 任务用这个Runner，比如 `docker,build`
- **执行器选择**：这里选你需要的类型（shell / docker / kubernetes等），选完后会有对应额外配置项



## 3. 修改执行器

如果已经注册了Runner，想修改执行器或者调整配置，找到 Runner 的配置文件：

- Linux：`/etc/gitlab-runner/config.toml`；
- macOS：`~/.gitlab-runner/config.toml`；
- Windows：`C:\GitLab-Runner\config.toml`；

修改后记得重启Runner服务生效：`gitlab-runner restart`（Linux/macOS），Windows可以在服务管理器里重启「GitLab Runner」



**Shell 执行器（最简单的本地执行）**

适合快速测试或者依赖本地环境的任务，配置要点：

- 注册时选 `shell`，不需要额外配置；
- 确保 Runner 运行用户（比如：Linux下的 `gitlab-runner`）有足够权限【能访问项目目录、执行脚本、安装依赖】；

~~~bash
# 示例配置片段
[[runners]]
  name = "Local Shell Runner"
  url = "https://your-gitlab-instance.com/"
  token = "your-runner-token"
  executor = "shell"
  [runners.shell]
    shell = "bash" 					# 可选，系统会自动适配，比如Windows用powershell
~~~

**ps：**Shell执行器没有环境隔离，多个任务会共享本地环境，容易出现依赖冲突，生产环境尽量少用



**Docker 执行器（最常用的隔离环境）**

适合标准化CI/CD流程，每个任务在独立Docker容器中运行，配置要点：

- 注册时选`docker`，然后输入默认镜像（比如`node:18`、`python:3.11`）；
- 如果需要构建 Docker 镜像，要开启 `privileged` 或者 挂载 Docker 套接字；

~~~bash
# 示例配置片段
[[runners]]
  name = "Docker Build Runner"
  url = "https://your-gitlab-instance.com/"
  token = "your-runner-token"
  executor = "docker"
  [runners.docker]
    tls_verify = false
    image = "ubuntu:22.04" 			# 默认镜像，任务里可以覆盖
    privileged = true 				# 开启Docker-in-Docker（DIND），用于构建镜像
    volumes = ["/cache", "/var/run/docker.sock:/var/run/docker.sock"]# 挂载缓存和Docker套接字
    shm_size = 256m 				# 可选，增大共享内存，避免部分任务内存不足
  [runners.cache]
    Type = "s3" 					# 可选，用S3或GCS存缓存，加速任务
    Path = "cache"
    Shared = true
~~~

**ps：**如果不想开`privileged`，可以在`.gitlab-ci.yml`中添加`services: [docker:dind]`来实现DIND



**Kubernetes 执行器（集群动态扩容）**

适合 Kubernetes 集群环境，Runner 会自动创建 Pod 来运行 CI 任务，用完自动销毁，配置要点：

- 注册时选 `kubernetes`，需要提前在 K8s 中创建 Service Account，给 Runner 足够权限；

~~~bash
# 示例配置片段
[[runners]]
  name = "K8s Runner"
  url = "https://your-gitlab-instance.com/"
  token = "your-runner-token"
  executor = "kubernetes"
  [runners.kubernetes]
    host = "" 								# 留空自动用K8s内部API地址
    image = "alpine:latest" 				# 默认Pod镜像
    namespace = "gitlab-runner" 			# Runner所在的K8s命名空间
    service_account = "gitlab-runner-sa" 	# 绑定的Service Account，需有权限创建Pod/PVC
    privileged = false
    [runners.kubernetes.volumes]
      cache = { type = "persistentVolumeClaim", claim_name = "runner-cache-pvc", mount_path = "/cache" }
~~~

**ps：**要确保Service Account有`edit`权限或者更细粒度的权限，避免权限不足导致Pod创建失败



**也可配置多个执行器**

如下所示：

~~~bash
root@ubuntu-22-04:~# cat /etc/gitlab-runner/config.toml 
concurrent = 1
check_interval = 0
connection_max_age = "15m0s"
shutdown_timeout = 0

[session_server]
  session_timeout = 1800

[[runners]]
  name = "deploy"
  url = "http://192.168.2.69:8066"
  id = 1
  token = "xxx"
  executor = "shell"
  [runners.cache]
    MaxUploadedArchiveSize = 0
    [runners.cache.s3]
    [runners.cache.gcs]
    [runners.cache.azure]

[[runners]]
  name = "ne-matter-admin-runner"
  url = "http://192.168.2.69:8066"
  id = 2
  token = "xxx"
  executor = "docker"
  [runners.cache]
    MaxUploadedArchiveSize = 0
    [runners.cache.s3]
    [runners.cache.gcs]
    [runners.cache.azure]
  [runners.docker]
    tls_verify = false
    image = "docker:27"
    privileged = true
    disable_entrypoint_overwrite = false
    oom_kill_disable = false
    disable_cache = false
    volumes = ["/cache"]
    pull_policy = ["if-not-present"]
    shm_size = 0
    network_mtu = 0
~~~



## 4. 验证配置是否生效

1. 查看Runner状态：`gitlab-runner status`，确保显示`Running`；
2. 去GitLab项目的「CI/CD → Runners」页面，看Runner是否标记为「在线」；
3. 跑个测试任务，比如在`.gitlab-ci.yml`里加：

~~~bash
test-runner:
  script:
    - echo "Runner works!"
    - # 对应执行器的测试命令，比如 Docker 执行器可以加 `docker --version`
~~~

如果任务成功执行，说明配置没问题



# 2、.gitlab-ci.yml语法详解

该文件需要存在于项目根目录中，并配置相关的 Runner，后续的每次提交都会触发 CI 流水线的执行

`.gitlab-ci.yml` 文件告诉运行器需要做哪些事情，默认情况下，流水线有 `build` 、`test` 、`deploy` 三个阶段，即 `构建` 、`测试` 、`部署` ，未被使用的阶段将会被自动忽略



**基本结构**

相关参数可参考：https://meigit.readthedocs.io/en/latest/gitlab_ci_.gitlab-ci.yml_detail.html

~~~yaml
# .gitlab-ci.yml
# 定义阶段（按顺序执行，同阶段 Job 并行）
stages:
  - build
  - test
  - deploy

# 全局变量
variables:
  MAVEN_OPTS: "-Dmaven.repo.local=.m2/repository"
  DOCKER_REGISTRY: "registry.mycompany.com"

# 构建阶段
build:
  stage: build
  image: maven:3.9-eclipse-temurin-17
  cache:
    key: maven-${CI_COMMIT_REF_SLUG}
    paths:
      - .m2/repository
  script:
    - mvn clean package -DskipTests
  artifacts:
    paths:
      - target/*.jar
    expire_in: 1 hour
  rules:
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
    - if: $CI_COMMIT_BRANCH == "main"

# 测试阶段
test:
  stage: test
  image: maven:3.9-eclipse-temurin-17
  needs: [build]
  script:
    - mvn test
  artifacts:
    reports:
      junit: target/surefire-reports/TEST-*.xml

# 部署阶段
deploy:
  stage: deploy
  image: bitnami/kubectl:latest
  needs: [test]
  environment:
    name: production
    url: https://myapp.com
  rules:
    - if: $CI_COMMIT_BRANCH == "main"
  script:
    - kubectl set image deployment/myapp app=$DOCKER_REGISTRY/myapp:$CI_COMMIT_SHORT_SHA -n prod
    - kubectl rollout status deployment/myapp -n prod --timeout=180s
~~~



## 1. 关键语法元素

### a. image

指定执行 job 的容器镜像

~~~bash
job:
  image: maven:3.9-eclipse-temurin-17
  
  # 或指定 entrypoint
  image:
    name: maven:3.9-eclipse-temurin-17
    entrypoint: [""]  						# 覆盖镜像默认 entrypoint
~~~



### b. variables

定义变量

~~~bash
variables:
  # 全局变量
  APP_NAME: "myapp"
  
  # 引用 GitLab 内置变量
  IMAGE_TAG: "$CI_COMMIT_SHORT_SHA"
  DEPLOY_ENV: "$CI_COMMIT_BRANCH == 'main' ? 'prod' : 'dev'"  # 不支持三元，用 rules
  
# Job 级变量（覆盖全局）
deploy-prod:
  variables:
    K8S_NAMESPACE: "prod"
~~~



### c. script

执行脚本

~~~bash
job:
  script:
    - echo "Hello"           		# 单行
    - |                       		# 多行脚本
      if [ "$CI_COMMIT_BRANCH" = "main" ]; then
        echo "Deploying to prod"
      else
        echo "Deploying to dev"
      fi
    - >                       		# 折叠多行
      docker build -t myapp .
      && docker push myapp

  before_script:
    - echo "Before main script"    	# 在 script 之前执行
    - docker login $REGISTRY -u $REG_USER -p $REG_PASS

  after_script:
    - echo "After main script"     	# 在 script 之后执行（即使 script 失败也执行）
~~~



### d. rules

条件触发（推荐替代 only / except）

~~~bash
job:
  rules:
    # PR 时触发
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
      when: on_success
    
    # main 分支推送时触发
    - if: $CI_COMMIT_BRANCH == "main"
      when: on_success
    
    # Tag 发布时触发
    - if: $CI_COMMIT_TAG =~ /^v\d+.\d+.\d+$/
      when: manual      		# 手动触发
    
    # 定时触发
    - if: $CI_PIPELINE_SOURCE == "schedule"
      when: always
    
    # 其他情况不执行
    - when: never
~~~



### e. needs

跨阶段依赖（可跳过阶段顺序）

~~~bash
# 不用 needs：按 stages 顺序执行
stages:
  - build
  - test       # build 全部完成后才开始
  - deploy

# 用 needs：Job 级依赖，可以跨阶段
test-unit:
  stage: test
  needs: [build]        		# 只等 build 完成就开始，不等其他 test Job

test-integration:
  stage: test
  needs: [build, deploy-test]  	# 需要 build 和 deploy-test 都完成
~~~



### f. cache

缓存

~~~bash
build:
  cache:
    # 按分支缓存
    key: ${CI_COMMIT_REF_SLUG}
    
    # 按文件内容缓存（文件不变则用缓存）
    key:
      files:
        - package-lock.json
        - pom.xml
    paths:
      - .m2/repository
      - node_modules/
    policy: pull-push    			# 拉取并推送
~~~



### g. artifacts

产物传递

~~~bash
build:
  artifacts:
    paths:
      - target/*.jar        						# 传递给下游 Job
    reports:
      junit: target/surefire-reports/TEST-*.xml   	# 测试报告
      coverage_report:
        coverage_format: jacoco
        path: target/site/jacoco/jacoco.xml      	# 覆盖率报告
    expire_in: 1 week       						# 产物保留时间
    exclude:
      - target/tmp/**       						# 排除不需要的文件
~~~



## 2. 模块与拓展

### a. 隐藏 Job 模板

Anchor 语法

~~~bash
# 定义模板（以 . 开头的 Job 不会执行）
.build-template: &build-template
  image: maven:3.9-eclipse-temurin-17
  cache:
    key: ${CI_COMMIT_REF_SLUG}
    paths:
      - .m2/repository
  before_script:
    - echo "Building $APP_NAME"

# 使用模板
build-service-a:
  <<: *build-template					# <<：锚点。使用定义好的模板内容
  variables:
    APP_NAME: "service-a"
  script:
    - mvn clean package -DskipTests

build-service-b:
  <<: *build-template
  variables:
    APP_NAME: "service-b"
  script:
    - mvn clean package -DskipTests
~~~



### b. include

引用外部配置

~~~bash
# 引用同一仓库的文件
include:
  - local: '/ci/build-template.yml'
  - local: '/ci/deploy-template.yml'

# 引用其他仓库的文件
include:
  - project: 'devops/ci-templates'
    ref: 'main'
    file: '/java-build.yml'

# 引用远程 URL
include:
  - remote: 'https://raw.githubusercontent.com/myorg/ci-templates/main/java-build.yml'
~~~



### c. extends

继承扩展

~~~bash
.build:
  variables:
    BUILD_DIR: "target"
  script:
    - mvn clean package

build-prod:
  extends: .build
  variables:
    BUILD_DIR: "target"
    PROFILES: "prod"
  script:
    - mvn clean package -P$PROFILES
~~~



# 3、流水线方案

以下两个项目都是将项目进行编译打包推送到远程私有仓库，再进行部署的



## 1. 前端项目

以 ne-matter-admin 前端（Vue3）项目来演示



前提

1、触发方式：

- master 分支推送 → 构建 develop 滚动镜像, 服务器追最新部署；
- 打 tag (v1.0.1) → 构建语义化版本镜像, 作为仓库中的回滚快照；

2、服务器部署：

- compose.yaml 引用 ${IMAGE_VERSION:-develop}；
- 日常：`docker compose pull && docker compose up -d`；
- 回滚：`IMAGE_VERSION=1.0.1 docker compose pull && docker compose up -d`；

3、Runner 要求：

- 使用 docker 执行器，且启用 privileged 模式 (DinD 需要)；

4、配置安全隐私环境变量：

- 需在 GitLab 项目 Settings → CI/CD → Variables 配置：
  - HARBOR_ROBOT_USER    Harbor Robot Account 用户名（勾选 masked）；
  - HARBOR_ROBOT_TOKEN   Robot Account 密钥（勾选 masked）；



镜像发布流水线 (单环境内部项目)：

~~~yaml
# .gitlab-ci.yml

stages:
  - test 			# 服务端测试与类型检查
  - app 			# 应用镜像构建并推送

variables:
  HARBOR_REGISTRY: '113.108.63.150:8500'
  HARBOR_PROJECT: 'web'
  IMAGE_VERSION: ${CI_COMMIT_TAG#v}				# tag 为 v1.0.1 时, #v 截断前缀得到 1.0.1

# ------------------------------------------
# 通用模板: Harbor 登录 + BuildKit 构建器初始化
# ------------------------------------------
.docker-build:
  image: docker:27								# 指定使用Docker镜像
  services:
    - name: docker:27-dind						# 指定使用Docker镜像服务
      # Harbor 启用 HTTPS 后删除下面这行
      command: ['--insecure-registry=113.108.63.150:8500']
  variables:
    DOCKER_TLS_CERTDIR: '/certs'
  before_script:
    - docker login "$HARBOR_REGISTRY" -u "$HARBOR_ROBOT_USER" -p "$HARBOR_ROBOT_TOKEN"
    # BuildKit 不继承 daemon 的 insecure-registry 配置, 需通过 buildkitd.toml 单独声明
    - 'printf "[registry.\"%s\"]\n  http = true\n  insecure = true\n" "$HARBOR_REGISTRY" > /tmp/buildkitd.toml'
    # 独立 BuildKit 构建器, 支持 --push 与远端层缓存
    - docker buildx create --name ci-builder --driver docker-container --config /tmp/buildkitd.toml --use
    # 启动并检查这个构建器是否就绪，确保后续构建不会因为构建器未启动而失败
    - docker buildx inspect --bootstrap
  tags:
    - docker									# 注册器标签（当前为docker注册器运行）

# --------------------------------------------
# 阶段一: 测试与类型检查, 所有分支推送均执行
# 包含服务端 (node:test) 与前端 (vitest) 两套测试
# --------------------------------------------
test:
  stage: test
  tags:
    - docker
  image: node:24.18.0-bookworm-slim
  script:
    - npm ci
    - npm run type-check
    - npm run test:server
    - npm run test:unit -- --run

# -------------------------------------------------------------
# 阶段二: 应用镜像 (web + hardware-import)
#   master 分支推送 → develop 滚动标签 (日常部署)
#   tag 推送        → 语义化版本标签 (回滚快照)
# 依赖的 7-Zip 基础镜像已预先推送到 Harbor, 构建时通过 COPY --from 自动拉取
# -------------------------------------------------------------
build-app:
  stage: app
  extends: .docker-build
  rules:
    # 回滚快照: tag 触发, 镜像打语义化版本标签
    - if: $CI_COMMIT_TAG
      variables:
        IMAGE_VERSION: ${CI_COMMIT_TAG#v}
    # 日常部署: master 分支推送, 镜像打 develop 滚动标签
    - if: $CI_COMMIT_BRANCH == "master"
      variables:
        IMAGE_VERSION: develop
  script:
    # 前端 nginx 镜像
    - docker buildx build --target web \
      --cache-from "$HARBOR_REGISTRY/$HARBOR_PROJECT/ne-matter-admin-web:cache" \
      --cache-to "type=registry,ref=$HARBOR_REGISTRY/$HARBOR_PROJECT/ne-matter-admin-web:cache,mode=max" \
      --label "org.opencontainers.image.revision=$CI_COMMIT_SHA" \
      --tag "$HARBOR_REGISTRY/$HARBOR_PROJECT/ne-matter-admin-web:$IMAGE_VERSION" \
      --push .
    # 后端 Node 服务镜像
    - docker buildx build --target hardware-import \
      --cache-from "$HARBOR_REGISTRY/$HARBOR_PROJECT/ne-matter-admin:cache" \
      --cache-to "type=registry,ref=$HARBOR_REGISTRY/$HARBOR_PROJECT/ne-matter-admin:cache,mode=max" \
      --label "org.opencontainers.image.revision=$CI_COMMIT_SHA" \
      --tag "$HARBOR_REGISTRY/$HARBOR_PROJECT/ne-matter-admin:$IMAGE_VERSION" \
      --push .
~~~



## 2. 后端项目

以 Springboot Java 项目为例（流水线参考如下）

~~~yaml
# .gitlab-ci.yml

stages:
  - build
  - test
  - scan
  - package
  - deploy-test
  - deploy-staging
  - deploy-prod

variables:
  MAVEN_OPTS: "-Dmaven.repo.local=.m2/repository"
  REGISTRY: "registry.mycompany.com"
  IMAGE_NAME: "$REGISTRY/myapp"
  IMAGE_TAG: "$CI_COMMIT_SHORT_SHA"

# === 构建阶段 ===
build:
  stage: build
  image: maven:3.9-eclipse-temurin-17
  cache:
    key:
      files: [pom.xml]
    paths: [.m2/repository]
    policy: pull-push
  script:
    - mvn clean compile -DskipTests
  artifacts:
    paths: [target/]
    expire_in: 1 hour
  rules:
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
    - if: $CI_COMMIT_BRANCH == "main"

# === 测试阶段（并行）===
unit-test:
  stage: test
  image: maven:3.9-eclipse-temurin-17
  needs: [build]
  cache:
    key: { files: [pom.xml] }
    paths: [.m2/repository]
    policy: pull
  script: mvn test
  artifacts:
    reports:
      junit: target/surefire-reports/TEST-*.xml

integration-test:
  stage: test
  image: maven:3.9-eclipse-temurin-17
  needs: [build]
  services:
    - name: postgres:16-alpine
      alias: postgres
      variables:
        POSTGRES_PASSWORD: test
  variables:
    SPRING_DATASOURCE_URL: "jdbc:postgresql://postgres:5432/test"
  script: mvn verify -Pintegration
  rules:
    - if: $CI_COMMIT_BRANCH == "main"

# === 安全扫描 ===
sonar-scan:
  stage: scan
  image: sonarsource/sonar-scanner-cli:latest
  needs: [unit-test]
  script:
    - sonar-scanner
      -Dsonar.projectKey=myapp
      -Dsonar.sources=src
      -Dsonar.host.url=$SONAR_HOST
      -Dsonar.login=$SONAR_TOKEN
  rules:
    - if: $CI_COMMIT_BRANCH == "main"

# === 镜像构建 ===
package:
  stage: package
  image: docker:24
  needs: [unit-test]
  services: [docker:24-dind]
  script:
    - docker build -t $IMAGE_NAME:$IMAGE_TAG .
    - echo $REG_PASS | docker login $REGISTRY -u $REG_USER --password-stdin
    - docker push $IMAGE_NAME:$IMAGE_TAG
  rules:
    - if: $CI_COMMIT_BRANCH == "main"

# === 部署测试环境 ===
deploy-test:
  stage: deploy-test
  image: bitnami/kubectl:latest
  needs: [package]
  environment:
    name: test
  script:
    - kubectl set image deployment/myapp app=$IMAGE_NAME:$IMAGE_TAG -n test
    - kubectl rollout status deployment/myapp -n test --timeout=180s
  rules:
    - if: $CI_COMMIT_BRANCH == "main"

# === 部署预发环境（手动触发）===
deploy-staging:
  stage: deploy-staging
  image: bitnami/kubectl:latest
  needs: [deploy-test]
  environment:
    name: staging
  when: manual
  script:
    - kubectl set image deployment/myapp app=$IMAGE_NAME:$IMAGE_TAG -n staging
    - kubectl rollout status deployment/myapp -n staging --timeout=180s
  rules:
    - if: $CI_COMMIT_BRANCH == "main"

# === 部署生产环境（手动触发 + Tag 限制）===
deploy-prod:
  stage: deploy-prod
  image: bitnami/kubectl:latest
  needs: [deploy-staging]
  environment:
    name: production
  when: manual
  script:
    - kubectl set image deployment/myapp app=$IMAGE_NAME:$IMAGE_TAG -n prod
    - kubectl rollout status deployment/myapp -n prod --timeout=300s
  rules:
    - if: $CI_COMMIT_TAG =~ /^v\d+.\d+.\d+$/
~~~



# 4、关于回滚

Runner 不会自动长期保存 “可回滚的镜像包/JAR 包“ ，要回滚应该靠 `artifacts`、镜像仓库 tag、或者自己定义的归档机制

即：回滚需要运维操作！需要将每次推送的 Jar 包归档备份以便回滚时调用、需要修改 Docker compose文件里的镜像包tag标签以便回滚时重新构建镜像并运行

比如 compose.yaml 有引用 `${IMAGE_VERSION:-develop}` 的

那么回滚可以这样操作：`IMAGE_VERSION=1.0.1 docker compose pull && docker compose up -d`

