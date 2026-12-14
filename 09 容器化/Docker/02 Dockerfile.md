# Dockerfile

**Dockerfile 是一个包含用于组合镜像的命令文本文档，可以在命令行中调用任何命令**

Docker 可通过读取 Dockerfile 中的指令自动生成映像（又称：自定义镜像）



==docker build== 命令用于从 Dockerfile 构建镜像

```bash
# 语法格式
docker build -t <要打的镜像名:版本号> <Dockerfile路径>

# 案例
docker build -t centos:7 .

# ps：当没有指定 版本号 时，默认Docker会给镜像提供tag为latest的版本号
```



# 1、为什么要用 Dockerfile

DockerHub 官方提供很多镜像已经能满足我们99％的服务了，为什么还需要自定义镜像？

🤔️解析：是，官方的镜像很多，同时也可以满足我们99％的服务；但是，如果有的公司要做自己的产品，那么，官网的镜像肯定是没有的，这时候就需要用到自定义镜像，而自定义镜像就是dockerfile构建成的

🥳我们可以用 Dockerfile 自定义需要的操作，来用 Dockerfile 的指令来实现，最终采用 docker build 来构建镜像。构建完镜像可以采用 docker save 命令打成 tar包，以便于日后在其他服务器上使用，也可以采用 docker push 提交到私有镜像仓库（如：Harbor）或 DockerHub 中

<img src="assets\2-1.png" width="70%" align="left">

如上图所示，Dockerfile 是独立于本地 Docker 实例的一个文本文件，用于自动化地构建具有特定功能的 Docker镜像



Dockerfile 镜像构建三部曲：

（1）构建 Dockerfile 文件；
（2）采用 docker build 命令构建镜像；
（3）采用 docker run 命令依据镜像运行容器实例；



**Dockerfile、Docker镜像 和 Docker容器 的关系**

从应用软件开发角度来看，它们分别表示软件开发的三个阶段：

（1）Dockerfile 是软件开发的原材料；
（2）Docker镜像 是软件的交付品；
（3）Docker容器 是 Docker 交付镜像的实例化，代表软件的实际运行过程；



# 2、Dockerfile 基本结构

1. 基础镜像信息；	
2. 维护者信息；
3. 镜像操作指令；
4. 容器启动时执行指令；

```shell
# 1. 基础镜像
FROM python:3.9-slim

# 2. 元数据/维护者信息
LABEL maintainer="dev@example.com" version="1.0"

# 3. 镜像操作
WORKDIR /app
COPY requirements.txt .
COPY src/ ./src/
RUN pip install --no-cache-dir -r requirements.txt && \
    useradd -m appuser && \
    chown -R appuser:appuser /app
USER appuser
EXPOSE 8000
...

# 4. 启动命令
CMD ["python", "src/app.py"]
```



# 3、Dockerfile 文件说明

Docker 以从上到下的顺序运行 Dockerfile 的指令为了指定基本映像，==第一条指令必须是 FROM==

一个声明以 **#** 字符开头则被视为注释。可以在 Docker 文件中使用 ==RUN==，==CMD==，==FROM==，==EXPOSE==，==ENV== 等指令

官方说明文档：https://docs.docker.com/reference/dockerfile



如下列出了一些常用的指令：

~~~bash
# Build 阶段（构建阶段生效）
- FROM
- LABEL
- COPY
- ADD
- RUN
- ONBUILD
- .dockerignore

# Both 阶段（构建与运行阶段共用）
- WORKDIR
- USER
- ARG

# Run 阶段（容器运行阶段生效）
- ENV
- EXPOSE
- VOLUME
- CMD
- ENTRYPOINT
~~~



## 1. Build 阶段

这些指令主要在 `docker build` 构建镜像的过程中生效，用于准备文件系统、安装软件和修改镜像内容



**1）FROM**

指定基础镜像

用于指定构建阶段的基础镜像。每个构建阶段通常以 `FROM` 开始；普通 Dockerfile 中它通常是第一条正式指令

```bash
# 格式：
FROM <image>
FROM <image>:<tag>
FROM <image>@<digest>

# 示例：
FROM mysql:5.6

# ps：tag 或 digest是可选的，如果不使用这两个值时，默认会使用latest版本的基础镜像
```

~~~ bash
# 多阶段构建中可以有多个 FROM
FROM node:20 AS builder
RUN npm build

