# Docker Compose

> 用一份 YAML 配置管理多个相关容器，一条命令完成创建、启动、查看和清理



# 1、Docker Compose 解决什么问题

单个容器可以用 `docker run` 启动。当应用同时依赖 Web 服务、数据库、缓存等组件时，逐个维护命令会变得繁琐，也容易出现端口、网络或数据卷配置不一致

Docker Compose 将这些配置集中写入 `compose.yaml`。一个 Compose 项目通常包含以下对象：

| 对象 | 作用 | 示例 |
| --- | --- | --- |
| `services` | 定义需要运行的服务 | Web、MySQL、Redis |
| `networks` | 定义服务之间的通信网络 | 前端网络、后端网络 |
| `volumes` | 持久化容器数据 | MySQL 数据、上传文件 |

最基本的工作流只有三步：

```bash
# 1. 检查配置
docker compose config

# 2. 后台启动
docker compose up -d

# 3. 停止并删除容器和项目网络
docker compose down
```



# 2、安装与检查

## 1. Docker Desktop

Windows 和 macOS 安装 Docker Desktop 后通常已经包含 Docker Compose。直接检查：

```bash
docker version
docker compose version
```



## 2. Linux

已经按 Docker 官方方式安装 Docker Engine 时，可安装 Compose 插件：

```bash
# Ubuntu / Debian
sudo apt-get update
sudo apt-get install docker-compose-plugin

# CentOS / RHEL / Fedora
sudo dnf install docker-compose-plugin
```

安装后验证：

```bash
docker compose version
```

