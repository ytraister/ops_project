# 反向代理

反向代理是 Nginx 最核心的生产能力之一。客户端只接触 Nginx，真实后端由 Nginx 转发



重点配置项讲解

~~~nginx
upstream backend_api {
    server 10.0.0.11:8080;
    server 10.0.0.12:8080;
    keepalive 32;
}

server {
    listen 80;
    server_name api.example.com;

    location /api/ {
        proxy_http_version 1.1;
        proxy_set_header Host              $host;
        proxy_set_header X-Real-IP         $remote_addr;
        proxy_set_header X-Forwarded-For   $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;

        proxy_pass http://backend_api;
        proxy_redirect default;

        proxy_connect_timeout 5s;
        proxy_send_timeout    30s;
        proxy_read_timeout    30s;
    }
}

proxy_pass：把请求转给后端服务。它决定“去哪里”

proxy_set_header：把客户端信息带给后端。生产里最常见的是：
● Host $host：让后端看到原始域名，很多应用会依赖它做路由、回跳、生成链接
● X-Real-IP $remote_addr：记录真实客户端 IP
● X-Forwarded-For $proxy_add_x_forwarded_for：把代理链路上的 IP 追加进去，方便审计和排障
● X-Forwarded-Proto $scheme：告诉后端当前是 http 还是 https，做 HTTPS 回跳和重定向时很有用

proxy_redirect：改写后端返回的 Location / Refresh 头
如果后端返回的是自己的内网地址，default 常能把它改回外部入口地址；如果后端本来就返回相对路径，或者你不想改写，可以设为 off

proxy_connect_timeout：Nginx 连后端服务器的超时
这个超时偏短更合理，通常几秒即可，避免后端不可达时卡太久

proxy_send_timeout：Nginx 向后端发送请求的超时
适合控制请求体较大、后端接收慢时的等待时间

proxy_read_timeout：Nginx 等后端返回响应的超时
这是最常调的一个，接口耗时较长时要适当放大，但不要无限大
~~~

再补两个生产里常见的点：

1. `proxy_http_version 1.1`
   这是为了更好地支持长连接和上游复用。官方文档也明确提到，`1.1` 更适合 keepalive 场景
2. `upstream` 里的 `keepalive 32`
   这是给 Nginx 到后端的连接池做复用，减少频繁建连的开销。和 `proxy_http_version 1.1` 配合使用更常见



一个比较稳的判断方式是：

- 静态代理、简单转发：上面这套就够了
- 后端会跳转、会生成绝对地址：重点看 `proxy_redirect`
- 接口偶尔慢：重点调 `proxy_read_timeout`
- 后端压力大、连接多：加 `upstream keepalive`



# 安全控制(HTTPS)

什么是 **SSL流量加密** 呢？		**SSL对流量进行加密**，即：http协议 + ssl服务、配置ssl服务相关命令、生成证书

简而言之，就是将常用的 http 请求 **转变成https请求**。这两个之间的区别简单的来说两个都是HTTP协议，只不过https 是身披 SSL 外壳的 http



**HTTPS 是一种通过计算机网络进行安全通信的传输协议**。它经由HTTP进行通信，利用 SSL/TLS 建立全通信，加密数据包，确保数据的安全性

- SSL (Secure Sockets Layer) 安全套接层；
- TLS (Transport Layer Security) 传输层安全；

这两个是为网络通信提供安全及数据完整性的一种安全协议，TLS 和 SSL 在传输层和应用层对网络连接进行加密



## 1、SSL 相关指令

官网文档链接地址： https://nginx.org/en/docs/http/ngx_http_ssl_module.html

~~~NGINX
# 1. ssl
该指令用来在指定的服务器开启HTTPS，可使用 listen 443 ssl 这种方式来表示（通用写法）
server{
	listen 443 ssl;
}

# 2. ssl_certificate
为当前这个虚拟主机指定一个带有PEM格式的证书

# 3. ssl_certificate_key
该指令用来指定PEM secret key文件的路径

# 4. ssl_session_cache
# 默认值：ssl_session_cache  none;
该指令用来配置用于SSL会话的缓存
- off：禁用会话缓存，客户端不得重复使用会话；
- none：禁止使用会话缓存，客户端可以重复使用，但是并没有在缓存中存储会话参数；
- builtin：内置OpenSSL缓存，仅在一个工作进程中使用；
- shared：所有工作进程之间共享缓存，缓存的相关信息用name和size来指定；

