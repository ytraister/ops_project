# Docker

Docker 是一个开源的容器化平台，可以帮助开发人员和系统管理员更轻松地构建、打包、分发和运行应用程序

它提供了一种轻量级的虚拟化技术，允许应用程序及其所有的依赖项被封装为一个独立的容器，可以在任何环境中运行，而不受底层操作系统的限制

Docker 是一种运行于 Linux 和 Windows 上的软件，==用于创建、管理和编排容器==



Docker官网：https://www.docker.com



# 1、Docker架构

<img src="assets\25-1.png" width="80%" align="left">

从上图得知，Docker分为三部分，==客户端，Docker服务端，仓库==



## 1. 客户端

平常使用最多的就是客户端，通过客户端命令 和 Docker引擎进行交互



Docker 是一个客户端-服务器（C/S）架构程序

Docker 客户端只需要向 Docker 服务端发起请求，服务端将完成所有的工作并返回相应结果



Docker 提供了一个命令行工具 `docker` 以及一整套 RESTful API。比如：

```shell
docker pull 
docker run 
```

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

- 一个 Docker Registry 中可以包含多个仓库（Repository）；
- 每个仓库可以包含多个标签（Tag）；
- 每个标签对应一个镜像；



通常，一个仓库会包含同一个软件不同版本的镜像，而标签对应该软件的各个版本

我们可以通过 **「<仓库名>:<标签>」** 的格式来指定具体是这个软件哪个版本的镜像

如果不给出标签，将以 **「latest」** 作为默认标签

<img src="assets\25-2.png">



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

```bash
# 1.查看内核版本
uname -a

# 2.更新yum包
yum -y update

# 3.安装需要的软件包
# yum-util 提供 yum-config-manager功能，另外两个是devicemapper驱动依赖的
yum -y install gcc
yum -y install gcc-c++
yum -y install yum-utils device-mapper-persistent-data lvm2
```

```bash
# 4.添加 docker yum 阿里源
yum-config-manager --add-repo http://mirrors.aliyun.com/docker-ce/linux/centos/docker-ce.repo

# 5.查看仓库中docker版本，可以指定安装
# 不指定安装则默认安装最新版本
yum list docker-ce --showduplicates | sort -r

# 6.安装docker
yum makecache fast				# 构建缓存
yum -y install docker-ce		# 安装最新版
```

```bash
# 7.启动docker，加入开机启动，验证安装
systemctl enable docker --now
systemctl status docker
docker version
```



关于卸载Docker

```shell
yum list installed | grep docker
yum -y remove docker-ce.x86_64                # 一个个删除对应的docker安装包即可
...
```

<img src="assets\25-3.png" align="left">



安装 Docker-Compose

下载地址： https://github.com/docker/compose/releases/download/1.24.1/docker-compose-Linux-x86_64

》修改为可执行文件

```shell
wget https://github.com/docker/compose/releases/download/1.24.1/docker-compose-Linux-x86_64
mv docker-compose-Linux-x86_64 /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose
```

```bash
# 配置环境变量
[root@localhost ~]# vim /etc/profile
export PATH=$PATH:/usr/local/bin:$JAVA_HOME/bin

# 使环境变量生效
[root@localhost ~]# source /etc/profile

# 查看docker-compose版本
[root@localhost ~]# docker-compose -v
docker-compose version 1.24.1, build 4667896b
```



## 2. Ubuntu 安装

参考：https://www.cnblogs.com/ag-chen/p/18677273