若提示找不到插件，应先确认 Docker 官方软件源已经正确配置。安装步骤可能随发行版变化，可参考 [Docker Compose 官方安装文档](https://docs.docker.com/compose/install/)



关于 Centos 旧版安装，修改为可执行文件 + 并配置环境变量

~~~bash
wget https://github.com/docker/compose/releases/download/1.24.1/docker-compose-Linux-x86_64
mv docker-compose-Linux-x86_64 /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose
~~~

~~~bash
# 配置环境变量
[root@localhost ~]# vim /etc/profile
export PATH=$PATH:/usr/local/bin:$JAVA_HOME/bin

# 使环境变量生效
[root@localhost ~]# source /etc/profile

# 查看docker-compose版本
[root@localhost ~]# docker-compose -v
docker-compose version 1.24.1, build 4667896b
~~~



# 3、第一份 Compose 配置

新建一个目录，并在其中创建 `compose.yaml`：

```yaml
services:
  web:
    image: nginx:latest
    container_name: mynginx
    ports:
      - "8080:80"
    restart: unless-stopped
```

在该目录中执行：

```bash
docker compose up -d
docker compose ps
```

浏览器访问 `http://localhost:8080`。看到 Nginx 欢迎页后，说明服务已经启动。

```bash
# 查看日志
docker compose logs -f web

# 停止并清理
docker compose down
```

`8080:80` 表示把宿主机的 `8080` 端口映射到容器的 `80` 端口。访问宿主机 `8080`，流量就会进入 Nginx 容器

<img src="assets/4-1.png">

浏览器访问：http://<宿主机ip>

<img src="assets/4-2.png">



# 4、compose.yaml 核心字段

下面是一份包含常用字段的结构示例：

```yaml
services:
  app:
    image: example/app:1.0
    # 也可以使用 Dockerfile文件 构建
    # build:
    #   context: .						# 构建上下文目录。 . 表示Dockerfile在当前目录下
    #   dockerfile: Dockerfile
    container_name: xxx
    ports:
      - "8080:8080"
    environment:
      APP_ENV: production
    env_file:
      - .env
    volumes:
      - app-data:/var/lib/app			# 具名卷
      - ./config:/etc/app:ro			# 绑定挂载
    depends_on:
      db:
        condition: service_healthy
    networks:
      - backend
    restart: unless-stopped

  db:
    image: mysql:8.4
    healthcheck:												# 健康监测
      test: ["CMD", "mysqladmin", "ping", "-h", "localhost"]	# 执行的健康监测命令
      interval: 10s												# 间隔时长
      timeout: 5s												# 超时时长
      retries: 5												# 重试次数
    networks:
      - backend

volumes:
  app-data:

networks:
  backend:
```



## 1. 常用字段速查

| 字段 | 用途 | 要点 |
| --- | --- | --- |
| `image` | 指定镜像 | 本地不存在时自动拉取 |
| `build` | 使用 Dockerfile 构建镜像 | `context` 是构建上下文目录 |
| `ports` | 将容器端口发布到宿主机 | 格式为 `宿主机端口:容器端口` |
| `expose` | 记录容器对其他服务提供的端口 | 不会发布到宿主机 |
| `environment` | 设置环境变量 | 建议使用键值形式，结构清晰 |
| `env_file` | 从文件读取环境变量 | 适合集中维护配置 |
| `volumes` | 持久化数据或挂载配置 | `:ro` 表示容器只读 |
| `depends_on` | 声明服务依赖 | 配合健康检查才能等待依赖可用 |
| `healthcheck` | 检查服务是否健康 | 可用于控制依赖服务的启动条件 |
| `command` | 覆盖镜像的默认启动命令 | 适合临时调整启动参数 |
| `networks` | 指定服务加入的网络 | 同一网络内可用服务名互相访问 |
| `restart` | 设置自动重启策略 | 常用 `unless-stopped` |



## 2. image 与 build

直接使用已有镜像：

```yaml
services:
  web:
    image: nginx:1.27-alpine
```



使用本地 Dockerfile 构建：

```yaml
services:
  api:
    build:
      context: ./api					# 构建上下文目录路径
      dockerfile: Dockerfile			# dockerfile文件名称
    image: my-api:1.0					# 设置的镜像名称
    ...
```

执行 `docker compose up -d --build` 时会先构建镜像，再启动容器



补充：

1. **image 和 build 同时写时的行为**：同时指定时，Compose 会构建镜像并打上 `image` 的标签；`docker compose up` 若本地已有该标签镜像，默认不重新构建，需要 `--build` 才强制构建。这点容易踩坑
2. **build.context 的范围**：`context` 是发送给 Docker 构建的目录，另外 `.dockerignore` 能减小上下文体积、避免把 `.env`、`node_modules` 打进镜像



## 3. 端口

**短语法**

```yaml
ports:
  - "127.0.0.1:8080:80"
```

该写法只允许本机访问宿主机的 `8080` 端口。若写成 `"8080:80"`，Docker 默认会绑定所有可用网络接口

同一网络内的容器互访时，使用服务名和容器端口，例如 `http://api:8080`，无需使用宿主机映射端口



**长语法**

~~~yaml
ports:
  - target: 80          		# 容器端口
    published: "8080"   		# 宿主机端口
    protocol: tcp				# 协议
    host_ip: 127.0.0.1
~~~

通常短语法够用，长语法用于显式控制协议/绑定地址



补充：**宿主机端口冲突时 up 会直接报错**，改宿主机一侧端口即可，容器端口不用动！！！



## 4. 环境变量

Compose 会自动读取 `compose.yaml` 同目录下的 `.env` 文件，并替换 `${变量名}`：

```bash
# 假设 .env 文件编写如下
APP_PORT=8080
MYSQL_DATABASE=wordpress
MYSQL_USER=wordpress
MYSQL_PASSWORD=change_me_app_password				# 支持使用单引号包含特殊字符
MYSQL_ROOT_PASSWORD=change_me_root_password			# 如：'abc@!123'
# 每行 KEY=VALUE，不支持 export 前缀
# 值含空格或特殊字符时加引号
# 不要在 env_file 里写 $OTHER_VAR（env_file 默认不做变量替换，写什么就是什么）
```

```yaml
services:
  app:
    ports:
      - "${APP_PORT}:8080"
      
  db:
    image: mysql:8.4
    environment:
      MYSQL_DATABASE: ${MYSQL_DATABASE}					# 键值形式
      MYSQL_USER: ${MYSQL_USER}
      MYSQL_PASSWORD: ${MYSQL_PASSWORD}
      MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD}
```

`.env` 适合保存本地配置。包含密码时不要提交到公开代码仓库，生产环境应使用专门的密钥管理方案



特殊：

Compose 在解析 `${VAR}` 时支持更精细的控制，和 shell 的语法一致：

| 语法              | 含义                                                         |
| :---------------- | :----------------------------------------------------------- |
| `${VAR}`          | 取 `VAR`，不存在则为空字符串                                 |
| `${VAR:-default}` | 取 `VAR`，不存在或为空时用 `default`                         |
| `${VAR-default}`  | 取 `VAR`，**不存在** 时用 `default`（空字符串也算存在）      |
| `${VAR:?error}`   | **必须存在且非空**，否则 Compose 直接报错并输出 `error` 信息 |

`${VAR:?error}` 常用于镜像标签、必填密码等场景，例如：

~~~yaml
services:
  app:
    image: ${AI_SERVICE_IMAGE:?set AI_SERVICE_IMAGE in .env}
~~~

如果 `AI_SERVICE_IMAGE` 未设置，`docker compose up` 会直接失败并提示：`set AI_SERVICE_IMAGE in .env`



补充：

1. **environment 的两种写法**：键值形式 `APP_ENV: production` 和 列表形式 `- APP_ENV=production`。==键值形式更清晰，推荐使用==。列表形式在值含特殊字符时容易出问题；
2. **变量替换的优先级**：Compose 解析 `${VAR}` 时，优先用 shell 环境变量，其次才是 `.env` 文件。所以 `APP_PORT=9090 docker compose up` 会覆盖 `.env` 里的值。这点对调试很有用；
3. **env_file 和 .env 不是一回事**：`.env` 是给 **Compose 文件本身** 做变量替换用的；`env_file` 是给 **容器内部** 注入环境变量的。两者容易混淆（后面会详细讲解）；



## 5. 数据卷

```yaml
services:
  app:
    volumes:
      # 具名卷：由 Docker 管理，适合持久化业务数据
      - app-data:/var/lib/app

      # 绑定挂载：直接挂载本机目录，适合配置和开发代码
      - ./config:/etc/app:ro

volumes:
  app-data:
```

删除容器不会自动删除具名卷。执行 `docker compose down -v` 才会连同项目的数据卷一起删除

**具名卷不会因为 docker compose up 重新创建容器而丢失**，这是它和绑定挂载的核心区别之一。绑定挂载的宿主机目录如果被手动删了，容器里就空了；具名卷由 Docker 管理，生命周期跟项目走



## 6. 健康检查

核心配置如下

~~~yaml
services:
  db:
    image: mysql:8.4
    ...
    healthcheck:
      test:
        - CMD-SHELL
        - mysqladmin ping -h localhost -u root -p$${MYSQL_ROOT_PASSWORD}
      interval: 10s
      timeout: 5s
      retries: 10
      start_period: 30s
~~~

| 字段           | 作用                                                        |
| :------------- | :---------------------------------------------------------- |
| `test`         | 容器内执行的探测命令，退出码 `0` 为健康                     |
| `interval`     | 探测间隔                                                    |
| `timeout`      | 单次探测超时                                                |
| `retries`      | **连续 **失败多少次判定 `unhealthy`，中途成功一次则计数清零 |
| `start_period` | 启动免责期，此期间的失败不计入 `retries`                    |



Docker 的 healthcheck `test` 支持两种写法：

- `["CMD", "命令", "参数1", ...]`：**CMD（exec 形式）**，不经过 shell，不展开环境变量，不支持管道和重定向；
- `["CMD-SHELL", "完整命令字符串"]`：**CMD-SHELL（shell 形式）**，交给系统默认 shell 执行，支持环境变量展开（如 `$${MYSQL_ROOT_PASSWORD}`）、管道、重定向等。==推荐==；



提醒：

健康检查只影响容器状态和 `depends_on` 的等待条件。在 `docker compose` 单机模式下，**容器变为 unhealthy 后默认不会自动重启**，需要配合 `restart` 策略或外部编排



## 7. 服务依赖

**简写**：只保证启动顺序，不等依赖就绪：

```yaml
depends_on:
  - db
```



**条件写法**：等待依赖达到指定状态

> 比如：需要等待数据库真正可用时，应为数据库添加 `healthcheck`，并使用条件依赖：

```yaml
depends_on:
  db:						   # 指定依赖的服务名
    condition: service_healthy # 可选值（还有service_started、service_completed_successfully）
```



**condition** 三个合法值

| 值                               | 含义                                         |
| :------------------------------- | :------------------------------------------- |
| `service_started`                | 依赖容器已启动（默认）                       |
| `service_healthy`                | 依赖容器的 ==健康检查== 通过                 |
| `service_completed_successfully` | 依赖容器成功退出（退出码 0），适合一次性任务 |



解析：`condition: service_healthy` 怎么定位到健康检测？

- **核心逻辑**：Compose 会去 `depends_on` 里写明的那个服务（比如 `db:`）的配置块里，寻找有没有 `healthcheck`。找到后，启动时会持续执行 `test` 里的命令
- **判定规则**：只要这个 `test` 命令 **成功一次（退出码 0）**，该服务就会被标记为 `healthy`，依赖它的服务随即启动
- **重试机制**：`retries` 是用来防抖的。它代表 **连续失败** 多少次才会判定为 `unhealthy`，而不是要求连续成功多少次
- **错误处理**：`condition: service_healthy` 要求依赖服务必须配置 healthcheck；如果没有，Compose 会在启动时直接报错并拒绝继续
- **重要提醒**：`condition: service_healthy` **只保证启动顺序**（等它第一次健康），**不负责运行期间的存活**。如果服务启动后中途挂了（变为 `unhealthy`），Compose 单机模式默认 **不会** 自动重启依赖它的服务，也不会重新触发 `depends_on` 的等待逻辑



## 8. 网络

### a. 默认网络行为

每个 Compose 项目启动时，会自动创建一个名为 `<项目名>_default` 的网络，类型是 **自定义 bridge**。项目内所有没有显式指定 `networks` 的服务，都会一起加入这个网络



这里要区分两个 “默认”：

- **Docker 原生的 bridge 网络**（`docker0`）：Docker 安装后自带，**不支持容器名 DNS 解析**，容器间只能靠 IP 通信，官方不推荐生产使用；
- **Compose 创建的自定义 bridge 网络**：==启用了 Docker 内嵌 DNS，同一网络内可以用服务名互相访问。==Compose 项目默认用的就是这个；



具体解释 这两个 “默认”：

**1、Compose 的默认行为**

当你运行 `docker compose up` 时，Compose 会自动做这几件事：

1. 创建一个名为 `<项目名>_default` 的网络（driver 是 bridge）；
2. 把 compose 文件里定义的所有服务容器都加入这个网络；
3. 每个容器向 Docker 内嵌 DNS 注册自己的服务名；

所以如果你的服务 `db` 和 `web` 在同一个 `<项目名>_default` 网络里，`web` 容器里直接写 `db:3306` 就能连上数据库，完全不需要知道 `db` 容器的 IP 是什么。容器 IP 在重启后可能变化，但服务名是稳定的



**2、`docker run` 的差异**

`docker run` 不带 `--network` 参数时，容器会落在 Docker 安装后自带的 **默认 bridge 网络**（`docker0`）上。这个网络 **没有内嵌 DNS**，所以容器之间只能靠 IP 通信，容器名无法解析

但如果先 `docker network create my-net`，再用 `docker run --network my-net` 把容器挂上去，这个自定义网络同样启用了 DNS，容器之间就可以用 `--name` 指定的名字互访了



### b. 声明自定义网络

~~~yaml
services:
  app:
    networks:
      - frontend
      - backend
  db:
    networks:
      - backend

networks:
  backend:
    driver: bridge 					# 常用 bridge，跨主机可用 overlay；不能写 host 和 none
    internal: true          		# 隔离宿主机路由
    name: my-backend        		# 自定义实际网络名，不随项目名变化
    attachable: true        		# 允许独立容器接入
    enable_ipv6: true
    ipam:                   		# 自定义 IP 段
      config:
        - subnet: 172.28.0.0/16
        
# 关于 name 参数：
# 如果不写 name 的话，该自定义网络名称则为：项目名_逻辑网络名
# 比如项目名为demo，则该网络为demo_backend
# 若没有项目名，以当前compose文件所在的目录名称为项目名。比如目录名为/opt/prd，则该网络为prd_backend
~~~



**internal: true** 解析：

它让网络 **没有到宿主机的外部连通性**：Docker 不在宿主机路由表中添加该网段的路由，所以从宿主机直接访问容器 IP 不通。但：

- 同网络内容器之间 **仍然互通**，服务名解析正常；
- 容器 **主动访问外网不受影响**（Docker 会配 NAT）；
- 通过 `ports` 发布的端口 **仍可从宿主机访问**，因为端口映射在服务层面，不受网络 `internal` 影响；

典型用途：数据库只挂 `internal` 网络且不配 `ports`，外部无法直接触达



### c. host / none 网络模式

`host` 和 `none` 不在 `networks.driver` 里用，而是在 **服务级** 通过 `network_mode` 指定

~~~yaml
services:
  app:
    image: myapp:1.0
    network_mode: host
    # host：共享宿主机网络栈，ports 映射不生效，不能再写 networks
~~~

~~~yaml
services:
  batch:
    image: mybatch:1.0
    network_mode: none
    # none：只有 loopback，无法访问其他容器或外网，适合离线任务
~~~



### d. 引用已存在的外部网络

`external: true` 表示网络不由当前 Compose 项目创建，而是引用宿主机上已有的网络

~~~yaml
services:
  app:
    image: myapp:1.0
    networks:
      - shared-net

networks:
  shared-net:
    external: true
    name: my-existing-network
    # name 指定宿主机上的实际网络名；与键名（shared-net）一致时可省略
~~~



### e.  端口映射与网络的关系

~~~yaml
ports:
  - "8080:80"          			# 宿主机所有接口的 8080 → 容器 80
  - "127.0.0.1:8081:80"			# 仅宿主机本机 8081 → 容器 80
~~~

- `ports` 是 **宿主机到容器** 的入口，和容器加入哪个网络无关；
- 容器之间的互访用的是 **容器端口** 和 服务名，例如 `http://api:8080`，不走宿主机映射端口；
- `expose` 只是声明容器端口供其他服务参考，不会发布到宿主机；



## 9. 服务发现

容器 IP 会变，配置里不能写死 IP。服务发现让容器之间用 **稳定的名字** 互相访问，由 Docker 负责把名字解析成当前 IP



Compose 为项目创建的 **自定义网络** 内置 DNS（容器内 `/etc/resolv.conf` 指向 `127.0.0.11`）。同一网络内，服务名就是可解析的主机名：

~~~yaml
services:
  app:
    image: myapp:1.0
    environment:
      DB_HOST: db          # 直接用服务名
  db:
    image: postgres:16
~~~

`app` 访问 `db:5432` 时，Docker 内嵌 DNS 在当前网络里找到名为 `db` 的服务，返回其容器 IP。容器重建后 IP 变了，名字不变，解析自动指向新 IP



**前提：必须在同一自定义网络**

- 服务发现 **只在同一自定义网络内生效**。`app` 能解析 `db`，是因为二者共享同一个网络。如果 `app` 只加入 `frontend`，`db` 只在 `backend`，`app` 无法用 `db` 这个名字找到数据库；
- Docker 原生 `bridge`（`docker0`）**不支持** 服务名解析，只能用 IP。Compose 默认创建的自定义 bridge 才有这个能力；



## 10. 变量与命令解析

### a. command 的写法

`command` 用于覆盖镜像默认的启动命令（等价于 Dockerfile 的 `CMD`），主要有以下两种正确写法：



**① 列表形式（Exec 形式，推荐）**

列表形式不依赖镜像的 Entrypoint，参数边界极其清晰。无论你要直接执行，还是要用 shell 特性，都推荐这种写法

```yaml
# 场景 A：直接执行程序（不经过 shell，不支持 && 或管道）
command: ["python", "-m", "uvicorn", "main:app", "--port", "8000"]

# 场景 B：需要 shell 特性（如 &&、管道、或者要用 $$ 延迟展开变量）
command: ["sh", "-c", "echo $${APP_ENV} && python main.py"]
```

**优势**：显式写明 `"sh"`，绝对不会被镜像的 Entrypoint 干扰，是生产环境的最佳实践



**② 字符串形式（Shell 形式）**

直接写一整串字符串。Compose 拿到字符串后，**默认会把它交给 /bin/sh -c 去执行**。这种写法依赖镜像默认的 Entrypoint，容易踩坑，不推荐

即：这本质上是一整个长字符串。Docker 拿到它之后，**默认会用镜像的 Entrypoint 去执行**。如果镜像的 Entrypoint 不是 shell，这整串字符串可能会解析出问题

```yaml
# 简单命令，可以这样写，底层相当于 sh -c "python main.py"
command: "python main.py --port 8000"

# 显式写出 sh -c（效果同上，但更明确）（同样可以使用如 &&、管道、或者要用 $$ 延迟展开变量）
command: sh -c "python main.py --port 8000 && echo 'done'"
```

**注意**：虽然字符串形式也会隐式套用 `sh -c`，但如果镜像极度精简（如不带 shell 的 distroless），或者命令里包含复杂的引号、变量，YAML 解析时非常容易出问题。因此 **只建议在极简单的单行命令时使用**



**总结：**

- **列表形式** = 精确制导，写什么就是什么，强制替换 Entrypoint，绝对安全；
- **字符串形式** = 委托给 `/bin/sh -c` 解析，简单命令能跑，复杂命令容易炸，镜像没 shell 会直接挂；



### b. `.env` / `env_file` / `--env-file` 区别

**1. `.env`（自动读取）的作用**

`.env` 放在 compose.yml 同级目录时，**自动 **参与 Compose 插值。compose.yml 里的 `${VAR}` 会在 **解析阶段** 被替换成 `.env` 里的值。不需要 `--env-file`（即：不需要 `docker compose --env-file .env up`）



**案例：`.env` 自动参与 Compose 插值**

```text
project/
├── .env
└── compose.yaml
```

`.env`：

```env
MYSQL_DATABASE=wordpress
```

`compose.yaml`：

```yaml
services:
  db:
    image: mysql:8.4
    environment:
      MYSQL_DATABASE: ${MYSQL_DATABASE}
```

执行 `docker compose up -d`，Compose 自动读取同级 `.env`，把 `${MYSQL_DATABASE}` 替换为 `wordpress`，再通过 `environment` 注入容器。**不需要** `--env-file`



**2. `env_file` 的作用**

`env_file: - app.env` **只把变量注入容器**，**不参与** compose.yml 的 `${VAR}` 插值

容器内进程能读到这些变量，但 Compose 解析时看不到它们



当然还可以通过 `env_file: - .env` **把 `.env` 变量注入容器**【当然不太建议这样写，`.env` 通常用于 Compose 插值】



**案例：`env_file` 只进容器，不参与 Compose 插值**

`app.env`：

```env
APP_ENV=production
```

`compose.yaml`：

```yaml
services:
  app:
    image: alpine
    env_file:
      - app.env
    command: ["sh", "-c", "echo $${APP_ENV}"]
```

执行 `docker compose up -d`，`APP_ENV=production` 被注入容器，`$${APP_ENV}` 被 Compose 转义为 `${APP_ENV}`，容器内 shell 展开后输出 `production`

而如果写成 `command: ["sh", "-c", "echo ${APP_ENV}"]`（单层 `$`），Compose 会在解析阶段去 `.env`/Shell 里找 `APP_ENV`，**找不到就替换为空**，容器内输出空行——因为 `env_file` 的变量不参与 Compose 插值



**3. `--env-file` 的作用**

`docker compose --env-file app.env up` 让 `app.env` **参与 Compose 插值**（替代默认的 `.env`）

它和 `env_file` 是两回事，可以同时用



**案例：`--env-file` 让指定文件参与 Compose 插值**

变量放在 `app.env` 里：

```env
MYSQL_DATABASE=wordpress
```

执行：

```bash
docker compose --env-file app.env up -d
```

此时 Compose 用 `app.env` 替代默认的 `.env` 做插值，`${MYSQL_DATABASE}` 被替换为 `wordpress`

`--env-file` 只影响 **Compose 插值来源**，不把变量注入容器。要让变量进容器，仍需 `environment` 或 `env_file`



**4. 补充：多个 `env_file` 的优先级**：

```yaml
services:
  app:
    env_file:
      - ./base.env
      - ./override.env
    environment:
      POSTGRES_DB: nwreflow
```

多个 `env_file` 按顺序加载，**后面的覆盖前面的**；`environment` 显式写的变量优先级高于 `env_file`



**5. 简单记**：

`.env` 是给 Compose 看的，`env_file` 是给容器看的

`env_file` 只负责把变量送进容器，不参与 Compose 文件里的 `${VAR}` 替换



### c. `${VAR}` vs `$${VAR}`

| 写法      | 谁解析                                        | 取值来源                                      |
| :-------- | :-------------------------------------------- | :-------------------------------------------- |
| `${VAR}`  | **Compose 解析阶段**                          | Shell 环境 → `.env` → `--env-file`            |
| `$${VAR}` | **容器内 shell**（需 `sh -c` 或 `CMD-SHELL`） | `env_file` / `environment` 注入的容器环境变量 |



**`.env` 和 `app.env` 同时存在时，`${VAR}` 用哪个？**

- `${VAR}`（Compose 插值）：**只看 `.env`**（或 `--env-file` 指定的文件），**不看 `app.env`**
- `$${VAR}`（容器内展开）：看 `env_file` 注入的容器环境变量，即 `app.env` 的值
- 如果执行 `docker compose --env-file app.env up`，则 `${VAR}` 也改用 `app.env` 的值



**健康检查里的 `$$`**：

```yaml
healthcheck:
  test:
    - CMD-SHELL
    - mysqladmin ping -h localhost -u root -p$${MYSQL_ROOT_PASSWORD}
```

- `$$` → Compose 输出 `${MYSQL_ROOT_PASSWORD}`；
- `CMD-SHELL` → 容器内 shell 展开，读取容器环境变量（来自 `env_file` 或 `environment`）



### d. command 中的 `${VAR}` vs `$${VAR}`

以 command 中的 **列表写法** 为例：



1. 列表 + ${VAR}

   ```bash
   command: ["python", "-m", "uvicorn", "main:app", "--port", "${APP_PORT:-8000}"]
   ```

   `${VAR}` 在 **Compose 解析阶段** 替换，取值来自 Shell / `.env` / `--env-file`

   

2. 列表 + $${VAR} 但无 shell

   ```bash
   command: ["python", "-m", "uvicorn", "main:app", "--port", "$${APP_PORT:-8000}"]
   ```

   `$${VAR}` 被 Compose 转义为 `${VAR}`，但 **没有 shell 参与**，通常输出字面量（如上：${APP_PORT:-8000}自身）

   

3. 列表 + sh -c + $$VAR

   ```BASH
   command: ["sh", "-c", "echo $${APP_ENV}"]
   ```

   `$${VAR}` 被 Compose 转义为 `${VAR}`，由 **容器内 shell** 展开，读取 `env_file` / `environment` 注入的环境变量



**总结：**

- `${VAR}`：Compose 现在解析，找 `.env` / Shell / `--env-file`；
- `$${VAR}`：Compose 放行，容器内 shell 解析，找 `env_file` / `environment`；
- `env_file`：只进容器，不进 Compose 插值；
- `--env-file`：让指定文件参与 Compose 插值；



# 5、高频命令

所有命令都应在 `compose.yaml` 所在目录执行，也可以用 `-f` 指定文件

| 目标 | 命令 |
| --- | --- |
| 校验并展开配置 | `docker compose config`；`docker compose config -q` |
| 后台创建并启动 | `docker compose up -d` |
| 构建镜像后启动 | `docker compose up -d --build` |
| 查看服务状态 | `docker compose ps` |
| 查看全部日志 | `docker compose logs -f` |
| 查看指定服务日志 | `docker compose logs -f app` |
| 查看指定服务日志近50条 | `docker compose logs --tail 50 app` |
| 重启指定服务 | `docker compose restart app` |
| 停止服务 | `docker compose stop` |
| 启动已停止的服务 | `docker compose start` |
| 进入运行中的容器 | `docker compose exec app sh` |
| 执行一次性任务 | `docker compose run --rm app <命令>` |
| 拉取新镜像 | `docker compose pull` |
| 停止并删除容器、网络 | `docker compose down` |
| 同时删除项目数据卷 | `docker compose down -v` |
| 磁盘空间体检命令 | `docker system df` |

几个容易混淆的命令：

- `stop` 只停止容器，之后可以用 `start` 继续运行；
- `down` 会停止并删除容器及 Compose 创建的网络（但数据卷不会被删除，除非在 `down` 后面加 `-v` 参数）；
- `restart` 只重启现有容器，不会应用刚修改的镜像、环境变量或端口配置；
- 配置发生变化后，需使用 `docker compose up -d` 重新协调服务；



指定项目名或配置文件：

```bash
docker compose -p demo -f compose.prod.yaml up -d

# -p 参数的意思是指定 Docker Compose 的项目名称
# 命名隔离：Docker Compose 默认会用当前所在目录的名称作为项目名。使用 -p demo 后，这个项目的名称就被强制指定为 demo。这意味着由该 compose.prod.yaml 创建的所有容器、网络、数据卷，都会以 demo 作为前缀或归属标识（例如：容器名可能变成 demo-web-1，网络名变成 demo_default）
```



扩展无状态服务：

```bash
docker compose up -d --scale worker=3
```

不要为需要扩展的服务设置固定 `container_name`，否则多个副本会发生名称冲突



强制删除并重新创建容器：

~~~bash
docker compose up -d --force-recreate redis

# --force-recreate：无视配置或镜像是否变化，强制重建容器
# 即使 redis 的配置和镜像跟上次完全一样，也会先停掉旧容器、再创建一个新的
# 若不写服务名（比如redis），则 --force-recreate 会作用于 Compose 文件里的所有服务

# 注意：重建的是容器，不是数据卷。如果给 redis 挂了具名卷或绑定挂载，数据不会因此丢
~~~

~~~bash
# 如果需要重启指定服务 app，却不重建它所依赖的任何服务，可以用如下方法
docker compose -f docker-compose.yml up -d --force-recreate --no-deps app

# --no-deps 的作用是：只操作你指定的服务（这里是 app），而不去启动或重建它所依赖的任何服务
# Docker Compose 会强制重建 app 容器，但不会去动 app 在 depends_on 里声明的服务（比如你可能依赖的数据库 db）。即使 db 没在运行，或者配置有变化，它也不会被启动或重建
~~~



# 6、Docker 应用日志

使用 Docker `json-file` 日志驱动时，每个容器通常都有独立的日志文件，如：

~~~
/var/lib/docker/containers/<container-id>/<container-id>-json.log
~~~

该日志的日志量取决于应用输出量、访问量、错误数量和调试日志级别等

容器创建后它不会自动清理（容器重建后，新的容器 ID 会生成新的日志目录），因此需要定时清理才行

> 不管是 Docker compose 启动容器 还是 Docker run 方式启动容器，都会产生该日志驱动



因此，有如下三个方式可以做清理，操作如下：



## 1. 使用 Docker 日志轮转

**1、适用于 Docker compose**

~~~bash
cd /opt/app
cp -a docker-compose.yml "docker-compose.yml.bak.$(date +%Y%m%d-%H%M%S)"  # 保留源文件属性复制
vim docker-compose.yml
~~~

~~~yaml
services:
  app:
    ...
    logging:
      driver: json-file
      options:
        max-seize: "100m"			# 文件接近 100 MB 后轮转
        max-file: "5"				# 最多保留 5 个日志文件
~~~

验证配置，重启服务

```
cd /opt/sub2api

# 验证 compose文件 配置
docker compose -f docker-compose.yml config -q

# 只重建 sub2api 服务
docker compose -f docker-compose.yml up -d --force-recreate --no-deps app
```

```
docker compose -f docker-compose.yml ps

docker inspect -f '{{json .HostConfig.LogConfig}}' app
docker inspect -f '{{.Id}}' app
docker inspect -f '{{.LogPath}}' app

# 预期配置中应包含：
{"Type":"json-file","Config":{"max-file":"5","max-size":"100m"}}
```



配置后，Docker 会按文件大小轮转日志。原先文件通常是：

```
/var/lib/docker/containers/<container-id>/<container-id>-json.log
```

轮转后通常会出现，节省空间：

```
<container-id>-json.log
<container-id>-json.log.1
<container-id>-json.log.2
<container-id>-json.log.3
<container-id>-json.log.4
```



**2、适用于 Docker run**

~~~bash
docker run \
  --log-driver=json-file \
  --log-opt max-size=50m \
  --log-opt max-file=5 \
  ...
~~~



## 2. 设置 Docker 全局默认值

==最推荐！！！== 适用于 Docker compose + Docker run



编辑 /etc/docker/daemon.json

~~~bash
# 加入
{
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "100m",
    "max-file": "5"
  }
}
~~~