# 5. ssl_session_timeout
# 默认值：ssl_session_timeout  5m;
开启SSL会话功能后，设置客户端能够反复使用储存在缓存中的会话参数时间

# 6. ssl_ciphers
# 默认值：ssl_ciphers  HIGH:!aNULL:!MD5;
指出允许的密码，密码指定为OpenSSL支持的格式

# 7. ssl_prefer_server_ciphers
# 默认值：ssl_perfer_server_ciphers  off;
该指令指定是否服务器密码优先客户端密码（一般实际开发让它开启）
~~~



## 2、SSL 案例

实际开发中就需要用到像阿里云官方证书申请的方式进行配置（还需提前准备好 **域名**），具体配置如下：

~~~NGINX
...
http {
    include       mime.types;
    default_type  application/octet-stream;

    sendfile        	on;
    keepalive_timeout  	65;

    server {
        listen 443 ssl;
        server_name www.ka2.fun;

        # 指定前面生成好的证书、密钥位置
        ssl_certificate         /etc/ssl/certs/www.ka2.fun.pem;
        ssl_certificate_key     /etc/ssl/certs/www.ka2.fun.key;

        # 设置ssl的会话缓存（shared表示所有的工作进程之间共享缓存、SSL缓存名称、1m一兆大小）
        ssl_session_cache       shared:SSL:1m;
        ssl_session_timeout     5m;

        # 允许的加密格式（目前流行的格式如下）
        ssl_ciphers 'EECDH+AESGCM:EDH+AESGCM:AES256+EECDH:AES256+EDH';
        ssl_protocols TLSv1.2 TLSv1.3;
        ssl_prefer_server_ciphers       on;

        location / {
            default_type text/plain;
            return 200 'hello k2';
        }
    }
}
~~~



# 负载均衡

早期的网站流量和业务功能都比较简单，单台服务器足以满足基本的需求，但是随着互联网的发展，业务流量越来越大并且业务逻辑也跟着越来越复杂，单台服务器的性能及单点故障问题就凸显出来了，因此需要多台服务器进行性能的水平扩展及避免单点故障出现。那么如何将不同用户的请求流量分发到不同的服务器上呢？

- 服务端接收请求的时候，超出了最高的并发处理能力，该如何解决？
- 服务端如果宕机了，该如何解决？



负载均衡的作用：

1. 解决服务器的高并发压力，提高应用程序的处理性能；

2. 提供故障转移，实现高可用；

3. 通过添加或减少服务器数量，增强网站的可扩展性；

4. 在负载均衡器上进行过滤，可以提高系统的安全性；



## 1、常用处理方式

**1、 用户手动模式**

这种方式比较原始，就是在网站主页上面提供不同线路、服务器链接方式，让用户来选择自己访问的具体服务器，来实现负载均衡。（选择节点如：广东电信下载）



**2、DNS 轮询方式**

DNS：域名系统（服务）协议（DNS）是一种分布式网络目录服务，主要用于域名与 IP 地址的相互转换

大多域名注册商都支持对同一个主机名添加多条A记录（即：一个域名可以绑定多个ip地址），这就是DNS轮询，DNS服务器将解析请求按照A记录的顺序，随机分配到不同的IP上，这样就能完成简单的负载均衡

DNS轮询的成本非常低，在一些不重要的服务器，被经常使用



如下是为某一个域名添加的IP地址，用2台服务器来做负载均衡

<img src="assets\2-1.png">

可以发现使用 DNS 来实现轮询，不需要投入过多的成本，但是 DNS 负载均衡存在明显的缺点：

1. **可靠性较低**
   DNS 轮询成本低，但如果其中一台服务器故障，DNS 缓存不会立刻更新，用户仍可能被分配到这台异常服务器，导致访问失败
2. **负载分配不均**
   DNS 轮询只是简单按顺序分配请求，无法根据服务器性能和实时状态做动态调整；同时本地和运营商缓存也会让部分用户在一段时间内始终访问同一台服务器



**3、四/七层负载均衡**

OSI 网络模型共分为七层（从用户发起请求到服务器接收需要经过七道工序）七层从上往下分别是应用层、表示层、会话层、传输层、网络层、数据链路层、物理层