FROM nginx:latest
COPY --from=builder /app/dist /usr/share/nginx/html
~~~



**2）LABEL**

为镜像添加元数据（如维护者信息、版本号）

以键值对形式存在，方便后续查看镜像信息，不会在容器运行时产生实际影响

```bash
# 格式：
LABEL <key>=<value> <key>=<value> <key>=<value> ...

# 示例：
LABEL version="1.0" description="这是一个Web服务器" by="ghz"
```

> 注：使用 LABEL 指定元数据时，一条 LABEL 可以指定一或多条元数据，指定多条元数据时不同元数据之间通过空格分隔。推荐将所有的元数据通过一条 LABEL 指令指定，以免生成过多的中间镜像



**3）COPY**

将构建上下文（宿主机当前目录）中的文件复制到镜像内

仅做纯粹的复制，不支持自动解压或访问网络，是 **最推荐** 的文件添加方式



**4）ADD**

高级版的复制

如果源文件是 `tar` 压缩包，会自动解压到目标目录；如果是 URL，会下载文件（但不解压）

```bash
# 格式：
ADD <src>... <dest>				# 常用
ADD ["<src>",... "<dest>"] 		# 用于支持包含空格的路径

# 示例：
ADD hom* /mydir/          		# 添加所有以 "hom" 开头的文件
ADD hom?.txt /mydir/      		# ? 替代一个单字符，例如："home.txt"
ADD test relativeDir/     		# 添加 "test" 到 `WORKDIR`下的/relativeDir/
ADD test /absoluteDir/    		# 添加 "test" 到 /absoluteDir/
ADD ["my file.txt", "/app/"]
```

**建议仅在需要解压时使用，否则一律用 COPY**



**5）RUN**

==在构建镜像时执行命令==。常用于安装软件、创建目录、修改配置文件等

每一条 `RUN` 都会在镜像中生成一个新层，建议合并命令（用 `&&`）以减少层数和体积

```shell
# shell执行方式
# 格式：
RUN <command>

# 示例：
RUN apk update && apk add git

# 可以直接使用 Shell 的特性，比如：环境变量替换（$HOME）、管道（|）、逻辑判断（&&）等
# 如果是 RUN 装软件，因为常用 && 组合命令，用 Shell 格式很正常
```

```bash
# exec执行方式
# 格式：
RUN ["executable", "param1", "param2"]

# 示例：
RUN ["/etc/execfile", "arg1", "arg1"]

# 因为不经过 shell，所以不能使用 $变量、管道、重定向等 Shell 特性
```

> 注：RUN 指令创建的中间镜像会被缓存，并会在下次构建中使用
>
> 如果不想使用这些缓存镜像，可以在构建时指定 ==--no-cache 参数==，如：docker build --no-cache



**6）ONBUILD**

设置镜像触发器

```shell
# 格式：　ONBUILD [INSTRUCTION]

# 示例：
ONBUILD ADD . /app/src
ONBUILD RUN /usr/local/bin/python-build --dir /app/src
```

它本身在构建当前镜像时 **不执行**。只有当别人把这个镜像作为 `FROM` 的基础镜像去构建新镜像时，才会触发执行



**7）.dockerignore**

排除不需要发送给 Docker 引擎的文件

放在构建上下文根目录，语法类似 `.gitignore`，能极大加快构建速度并防止敏感文件打入镜像

~~~
*.log
node_modules
.git
~~~



## 2. Both 阶段

这些指令在 `docker build` 时写入镜像配置，但在 `docker run` 启动容器时，对容器内的运行环境产生直接影响



**1）WORKDIR**

设置工作目录

类似于 `cd` 命令。在构建时，其后的 `RUN`、`ADD`、`COPY` 等指令都在此目录下执行；在运行时，`CMD` 和 `ENTRYPOINT` 指定的程序也默认在此目录下启动

```bash
# 格式：
WORKDIR /path/to/workdir

# 示例：
WORKDIR /a			# 这时工作目录为/a
WORKDIR b			# 这时工作目录为/a/b
WORKDIR c			# 这时工作目录为/a/b/c
```

> 注：在使用 docker run 运行容器时，可以通过 -w 参数覆盖构建时所设置的工作目录



**2）USER**

指定运行容器时的用户名或 UID，后续的 RUN 也会使用指定用户