可以检查 JSON 配置：python3 -m json.tool /etc/docker/daemon.json

~~~bash
# 重启 Docker
systemctl daemon-reload
sudo systemctl restart docker
~~~

ps：全局配置主要影响之后创建的容器。现有容器仍需要重新创建后才会使用新的日志参数



## 3. 脚本方式清理日志

适用于 Docker compose + Docker run



日常不建议使用定时任务直接删除（除非容器日志有额外存储或备份至本地）

Docker 日志由 Docker 管理，手工删除可能造成 Docker 仍持有已删除文件描述符，磁盘空间也可能暂时无法释放

日志轮转适合长期控制大小。磁盘已经紧张时，可以先备份，再清空当前文件内容：

~~~bash
LOG_FILE="$(docker inspect -f '{{.LogPath}}' app)"

sudo cp -a --reflink=auto \
  "$LOG_FILE" \
  "/tmp/app/app-$(date +%Y%m%d-%H%M%S)-json.log"

sudo truncate -s 0 "$LOG_FILE"
~~~



# 7、实战

## 1. 多实例部署

部署 WordPress + MySQL + Adminer



这个案例包含三个服务：

- `wordpress` 提供网站，浏览器通过 `http://localhost:8080` 访问；
- `db` 保存 WordPress 数据，只在后端网络中开放，不映射到宿主机；
- `adminer` 提供数据库管理页面，通过 `http://localhost:8081` 访问；



