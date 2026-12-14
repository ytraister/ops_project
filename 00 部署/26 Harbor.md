# Harbor

Harbor 是一个用于存储和分发 Docker 镜像的企业级 Registry 服务器，通过添加一些企业必需的功能特性，例如安全、标识和管理等，扩展了开源 Docker Distribution

作为一个企业级私有 Registry 服务器，Harbor 提供了更好的性能和安全，提升用户使用 Registry 构建和运行环境传输镜像的效率。Harbor 支持安装在多个 Registry 节点的镜像资源复制，镜像全部保存在私有 Registry 中， 确保数据和知识产权在公司内部网络中管控。另外，Harbor 也提供了高级的安全特性，诸如用户管理，访问控制和活动审计等



# 1、安装Harbor

官方GitLab 下载地址：https://github.com/goharbor/harbor

下载最新离线安装版并上传至服务器



## 1. 下载并上传

~~~bash
[root@localhost /opt]# tar zxf harbor-offline-installer-v2.14.4.tgz  
[root@localhost /opt]# cd harbor/
[root@localhost /opt/harbor]# ls
common.sh  harbor.v2.14.4.tar.gz  harbor.yml.tmpl  install.sh  LICENSE  prepare
[root@localhost /opt/harbor]# cp harbor.yml.tmpl harbor.yml
~~~



## 2. 修改配置项并安装

~~~bash
[root@localhost /opt/harbor]# vim harbor.yml
# 修改hostname为当前服务器ip
# 注释https
# 修改harbor_admin_password
# 修改database_password

[root@localhost /opt/harbor]# ./install.sh			# 安装
~~~



# 2、启动与停止

~~~bash
[root@localhost /opt]# cd harbor/
[root@localhost /opt/harbor]# docker compose ps
NAME                IMAGE   SERVICE      STATUS PORTS
harbor-core         ...     core         ...    
harbor-db           ...     postgresql   ...      
harbor-jobservice   ...     jobservice   ...       
harbor-log          ...     log          ...    127.0.0.1:1514->10514/tcp
harbor-portal       ...     portal       ...      
nginx               ...     proxy        ...    0.0.0.0:80->8080/tcp, :::80->8080/tcp
redis               ...     redis        ...     
registry            ...     registry     ...     
registryctl         ...     registryctl  ...    
~~~

~~~bash
[root@localhost /opt]# cd harbor/
[root@localhost /opt/harbor]# docker-compose start		# 启动
[root@localhost /opt/harbor]# docker-comose stop		# 停止
[root@localhost /opt/harbor]# docker-compose restart	# 重启
~~~



**说明：**

- **nginx：** nginx 负责流量转发和安全验证，对外提供的流量都是从 nginx 中转，它将流量分发到后端的 ui 和正在 docker 镜像存储的 docker registry（可按需求开放 https 的 443 端口）；
- **harbor-jobservice：** 是 harbor 的 job 管理模块，job 在 harbor 里面主要是为镜像仓库之间同步使用的；
- **harbor-ui：** 是 web 管理页面，主要是前端的页面和后端 CURD 的接口；
- **registry：** 是 docker 原生的仓库，负责保存镜像；
- **harbor-adminserver：** 是 harbor 系统管理接口，可以修改系统配置以及获取系统信息；
- **harbor-db：**是 harbor 的数据库，这里保存了系统的 job 以及项目、人员权限管理。由于本 harbor 的认证也是通过数据，在生产环节大多对接到企业的 ldap 中；
- **harbor-log：** 是 harbor 的日志服务，统一管理 harbor 的日志。通过 inspect 可以看出容器日志输出；

这几个容器通过 Docker link 的形式连接在一起，这样，在容器之间可以通过容器名字互相访问。对终端用户而言，只需要暴露 proxy （即 Nginx）的服务端口



# 3、配置客户端

客户端服务器，在 /etc/docker/daemon.json 中增加如下内容（如果文件不存在请新建该文件）

~~~bash
# 客户端服务器添加如下：
{
  ...
  "insecure-registries": [			#　新增此处内容
    "192.168.2.110"
  ]
}
~~~

```bash
# 重启服务
systemctl daemon-reload
systemctl restart docker
```



检查客户端配置是否生效

使用 `docker info` 命令手动检查，如果从配置中看到如下内容，说明配置成功