使用 USER 指定用户时，可以使用用户名、UID或GID，或是两者的组合。当服务不需要管理员权限时，可以通过该命令指定运行用户。并且可以在之前创建所需要的用户

```bash
# 格式:
USER user
USER user:group
USER uid
USER uid:gid
USER user:gid
USER uid:group
```

> 注：使用 USER 指定用户后，Dockerfile 中其后的命令 RUN、CMD、ENTRYPOINT 都将使用该用户
>
> 镜像构建完成后，通过 docker run 运行容器时，可以通过 -u 参数来覆盖所指定的用户



**3）ARG**

定义构建时的变量

仅在 `docker build` 时有效（或命令运行 `docker build --build-arg` 传参），容器运行后该变量就不存在了

```shell
# 格式：
ARG <name>[=<default value>]

# 示例：
ARG site
ARG build_user=www
```



## 3. Run 阶段

这些指令主要在 `docker build` 时写入镜像的元数据配置，主要目的是在 `docker run` 启动容器时，声明环境、开放端口或定义主进程



**1）ENV**

设置环境变量

与 `ARG` 不同，`ENV` 设置的环境变量在构建阶段和最终的容器运行阶段 **一直存在**，容器内的程序可以直接读取

```bash
# 格式：
ENV <key> <value>
# <key>之后的所有内容均会被视为其<value>的组成部分，因此，一次只能设置一个变量

ENV <key>=<value> ...
# 可以设置多个变量，每个变量为一个"<key>=<value>"的键值对，如果<key>中包含空格，可以使用\来进行转义，也可以通过""来进行标示；另外，反斜线（\）也可以用于续行

# 示例：
ENV myName John Doe
ENV myDog Rex The Dog
ENV myCat=fluffy
```



**2）EXPOSE**

声明容器打算监听的端口

这只是一个 **文档性质的声明**，告诉使用者这个容器要暴露哪个端口。它 **不会** 直接实现端口映射，真正的映射必须在 `docker run -p` 时指定

```bash
# 格式：
EXPOSE <port> [<port>...]

# 示例：
EXPOSE 80 443
EXPOSE 8080
EXPOSE 11211/tcp 11211/udp
```



**3）VOLUME**

声明匿名数据卷

用于指定需要持久化保存的目录（如：数据库数据目录）。在运行时，Docker 会在宿主机自动分配一个目录挂载到该路径，绕过联合文件系统，避免数据随容器删除而丢失

```bash
# 格式：
VOLUME ["/path/to/dir"]

# 示例：
VOLUME ["/data"]
VOLUME ["/var/www", "/var/log/apache2", "/etc/apache2"]
```



**4）CMD**

定义容器启动时的默认命令或默认参数

即： ==容器启动时才进行调用==（多个CMD存在，只会执行最后一个。一般放在 Dockerfile 最末）

```bash
# 格式：
CMD ["executable","param1","param2"]	# 执行可执行文件，优先

# 示例：
CMD ["nginx", "-g", "daemon off;"]		# 推荐写法（而且必须是双引号）
```

> 注：CMD 不同于 RUN
>
> CMD 用于指定在容器启动时所要执行的命令，而 RUN 用于指定镜像构建时所要执行的命令



**5）ENTRYPOINT**

配置容器启动时的执行入口（主程序）

它定义的是容器的 “真正主进程”，**不会被 docker run 后面的命令覆盖**。用户传入的命令会变成它的参数

Dockerfile 中只允许有一个 ENTRYPOINT，多指定会覆盖前面的设置，而只执行最后的 ENTRYPOINT

```bash
# 格式：
ENTRYPOINT ["executable", "param1", "param2"]		# 可执行文件, 优先

# 示例：
ENTRYPOINT ["nginx", "-g", "daemon off;"]			# 推荐写法（而且必须是双引号）
```



## 4. CMD 与 ENTRYPOINT

重点解析：CMD 与 ENTRYPOINT 的差异及 docker run 时的区别

- **CMD**：定义容器启动时的 **默认命令或默认参数**。如果用户在 `docker run` 后面加了命令，`CMD` 就会被 **完全覆盖**；
- **ENTRYPOINT**：定义容器启动时的 **真正主程序**。即使用户在 `docker run` 后面加了命令，`ENTRYPOINT` **也不会被覆盖**，反而用户加的命令会被当作 **参数** 传给 `ENTRYPOINT`；