服务关系如下：

```text
浏览器 ── localhost:8080 ──> WordPress ── db:3306 ──> MySQL
浏览器 ── localhost:8081 ──> Adminer   ── db:3306 ──> MySQL
```



**1》创建目录**

```bash
mkdir compose-wordpress
cd compose-wordpress
```

最终目录只有两个文件：

```bash
compose-wordpress/
├── .env
└── compose.yaml
```



**2》创建 `.env`**

```bash
MYSQL_DATABASE=wordpress
MYSQL_USER=wordpress
MYSQL_PASSWORD=change_me_app_password				# 支持使用单引号包含特殊字符
MYSQL_ROOT_PASSWORD=change_me_root_password			# 如：'abc@!123'
```

以上密码只用于演示。实际部署时请替换为随机强密码



**3》创建 `compose.yaml`**

```yaml
name: prd-wordpress	  	  # 显式指定这个Compose项目的名称（跟前面docker compose -p demo意思相同）
						  # 后续服务会以该项目名称命名，如：prd-wordpress-db-1
services:
  db:
    image: mysql:8.4
    environment:
      MYSQL_DATABASE: ${MYSQL_DATABASE}
      MYSQL_USER: ${MYSQL_USER}
      MYSQL_PASSWORD: ${MYSQL_PASSWORD}
      MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD}
    volumes:
      - db-data:/var/lib/mysql
    networks:
      - backend
    healthcheck:
      test:							# 容器内执行的探测命令
        - CMD-SHELL					# 采用 CMD-SHELL（shell 形式）
        - mysqladmin ping -h localhost -u root -p$${MYSQL_ROOT_PASSWORD}
      interval: 10s
      timeout: 5s
      retries: 10
      start_period: 30s
    restart: unless-stopped

  wordpress:
    image: wordpress:6-apache
    environment:
      WORDPRESS_DB_HOST: db:3306
      WORDPRESS_DB_NAME: ${MYSQL_DATABASE}
      WORDPRESS_DB_USER: ${MYSQL_USER}
      WORDPRESS_DB_PASSWORD: ${MYSQL_PASSWORD}
    ports:
      - "8080:80"
    volumes:
      - wordpress-data:/var/www/html
    networks:
      - frontend
      - backend
    depends_on:
      db:
        condition: service_healthy
    restart: unless-stopped

  adminer:
    image: adminer:4
    environment:
      ADMINER_DEFAULT_SERVER: db
    ports:
      - "8081:8080"
    networks:
      - frontend
      - backend
    depends_on:
      db:
        condition: service_healthy
    restart: unless-stopped

volumes:
  db-data:
  wordpress-data:

networks:
  frontend:
  backend:
    internal: true			# 标记为内部网络（禁止宿主机直接访问该网络内的容器IP。容器仍可对外访问）
```