~~~bash
[root@localhost /opt/harbor]# docker info | grep -A 5 "Insecure Registries"
 Insecure Registries:
  192.168.2.110
  127.0.0.0/8
~~~



# 4、Harbor 使用

## 1. 上传镜像

**新建项目**

以推送 Nginx 为例，首先登录到 Harbor web端，创建一个 **公开/私有** 的项目（如：app）

<img src="assets\26-1.png">



**推送镜像**

在客户端服务器中操作如下：

~~~bash
# 在项目中标记镜像
docker tag nginx 192.168.2.110/app/nginx:latest

# 登录 Harbor
docker login 192.168.2.110 -u admin -p 'Harbor12345'

# 推送镜像到项目
docker push 192.168.2.110/app/nginx:latest
~~~



**查看镜像**

继续登录 Harbor web端，在指定项目中查看已推送的镜像内容

<img src="assets\26-2.png">



## 2. 下载镜像

在其它机器下载镜像只需要配置好客户端即可（即：修改 /etc/docker/daemon.json 配置文件，并重启 docker）

然后执行如下：

~~~bash
# 登录 Harbor
docker login 192.168.2.110 -u admin -p 'Harbor12345'

# 下载远程镜像
docker pull 192.168.2.110/app/nginx:latest
~~~



# 5、生产环境使用

Harbor 仓库已部署在 云服务器（113.108.63.150，端口为8500）



## 1. 配置客户端

使用域名方式访问镜像仓库，省去记住云服务器的ip地址，书写也方便



1、配置 hosts

~~~bash
echo "113.108.63.150 local.harbor" >> /etc/hosts
~~~



2、修改 /etc/docker/daemon.json 配置，添加如下（如果文件不存在请新建该文件）：

~~~bash
{
  ...
  "insecure-registries": [			#　新增此处内容
    "local.harbor:8500"
  ]
}
~~~

~~~bash
# 重启服务
systemctl daemon-reload
systemctl restart docker
~~~



3、检查客户端配置是否生效

使用 `docker info` 命令手动检查，如果从配置中看到如下内容，说明配置成功

~~~bash
[root@localhost ~]# docker info | grep -A 5 "Insecure Registries"
 Insecure Registries:
  local.harbor:8500
  127.0.0.0/8
~~~



## 2. 上传镜像

1、新建项目

以推送 Nginx 为例，登录到 Harbor web端，创建一个 **公开/私有** 的项目（如：app）

<img src="assets\26-1.png">



2、推送镜像

在客户端服务器中操作如下：

```bash
# 在项目中标记镜像
docker tag nginx local.harbor:8500/app/nginx:latest

# 登录 Harbor
docker login local.harbor:8500 -u admin -p 'Harbor12345'

# 推送镜像到项目
docker push local.harbor:8500/app/nginx:latest
```



**查看镜像**

继续登录 Harbor web端，在指定项目中查看已推送的镜像内容

<img src="assets\26-2.png">



## 3. 下载镜像

前提是已经配置好客户端环境（本地域名 + 修改 daemon.json文件）



然后执行如下：

```bash
# 登录 Harbor
docker login local.harbor:8500 -u admin -p 'Harbor12345'

# 下载远程镜像
docker pull local.harbor:8500/app/nginx:latest
```

<img src="assets\26-3.png">



# 6、配置开机自启

给 Harbor 单独加一个 `systemd` 服务



vi /etc/systemd/system/harbor.service

~~~bash
[Unit]
Description=Harbor
Requires=docker.service
After=docker.service network-online.target
Wants=network-online.target
RequiresMountsFor=/mnt/data/docker_home/harbor /data/harbor /var/log/harbor

[Service]
Type=oneshot
RemainAfterExit=yes
WorkingDirectory=/mnt/data/docker_home/harbor
ExecStart=/usr/bin/docker compose up -d
ExecStop=/usr/bin/docker compose stop
TimeoutStartSec=0

[Install]
WantedBy=multi-user.target

# /mnt/data/docker_home/harbor 改为实际的harbor安装路径
~~~

~~~bash
systemctl daemon-reload
systemctl reset-failed harbor			# 清除 harbor.service 之前的失败状态记录
systemctl enable --now harbor
systemctl status harbor
~~~