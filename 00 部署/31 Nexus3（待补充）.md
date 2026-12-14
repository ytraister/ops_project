# 搭建 nexus3 私服

Nexus 是一个强大的 maven 仓库管理器，它极大地简化了本地内部仓库的维护和外部仓库的访问

不仅如此，它还可以用来创建 yum、pypi、npm、docker、nuget、rubygems 等各种私有仓库



## 1、Docker方式安装

1、创建目录并设置权限

~~~bash
# Nexus 3 镜像默认以 UID 200 (nexus 用户) 运行
mkdir -p /opt/nexus3/nexus-data
chown -R 200:200 /opt/nexus3/nexus-data
~~~



2、编辑 docker-compose.yml

~~~yaml
services:
  nexus3:
    image: docker.1ms.run/sonatype/nexus3:3.89.0
    container_name: nexus3
    ports:
      - 28080:8081
    volumes:
      - /opt/nexus3/nexus-data:/nexus-data
    restart: always
	environment:
      - INSTALL4J_ADD_VM_PARAMS=-Xms2048m -Xmx2048m -XX:MaxDirectMemorySize=2048m -Djava.util.prefs.userRoot=/nexus-data/javaprefs
	deploy:
      resources:
        limits:
          memory: 6G
networks:
  default:
    name: nexus3-network
~~~



3、运行

~~~
docker compose up -d
~~~

访问地址：http://192.168.2.102:28080

点击 sign in 进行登录。账户admin，密码：默认密码在文件 /nexus-data/admin.password 中，登录进入



4、配置防火墙策略

编辑服务器 iptables 的 DOCKER-USER 策略

~~~bash
iptables -F DOCKER-USER										# 清空当前自定义规则
iptables -A DOCKER-USER -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT  # 保证回程
iptables -I DOCKER-USER -s 172.16.0.0/12 -j ACCEPT			# 保证 Docker 内部互访
iptables -I DOCKER-USER -p tcp -s 192.168.2.0/24 --dport 8081 -j ACCEPT	 # 允许白名单
iptables -A DOCKER-USER -m conntrack --ctstate NEW -j DROP	# 拒绝其他所有外部主动发起的连接
~~~

~~~bash
# 持久化（以上的设置只是临时的，重启服务器就会失效。执行如下命令即可）
# ubuntu：
apt-get update && apt-get install iptables-persistent -y
netfilter-persistent save

# centos：
yum install iptables-services -y
service iptables save
~~~



## 2、基本配置说明

| 仓库类型 | 说明                                               |
| -------- | -------------------------------------------------- |
| proxy    | 代理到远程仓库，默认国外，可以修改为国内阿里云代理 |
| group    | 存放：通过 Nexus 获取的第三方 jar 包               |
| hosted   | 存放：本团队其他开发人员部署到 Nexus 的 jar 包     |



还有一些仓库名称（以 maven 举例）：

| 仓库名称        | 说明                                                         |
| --------------- | ------------------------------------------------------------ |
| maven-central   | Nexus 对 Maven 中央仓库的代理                                |
| maven-public    | Nexus 默认创建，供开发人员下载使用的组仓库                   |
| maven-releasse  | Nexus 默认创建，供开发人员部署自己 jar 包的宿主仓库要求 releasse 版本 (生产) |
| maven-snapshots | Nexus 默认创建，供开发人员部署自己 jar 包的宿主仓库要求 snapshots 版本 (测试) |



## 3、管理 Maven

参考：https://www.51cto.com/article/771955.html



## 4、管理 Docker

参考：https://developer.aliyun.com/article/656964

需要修改 docker-compose.yml 配置，添加额外三个端口



## 5、待补充

其他配置私有仓库，参考：https://wiki.eryajf.net/pages/1803.html