这份配置体现了几个实用原则：

- MySQL 不配置 `ports`，外部无法直接通过宿主机端口连接；
- `backend` 设置为内部网络，用于数据库通信；
- WordPress 和 Adminer 使用服务名 `db` 查找 MySQL；
- 数据保存在具名卷中，重新创建容器后仍然存在；
- WordPress 和 Adminer 会等待 MySQL 健康后再启动；



**4》校验并启动**

先检查变量替换后的最终配置：

```bash
docker compose config -q
```



确认没有错误后拉取镜像并启动：

```bash
docker compose pull
docker compose up -d
```

```bash
[root@localhost /opt/compose-wordpress]# docker compose up -d
[+] Running 6/7
 ✔ Network prd-wordpress_backend          Created         0.0s 
 ✔ Network prd-wordpress_frontend         Created         0.0s 
 ✔ Volume "prd-wordpress_wordpress-data"  Created         0.0s 
 ✔ Volume "prd-wordpress_db-data"         Created         0.0s 
 ✔ Container prd-wordpress-db-1           Healthy         20.8s 
 ✔ Container prd-wordpress-adminer-1      Started         21.1s 
 ⠼ Container prd-wordpress-wordpress-1    Starting 
```

且网络、数据卷名字，携带了 项目名称+服务名（compose.yml 文件开头定义的项目名称 name: prd-wordpress）