所谓负载均衡分层，与OSI七层模型相对应。其中 七层负载均衡是指Nginx在应用层提供服务，四层表示Nginx在传输层提供服务



**3.1 四层负载均衡**
所谓四层负载均衡指的是OSI七层模型中的 **传输层**，主要是基于 IP+PORT 的负载均衡

原理是通过转发请求到后台的服务器，它只负责转发并且会记录当前连接是由哪个服务器处理的，后续这个连接的请求就由同一台服务器去处理，其实就是相当于长连接。这个长连接一旦打开就会一直处理连接的状态，它的性能就会非常的高了，四层是基于传输层的，主要基于 tcp 和 udp

实现四层负载均衡的方式：

- 硬件：F5 BIG-IP、Radware 等；

  <img src="assets\2-2.png">

- 软件：LVS、Nginx、HA proxy 等；

LVS 四层负载均衡：它是Linux内核的负载，和协议没什么关系，主要是负责转发一些请求的，它是基于 C/S 端的；

HA proxy 四层负载均衡：同样支持转发功能，并且灵活性非常高，除了做四层以外也能够做七层的负载均衡；

Nginx 四层负载均衡：既可以做负载均衡也可以做七层负载均衡，可以用于实现四层协议的转发、代理等等；



**3.2 七层负载均衡**

所谓七层负载均衡指的是OSI七层模型中的 **应用层**，主要是基于虚拟的 URL 或 主机IP 的负载均衡，是基于应用层的，是针对http协议的一个负载均衡

实现七层负载均衡的方式：

- 软件：Nginx、HA proxy、Apache等；

Nginx 七层负载均衡：对 http 协议 或者 邮箱协议 做负载均衡，性能强劲；

HA proxy 七层负载均衡：灵活性很高；

Apache 七层负载均衡：灵活性不高，并发达到百万级的话性能会非常地差；



**3.3 四/七层负载均衡区别**

- 四层负载均衡数据包是在底层就进行了分发，而七层负载均衡数据包则在最顶端进行分发，所以四层负载均衡的效率比七层负载均衡的要高；
- 四层负载均衡不识别域名，而七层负载均衡识别域名；
- 实际环境采用的模式：四层做负载一般会使用LVS，Nginx更适合做七层负载；
- 四层负载均衡主要适用于处理基于 tcp、udp 协议，**重点是用于转发请求，并不是处理请求**；七层一般用于处理 http 协议的，适用于web服务器；七层是会处理请求的，比如它可以去处理静态资源的一些内容，可以进行压缩或者缓存；

> ps：
>
> 除了四层和七层负载以外，其实还有二层、三层负载均衡
>
> 二层是在数据链路层基于mac地址来实现负载均衡，三层是在网络层一般采用虚拟IP地址的方式实现负载均衡



## 2、七层负载均衡

Nginx 要实现七层负载均衡需要用到 **proxy_pass代理模块** 配置

Nginx 默认安装支持这个模块，不需要再做任何处理（企业一般使用七层负载均衡较多！）

Nginx 的七层负载均衡是 **在Nginx的反向代理基础上** 把用户的请求根据指定的 **算法（负载均衡算法）**分发到一组【**upstream虚拟服务池**】



### 1. 基本指令

**upstream 指令**

==该指令是用来定义一组服务器，它们可以是监听不同端口的服务器，并且也可以是同时监听 TCP 和 Unix socket 的服务器==。服务器可以指定不同的权重，默认为1

| **语法**            | **默认值** | **位置** |
| ------------------- | ---------- | -------- |
| upstream name {...} | -          | http     |



**server 指令**

该指令用来指定后端服务器的名称和一些参数，可以使用：域名、IP、端口 或者 unix socket

| **语法**                  | **默认值** | **位置** |
| ------------------------- | ---------- | -------- |
| server name [paramerters] | -          | upstream |



**案例**

还是使用两台服务器，都安装 Nginx。一台 Nginx 负载均衡服务器（100.102），一台 Web 服务器（100.103）

<img src="assets\2-3.png">

Nginx 负载均衡服务器（100.102）