用几个具体的场景，看看它们在 `docker run` 时的实际表现：

**场景一**：只用 CMD（构建 Nginx 用的方式）

~~~bash
# Dockerfile 中
CMD ["nginx", "-g", "daemon off;"]
~~~

- **运行 1**：`docker run my_nginx`
  - **结果**：执行 `nginx -g "daemon off;"`（正常启动）
- **运行 2**：`docker run my_nginx /bin/bash`
  - **结果**：**CMD 被完全覆盖**。容器不跑 Nginx 了，而是执行 `/bin/bash` 进入交互终端



**场景二**：只用 ENTRYPOINT

~~~bash
# Dockerfile 中
ENTRYPOINT ["nginx", "-g", "daemon off;"]
~~~

- **运行 1**：`docker run my_nginx`
  - **结果**：执行 `nginx -g "daemon off;"`（正常启动）
- **运行 2**：`docker run my_nginx /bin/bash`
  - **结果**：**ENTRYPOINT 不会被覆盖**。它会把 `/bin/bash` 当作参数拼在后面：`nginx -g "daemon off;" /bin/bash`。这显然会报错（因为 Nginx 不认识 `/bin/bash` 这个参数）



**场景三**：ENTRYPOINT + CMD 完美组合（强强联手）

这是最推荐的写法，ENTRYPOINT 定义 “我是谁（主程序）”、CMD 定义 “我默认怎么运行（默认参数）”

~~~bash
# Dockerfile 中
ENTRYPOINT ["nginx"]
CMD ["-g", "daemon off;"]
~~~

- **运行 1**：`docker run my_nginx`
  - **结果**：CMD 的默认参数生效。实际执行 `nginx -g "daemon off;"`（正常启动）
- **运行 2**：`docker run my_nginx -v`
  - **结果**：CMD 被覆盖，但 ENTRYPOINT 保留。用户传的 `-v` 替换了原来的 CMD。实际执行 `nginx -v`



**总结**：

- `docker run` 后面的命令，永远是用来 **覆盖 CMD** 的；
- 如果有 `ENTRYPOINT`，`docker run` 后面的命令会作为 **参数追加** 到 `ENTRYPOINT` 后面；
- 要想在 `docker run` 时强行覆盖 `ENTRYPOINT`，必须使用 `--entrypoint` 参数，例如：`docker run --entrypoint /bin/bash my_nginx`；



# 4、自定义镜像

**案例**：编写一个 Dockfile 文件，构建自定义镜像文件并运行一个容器去使用该镜像



## 1. 编写 Dockerfile

~~~bash
[root@localhost ~]# mkdir /opt/test
[root@localhost ~]# cd /opt/test
[root@localhost /opt/test]# wget http://nginx.org/download/nginx-1.26.0.tar.gz
[root@localhost /opt/test]# docker pull ubuntu:22.04
[root@localhost /opt/test]# ls
Dockerfile  nginx-1.26.0.tar.gz

# 编写 Dockerfile 文件如下：
~~~

```shell
# version 1.0
FROM ubuntu:22.04

LABEL maintainer="xxx"

ENV DEBIAN_FRONTEND=noninteractive
ENV PATH /usr/local/nginx/sbin:$PATH

# 1. 更新软件源并安装编译 Nginx 所需的依赖
RUN apt-get update && apt-get install -y \
    wget lftp gcc g++ make libssl-dev libpcre3 libpcre3-dev zlib1g-dev \
    && rm -rf /var/lib/apt/lists/*

# 2. 创建 Nginx 运行用户
RUN useradd -s /sbin/nologin -M www

# 3. 把下载好的新源码包解压进去
ADD nginx-1.26.0.tar.gz /usr/local/

WORKDIR /usr/local/nginx-1.26.0

# 4. 编译并安装
RUN ./configure --prefix=/usr/local/nginx \
    --user=www \
    --group=www \
    --with-http_ssl_module \
    --with-pcre \
    && make \
    && make install

# 5. 修改配置让 Nginx 在前台运行（Docker 容器的硬性要求）
# 注意：Nginx 编译安装的默认配置文件路径是 /usr/local/nginx/conf/nginx.conf
RUN echo "daemon off;" >> /usr/local/nginx/conf/nginx.conf

EXPOSE 80

# 启动 Nginx
CMD ["nginx"]
```



