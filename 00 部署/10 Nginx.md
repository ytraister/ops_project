# Nginx

应用场景：

- 静态资源（部署静态web应用。基本配置指令、配置优化、gzip压缩、缓存、跨域、防盗链）
- 地址重写（rewrite相关命令。使用场景：域名跳转、域名镜像、独立域名、合并目录、防盗链）
- 动静分离（nginx处理静态，其他如apache等后端web应用处理动态）
- 反向代理（proxy_pass相关命令）
- 安全控制HTTPS（ssl加密。证书申请、配置https实例）
- 缓存集成（web缓存服务）
- 高可用集群（主从配置、双主配置）
- 负载均衡（四层负载、七层负载的原理、区别与使用）
  - 七层负载：
    - 指令：upstream、server配合使用
    - 调度状态：down、backup、max_fails、fail_timeout、max_conns
    - 策略：一般轮询、权重、ip_hash、最少连接数、url_hash、fair
  - 四层负载：
    - 指令：stream模块支持
    - 其他：socket、websocket配置

- 其他补充：
  - 制作下载站点
  - 用户认证



# 1、Nginx 安装

## 1. 源码方式安装

以 CentOS 系统为例

~~~shell
# 1、安装资源库、下载nginx包
yum install -y gcc pcre pcre-devel zlib zlib-devel openssl openssl-devel
cd /tmp
wget http://nginx.org/download/nginx-1.16.1.tar.gz 

# 2、解压缩
tar -xzf nginx-1.16.1.tar.gz

# 3、进入资源文件中，发现configure
cd nginx-1.16.1
./configure

# 若需要部署其他插件资源（如：ssl等），可以在configure中添加参数
# 后续添加插件也是在这操作，新的插件要连带这老的插件一起configure部署
./configure --prefix=/usr/local/nginx \
            --with-http_ssl_module \
            --with-http_realip_module \
            --with-http_stub_status_module \
            --with-stream

# 4、编译、安装
make && make install

# 5、查看是否加载成功
/usr/local/nginx/sbin/nginx -V
~~~



**将 Nginx命令 配置到系统环境**

~~~shell
# 1、修改/etc/profile文件
vim /etc/profile

# 2、在最后一行添加
export PATH=$PATH:/usr/local/nginx/sbin

# 3、使之立即生效
source /etc/profile

# 4、查看nginx版本
nginx -v 
~~~



**配置为系统服务**

~~~shell
sudo vi /etc/systemd/system/nginx.service
~~~

~~~shell
[Unit]
Description=Nginx HTTP Server
After=network.target

[Service]
Type=forking
ExecStart=/usr/local/nginx/sbin/nginx
ExecReload=/usr/local/nginx/sbin/nginx -s reload
ExecStop=/usr/local/nginx/sbin/nginx -s stop

[Install]
WantedBy=multi-user.target
~~~

~~~shell
sudo systemctl daemon-reload
sudo systemctl enable nginx.service
sudo systemctl start nginx.service
~~~



**验证配置并访问web**

~~~shell
nginx -t
~~~

访问 http://localhost:80



## 2. Docker方式安装

提前拷贝好 nginx.conf 文件到指定的存放目录下（如下面的路径：/usr/local/nginx/config/nginx.conf）

~~~shell
[root@docker nginx]# pwd
/usr/local/nginx

[root@docker nginx]# tree    
tree
.
├── certs
├── config
│   ├── conf.d
│   └── nginx.conf
├── docker-compose.yaml
├── html
│   └── index.html
└── logs
~~~

~~~~shell
[root@docker nginx]# cat docker-compose.yaml 
version: "3"
services:
  nginx:
    image: nginx:1.23-alpine
    container_name: nginx
    restart: always
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./config/nginx.conf:/etc/nginx/nginx.conf:ro
      - ./config/conf.d:/etc/nginx/conf.d
      - ./html:/usr/share/nginx/html
      - ./logs:/var/log/nginx
      - ./certs:/etc/ssl/certs
    environment:
      - TZ=Asia/Shanghai
~~~~



## 3. 常用命令

1. 启用与停止

   ```shell
   nginx                     # 启动Nginx
   nginx -s stop             # 立即停止
   nginx -s quit             # 优雅停止（处理完当前请求后退出）
   ```

2. 重载配置

   ```shell
   nginx -s reload           # 重新加载配置文件（不中断服务）
   nginx -t                  # 测试配置文件语法是否正确
   ```

3. 日志管理

   ```shell
   # 切割日志（需配合cron定时任务）
   mv /var/log/nginx/access.log /var/log/nginx/access_$(date +%Y%m%d).log
   nginx -s reopen           # 重新打开日志文件
   ```