~~~
# upstream、server编写在http中
upstream backend{              		# 将要访问的服务器地址分发到一组【upstream虚拟服务池】
	server 192.168.100.103:9001;
	server 192.168.100.103:9002;
	server 192.168.100.103:9003;
}
server {
	listen 8083;
	server_name localhost;
	location /{
		proxy_pass http://backend;	# 自定义服务组名称
	}
}
~~~

Web服务器（100.103）

~~~
server {
	listen 9001;
	server_name localhost;
	default_type text/plain;
	location / {
		return 200 '192.168.100.103:9001';
	}
}
server {
	listen 9002;
	server_name localhost;
	default_type text/plain;
	location / {
		return 200 '192.168.100.103:9002';
	}
}
server {
	listen 9003;
	server_name localhost;
	default_type text/plain;
	location / {
		return 200 '192.168.100.103:9003';
	}
}
~~~

结果

~~~
[root@localhost conf]# curl 192.168.100.102:8081
192.168.100.103:9001
[root@localhost conf]# curl 192.168.100.102:8081
192.168.100.103:9002
[root@localhost conf]# curl 192.168.100.102:8081
192.168.100.103:9003
~~~



### 2. 状态处理

代理服务器在负责均衡调度中的状态有以下几个：

| **状态**     | **概述**                          |
| ------------ | --------------------------------- |
| down         | 当前的server暂时不参与负载均衡    |
| backup       | 预留的备份服务器                  |
| max_fails    | 允许请求失败的次数                |
| fail_timeout | 经过max_fails失败后, 服务暂停时间 |
| max_conns    | 限制最大的接收连接数              |



**down**

将服务器标记为永久不可用，那么该代理服务器将不参与负载均衡

~~~
upstream backend{
	server 192.168.100.103:9001 down;
	server 192.168.100.103:9002
	server 192.168.100.103:9003;
}
server {
	listen 8081;
	server_name localhost;
	location /{
		proxy_pass http://backend;
	}
}

# 该状态一般会对需要停机维护的服务器进行设置
~~~



**backup**

将服务器标记为备份服务器，当主服务器不可用时，将用来传递请求

~~~
upstream backend{
	server 192.168.100.103:9001 down;
	server 192.168.100.103:9002 backup;
	server 192.168.100.103:9003;
}
server {
	listen 8081;
	server_name localhost;
	location /{
		proxy_pass http://backend;
	}
}

# 可测试将100.103web服务器的9003端口禁止，这样代理服务器就会往9002端口进行访问了
~~~



**max_conns**

max_conns=number：用来设置代理服务器同时活动链接的最大数量，默认为0，表示不限制

使用该配置可以根据后端服务器处理请求的并发量来进行设置，防止后端服务器被压垮



**max_fails** 和 **fail_timeout**

max_fails=number：设置允许请求代理服务器失败的次数，默认为1

fail_timeout=time：设置经过 max_fails 失败后，服务暂停的时间，默认是10秒

~~~
upstream backend{
	server 192.168.100.103:9001 down;
	server 192.168.100.103:9002 backup;
	server 192.168.100.103:9003 max_fails=3 fail_timeout=15;
}
server {
	listen 8081;
	server_name localhost;
	location /{
		proxy_pass http://backend;
	}
}
~~~



### 3. 算法

Nginx 支持多种负载均衡算法，每种算法适用于不同的场景和需求。以下是 Nginx 常用的几种负载均衡算法：

> 在 upstream 中使用

| **算法名称** | **说明**         |
| ------------ | ---------------- |
| 轮询         | 默认方式         |
| weight       | 权重方式         |
| ip_hash      | 依据ip分配方式   |
| least_conn   | 依据最少连接方式 |
| url_hash     | 依据URL分配方式  |
| fair         | 依据响应时间方式 |



#### a. 轮询

是 upstream 模块负载均衡默认的策略。==每个请求会按时间顺序逐个分配到不同的后端服务器==

轮询不需要额外的配置。当所有服务器都被分配了一次请求后，重新开始下一轮分配

~~~
upstream backend{
	server 192.168.100.103:9001;
	server 192.168.100.103:9002;
	server 192.168.100.103:9003;
}
server {
	listen 8081;
	server_name localhost;
	location /{
		proxy_pass http://backend;
	}
}

# 默认就是轮询方式
~~~



#### b. 权重