还有可发现容器名称后面还附带了 “序号”，方便服务 **水平扩展（scale）** 到多个容器。而如果不需要 “序号” 的话，那就是删除 `name` 属性，改在每个服务中加上 `container_name` 属性去自定义容器名称



查看状态：

~~~
docker compose ps
~~~

预期能看到 `db`、`wordpress`、`adminer` 三个服务，其中数据库最终显示为 `healthy`



**5》查看日志和排错**

```bash
# 跟踪所有服务日志
docker compose logs -f

# 只看最近 100 行数据库日志
docker compose logs --tail 100 db

# 在 WordPress 容器中查看 PHP 版本
docker compose exec wordpress php -v

# 检查服务和健康状态
docker compose ps
```

如果发现端口被占用，可以修改宿主机一侧的端口，例如把 `"8080:80"` 改为 `"8090:80"`，再执行：

```bash
docker compose up -d
```



**6》更新与清理**

拉取新镜像并重新创建服务：

```bash
docker compose pull
docker compose up -d
```

停止项目并保留数据：

```bash
docker compose down
```

停止项目并删除数据库、WordPress 文件等全部项目数据：

```bash
docker compose down -v
```

> `down -v` 会删除本案例的具名卷，数据无法通过再次启动自动恢复。执行前应确认数据已经备份或确实不再需要