4. 查看进程与版本

   ```shell
   ps aux | grep nginx       # 查看Nginx进程
   nginx -v                  # 查看版本
   nginx -V                  # 查看编译参数及模块信息
   ```



# 2、目录结构分析

源码方式安装的 Nginx 目录结构如下：

```bash
conf（nginx 所有配置文件目录）
- nginx.conf				# Nginx的核心配置文件

html（存放 nginx 自带的两个静态的 html 页面）
- 50x.html					# 访问失败后的失败页面
- index.html			 	# 成功访问的默认首页

logs（日志文件目录）
- access.log			  	# nginx请求访问的日志文件
- error.log                 # nginx请求失败的日志文件
- nginx.pid                 # nginx启动进程id文件

sbin（存放执行程序文件 nginx）
- nginx						# 用来控制Nginx的启动和停止等相关的命令
```



# 3、配置文件基础

Nginx 的核心配置文件默认是放在 ==/usr/local/nginx/conf/nginx.conf==

默认配置内容如下：

```nginx
# 全局块，配置影响全局的参数，如用户、进程数、日志路径等
worker_processes  1;

# events块，配置网络连接相关参数
events {
    worker_connections  1024;
}

# http块，是nginx服务器配置中的重要部分，代理、缓存、日志记录、第三方模块配置等
http {
	include       		mime.types;
    default_type  		application/octet-stream;
    sendfile        	on;
	keepalive_timeout  	65;

    # server块，是nginx配置和虚拟主机相关的内容
    server {
        listen       	80;
        server_name  	localhost;
        
        # location块，基于nginx服务器接收请求字符串与location后面的值进行匹配，对特定请求进行处理
        location / {
            root   		html;
            index  		index.html index.htm;
        }
        error_page   	500 502 503 504  /50x.html;
        location = /50x.html {
            root  		html;
        }
    }
}
```

> 总结：
>
> - nginx.conf 配置文件中默认有三大块：全局块、events块、http块；
>
> - 而 http块 可以配置多个 server块，每个 server块 又可以配置多个 location块；



## 1. 全局块

配置影响全局的参数，如用户、进程数、日志路径等

```nginx
user  nginx;                					# 运行Nginx的用户和组
worker_processes  auto;     					# 工作进程数（通常设为CPU核心数）
error_log  /var/log/nginx/error.log warn;      	# 错误日志路径及级别
pid        /var/run/nginx.pid;                  # 进程PID文件路径

# 其他指令：
# daemon：设定Nginx是否以守护进程的方式启动；
# include：用来引入其他配置文件，使Nginx的配置更加灵活；
```



## 2. events块

配置网络连接相关参数

```nginx
# events块配置实例：
events{
    accept_mutex on;				# 用来设置Nginx网络连接序列化
    multi_accept on;				# 用来设置是否允许同时接收多个网络连接
    worker_commections 1024;		# 单个工作进程的最大并发连接数
    use epoll;						# 使用高效的事件模型（Linux）
}
```



## 3. http块

定义 HTTP 服务的全局配置，可包含多个 ==server== 块（虚拟主机）

```nginx
http {
    include       /etc/nginx/mime.types;       		# 包含MIME类型定义文件
    default_type  application/octet-stream; 		# 默认响应前端请求类型

    # 用来指定日志的输出格式
    log_format  main  '$remote_addr - $remote_user [$time_local] "$request" '
                      '$status $body_bytes_sent "$http_referer" '
                      '"$http_user_agent" "$http_x_forwarded_for"';

    access_log  /var/log/nginx/access.log  main; 	# 访问日志路径

    sendfile        on;          					# 启用高效文件传输模式
    keepalive_timeout  65;       					# 客户端长连接超时时间

    # 包含其他配置文件（如虚拟主机配置）
    include /etc/nginx/conf.d/*.conf;
}
```



## 4. server块

即：虚拟主机。定义单个网站的监听端口、域名、路由规则等

```nginx
server {
    listen       80;            				# 监听端口
    server_name  example.com;   				# 域名或IP

    location / {								# 路由匹配规则
        root   /usr/share/nginx/html;  			# 静态资源根目录路径
        index  index.html index.htm;   			# 默认首页
    }

    error_page  500 502 503 504  /50x.html;		# 错误页面配置
    location = /50x.html {
        root   /usr/share/nginx/html;
    }
}
```



# 4、常见应用场景

## 1. 静态资源服务

~~~nginx
location /static/ {
    alias /data/static/;    	# 路径映射（末尾必须加/）
    expires 30d;            	# 设置缓存过期时间
    access_log off;         	# 关闭访问日志
}
~~~



