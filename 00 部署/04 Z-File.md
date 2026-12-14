# Z-File 安装配置

最方便快捷的在线目录展示程序，支持将本地文件、FTP、SFTP、S3、OneDrive 等存储在网站上展示并浏览，支持分享链接，扫码下载



参考安装文档：https://docs.zfile.vip/install/os-linux



**环境准备**

一台 2核、4G、200G 的CentOS系统即可（可根据后续使用规模来进行调整）



# 1、下载安装

~~~bash
# 1、创建 Z-File 安装目录
mkdir -p /opt/zfile && cd /opt/zfile

# 2、下载最新版 Z-File
wget --no-check-certificate https://c.jun6.net/ZFILE/zfile-release_linux_amd64.tar.gz

# 3、解压到安装目录
tar -zxvf zfile-release_linux_amd64.tar.gz  -C /opt/zfile

# 4、赋予执行权限
chmod +x /opt/zfile/bin/*.sh
~~~



# 2、启动项目

~~~bash
# 1、启动 Z-File（首次启动会初始化配置）
/opt/zfile/bin/start.sh

# 2、查看启动状态
/opt/zfile/bin/status.sh
~~~



# 3、首次访问与基础配置

## 1. 初始化管理员账号

- 打开浏览器访问：`http://服务器内网IP:8080`（默认端口 8080）

- 首次访问会进入初始化页面，填写：站点名称、管理员账号、密码

- 点击「初始化」，完成后自动跳转到「登录页」



## 2. 配置文件存储目录

服务器上新建文件存储路径，如：/data/local_storage

- 点击左侧「存储源设置」→「添加存储」

- 填写存储信息：

  - 存储名称：自定义
  - 存储类型：本地存储
  - 文件路径：/data/local_storage

- 点击「保存设置」，选择跳转到「前往用户管理设置」

- 对 root 用户进行编辑操作，选择「存储源授权」，保证「授予根目录」选项为 `/` 即可（开启允许使用）

  对其他用户的存储设置如上操作（开启允许使用哪个存储源即可）



## 3. 用户管理

新建用户，操作如：用户名、密码、用户默认权限配置、存储源授权等



## 4. 用户权限

在管理员后台，点击「用户管理」，可对用户进行编辑

根据需要设置：用户默认权限、存储源授权（重要）

<img src="assets\4-1.png">



> ps：存储源授权中的权限列表设置成跟「用户默权限」一致即可。若没配置，用户无权对存储进行相关操作



# 4、进阶配置

## 1. 修改web端口号

~~~bash
# 编辑配置文件
vim /opt/zfile/application.properties

# 修改server.port
server.port=8000

# 修改后重启 Z-File（防火墙开启8000端口）
/opt/zfile/bin/restart.sh
~~~



## 2. 配置开机自启

~~~bash
# 1. 创建 systemd 服务文件
cat > /etc/systemd/system/zfile.service << EOF
[Unit]
Description=ZFile Service
After=network.target syslog.target

[Service]
Type=simple
PrivateTmp=true
LimitNOFILE=65536
StandardOutput=journal
StandardError=journal
WorkingDirectory=/opt/zfile/
ExecStart=/opt/zfile/zfile/zfile --spring.config.location=/opt/zfile/application.properties
ExecReload=/bin/kill -HUP $MAINPID

SuccessExitStatus=143
Restart=on-failure
RestartSec=10s

[Install]
WantedBy=multi-user.target
EOF

# 2. 重新加载 systemd 配置
systemctl daemon-reload

# 3. 启动并设置开机自启
systemctl start zfile
systemctl enable zfile

# 4. 验证服务状态
systemctl status zfile
~~~



# 5、实测上传、下载速度

支持 pc、手机 上传、下载操作

<img src="assets\4-2.png">

<img src="assets\4-3.png">

<img src="assets\4-4.png">



# 6、Docker 方式安装

~~~bash
mkdir -p /data/local_storage
~~~

~~~bash
version: '3.3'
services:
  zfile:
    container_name: zfile
    restart: always
    ports:
      - '8000:8080'
    volumes:
      - '/opt/zfile/db:/root/.zfile-v4/db'
      - '/opt/zfile/logs:/root/.zfile-v4/logs'
      - '/data/local_storage:/data/file'
    image: swr.cn-north-1.myhuaweicloud.com/zfile-dev/zfile:latest
~~~

> ps：在web后台管理界面添加存储源时，文件路径需要选择容器内的路径（如：/data/file）