## 2. 构建镜像

~~~bash
# 构建自定义镜像
[root@localhost /opt/test]# docker build -t ubuntu_new .
[+] Building 94.0s (12/12) FINISHED                                     docker:default
 => [internal] load build definition from Dockerfile                    0.0s
 => => transferring dockerfile: 662B                                    0.0s
 => [internal] load metadata for docker.io/library/ubuntu:22.04         0.0s
 => [internal] load .dockerignore                                       0.0s
 => => transferring context: 2B                                         0.0s
 => [1/7] FROM docker.io/library/ubuntu:22.04                           0.0s
 => [internal] load build context                                       0.0s
 => => transferring context: 1.24MB                                     0.0s
 => [2/7] RUN apt-get update && apt-get install -y ...					40.4s
 => [3/7] RUN useradd -s /sbin/nologin -M www							0.3s 
 => [4/7] ADD nginx-1.26.0.tar.gz /usr/local/ 							0.2s 
 => [5/7] WORKDIR /usr/local/nginx-1.26.0                               0.0s 
 => [6/7] RUN ./configure --prefix=/usr/local/nginx ...					50.8s 
 => [7/7] RUN echo "daemon off;" >> /usr/local/nginx/conf/nginx.conf    0.3s 
 => exporting to image                                                  1.8s 
 => => exporting layers                                                 1.8s 
 => => writing image sha256:4656bca19e713a092e8fa4feb340e2c46c...		0.0s 
 => => naming to docker.io/library/ubuntu_new                           0.0s

[root@localhost /opt/test]# docker images |grep ubuntu
ubuntu_new		latest		4656bca19e71   9 seconds ago   360MB
ubuntu          22.04       3b0904ac063a   6 days ago      78.4MB
~~~

~~~bash
# 解释 docker build 命令：
# docker build 用于从 Dockerfile 构建镜像

docker build -t ubuntu_new .

# -t：
是--tag的缩写，用来给构建出来的镜像打标签（命名）
语法是 -t <镜像名>:<标签>。如果不写标签（像ubuntu_new），Docker 会默认给它打上 :latest 标签

# .：
这个点 . 代表的是 构建上下文（Build Context），就是告诉 Docker：“把当前这个目录作为我的工作区”
这个工作区里的所有文件，统称为构建上下文。默认情况下，它会把整个目录里所有的文件全部打包发送

如果目录里有一个 10GB 的文件，而 Dockerfile 里根本没用它，Docker 也会老老实实把它发给引擎，导致构建极慢
因此可在 Dockerfile 同级目录下创建一个名为 .dockerignore 的文件。把不需要发给引擎的文件写进去

# -f：
如果你的 Dockerfile 不叫 Dockerfile（比如叫 Dockerfile.ubuntu），或者它不在当前构建上下文的根目录下，就必须用 -f 来显式指定它的路径。如：docker build -t ubuntu_new -f ./file/Dockerfile.ubuntu .
~~~



## 3. 运行容器

运行容器（使用刚构建的镜像文件）并验证

~~~bash
[root@localhost /opt/test]# docker run -d --name ubuntu1 -p 8080:80 ubuntu_new:latest
3848f25cfd10589933671c50883f51bc8fc093cd2547115d048f93b5c5cdb7e3

[root@localhost /opt/test]# docker ps
CONTAINER ID   IMAGE	COMMAND	CREATED         STATUS         PORTS      NAMES
3848f25cfd10   ubuntu_new:latest "nginx"...  0.0.0.0:8080->80/tcp...     ubuntu1

[root@localhost /opt/test]# curl http://localhost:8080
<!DOCTYPE html>
<html>
<head>
<title>Welcome to nginx!</title>
<style>
html { color-scheme: light dark; }
body { width: 35em; margin: 0 auto;
font-family: Tahoma, Verdana, Arial, sans-serif; }
</style>
</head>
<body>
<h1>Welcome to nginx!</h1>
<p>If you see this page, the nginx web server is successfully installed and
working. Further configuration is required.</p>

<p>For online documentation and support please refer to
<a href="http://nginx.org/">nginx.org</a>.<br/>
Commercial support is available at
<a href="http://nginx.com/">nginx.com</a>.</p>

<p><em>Thank you for using nginx.</em></p>
</body>
</html>
~~~



# 5、Docker 镜像分层原理

一句话理解：