本次实战，只需要知道怎么部署、compose文件怎么编写、服务启动以及日常排查 + 更新处理即可。不用深入使用项目



## 2. 多节点部署

可在一个 Docker Engine 上运行多个固定实例

~~~bash
services:
  neewerhome-0:
    build:
      context: .
      dockerfile: Dockerfile
    image: neewerhome-image:latest
    container_name: neewerhome-0
    environment:
      - NODE=0
    ports:
      - "8080:8080"   		# 应用端口
      - "18080:18080" 		# 调试端口
    volumes:
      - ./log/node0:/logs
    restart: always

  neewerhome-1:
    image: neewerhome-image:latest
    depends_on:
      - neewerhome-0
    container_name: neewerhome-1
    environment:
      - NODE=1
    ports:
      - "8086:8080"
      - "18086:18080"
    volumes:
      - ./log/node1:/logs
    restart: always

networks:
  default:
    name: neewerhome-network
~~~

这种写法的优点是实例职责清晰，`NODE=0`、`NODE=1` 可以对应不同配置，调试端口和日志目录也容易区分

它适合以下场景：

- 只有一台主机，应用需要运行多个固定实例；
- 每个实例确实有不同的节点编号、端口或配置；
- 需要单独进入某个实例调试，或者每个实例的日志必须落到指定目录；
- 如果是多节点方式供外部调用访问，搭配 Nginx 做反向代理更合适；

