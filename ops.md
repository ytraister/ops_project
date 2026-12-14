1、Linux

Linux_基础（安装、初始化配置、基础命令等）

Linux_网络（iptables、VPN等）

Linux_安全（堡垒机、宝塔、其他安全防护工具等）

> 关于 SSH 连接，修改原 22 端口（改2033端口），设置仅内网登录、设置仅密钥方式登录（通过服务器提供的公钥进行访问、或者本地配置公钥，私钥绑定在服务器端进行访问）



2、Shell

基础命令、函数与正则、三剑客、常用脚本



3、数据库

数据库安装部署（基本安装、Docker安装、集群部署等）【mysql、sqlserver、mongodb...】

SQL语法（增删改查通用，mysql、sqlserver其他语法的区分）

全量/增量备份



4、Git【git版本回退、git拉仓库】

git 重新学习，git 工具的下拉、推送、回退操作，git工具使用，git ssh连接多个GitLab

~~~
# 版本回退
git fetch origin
git reset --hard 5191611b9319d4e5a9

git clone -b deploy --single-branch --depth 1 http://192.168.2.100:8000/ne-fronts/ne-matter-admin.git

#拉取 deploy 分支代码，deploy 分支目前只放了 docker compose 的配置文件，用于部署
#-b deploy 拉取 deploy 分支
#--single-branch 只拉取 deploy 这一个分支的引用，拉取 master 会报错
#--depth 1 只取最近一次提交
~~~





5、中间件【nginx、redis、els、kafka、zookeeper、rocketmq、emqx】





6、CICD【文档整理（web、app、ai分组）】

Jenkins：



Git Runner：



7、监控【Prometheus、Beszel】





8、自动化【ansible、terraform】





9、容器化【Docker、K8S】





10、云服务器【阿里云、aws、无服务器】





11、编程【Python】





![1787189819549](C:\Users\Administrator\AppData\Roaming\Typora\typora-user-images\1787189819549.png)