weight = number：用来设置服务器的权重，默认为1，权重数据越大，被分配到请求的几率越大

该权重值，主要是针对实际工作环境中不同的后端服务器硬件配置进行调整的，所以此策略比较适合服务器的硬件配置差别比较大的情况

这里的权重数值大小并不是谁大就一定被分配到，而是以比例的方式被分配。如：10:5:3 的比例

~~~
upstream backend{
	server 192.168.100.103:9001 weight=10;
	server 192.168.100.103:9002 weight=5;
	server 192.168.100.103:9003 weight=3;
}
server {
	listen 8081;
	server_name localhost;
	location /{
		proxy_pass http://backend;
	}
}
~~~



#### c. ip_hash

当对后端的多台动态应用服务器做负载均衡时，ip_hash 指令能够将某个客户端IP的请求通过哈希算法定位到同一台后端服务器上

这样，当来自某一个IP的用户在后端Web服务器A上登录后，在访问该站点的其他URL，能保证其访问的还是后端web服务器A【==解决了session不共享的问题（每访问一个服务器要登录记录一次session）==】

~~~
upstream backend{
	ip_hash;
	server 192.168.100.103:9001;
	server 192.168.100.103:9002;
	server 192.168.100.103:9003;
}
server {
	listen 8081;
	server_name localhost;
	location /{
		proxy_pass http://backend;
	}
}
~~~

需要额外多说一点的是使用 ip_hash 指令无法保证后端服务器的负载均衡，可能导致有些后端服务器接收到的请求多，有些后端服务器接收的请求少，而且设置后端服务器 **权重等方法将不起作用**。

解决方法：把所有的用户登录信息都放到 redis 中，服务器认证用户是否登录，就不用用到自身的 session 查询，而直接到 redis 中判断即可，也可以解决 session 不共享的问题！！！（如下图所示）

<img src="assets\2-4.png">



#### d. 最少连接数

最少连接（least_conn），把请求转发给连接数较少的后端服务器

轮询算法是把请求平均的转发给各个后端，使它们的负载大致相同；但是，有些请求占用的时间很长，会导致其所在的后端负载较高。这种情况下，least_conn 这种方式就可以达到更好的负载均衡效果

~~~
upstream backend{
	least_conn;
	server 192.168.100.103:9001;
	server 192.168.100.103:9002;
	server 192.168.100.103:9003;
}
server {
	listen 8081;
	server_name localhost;
	location /{
		proxy_pass http://backend;
	}
}
~~~

此负载均衡策略适合请求处理时间长短不一造成服务器过载的情况

<img src="assets\2-5.png">



#### e. url_hash

**按访问 url 的 hash 结果来分配请求**，使每个 url 定向到同一个后端服务器，要配合缓存命中来使用

同一个资源多次请求，可能会到达不同的服务器上，导致不必要的多次下载，缓存命中率不高，以及一些资源时间的浪费。而使用 url_hash，可以使得同一个 url（也就是同一个资源请求）会到达同一台服务器，一旦缓存住了资源，再此收到请求，就可以从缓存中读取

~~~
upstream backend{
  hash $request_uri;                # $request_uri为nginx内置变量 获取请求的uri地址
  server 192.168.100.103:9001;
  server 192.168.100.103:9002;
  server 192.168.100.103:9003;
}
server {
  listen 8081;
  server_name localhost;
  location /{
    proxy_pass http://backend;
  }
}
~~~

访问地址如下：

~~~
http://192.168.200.133:8083/a
http://192.168.200.133:8083/b
http://192.168.200.133:8083/c
~~~

<img src="assets/2-6.png">

### 4. 案例

**案例一：对所有请求实现一般轮询规则的负载均衡**

~~~
upstream backend{
	server 192.168.100.103:9001;
	server 192.168.100.103:9002;
	server 192.168.100.103:9003;
}
server {
	listen 8081;
	server_name localhost;
	location /{
		proxy_pass http://backend;
	}
}
~~~



**案例二：对所有请求实现加权轮询规则的负载均衡**

~~~
upstream backend{
	server 192.168.100.103:9001 weight=7;
	server 192.168.100.103:9002 weight=5;
	server 192.168.100.103:9003 weight=3;
}
server {
	listen 8081;
	server_name localhost;
	location /{
		proxy_pass http://backend;
	}
}
~~~