配合 Nginx 反向代理该服务，参考如下：

~~~nginx
upstream neewerhomeservice {
  server 127.0.0.1:8080;
  server 127.0.0.1:8086;
}

server {
  listen 80;
  
  location /neewerhome {
    proxy_pass http://neewerhomeservice;
    client_max_body_size 100m;
    proxy_buffer_size 128k;
    proxy_buffers 32 32k;
    proxy_busy_buffers_size 128k;
    
    proxy_set_header  Host        $host;
    proxy_set_header  X-Real-IP   $remote_addr;
    proxy_set_header  X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header  Accept-Encoding "";
  }
}
~~~



# 8、常见问题

**1、修改 compose.yaml 后为什么没有生效？**

使用下面的命令重新协调容器：

```bash
docker compose up -d
```



如果修改了 Dockerfile 或构建上下文，再加上 `--build`：

```bash
docker compose up -d --build
```



**2、容器之间为什么不能用 localhost 访问？**

容器内的 `localhost` 指向容器自己

访问另一个服务时应使用 Compose 服务名，例如应用连接数据库时使用 `db:3306`



**3、`depends_on` 为什么没有避免连接失败？**

简写的 `depends_on` 只保证容器按顺序启动

请添加 `healthcheck` 和 `condition: service_healthy`，同时让应用支持连接重试



**4、如何确认 Compose 实际读取了什么配置**

```bash
docker compose config
docker compose config -q
```

它会完成环境变量替换并合并配置，是检查缩进、变量和多文件配置的首选命令



**5、强制删除并重新创建容器**

~~~bash
docker compose up -d --force-recreate <容器名>
~~~



**6、YAML 有哪些容易出错的地方？**

- 只能使用空格缩进，不能使用 Tab；
- 同一级字段保持相同缩进；
- 端口映射和容易被 YAML 误判的值建议加引号；
- 服务名应简短稳定，容器会把它当作内部 DNS 名称；



# 9、实用建议

1. 使用 `compose.yaml` 作为默认文件名，并使用 Compose V2 命令；
2. 镜像尽量指定明确版本，升级时主动修改和验证；
3. 数据库等内部服务无需映射宿主机端口；
4. 持久化数据使用具名卷，可编辑配置使用绑定挂载；
5. 启动前先运行 `docker compose config`；
6. 为数据库、消息队列等依赖服务配置健康检查；
7. 将开发、测试和生产环境的差异放在环境变量或覆盖文件中；
8. 对重要数据定期备份，不把 Docker 数据卷当作备份方案；

更多字段和行为以 [Compose Specification](https://docs.docker.com/reference/compose-file/) 为准