Docker 镜像本质上是多个按照顺序叠加的只读文件系统层

容器启动时，Docker 会在这些镜像层之上增加一个专属于容器的可写层



可以简单理解为（ps：从下往上看）：

```text
容器最终看到的文件系统
        ↑
容器可写层
        ↑
应用层，例如 Tomcat
        ↑
运行环境层，例如 JDK/JRE
        ↑
基础镜像层，例如 Ubuntu/CentOS
        ↑
宿主机 Linux 内核
```



## 1. Bootfs 和 rootfs

Linux 运行环境可以简单分为两部分：

- **Bootfs（Boot File System）**：启动文件系统，传统示意中包含引导程序和 Linux 内核；
- **rootfs（Root File System）**：根文件系统，包含用户空间的目录、命令、系统库和配置文件，例如：`/bin`、`/lib`、`/etc` 和 `/usr`；

在虚拟机中，Bootfs 和 rootfs 通常都属于虚拟机自己的操作系统；

而在 Linux 容器中，容器通常共享宿主机的 Linux 内核，不会为每个容器启动一个独立内核。因此，Docker 镜像主要提供 rootfs 和应用文件

```text
虚拟机 = 独立内核 + 完整操作系统文件
容器  = 宿主机内核 + 镜像中的用户空间文件
```

> 说明：Bootfs 是帮助理解 Linux 启动结构的传统示意，并不是每个 Docker 镜像都单独携带一份可启动的内核



**base 镜像的定义（即 rootfs 基础镜像）**

1. 不依赖其他镜像，从 scratch 构建（也叫空构建）；
2. 其他镜像可以在其基础进行扩展；

base 镜像一般都是各种 Linux 发行版本的Docker镜像，比如：Ubuntu，Debian 或者 CentOS等

所以 Docker 可以同时支持多种 Linux 镜像，模拟出不同的操作系统环境

<img src="assets\2-2.jpg" width="40%" align="left">



## 2. 为什么镜像要分层

假设 Dockerfile 如下：

```dockerfile
FROM ubuntu:22.04
RUN apt-get install -y openjdk
COPY app.jar /app/app.jar
```

Docker 可以把它理解成三层：

```text
第 1 层：Ubuntu 基础文件
第 2 层：增加 OpenJDK
第 3 层：增加 app.jar
```

每一层并不是一份完整的文件系统，而是这一层相对于上一层新增或修改的文件：

```text
Ubuntu 层：
/bin  /lib  /usr  /etc

JDK 层：
/usr/lib/jvm  /usr/bin/java

应用层：
/app/app.jar
```

JDK 层不需要重新复制一份 `/bin`、`/lib` 和 `/usr`，只保存自己新增的文件。因此，镜像分层本质上是：

> 把一个大的文件系统拆成多个可以独立保存、复用和组合的文件变化集合



## 3. 为什么多个镜像可以共享内容

假设有两个镜像：

```text
镜像 A：Ubuntu + JDK + Tomcat
镜像 B：Ubuntu + JDK + Maven
```

它们可以共享：Ubuntu 层、JDK 层

只需要分别保存：Tomcat 层、Maven 层



相同的镜像层只保存一份，因此可以：

1. 节省磁盘空间；
2. 减少重复下载；
3. 加快镜像构建，因为未变化的层可以直接使用缓存；

所以，多个镜像显示大小相加后，可能大于 Docker 实际占用的磁盘空间



## 4. 为什么镜像层是只读的

镜像层保持只读，是为了让多个容器安全地共享同一份镜像：

```text
容器 A ─┐
        ├── 共享 Ubuntu 只读层
容器 B ─┘
```

如果容器 A 可以直接修改 Ubuntu 层，容器 B 看到的内容也会改变，镜像本身也会被破坏



因此 Docker 的做法是：

```text
镜像层：只读，可以共享
容器层：可写，每个容器独立拥有
```

启动容器时，Docker 不会复制一份完整镜像，而是在镜像层之上增加一个新的可写层



## 5. 容器如何看到完整的文件系统

容器看到的是多个层合并后的统一文件系统（就像 “千层蛋糕”）：

```text
容器可写层
Tomcat 镜像层
JDK 镜像层
Ubuntu 镜像层
```

这种将多个目录层合并为一个目录视图的技术，通常称为 **联合文件系统**，Linux 中常见的实现是 OverlayFS