**案例三：对特定资源实现负载均衡（100.103 添加 9004 的server块）**

~~~
upstream videobackend{
	server 192.168.100.103:9001;
	server 192.168.100.103:9002;
}
upstream filebackend{
	server 192.168.100.103:9003;
	server 192.168.100.103:9004;
}
server {
	listen 8082;
	server_name localhost;
	location /video/ {
		proxy_pass http://videobackend;
	}
	location /file/ {
		proxy_pass http://filebackend;
	}
}
# 测试访问： http://192.168.100.102:8082/video/ 、http://192.168.100.102:8082/file/
~~~



**案例四：对不同域名实现负载均衡**

~~~
upstream itcastbackend{
	server 192.168.100.103:9001;
	server 192.168.100.103:9002;
}
upstream itheimabackend{
	server 192.168.100.103:9003;
	server 192.168.100.103:9004;
}
server {
	listen	8083;
	server_name www.itcast.cn;		     	# 测试中可以使用hosts修改主机域名来用
	location / {
		proxy_pass http://itcastbackend;
	}
}
server {
	listen	8084;
	server_name www.itheima.cn;
	location / {
		proxy_pass http://itheimabackend;
	}
}

# 执行结果
[root@localhost conf]# curl www.itcast.cn:8083
192.168.100.103:9001
[root@localhost conf]# curl www.itcast.cn:8083
192.168.100.103:9002
[root@localhost conf]# curl www.itheima.cn:8084
192.168.100.103:9003
[root@localhost conf]# curl www.itheima.cn:8084
192.168.100.103:9004
~~~



## 3、四层负载均衡

Nginx 在1.9之后，==增加了一个 stream 模块，用来实现四层协议的转发、代理、负载均衡等==

stream 模块的用法跟 http 的用法类似，允许我们配置一组 TCP 或者 UDP 等协议的监听，然后通过 proxy_pass 来转发我们的请求，通过 upstream 添加多个后端服务，实现负载均衡。

 

四层协议负载均衡的实现，一般都会用到 LVS、HAProxy、F5 等，要么很贵要么配置很麻烦

而 Nginx 的配置相对来说更简单，更能快速完成工作（**目前 Nginx 四层负载均衡使用不多，了解即可**）



**添加 stream 模块的支持**

Nginx 默认是没有编译这个模块的，需要使用到 stream 模块，那么需要在编译的时候加上 ==--with-stream==

```shell
# 到nginx的源码路径下
cd /root/nginx/core/nginx-1.16.1/

# 查看nginx已添加的模块
nginx -V

# 若查无nginx已添加的模块，直接执行如下
./configure --with-stream

# 若查到nginx有已添加的模块，拷贝已添加的内容，再添加一条该Nginx模块，如下：
./configure --prefix=/usr/local/nginx --xxxx ... --with-stream

# 编译安装
make && make install
```



### 1. 基本指令

**stream**

该指令提供在其中指定流服务器指令的配置文件上下文。和 **http 指令** 同级

| 语法        | 默认值 | 位置 |
| ----------- | ------ | ---- |
| stream{...} | -      | main |

**upstream**

该指令和 http 中的 upstream 指令是类似的



### 2. 案例

**需求分析**

<img src="assets\2-7.png" width="80%">



**案例一：访问 redis**

》192.168.100.103 服务器上操作：

1. 准备两个 redis 并安装，端口分别是 6378、6379

```shell
# 1、将上传的redis安装包进行解压缩
tar -zxf redis-4.0.14.tar.gz

# 2、进入redis的安装包
cd redis-4.0.14

# 3、使用make和install进行编译和安装（PREFIX参数用于指定redis需要安装到哪个路径下）
make PREFIX=/usr/local/redis/redis01 install

# 4、拷贝redis配置文件redis.conf到/usr/local/redis/redis01目录中
cp redis.conf /usr/local/redis/redis01
```

```shell
# 5、cd到/usr/local/redis/redis01修改redis.conf配置文件
port  6379          # redis的端口
daemonize yes       # 后台启动redis
bind 0.0.0.0	    # 把bind中的127.0.0.1改为0.0.0.0
```

```shell
# 6、将redis01复制一份为redis02
cd /usr/local/redis
cp -r redis01 redis02
```

