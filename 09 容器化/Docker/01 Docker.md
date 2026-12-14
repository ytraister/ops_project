# Docker

Docker 是一个开源的容器化平台，可以帮助开发人员和系统管理员更轻松地构建、打包、分发和运行应用程序

它提供了一种轻量级的虚拟化技术，允许应用程序及其所有的依赖项被封装为一个独立的容器，可以在任何环境中运行，而不受底层操作系统的限制

Docker 是一种运行于 Linux 和 Windows 上的软件，==用于创建、管理和编排容器==



Docker官网：https://www.docker.com



# 1、Docker架构

<img src="assets/1-1.jpg" width="80%" align="left">

从上图得知，Docker分为三部分，==客户端，Docker服务端，仓库==



## 1. 客户端

平常使用最多的就是客户端，通过客户端命令 和 Docker引擎进行交互



Docker 是一个客户端-服务器（C/S）架构程序

Docker 客户端只需要向 Docker 服务端发起请求，服务端将完成所有的工作并返回相应结果



Docker 提供了一个命令行工具 `docker` 以及一整套 RESTful API。比如：

~~~shell
docker pull 
docker run 
~~~

> ps：客户端可以和服务端在一台宿主机上，也可以不在



## 2. 服务端

Docker 服务端 又称为 Docker主机，Docker引擎，Docker守护进程

依托于 ==宿主机==，守护进程，用于管理镜像、容器、执行客户端命令等



## 3. 仓库

Docker有两个重要的概念 ==镜像== 和 ==容器==

- 镜像 可以理解为就是软件安装包；
- 容器 就是软件安装完成后可运行的状态；



### a. 镜像

既然镜像是软件安装包，那么这个安装包从哪下载呢？



Docker 推出了 ==Registry== 这个概念，一般也称为 注册中心。当需要发布 Docker镜像（Docker专用软件安装包）的时候，就需要将镜像发布到注册中心上，这样其他人就可以下载使用

Docker 的 Registry（仓库） 分为 ==公共== 和 ==私有== 两种