容器不需要知道文件具体来自哪一层。例如，`/usr/bin/java` 可能来自 JDK 层，但在容器中看起来就是一个普通文件



## 6. Copy-on-Write：容器如何修改文件

Copy-on-Write，即 “写时复制”，用于保护只读镜像层



### a. 读取文件

假设容器读取 `/usr/bin/java`，Docker 会从最上层开始向下查找：

```text
容器层：没有
Tomcat 层：没有
JDK 层：找到
```

找到后直接读取 JDK 层中的文件



### b. 修改镜像中的文件

假设 `/etc/config` 原本位于镜像层，容器执行：

```shell
echo test >> /etc/config
```

Docker 会：

1. 将 `/etc/config` 复制到 **容器可写层**；
2. 在可写层中修改复制后的文件；
3. 后续读取容器可写层中的版本；

```text
镜像层：原始 /etc/config，只读
容器层：修改后的 /etc/config，可写
```

这就是 “写时复制”



### c. 新增文件

容器新增的文件直接写入 **容器可写层**，不会影响镜像层：

```text
/tmp/test.txt  →  容器可写层
```



### d. 删除文件

如果容器删除镜像层中的文件，Docker 通常不会修改下层镜像，而是在容器层记录一个删除标记：

```text
镜像层中：文件仍然存在
容器视图中：文件不可见
```

因此，容器中删除文件，不代表原镜像中的文件被删除



## 7. 为什么删除文件不一定能减小镜像

下面的写法会留下大文件占用的空间：

```dockerfile
FROM ubuntu
RUN cp large-file /tmp/large-file
RUN rm /tmp/large-file
```

原因是：

- 第一条 `RUN` 把大文件写入了一个镜像层；
- 第二条 `RUN` 只是在新层中增加删除标记；
- 前一层中的大文件仍然存在；



更合理的写法是让临时文件在同一层中创建和删除：

```dockerfile
FROM ubuntu
RUN cp large-file /tmp/large-file \
    && process /tmp/large-file \
    && rm /tmp/large-file
```



## 8. 为什么 JDK 和 Tomcat 镜像比较大

镜像通常是逐层构建的：

```text
基础镜像：Ubuntu/CentOS 用户空间
	+
JDK/JRE 层
	+
Tomcat 层
    =
最终 Tomcat 镜像
```

Tomcat 压缩包只有几十 MB，只代表 Tomcat 应用本身的大小。Tomcat 镜像还需要包含基础用户空间、JDK/JRE、启动脚本、配置文件和依赖库，因此最终镜像会大很多

实际镜像的继承关系由 Dockerfile 中的 `FROM` 指令决定，例如：

```dockerfile
FROM eclipse-temurin:8-jre-noble
```

这表示 Tomcat 镜像继承了 JRE 基础镜像已有的层，再继续增加 Tomcat 相关文件。实际镜像通常不只有 “基础镜像、JDK、Tomcat” 三层，基础镜像内部也可能包含很多层

<img src="assets\2-3.jpg" width="40%" align="left">

在 https://hub.docker.com docker官网镜像仓库找到 tomcat，假设我们预装的 jdk 版本为 `9.0/jre8`，在该页面中搜索找到这个版本，进入该 [网页](https://github.com/docker-library/tomcat/blob/0c6260a01a0cd3f9e831248d0d54e3d583434706/9.0/jre8/temurin-noble/Dockerfile) 查看，可以发现 tomcat 包含有 `9.0/jre8` 的jdk在，而 jdk 又包含了上面所讲的 rootfs 和 jdk 本身，所以 tomcat 才会这么大（层层包围）！！！

<img src="assets\2-4.jpg" width="80%" align="left">



## 9. 原理总结

```text
1. 基础镜像提供 rootfs + 应用运行所需的基础文件
2. Dockerfile 在基础镜像上继续增加依赖和应用
3. 每次构建形成新的只读镜像层
4. 多个镜像和容器可以共享这些只读层
5. 启动容器时增加一个独立的可写层
6. 容器读取文件时，从合并后的各层中查找
7. 容器修改文件时，复制到自己的可写层再修改
8. 删除容器时，其可写层通常会被删除（只读层不变）
```

**镜像 = 多个只读层；容器 = 镜像层 + 独立可写层。镜像层负责复用文件，容器层负责保存运行期间的修改**