```shell
# 7、将redis02文件文件夹中的redis.conf进行修改
port  6378          # redis的端口
daemonize yes      	# 后台启动redis
bind 0.0.0.0	    # 把bind中的127.0.0.1改为0.0.0.0
```

```shell
# 8、分别启动，即可获取两个Redis，并查看
cd /usr/local/redis/redis01/bin
./redis-server ../redis.conf

cd /usr/local/redis/redis02/bin
./redis-server ../redis.conf

ps -ef |grep redis
```

<img src="assets/2-8.png">



2. 连接 redis，并添加数据key

```shell
# 连接redis命令：redis-cli -h ip地址 -p 端口号
# 添加数据命令：set key value

[root@localhost ~]# cd /usr/local/redis/redis01/bin/
[root@localhost bin]# ./redis-cli -h 127.0.0.1 -p 6379
127.0.0.1:6379> set itheima itcast
OK
127.0.0.1:6379> exit

[root@localhost bin]# ./redis-cli -h 127.0.0.1 -p 6378
127.0.0.1:6378> set itheima TOM
OK
127.0.0.1:6378> exit
```



》192.168.100.102 服务器上操作：

1. 编辑 nginx.conf 文件，将请求分发到不同的 Redis 服务器上

```nginx
events {
    worker_connections  1024;
}

stream {
    upstream redisbackend {
        server 192.168.100.103:6379;
        server 192.168.100.103:6378;
    }
    server {
        listen 81;
        proxy_pass redisbackend;  # 与七层负载均衡不同，不需要加‘http://’，四层走的长连接方式
    }
}

http {
    include       mime.types;
    ...
}
```

2. 安装 redis 客户端，使用 100.102 的81端口去连接 redis，访问前面配置的 itheima 的值

```shell
# 1、将上传的redis安装包进行解压缩（同redis一个安装包）
tar -zxf redis-4.0.14.tar.gz

# 2、进入redis的安装包
cd redis-4.0.14

# 3、使用make和install进行编译和安装（PREFIX参数用于指定redis需要安装到哪个路径下）
make PREFIX=/usr/local/redis install

# 4、拷贝redis配置文件redis.conf到/usr/local/redis目录中
cp redis.conf /usr/local/redis
```

3. 使用 100.102 的81端口去连接 redis，访问前面配置的 itheima 的值

> 如果返回：itcast，则表示连接到 100.103 的6379端口
>
> 如果返回：TOM，则表示连接到 100.103 的6378端口



> ps：该配置与连接方法同 nginx 配置 socket 类似！！！



**案例二：访问 tomcat**

》192.168.100.103 服务器上操作：

1. 准备 Tomcat、jdk 并安装

```SHELL
# 1、将上传的tomcat安装包进行解压缩
tar -zxf apache-tomcat-8.5.56.tar.gz

# 2、jdk环境部署，上传jdk安装文件，解压并移动到/usr/local/java路径下
tar -zxf jdk-8u261-linux-x64.tar.gz 
mv jdk1.8.0_261/ /usr/local/java
```

```shell
# 3、编辑 /etc/profile 文件
cat >> /etc/profile <<"EOF"
###java###
export JAVA_HOME=/usr/local/java
export JRE_HOME=/usr/local/java/jre
export PATH=$PATH:/usr/local/java/bin
export CLASSPATH=./:/usr/local/java/lib:/usr/local/java/jre/lib
EOF
```

```shell
# 4、让环境变量生效
source /etc/profile
java -version
```

```shell
# 5、进入tomcat的bin目录
cd apache-tomcat-8.5.56/bin
./startup.sh
ps -ef |grep tomcat
```

2. 浏览器输入 http://192.168.100.103:8080 端口进入到 Tomcat 的界面

<img src="assets/2-9.png">



》192.168.100.102 服务器上操作：

1. 编辑 nginx.conf 文件，将请求分发到 Tomcat 服务器上

```nginx
events {
    worker_connections  1024;
}

stream {
     upstream tomcatbackend {
        server 192.168.200.146:8080;
    }
    server {
        listen 82;
        proxy_pass tomcatbackend;
    }
}

http {
    include       mime.types;
    ...
}
```

2. 浏览器输入 http://192.168.100.102:82 ，即可跳转到前面配置好的 100.103 的tomcat界面