## 2. URL重写

~~~nginx
location /old/ {
    rewrite ^/old/(.*)$ /new/$1 permanent;  		# 永久重定向
}

# 正则匹配示例
location ~ ^/user/(\d+) {
    rewrite ^/user/(\d+) /profile?id=$1 last;
}
~~~

~~~nginx
# 也可以配合proxy_pass
# 前端请求 /api/v1/users，后端路径为 /users，Nginx 通过路径重写将其转换为/users
server {
    location /api/v1/ {
        proxy_pass http://localhost:1337/;
        rewrite ^/api/v1/(.*)$ /$1 break;
    }
}
# 效果：/api/v1/users 请求被转发到 http://localhost:1337/users，无缝对接前后端路径差异
~~~



## 3. 反向代理

~~~nginx
location /api/ {
    proxy_pass http://backend_server;  			# 转发到后端服务器
    proxy_set_header Host $host;       			# 传递原始请求头
    proxy_set_header X-Real-IP $remote_addr;
}
~~~



## 4. HTTPS配置

~~~nginx
server {
    listen 443 ssl;
    server_name example.com;

    ssl_certificate      /etc/ssl/certs/example.com.crt;  		# 证书路径
    ssl_certificate_key  /etc/ssl/private/example.com.key;

    ssl_session_cache    shared:SSL:10m;       	# SSL会话缓存
    ssl_session_timeout  10m;                 	# 会话超时时间

    # 安全协议配置
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    ssl_prefer_server_ciphers on;

    location / {
        root   /usr/share/nginx/html;
        index  index.html;
    }
}
~~~



## 5. 负载均衡

~~~nginx
upstream backend_server {
    server 10.0.0.1:8080 weight=3;  	# 权重分配
    server 10.0.0.2:8080;
    server 10.0.0.3:8080 backup;    	# 备用服务器
}

server {
    location / {
        proxy_pass http://backend_server;
    }
}
~~~



## 6. websocket 配置

作用：支持 WebSocket 长连接，常用于 **实时通信**、**投票系统** 和 **在线聊天**

场景：WebSocket 连接需要保持长连接，反向代理要确保不关闭 TCP 连接

效果：用户连接 wss://example.com/socket，Nginx 保持与后端的 WebSocket 连接

[Nginx配置WebSocket （包含nginx-ingress-controller） - 流年晕开时光 - 博客园](https://www.cnblogs.com/deny/p/14918548.html)

~~~nginx
# 举例：
http {
	location /link_ws_quote {
		proxy_pass https://quote.node01.b2b.hk.toapi.cn/Push;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        
        proxy_set_header Host quote.node01.b2b.hk.toapi.cn;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        
        proxy_read_timeout 3600s;
        proxy_send_timeout 3600s;
    }
}

# 心得：
# 配置中的proxy_set_header参数，Host需要指定详细地址（默认为$host）
# 如：proxy_set_header       Host quote.node01.b2b.hk.toapi.cn;
~~~



## 7. socket 配置

~~~nginx
# 另存为stream.conf文件
stream {
	# TCP转发
    upstream socket_server {
        server 47.243.77.184:31301 weight=1;	# 目标地址
    }
    server {
        listen 31301;							# 本地监听端口
        proxy_pass socket_server;
    }
}
~~~

~~~nginx
# 在nginx.conf文件中引用它
worker_processes  1;
events {
    worker_connections  1024;
}
# 加载 stream 配置（必须在 http 块之外，与http同级）
include /usr/local/nginx/conf/stream.conf;

http {
	...
}
~~~



## 8. 限流和防DDoS攻击

作用：通过限制每秒的请求数量，保护后端服务器，防止 DDoS 攻击

场景：只允许每个 IP 每秒 10 个请求，超过则返回 `429 Too Many Requests`

效果：每个 IP 每秒最多 10 个请求，额外的 20 个请求将排队，超出部分将返回 `429 Too Many Requests`

~~~nginx
http {
    limit_req_zone $binary_remote_addr zone=api_limit:10m rate=10r/s;

    server {
        location /api/ {
            limit_req zone=api_limit burst= nodelay;
            proxy_pass http://localhost:1337;
        }
    }
}
~~~



# 5、补充&参考

[Nginx运维篇——Nginx的日志介绍 - moutory - 博客园](https://www.cnblogs.com/moutory/p/17752682.html)  

[终于搞懂了Nginx反向代理！-腾讯云开发者社区-腾讯云](https://cloud.tencent.com/developer/article/2529621)