Docker 公司运营公共的 Registry 叫做 ==Docker Hub==，地址：[https://hub.docker.com](https://hub.docker.com/)

* 一个 Docker Registry 中可以包含多个仓库（Repository）；
* 每个仓库可以包含多个标签（Tag）；
* 每个标签对应一个镜像；



通常，一个仓库会包含同一个软件不同版本的镜像，而标签对应该软件的各个版本

我们可以通过 **「<仓库名>:<标签>」** 的格式来指定具体是这个软件哪个版本的镜像

如果不给出标签，将以 **「latest」** 作为默认标签

<img src="assets\1-2.jpg">



但这个软件安装包和我们理解意义上是不一样的，==一个Docker镜像是一个完整的操作系统的描述==

什么意思呢？就是一个 Docker 镜像描述了：==需要运行的程序以及运行程序所处的操作系统==

不同的镜像区别在于：镜像中的操作系统中，安装的软件不同，运行的程序也不同

镜像只是一个可执行的包，其包括运行应用程序所需要的内容，如：代码、运行时间、库、环境变量和配置文件等



Docker 把 app 文件打包成一个镜像，并且采用类似多次快照的存储技术，可以实现：

- 多个 app 可以共用相同的底层镜像（初始的操作系统镜像）；
- app 运行时的 IO 操作和镜像文件隔离；
- 通过挂载不同配置/数据文件的目录或者卷（Volume），单个 app 镜像可用来运行无数个不同业务的容器；



所以，真正要运行一个镜像，就需要 ==通过启动容器==，容器才是真正的可运行的操作系统



### b. 容器

镜像（Image）和 容器（Container）的关系，就像面向对象程序设计中的类和实例一样，镜像是静态的定义，容器是镜像运行时的实体

==容器可以被 创建、启动、停止、删除、暂停等==



容器运行 需要指定 镜像，当 容器 运行后，一个 容器 就相当于一个虚拟的完整的操作系统

比如：你通过 mysql 的镜像来安装 mysql，当 mysql 容器启动后，就相当于开启了一个操作系统，mysql 只是安装在此容器内部的操作系统中

而我们可以进入容器内部操作 mysql（和正常操作系统一致），也可以通过 docker 命令来操作



# 2、Docker 安装

## 1. CentOS 安装

安装Docker

~~~bash
# 1.查看内核版本
uname -a

# 2.更新yum包
yum -y update

# 3.安装需要的软件包
# yum-util 提供 yum-config-manager功能，另外两个是devicemapper驱动依赖的
yum -y install gcc
yum -y install gcc-c++
yum -y install yum-utils device-mapper-persistent-data lvm2
~~~

~~~bash
# 4.添加 docker yum 阿里源
yum-config-manager --add-repo http://mirrors.aliyun.com/docker-ce/linux/centos/docker-ce.repo

# 5.查看仓库中docker版本，可以指定安装
# 不指定安装则默认安装最新版本
yum list docker-ce --showduplicates | sort -r

# 6.安装docker
yum makecache fast				# 构建缓存
yum -y install docker-ce		# 安装最新版
~~~

~~~bash
# 7.启动docker，加入开机启动，验证安装
systemctl enable docker --now
systemctl status docker
docker version
~~~



关于卸载Docker

```shell
yum list installed | grep docker
yum -y remove docker-ce.x86_64                # 一个个删除对应的docker安装包即可
...
```

<img src="assets\1-3.png" align="left">



## 2. Ubuntu 安装

参考：https://www.cnblogs.com/ag-chen/p/18677273



# 3、Docker 基本操作

Docker 是一种运行于 Linux 和 Windows 上的软件，==用于创建、管理和编排容器==



## 1. 中央仓库

Docker 的中央仓库就是存放镜像的网站

默认拉取的是 Docker 官网的 https://hub.docker.com 镜像仓库。其镜像最全，**但国内下载速度慢**



因此需要修改 daemon.json ，将中央仓库改为国内的镜像仓库地址

而国内常用的镜像仓库有：

- 网易蜂巢				https://c.163yun.com/hub
- daoCloud              https://github.com/DaoCloud/public-image-mirror
- 毫秒镜像                https://docker.1ms.run

或者搭建私服使用（抛砖引玉：Harbor。往后的文章会介绍到）

> ps：使用国内镜像加速的，安装 Docker后 默认没有 daemon.json 这个文件，需要自己创建



操作如下：vim /etc/docker/daemon.json

方法一：使用如下多家镜像仓库（得及时更新换源、或者配置代理）

```shell
{
  "registry-mirrors" : [
    "https://docker.registry.cyou",
    "https://docker-cf.registry.cyou",
    "https://dockercf.jsdelivr.fyi",
    "https://docker.jsdelivr.fyi",
    "https://dockertest.jsdelivr.fyi",
    "https://dockerproxy.com",
    "https://docker.m.daocloud.io",
    "https://docker.1ms.run",
    "https://c.163yun.com/hub",
    "https://docker.m.daocloud.io"
  ],
  "insecure-registries" : [
    "registry.docker-cn.com",
    "docker.mirrors.ustc.edu.cn"
  ],
  "debug": true,
  "experimental": false
}
```



方法二：或者选用阿里云家的镜像，但需要阿里云搜索 [容器镜像服务](https://cr.console.aliyun.com/cn-beijing/instances) （自己注册阿里云进行登录使用）

```json
{
  "registry-mirrors": ["https://zh58nzvv.mirror.aliyuncs.com"]
} 
```



方法三：使用公司的镜像文件

~~~bash
{
  "registry-mirrors": [
    "https://docker.1panelproxy.com", 
    "https://docker.m.daocloud.io",
    "https://noohub.ru", 
    "https://huecker.io",
    "https://dockerhub.timeweb.cloud",
    "https://0c105db5188026850f80c001def654a0.mirror.swr.myhuaweicloud.com",
    "https://5tqw56kt.mirror.aliyuncs.com",
    "https://69c27a7c8469.mirror.aliyuncs.com",
    "https://docker.1panel.live",
    "http://mirrors.ustc.edu.cn/",
    "http://mirror.azure.cn/",
    "https://hub.rat.dev/",
    "https://docker.ckyl.me/",
    "https://docker.chenby.cn",
    "https://docker.hpcloud.cloud",
    "https://docker.m.daocloud.io"
  ]
}
~~~



然后重启服务

```shell
systemctl daemon-reload
systemctl restart docker
```



## 2. 镜像操作

**1、拉取镜像到本地**

==docker pull 镜像名称[:tag]==

```shell
# 比如：使用 daoCloud 中央仓库拉取
[root@centos ~]# docker pull docker.io/library/tomcat:8.5.15-jre8
```



**2、查看全部本地镜像**

```shell
[root@centos ~]# docker images
```

<img src="assets\1-4.png" align="left">



**3、删除本地镜像**

~~~bash
# 删除指定镜像
[root@centos ~]# docker rmi [镜像id]			# 输入id的前几位即可
[root@centos ~]# docker rmi [镜像名称]
[root@centos ~]# docker rmi [镜像名称:tag]

# 删除所有镜像
docker rmi `docker images -q`			# docker images -q 可以查询到所有镜像的ID
~~~

> 删除镜像的时候，必须保证没有镜像被使用，也就是说没有通过镜像创建容器，如果有，则必须先删除容器



示例：

```shell
docker rmi d2      		# 当镜像数量不多时可以简写镜像id标识符，已开启的镜像需要关闭后方可删除
```

​	<img src="assets\1-5.png">

如上示例，hello-world 是正则运行中的容器，所以删除它的镜像失败

正确操作是：删除正在运行的容器、再删除相关镜像



**4、镜像的导入导出**

~~~shell
# 将本地镜像导出
docker save -o <导出的路径位置及名称> <镜像id>

# 加载本地镜像
docker load -i <镜像文件名称>
~~~

​	<img src="assets\1-6.png">



**5、修改镜像名称**

~~~bash
docker tag <镜像id> <新镜像名称:版本>
~~~

<img src="assets\1-7.png" align="left">



## 3. 容器操作

==Docker 容器操作就是 类 和 对象 的意思（镜像即类、容器即对象）==



**1、运行容器**

~~~shell
# 简单运行操作
docker run <镜像的标识镜像名称[:tag]>

# 复杂运行操作
docker run -it -p <宿主机端口:容器端口> --name <容器名称> <镜像的标识镜像名称[:tag]>
docker run -d -p <宿主机端口:容器端口> --name <容器名称> <镜像的标识镜像名称[:tag]>

# 常用参数：
-i：					      # 表示保持 标准输入 打开（即运行容器）
-t：					      # 表示容器启动后分配一个虚拟终端 （一般与-i参数一起用，即 -it）
-d：					      # 代表后台运行容器
-p <宿主机端口:容器端口>：  	# 映射宿主机和容器端口（若不指定-p，则容器会自创一个端口，但宿主机没有）
--name 容器名称：           # 指定容器的名称
<镜像的标识镜像名称[:tag]>：	# 镜像id

# 补充：一般 run -it 后加上 bash 直接在前台调度终端操作容器
docker run -it -p <宿主机端口:容器端口> --name <容器名称> <镜像的标识镜像名称[:tag]> bash
~~~



案例1：

```shell
docker run -d -p 8080:8080 --name tomcat b8
```

<img src="assets\1-8.png">

使用命令 `netstat -ano |grep 8080` 可以查看到8080端口也是在运行中的

<img src="assets\1-9.png" align="left">



案例2：

使用 `docker run -it --name 容器名称 镜像id /bin/bash` 进入到容器内部来操作你想要的操作

~~~shell
[root@docker ~]# docker images
REPOSITORY   TAG           IMAGE ID       CREATED       SIZE
centos       7             eeb6ee3f44bd   3 years ago   204MB

[root@docker ~]# docker run -it --name centos7 eeb /bin/bash
[root@3c9df56c4ca2 /]# ls
anaconda-post.log  bin  dev  etc  home  lib  lib64  media  mnt  opt  proc  root  ...
[root@3c9df56c4ca2 /]# yum -y install vim
...
[root@3c9df56c4ca2 /]# exit
exit

[root@docker ~]# docker ps -a
CONTAINER ID   IMAGE     COMMAND       CREATED          STATUS     PORTS     NAMES
3c9d..   eeb       "/bin/bash"   20 seconds ago   Exited (0) 8 seconds ago   centos
~~~

> 在 docker run 命令中，-it 属于容器的前台进程，与 -d 参数不一样
>
> -it 在容器退出后（exit）该容器就不再运行了，且状态为 Exited（退出）



**2、查看正在运行的容器**

~~~shell
docker ps [-qa]

# 参数解释
-a：查看全部的容器，包括没有运行的
-l：查看已退出的容器（没运行的）
-q：只查看容器的标识
~~~

<img src="assets\1-10.png">



**3、查看容器的日志**

```shell
# 一般查看容器日志命令
docker logs -f <容器id>

# 参数解释
-f：可以滚动查看日志的最后几行


# 通常可配合 tail 命令查看最新的几条数据
docker logs --tail 20 <容器id>
```

<img src="assets\1-11.png" align="left">



**4、进入到容器内部**

~~~shell
docker exec -it <容器id> bash

# 参数解释
# -i：保持标准输入（STDIN）打开
# -t：分配一个伪终端（Pseudo-TTY）

# 区别于docker run -it 如果输入 exit 退出 bash 时，因为主进程结束了，这个临时容器会立刻停止并退出；
# 而docker exec -it 是基于已经在后台运行的容器基础上，进入容器内部操作，尽管exit 退出这个 bash 时，容器本身不会停止；
~~~

<img src="assets\1-12.png">



**5、删除容器（删除容器前，需要停止容器运行）**

```shell
docker stop <容器ID>					# 停止指定的容器
docker stop $(docker ps -qa)		 # 停止全部容器（一定要指定q参数，q参数显示容器id）
docker start <容器ID>					# 启动容器
docker rm <容器ID>					# 删除指定容器
docker rm $(docker ps -qa)			 # 删除全部容器
```

<img src="assets\1-13.png">



## 4. 文件拷贝

~~~shell
# 如果需要将文件拷贝到容器内可以使用 cp 命令
docker cp <需要拷贝的文件或目录> <容器名称:容器目录>

# 也可以将文件从容器内拷贝出来
docker cp <容器名称:容器目录> <需要拷贝的文件或目录>
~~~

<img src="assets\1-14.png" align="left">



## 5. 数据卷

有另外一种方法，可以代替 Docker 的 cp 命令，免去经常手动拷贝数据文件到容器内调用。即：【目录挂载】

也称【数据卷】，其就是将宿主机的一个目录，映射到容器内。在宿主机中操作目录中的内容，容器内部映射的文件，也会跟着改变



### a. 创建数据卷

```shell
docker volume create <数据卷名称>
# 创建数据卷之后，默认会存放在一个目录下 /var/lib/docker/volumes/数据卷名称/_data
```

~~~bash
# 案例：
[root@localhost ~]# docker volume create v01
v01
[root@localhost ~]# tree /var/lib/docker/volumes/v01/
/var/lib/docker/volumes/v01/
└── _data

1 directory, 0 files
~~~



### b. 查看数据卷

```shell
# 查看数据卷详细信息
docker volume inspect <数据卷名称>

# 查看所有数据卷
docker volume ls
```

~~~bash
# 案例：
[root@localhost ~]# docker volume inspect v01
[
    {
        "CreatedAt": "2026-11-15T08:08:13+08:00",
        "Driver": "local",
        "Labels": null,
        "Mountpoint": "/var/lib/docker/volumes/v01/_data",
        "Name": "v01",
        "Options": null,
        "Scope": "local"
    }
]
[root@localhost ~]# docker volume ls
DRIVER    VOLUME NAME
local     ef357b5d4e63f0af61f84c6c1168adc05774ad3821594b79d108a3d4cea9bf28
local     f470fdc7e591e80ef41a45907e20813e61b9198b65fd74a6e782f6ba8c9192f2
local     v01
~~~



### c. 只读 / 读写

~~~shell
# 读写(rw)，默认。宿主机和容器可以双向操作数据
docker run -it -v /宿主机目录:/容器目录:rw <镜像名>

# 只读(ro)。只能通过修改宿主机内容实现对容器的数据管理（容器没有权限）
docker run -it -v /宿主机目录:/容器目录:ro <镜像名>
~~~

~~~bash
# 读写案例：
[root@localhost ~]# pwd
/root
[root@localhost ~]# mkdir rw_test
[root@localhost ~]# echo "hello, this is rw. write in localhost" > rw_test/rw.txt
[root@localhost ~]# ls rw_test/
rw.txt
[root@localhost ~]# docker images |grep centos
centos	latest		5d0da3dc9764   5 years ago     231MB

[root@localhost ~]# docker run -it -v /root/rw_test/:/tmp/:rw 5d0d		# 标记为rw读写
[root@e5796378ef33 /]# cd /tmp/
[root@e5796378ef33 tmp]# ls
rw.txt
[root@e5796378ef33 tmp]# cat rw.txt 
hello, this is rw. write in localhost
[root@e5796378ef33 tmp]# echo 'hello, this is container say' >> rw.txt 
[root@e5796378ef33 tmp]# exit
exit

[root@localhost ~]# cat rw_test/rw.txt 
hello, this is rw. write in localhost
hello, this is container say
~~~

~~~bash
# 只读案例：
[root@localhost ~]# pwd
/root
[root@localhost ~]# mkdir ro_test
[root@localhost ~]# echo "hello, this is ro. write in localhost" > ro_test/ro.txt
[root@localhost ~]# ls ro_test/
ro.txt
[root@localhost ~]# docker images |grep centos
centos	latest		5d0da3dc9764   5 years ago     231MB

[root@localhost ~]# docker run -it -v /root/ro_test/:/tmp/:ro 5d0d		# 标记为ro只读
[root@73d0cc320245 /]# cd /tmp/
[root@73d0cc320245 tmp]# ls
ro.txt
[root@73d0cc320245 tmp]# cat ro.txt 
hello, this is ro. write in localhost
[root@73d0cc320245 tmp]# echo 'hello, this is container say' >> ro.txt 
bash: ro.txt: Read-only file system
[root@73d0cc320245 tmp]# exit
exit

[root@localhost ~]# cat ro_test/ro.txt 
hello, this is ro. write in localhost
~~~



### d. 删除数据卷

```shell
docker volume rm <数据卷名称>
```

~~~bash
# 案例：
[root@localhost ~]# docker volume ls |grep v01
local     v01
[root@localhost ~]# docker volume rm v01
v01
~~~



### e. 应用数据卷

当映射数据卷时，若数据卷不存在。Docker 会自动创建，会将容器内部自带的文件，存储在默认的存放路径中

```shell
# 方法一：指定数据卷映射到容器中
docker run -d -v <数据卷名称∶容器内部的路径> --name 容器名称 <镜像id>

# 方法二：指定路径映射到容器中（直接指定一个路径作为数据卷的存放位置）
docker run -d -v <宿主机路径∶容器内部的路径> --name 容器名称 <镜像id>

# 多目录挂载↓
docker run -d -v /宿主机目录1:/容器目录1 -v /宿主机目录2:/容器目录2 <镜像id>
```

```shell
# 方法一案例：
docker run -d -v v01:/usr/local/tomcat/webapps/ --name tomcat b8

# 方法二案例：
docker run -d -v /data:/usr/local/tomcat/webapps/ --name tomcat b8
```

<img src="assets\1-15.png" align="left">

> ps：Docker 不支持给 “正在运行中” 的容器动态挂载新的目录



**案例测试：**

1）方法一案例：

挂载数据卷 v01 到容器中，然后将【install】目录下的【demo.war】上传到宿主机数据卷 v01 位置

进入 tomcat 容器内部，tomcat 会自动将 demo.war 文件解压为与文件名相同的文件夹（/demo）

可修改 /demo 下的 index.html 内容，并访问容器地址

~~~bash
[root@localhost ~]# docker volume create v01
v01
[root@localhost ~]# docker volume inspect v01
[
    {
        "CreatedAt": "2026-11-15T07:54:57+08:00",
        "Driver": "local",
        "Labels": null,
        "Mountpoint": "/var/lib/docker/volumes/v01/_data",
        "Name": "v01",
        "Options": null,
        "Scope": "local"
    }
]
[root@localhost ~]# docker run -d -v v01:/usr/local/tomcat/webapps --name tomcat1 b8
[root@localhost ~]# cp /tmp/demo.war /var/lib/docker/volumes/v01/_data/
[root@localhost ~]# docker exec -it tomcat1 bash
root@40f675b90518:/usr/local/tomcat# cd webapps/
root@40f675b90518:/usr/local/tomcat/webapps# ls
ROOT  demo  demo.war  docs  examples  host-manager  manager		# tomcat自动解压demo.war
root@40f675b90518:/usr/local/tomcat/webapps# curl http://localhost:8080/demo/
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Title</title>
</head>
<body>
    <h1>hello,world -v v01</h1>
</body>
</html>
~~~



2）方法二案例：

挂载宿主机指定目录（/data）到容器中，然后将【install】目录下的【demo.war】上传到宿主机指定目录（/data）

进入 tomcat 容器内部，tomcat 会自动将 demo.war 文件解压为与文件名相同的文件夹（/demo）

可修改 /demo 下的 index.html 内容，并访问容器地址

~~~bash
[root@localhost ~]# mkdir /data
[root@localhost ~]# docker run -d -v /data/:/var/local/tomcat/webapps/ --name tomcat2 b8
[root@localhost ~]# cp /tmp/demo.war /data/
[root@localhost ~]# docker exec -it tomcat2 bash
root@cc3d51b27e19:/usr/local/tomcat# cd webapps/
root@cc3d51b27e19:/usr/local/tomcat/webapps# ls
applogs  demo  demo.war  gitlab_project  ops-share  wwwlogs		# tomcat自动解压demo.war
root@e4dbf4e5a418:/usr/local/tomcat/webapps# curl http://localhost:8080/demo/
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Title</title>
</head>
<body>
    <h1>hello,world -v /data</h1>
</body>
</html>
~~~



### f. 数据卷继承

~~~bash
# 创建“父容器”（定义数据卷挂载）
docker run -d -v <宿主机目录>:<容器内目录> --name <自定义容器名> <应用镜像>

# 创建“子容器”（继承挂载目录）
docker run -d --volumes-from <继承的容器名称> --name <自定义容器名> <应用镜像>
~~~

~~~shell
# 案例：
# 查看tomcat镜像
[root@localhost ~]# docker images |grep tomcat
tomcat		8.5.15-jre8		b8dfe9ade316   9 years ago     334MB

# 1、容器 tomcat 指定目录挂载
[root@localhost ~]# docker run -d -v /root/jicheng/:/tmp/ --name tomcat b8
af6442edf5c856023a33f8563231ec208f4803b37da94fb70d5facd98de45178
[root@localhost ~]# docker exec -it tomcat sh -c 'echo "tomcat here" >> /tmp/test.txt'
[root@localhost ~]# docker exec -it tomcat cat /tmp/test.txt
locathost here
tomcat here

# 2、容器 tomcat-01 继承 tomcat 容器的挂载目录
[root@localhost ~]# docker run -d --volumes-from tomcat --name tomcat-01 b8
3dfef22208875a194b3d4486b57d72a31337d5c04690c45d283c58036ebdbb07
[root@localhost ~]# docker exec -it tomcat-01 cat /tmp/test.txt
locathost here
tomcat here
[root@localhost ~]# docker exec -it tomcat-01 sh -c 'echo "01 here" >> /tmp/test.txt'

# 3、容器 tomcat-02 继承 tomcat 容器的挂载目录
[root@localhost ~]# docker run -d --volumes-from tomcat --name tomcat-02 b8
3285e61c457216e215474d13b9521f9fee6be5dd66df8f3cc968c1ff5015007b
[root@localhost ~]# docker exec -it tomcat-02 cat /tmp/test.txt
locathost here
tomcat here
01 here
[root@localhost ~]# docker exec -it tomcat-02 sh -c 'echo "02 here" >> /tmp/test.txt'

# 4、宿主机查看挂载目录文件
[root@localhost ~]# cat jicheng/test.txt 
locathost here
tomcat here
01 here
02 here
~~~

~~~bash
# 5、停止并删除原容器 tomcat
[root@localhost ~]# docker stop tomcat
tomcat
[root@localhost ~]# docker rm tomcat
tomcat
[root@localhost ~]# docker ps
CONTAINER ID   IMAGE     COMMAND    CREATED          STATUS          PORTS      NAMES
3285e61c4572  b8 "catalina.sh run"  14 minutes ago   Up 14 minutes   8080/tcp   tomcat-02
3dfef2220887  b8 "catalina.sh run"  15 minutes ago   Up 15 minutes   8080/tcp   tomcat-01

# 6、验证容器 tomcat 关闭后，数据卷是否还可用
[root@localhost ~]# docker exec -it tomcat-01 sh -c 'echo "tomcat deleted, but still works" >> /tmp/test.txt'
[root@localhost ~]# docker exec -it tomcat-02 cat /tmp/test.txt
locathost here
tomcat here
01 here
02 here
tomcat deleted, but still works
[root@localhost ~]# cat /root/jicheng/test.txt
locathost here
tomcat here
01 here
02 here
tomcat deleted, but still works
~~~

综上所述，`--volumes-from` 继承的是 **数据卷（Volume）**的绑定关系，而不是去依赖原容器的运行状态。因此就算原容器（tomcat）关闭了，其数据卷依然存在，依然可以被宿主机、继承了数据卷的容器使用



# 4、Docker 常用应用部署

Docker 常用应用部署案例



## 1. Tomcat

**》准备一个web项目**

1、创建目录

```shell
mkdir -p /home/demo/WEB-INF
```



2、在 WEB-INF 目录下创建 web.xml 文件

> vim web.xml

```xml
<?xml version="1.0" encoding="UTF-8"?>
<web-app xmlns="http://xmlns.jcp.org/xml/ns/javaee"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://xmlns.jcp.org/xml/ns/javaee
                      http://xmlns.jcp.org/xml/ns/javaee/web-app_3_1.xsd"
         version="3.1"
         metadata-complete="true">
</web-app>
```



3、在 /home/demo/ 目录下创建 index.html 文件

> vim index.html

```html
<h1>hello docker!</h1>
```

<img src="assets\1-16.png" align="left">



**》创建Tomcat容器**

1、创建 Tomcat 镜像

```shell
docker pull docker.io/library/tomcat:8.5.15-jre8
docker images
```



2、创建 Tomcat 容器

```shell
docker run -d -p 8080:8080 --name tomcat b8
```

<img src="assets\1-17.png">



3、测试

<img src="assets\1-18.png">



**》将项目部署到Tomcat**

1、进入到Tomcat容器目录

```
docker exec -it 69 bash
```

<img src="assets\1-19.png">

tomcat 的 html 目录在 /usr/local/tomcat/webapps 下



2、将 web 项目拷贝到 Tomcat容器 的webapps目录下

```
docker cp /home/demo 69:/usr/local/tomcat/webapps
```

<img src="assets\1-20.png">



3、测试

<img src="assets\1-21.png" align="left">



## 2. MySql

1、创建MySQL镜像

```shell
docker pull docker.io/library/mysql:5.7
```



2、创建MySQL容器

```shell
docker run -d -p 3307:3306 --name=mysql \
-v /mnt/docker/mysql/conf:/etc/mysql/conf.d \
-v /mnt/docker/mysql/logs:/logs \
-v /mnt/docker/mysql/data:/var/lib/mysql \
-e MYSQL_ROOT_PASSWORD=root \
c2098
```

<img src="assets\1-22.png">

参数解释

~~~shell
docker run -d -p 宿主机端口:容器端口 -v /mnt/docker/mysql/conf .... -e MYSQL_ROOT_PASSWORD=xxx --name 容器名称 镜像的标识镜像名称[:tag]

-d：						# 代表后台运行容器
-p 宿主机端口:容器端口：    # 为了映射当前Linux的端口和容器的端口
-e MYSQL_ROOT_PASSWORD： # 加载配置文件，这里加载数据库密码（可以是文件也可以是直接输入密码）
-v：           			# 配置数据卷（宿主机存储位置:对应容器相关配置位置）（包括conf、logs、data等）
--name 容器名称：         # 指定容器的名称
镜像的标识镜像名称[:tag]：  # 镜像id
~~~



3、测试

方法一：可以使用 HeidiSQL 软件进行连接测试，输入：主机名ip、用户名、密码、端口 即可连接；

方法二：进入mysql后台，创建数据库测试（mysql创建的数据库都会在 /mnt/docker/mysql/data/ 下查看到）；

<img src="assets\1-23.png">



## 3. Redis

1. 拉取镜像

```shell
docker pull redis
```

2. 创建容器

```shell
docker run -d --name redis -p 6379:6379 redis
```

连接容器中的 Redis 时，只需要连接宿主机的 IP + 指定的映射端口即可（需要有 redis 客户端进行连接）！！！

> 可自行映射数据库到 docker数据卷、还有 redis.conf 配置文件等
>
> 更多配置、参数选项 在 http://hub.docker.com/_/redis 下可查看如何配置使用



# 5、Docker 镜像仓库

1、Docker 官方镜像仓库（Docker Hub）

集成多个用户/软件公司上传的镜像文件。官网：https://hub.docker.com

可以在该 镜像仓库 中，找到最全面的国外企业、网友上传的镜像进行复用或改造



2、国内镜像仓库

主要是因为 Docker 官方镜像仓库需要科学上网才能访问，因此国内用户可访问国内镜像仓库去下拉最新的镜像

而国内常用的镜像仓库有：

- 网易蜂巢				https://c.163yun.com/hub
- daoCloud              https://github.com/DaoCloud/public-image-mirror
- 毫秒镜像                https://docker.1ms.run



3、私有镜像仓库

主要用于企业内部使用，方便企业自管理、开发企业软件相关镜像等。比较流行的是：Harbor

关于 Harbor 的部署，参考【00 部署】26 Harbor.md 文档



# 6、补充

## 1. docker run 特殊解释

~~~bash
docker run -di --name bbox01 busybox
docker run -d --name bbox02 busybox
~~~

这两条命令的唯一区别在 `-di` 与 `-d`，核心是 **是否分配一个可交互的伪终端（TTY）**



### a. 参数拆解

`-d` 和 `-i`、`-t` 是三个独立参数，`-di` 只是 `-d -i` 的合并写法（还有 `-dit` 也常见）

| 参数 | 全称            | 作用                                                    |
| :--- | :-------------- | :------------------------------------------------------ |
| `-d` | `--detach`      | **后台运行**容器，命令立即返回容器 ID，不占用当前终端   |
| `-i` | `--interactive` | 保持 **STDIN 打开**（标准输入可交互），即使没挂终端     |
| `-t` | `--tty`         | 分配一个 **伪终端（pseudo-TTY）**，让容器像一个真实终端 |

所以：

- `docker run -di ...` = 后台运行 + 保持 STDIN 打开
- `docker run -d ...` = 后台运行，**不保持 STDIN**



### b. 对容器而言的实际区别

关键前提：`busybox` 镜像默认的启动命令是 `sh`（一个 shell）。而 shell 的行为高度依赖 **STDIN 是否打开**



~~~
docker run -di --name bbox01 busybox
~~~

- 后台启动 busybox 的 `sh`；
- `-i` 让 STDIN 保持打开，shell 认为"有输入源"，于是 **不会立即退出**，会一直等待输入；
- 容器 **保持运行状态**（`docker ps` 能看到 Up）



~~~
docker run -d --name bbox02 busybox
~~~

- 后台启动 busybox 的 `sh`；
- 没有 `-i`，**STDIN 被关闭**；
- shell 读到 STDIN 是 EOF（文件结束），**立即退出**；
- 容器 **启动后马上变成 Exited 状态**（`docker ps -a` 能看到 Exited，`docker ps` 看不到）



### c. 为什么会有这个差异

**底层原因**：

- 容器的主进程（PID 1）一旦退出，容器就结束。busybox 的 `sh` 在**非交互、无 STDIN** 的情况下，读不到任何输入，直接读到 EOF 就退出，所以 PID 1 结束，容器 Exited；
- `-i` 打开 STDIN 后，`sh` 处于"等待输入"的阻塞状态，PID 1 不退出，容器就保持运行；
- `-t` 则进一步分配伪终端，让 shell 表现为"交互式终端"，会打印提示符、支持行编辑等。**要真正进入容器交互，通常需要 -it**（前台）+ `docker exec` 或 `docker attach`；



**对比解释**（busybox 与 nginx、tomcat 的核心区别）：

它们最根本的区别在于 **设计目的**，这直接决定了容器的 “寿命”。

**1、busybox：工具箱，不是服务**

busybox 被称为 “嵌入式 Linux 的瑞士军刀”，它把许多常用命令（如 ls, cat, sh）打包进一个极小的可执行文件里

它本身不是一个持续运行的服务，它的默认行为就是启动一个 shell，给你一个命令行环境。一旦这个 shell 结束（比如你输入了 exit，或者在非交互模式下它读不到输入），容器就完成了使命，随之退出



**2、nginx / tomcat：服务，需要持续运行**

nginx 是 Web 服务器，tomcat 是 Java 应用服务器。它们的使命是持续监听端口、处理请求

官方 nginx 镜像的默认启动命令被特意设置为前台运行 (nginx -g "daemon off;")，这样 nginx 主进程会一直保持运行，容器也就不会退出。tomcat 也是类似的道理，它启动后会持续运行等待处理 HTTP 请求



一句话总结：busybox 的 “工作” 是给你一个 shell，shell 关了它就下班；nginx/tomcat 的 “工作” 是当服务器，只要你还想访问网站，它就得一直在岗。所以用 busybox 做常驻容器，通常需要手动让它 “忙起来”（比如 docker run -d busybox sh -c "while true; do sleep 3600; done"），而不是直接运行它

