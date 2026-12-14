# 静态资源部署

静态资源：服务器端真实存在且能直接拿来展示一些文件，比如：常见的 html页面、css文件、js文件、图片、视频等资源；



## 1、server 配置指令

### 1. listen 

端口监听

```shell
listen 127.0.0.1:8000		# listen localhost:8000 监听指定的ip和端口
listen 127.0.0.1			# 监听指定ip的所有端口
listen 8000					# 监听指定端口上的连接
listen *:8000				# 监听指定端口上的连接
```



### 2. server_name

主机服务名称（精确匹配、通配符匹配、正则表达式匹配）

1、精确匹配：使用网站域名访问；

2、通配符匹配：通配符 ==*==，但需要注意的是通配符不能出现在域名的中间；

> - 可以是：		\*.itcast.cn 	www.itcast.\*
> - 不可以是：	www.\*.cn 	www.itcast.c*

3、正则表达式匹配：以 ==~== 作为正则表达式字符串的开始标记（~后面不能加空格）；

> - ~：区分大小写的正则匹配
> - ~*：不区分大小写的正则匹配
> - ^~：前缀匹配

~~~bash
# 举例：
server_name  localhost;
server_name  apppro.erpq7.com;
~~~



### 3. location

用于定义一个处理 HTTP 请求的区块，它指定了如何处理匹配特定URI（统一资源标识符）的请求

匹配顺序：

- **完全匹配：=**，优先级最高。一旦匹配成功，则停止搜索其他 localtion 的匹配项；
- **常规字符串：^~ 和 普通匹配**，遵循最长命中规则，优先使用匹配最长的结果；
- **正则表达式**；

~~~
# 语法
[ = |~ | ~* | ^~ | @ ] /uri/    # uri 是指匹配路径、[ =| ~ | ~* | ^~ | @ ] 是指匹配规则（可选）
 
# 说明
= : 完全匹配，表示精确匹配后面的url；
^~ : 无正则普通匹配（ ^ 表示“非”，~ 表示“正则”，字符意思是：不会继续匹配正则），表示普通字符匹配，如果该选项匹配，只匹配该选项。一般用来匹配目录；
/ : 普通匹配（/xxx）；
~ : 表示正则匹配，区分大小写；
~* : 表示正则匹配，不区分大小写；
@ : “@” 定义一个命名的 location，使用在内部定向时，例如 error_page；
~~~

~~~nginx
# 举例：
location /abc {
  default_type text/plain;
  return 200 "access success";
}

location =/abc {
  default_type text/plain;
  return 200 "access success";
}

location ~^/abc\w$ {
  default_type text/plain;
  return 200 "access success";
}
~~~



### 4. root/alias 

请求资源的目录

- root 的处理结果是：root路径 + location路径；
- alias 的处理结果是：使用 alias路径 替换 location路径；

~~~
# 举例：
# 已知有 /usr/local/nginx/html/images/mv.png 文件存在
# 需要访问图片地址 http://192.168.200.133/images/mv.png

# 案例一
location /images {
  root /usr/local/nginx/html;
}
# 将会拼接路径，去/usr/local/nginx/html/images/下找对应文件或图片资源


# 案例二
location /images {
  alias /usr/local/nginx/html/images;
}
# 将会直接用 alias 指定的路径下找对应文件或图片资源
~~~



### 5. index 

用于设置网站的默认首页

index后面可以跟多个设置，若访问时没有指定具体访问资源，则会从第一个设置依次进行查找，找到匹配的资源为止

~~~shell
# 举例
location / {
  root /usr/local/nginx/html;
  index index.html index.htm;
}

# 通过 http://ip:port/ 访问该location的时候
# 地址后面如果不添加任何内容，则默认依次访问index.html和index.htm
~~~



### 6. error_page 

网站错误页面

用于设置错误页面的响应，当服务器遇到指定的错误代码时，会返回相应的URI作为错误页面

~~~
# 语法
error_page code … [=[response]] uri;
~~~

```nginx
# 举例

# 案例一
# 可以指定具体跳转的地址
server {
  error_page 404 http://www.itcast.cn;
}

# 案例二
# 可以指定重定向地址
server{
  error_page 404 /50x.html;
  error_page 500 502 503 504 /50x.html;
  location =/50x.html{
    root html;
  }
}

# 案例三
# 使用 location 的@符号完成错误信息展示（文字展示）
server{
  error_page 404 @jump_to_error;
  location @jump_to_error {
    default_type text/plain;
    return 404 'Not Found Page...';
  }
}

# 案例四
# 可选项 =[response] （作用是更改响应代码）
server{
  error_page 404 =200 /50x.html;
  location =/50x.html{
    root html;
  }
}
# 注意：404后面需要加空格，200前面不能加空格
# 当返回404时，在浏览器上可以看到，最终返回的状态码是200
```



## 2、配置语法优化（sendfile）

sendfile：开启高效的文件传输模式；

tcp_nopush：提升网络包的传输 “效率”；

tcp_nodelay：提高网络包传输的 “实时性”；

```nginx
# 生产建议都开
sendfile on
tcp_nopush on
tcp_nodeplay on
```



## 3、压缩配置指令（Gzip）

为了提高传输效率，可以启用 Gzip 压缩

以下指令都来自 ngx_http_gzip_module 模块，该模块会在 Nginx 安装时已内置到 Nginx 的安装环境中



- gzip：用于开启或者关闭 gzip 功能；
- gzip_type：根据响应页的MIME类型选择性地开启Gzip压缩功能（"*" 代表所有类型的文件）；
- gzip_come_level：用于设置 Gzip 的压缩程度，级别从1-9（1表示压缩程度最低，压缩效率最高，9刚好相反）；
- gzip_min_length：传输数据的大小（建议设置为1K或以上）；
- gzip_buffers：用于处理请求压缩的缓冲区数量和大小；
- gzip_http_version：不同的 HTTP 协议版本；
- gzip_vary：主要作用是告诉接收方，所发送的数据经过了 Gzip 压缩处理（携带 “Vary:Accept-Encoding” 头域的响应头部。默认关闭的）；
- gzip_disable：针对不同种类客户端发起的请求，选择性地开启和关闭 Gzip 功能；
- gzip_proxied：用于设置是否对服务端返回的结果进行 Gzip 压缩；

~~~NGINX
# 一般写入到http块中
http {
  gzip on;
  gzip_types *;
  # gzip_types application/javascript;
  gzip_comp_level 6;
  gzip_min_length 1024;
  gzip_buffers 4 16K;
  gzip_http_version 1.1;
  gzip_vary  on;
  gzip_disable "MSIE [1-6]\.";        # 对IE6以下版本不进行压缩
  gzip_proxied  off;
}
~~~



## 4、缓存处理

缓存除了浏览器缓存外，还可以设置 nginx 的缓存

设置适当的缓存策略可以有效减少后端服务器的负担并提高静态资源的加载速度



### 1. expires

expires 指令用来控制页面缓存的作用

可以通过 expires 指令控制 HTTP 响应头中的 **Expires** 和 **Cache-Control** 字段

| 语法                                         | 默认值       | 位置                   |
| -------------------------------------------- | ------------ | ---------------------- |
| expires [modified] time \|epoch \|max \|off; | expires off; | http、server、location |

| 参数  | 描述                                                         |
| ----- | ------------------------------------------------------------ |
| time  | 可以是整数或负数，指定资源的过期时间（以秒为单位）<br/>如果是负数，**Cache-Control** 将被设置为 ==no-cache==<br/>如果是0，**Cache-Control** 将被设置为 ==max-age=time== |
| epoch | 将 **Expires** 设置为 `1970-01-01 00:00:01 GMT`<br/>并将 **Cache-Control** 设置为 ==no-cache== |
| max   | 将 **Expires** 设置为 `2037-12-31 23:59:59 GMT`<br/>并将 **Cache-Control** 设置为 ==max-age=315360000（大约10年）== |
| off   | 默认不缓存                                                   |



### 2. add_header

add_header 指令用于添加指定的响应头和响应值（Cache-Control）

~~~shell
# Cache-Control作为响应头信息，可以设置如下值
Cache-control: must-revalidate
Cache-control: no-cache
Cache-control: no-store
Cache-control: no-transform
Cache-control: public
Cache-control: private
Cache-control: proxy-revalidate
Cache-Control: max-age=<seconds>
Cache-control: s-maxage=<seconds>
~~~

| 指令             | 说明                                                         |
| ---------------- | ------------------------------------------------------------ |
| must-revalidate  | 缓存必须在使用之前验证其有效性，如果资源已过期，则必须重新从源服务器获取 |
| no-cache         | 缓存前必须先验证资源的有效性，如果资源已过期，则必须重新从源服务器获取 |
| no-store         | 不缓存请求或响应的任何部分，确保敏感信息不会被存储在缓存中   |
| no-transform     | 代理服务器不得更改响应的内容格式，例如不得压缩或转换媒体类型 |
| public           | 响应可以被任何缓存存储，包括中间代理和客户端缓存             |
| private          | 响应只能被特定用户缓存，不能被共享缓存（如代理服务器）存储   |
| proxy-revalidate | 要求中间缓存服务器在提供缓存之前必须重新验证响应的有效性     |
| max-age=<秒>     | 指定响应的最大缓存时间（以秒为单位）<br/>如果响应的 Age 大于 max-age，则缓存必须视为过期 |
| s-maxage=<秒>    | 类似于 max-age，但仅适用于共享缓存（如代理服务器），对私有缓存无效 |

```nginx
# 举例：
location ~ .*\.(html|js|css|png)$ {
  expires 30d;                                            # 缓存天数
  add_header Cache-Control "public, max-age=2592000";     # 30 天
}

# expires：控制页面缓存的作用
# add_header：添加指定的响应头和响应值（以Cache-Control作为响应头信息）
```



## 5、跨域问题

### 1. 本域和同源策略

在了解什么是跨域之前，需要先了解两个概念：**本域** 和 **同源策略**

- 本域：同协议、同域名、同端口；
- 同源策略：为了保护用户隐私和防止恶意网站窃取数据，浏览器默认只允许与本域的接口进行交互；

<img src="assets\1-1.png" width="60%">

> 同源策略规定：
>
> 一个域下的 JavaScript 脚本不能直接访问或读取另一个域的资源，也不能直接向另一个域发起请求！



### 2. 跨域的概念

当浏览器发出一个请求时，只要请求URL的 **协议、域名、端口** 三者之间==任意一个==与当前页面URL不同，就称为跨域

| 当前页面URL              | 请求URL                         | 是否跨域 | 原因                              |
| ------------------------ | ------------------------------- | -------- | --------------------------------- |
| http://www.test.com      | http://www.test.com/index.html  | 否       | 同源<br/>(协议、域名、端口都相同) |
| http://www.test.com      | https://www.test.com/index.html | 是       | 协议不同                          |
| http://www.test.com      | http://www.baidu.com            | 是       | 域名不同                          |
| http://www.test.com:8080 | http://www.test.com:8088        | 是       | 端口不同                          |



### 3. 解决方法

使用 add_header 指令添加一些头信息

如果解决跨域问题，需要添加两个头信息，一个是 ==Access-Control-Allow-Origin==，另一个是 ==Access-Control-Allow-Methods==

- **Access-Control-Allow-Origin**：直译过来是允许跨域访问的源地址信息，可以配置多个(多个用逗号分隔)，也可以使用*代表所有源；
- **Access-Control-Allow-Methods**：直译过来是允许跨域访问的请求方式，值可以为 GET POST PUT DELETE…, 可以全部设置，也可以根据需要设置，多个用逗号分隔；

~~~nginx
# 在location块中添加以下信息
server {
  listen 6250;
  server_name localhost;
  location /getUser {
    add_header Access-Control-Allow-Origin *;           # 新增
    add_header Access-Control-Allow-Methods GET,POST,PUT,DELETE;
    default_type application/json;
    return 200 '{"id":1, "name":"TOM", "age":18}';
  }
}
~~~



## 6、防盗链

### 1. 什么是资源防盗链

资源盗链指的是资源不在自己服务器上，而是通过技术手段，绕过别人的限制，将别人的内容放到自己页面上最终展示给用户，以此来盗取大网站的空间和流量，简而言之就是用别人的东西成就自己的网站



### 2. 静态资源防盗链演示

~~~shell
# 1、创建一个html文件（已存放在assets目录中）
vim /usr/local/nginx/html/crossOrigin.html
~~~

~~~nginx
# 2、往nginx.conf文件中添加以下内容
server {
  listen 8765;
  server_name localhost;

  location / {
    root html;
    index FangDaoLian.html;
  }
}
~~~

~~~shell
# 3、重载nginx
nginx -t
nginx -s reload
~~~

4、浏览器访问 http://localhost:8765/ 网址

<img src="assets\1-2.png" width="60%">

可以发现，京东图片成功显示出来了，而百度图片没有显示出来

按下F12打开浏览器的控制台，可以发现加载百度图片的请求被拒绝了

<img src="assets\1-3.png">

在浏览器中直接输入百度图片的URL，是可以查看到图片的，在本地的HTML文件中引入百度图片也可以查看，但是通过 Nginx 访问 HTML 文件后百度的图片就不显示了，说明百度图片确实做了防盗链处理



### 3. 防盗链的实现原理

**Referer请求头**

在了解防盗链的实现原理之前，需要先学习一个名为 **Referer** 的HTTP的头信息



当浏览器向web服务器发送请求时，一般会带上Referer请求头，告诉服务器该请求是从哪个页面链接过来

当访问 [CSDN](https://www.csdn.net/) 官网，按下 F12快捷键 打开浏览器控制台，打开网络一栏后，刷新页面，查看某个请求的标头信息，可以看到请求携带的 **Referer** 信息（CSDN上的图片也做了防盗链处理）

<img src="assets\1-4.png">



在本地直接打开HTML文件时，如果HTML文件发起请求获取网络资源文件，请求中不会有 Referer头信息

后台服务器可以根据获取到 ==Referer== 信息来判断请求是否来源于信任的网站

- 如果请求来源于信任的网站，则放行请求；
- 如果请求不是来源于信任的网站，则返回403（服务端拒绝访问）状态码；



**valid_referers指令**

==Nginx 会自动将 referer 请求头 和 valid_referers 后面的内容进行匹配==，

如果匹配到了就将 `$invalid_referer ` 变量置为0，（$invalid_referer 为全局变量值用于 Referer 使用）

如果没有匹配到，则将 `$invalid_referer` 变量置为1，匹配的过程中不区分大小写

| 语法                                                       | 默认值 | 位置             |
| ---------------------------------------------------------- | ------ | ---------------- |
| valid_referers none \| blocked \| server_names \| string … | -      | server、location |

> - none：如果Header中的 Referer 为空，允许访问
>
> - blocked：在Header中的 Referer 不为空，但是该值被防火墙或代理进行伪装过，
>
>   ==如不带 "http://" 、"https://" 等协议头的资源，允许访问==
>
> - server_names：指定具体的域名或者IP
>
> - string：支持 正则表达式 和 * 的字符串（如果是正则表达式，需要以 ~ 开头表示）

示例代码：

~~~nginx
# 定义一个location块，匹配以.png、.jpg或.gif结尾的URL路径
location ~* \.(png|jpg|gif)$ {
  # 设置允许的引用来源列表（即允许baidu、100.102、example.org的引用）
  valid_referers none blocked www.baidu.com 192.168.100.102 www.example.org;

  # 如果请求的Referer不在允许列表中($invalid_referer为真)
  if ($invalid_referer) {
    # 返回403 Forbidden状态码，拒绝访问
    return 403;
  }

  # 设置根目录为/usr/local/nginx/html
  root /usr/local/nginx/html;
}
~~~



### 4. 实战案例

1、在 FangDaoLian.html 文件中新增一个 img标签

~~~html
<!-- 本地图片 -->
<h2>本地图片</h2>
<img src="http://192.168.100.102:8765/test.png" alt="本地图片">	  # nginx服务器ip
~~~

2、在 nginx 的 html 目录下新建一个名为 images 的目录

并将以下图片粘贴到 images 目录中，并将图片命名为 test.png

<img src="assets/1-1.png" width="60%">

3、在 location 块中添加防盗链相关内容

~~~nginx
# 定义一个location块，匹配以.png、.jpg或.gif结尾的URL路径
location ~ \.(png|jpg|gif)$ {
  # 设置允许的引用来源列表
  valid_referers none blocked www.baidu.com;

  # 如果请求的Referer不在允许列表中(invalid_referer为真)
  if ($invalid_referer) {
    # 返回403 Forbidden状态码，拒绝访问
    return 403;
  }

  # 设置根目录为html/images
  root html/images;
}
~~~

4、重载 nginx.conf 文件

5、访问 http://localhost:8765/test.png，图片能够正常显示

<img src="assets\1-5.png" width="60%">

6、若访问 http://localhost:8765/ 网址，通过nginx返回的HTML文件间接访问图片文件，可以发现图片加载不出来了

<img src="assets\1-6.png">

7、若在 valid_referers 中添加 localhost 域名，可以发现图片能够显示出来了

~~~nginx
location ~ \.(png|jpg|gif)$ {
  valid_referers none blocked www.baidu.com 192.168.100.102;
  ...
}
~~~

<img src="assets\1-7.png">



### 5. 针对目录进行防盗链

如果有很多图片，或者说是有很多静态资源，该如何批量进行防盗链呢

~~~nginx
location /images {
	valid_referers none blocked www.baidu.com 192.168.100.102;
	if ($invalid_referer){
		return 403;
	}
	root /usr/local/nginx/html;
}
~~~

这样就可以对一个目录下的所有资源进行防盗链操作，但是 Referer 的限制比较粗，比如随意加一个 Referer，上面的方式是无法进行限制的，这个问题就需要用到 Nginx 第三方模块  ==ngx_http_accesskey_module== 实现防盗链

参考：[nginx集成ngx_http_accesskey_module第三方模块实现防盗链 - 灰信网（软件开发博客聚合）](https://www.freesion.com/article/93091341082/)



## 7、高阶静态资源

参考：[nginx：如何配置Nginx实现静态资源访问_nginx配置静态资源路径-CSDN博客](https://blog.csdn.net/weixin_43290370/article/details/147354896)



# 地址重写

rewrite 的本质是 URI 改写。常用于旧地址迁移、目录规范化、SEO 处理和访问路径统一



## 1、Rewrite 相关命令

### 1. return

返回给客户端http状态代理、响应体内容、url地址。 ==在return后的所有Nginx配置都是无效的==

| **语法**                                         | **默认值** | **位置**             |
| ------------------------------------------------ | ---------- | -------------------- |
| return code [text]; return code URL; return URL; | -          | server、location、if |

> - code：为返回给客户端的HTTP状态代理。可以返回的状态代码为0~999的任意HTTP状态代理；
> - text：为返回给客户端的响应体内容，支持变量的使用；
> - URL：为返回给客户端的URL地址；



~~~nginx
# 案例1：
location /testreturn1 {
  default_type text/plain;
	return 200 success;
}

# 案例2：
location /testreturn2 {
	default_type application/json;
	return 200 '{id:1, name:zhangsan}';
}

# 案例3：
location /testreturn3 {
	return https://www.baidu.com;        # 302重定向到百度，和下面加不加302的效果一样
}

# 案例4：
location /testreturn4 {
	return 302 https://www.baidu.com;
}

# 案例5：
location /testreturn5 {
	return 302 www.baidu.com;            # 不允许这么写。会报错404
}
~~~

~~~bash
# 案例1 结果：
[root@localhost conf]# curl localhost:8085/testreturn1
success

# 案例2 结果：
[root@localhost conf]# curl localhost:8085/testreturn2
{id；1,name:zhangsan}

# 案例3 结果：
[root@localhost conf]# curl -L localhost:8085/testreturn3
<!DOCTYPE html>
<!--STATUS OK-->
<html><head><meta http-equiv=content-type content=text/html;charset=utf-8><meta http-equiv=X-UA-Compatible content=IE=Edge>
<meta content=always name=referrer>
<link rel=stylesheet type=text/css href=https://ss1.bdstatic.com/5eN1bjq8AAUYm2zgoY3K/r/www/cache/bdorz/baidu.min.css>
<title>百度一下，你就知道</title></head>
...

# 案例4 结果：
[root@localhost conf]# curl -L localhost:8085/testreturn4
<!DOCTYPE html>
<!--STATUS OK-->
<html><head><meta http-equiv=content-type content=text/html;charset=utf-8><meta http-equiv=X-UA-Compatible content=IE=Edge>
<meta content=always name=referrer>
<link rel=stylesheet type=text/css href=https://ss1.bdstatic.com/5eN1bjq8AAUYm2zgoY3K/r/www/cache/bdorz/baidu.min.css>
<title>百度一下，你就知道</title></head>
...

# 案例5 结果：
[root@localhost conf]# curl -L localhost:8085/testreturn5
<html>
<head><title>404 Not Found</title></head>
<body>
<center><h1>404 Not Found</h1></center>
<hr><center>nginx/1.16.1</center>
</body>
</html>
~~~



### 2. rewrite (核心)

通过正则来改变 url 。可同时指定多个，按顺序依次对 url 进行匹配处理

> ps：rewrite 需要指定：原路径 目标路径 [flag];



| **语法**                          | **默认值** | **位置**             |
| --------------------------------- | ---------- | -------------------- |
| rewrite regex replacement [flag]; | -          | server、location、if |

- regex：用来匹配URL的正则表达式；
- replacement：匹配成功后，用于替换URL中被截取内容的字符串；

如果该字符串是以 "http://" 或者 "https://" 开头的，则不会继续向下对URL进行其他处理，而是直接返回重写后的URL给客户端；

- flag：用来设置 rewrite 指令对URL的处理行为，可选值如下：

- - last：将控制权转移给下一个 location 块，通常用于将请求转发到不同的 location 处理；
  - break：终止当前 location 块中的处理，并返回重写后的 URL。如果没有任何 location 块匹配，则返回 404 错误；
  - redirect：将重写后的 URL 返回给客户端，并使用 302 临时重定向状态码；
  - permanent：将重写后的 URL 返回给客户端，并使用 301 永久重定向状态码；



**案例**

~~~nginx
location /rewrite {
  # 若访问的链接是/rewrite/url，则跳转到baidu
	rewrite ^/rewrite/url\w*$ https://www.baidu.com;
	rewrite ^/rewrite/(test)\w*$ /$1;        # $1指的是()中的字符，如test
	rewrite ^/rewrite/(demo)\w*$ /$1;        # $1指的是()中的字符，如demo
}

location /test {		# 若访问的链接是 /rewrite/test，/rewrite/test123 都会跳转到这
	default_type text/plain;
	return 200 test_success;
}

location /demo {		# 若访问的链接是 /rewrite/demo，/rewrite/demo123 都会跳转到这
	default_type text/plain;
	return 200 demo_success;
}
~~~

~~~bash
[root@localhost conf]# curl -L localhost:8086/rewrite/url
<!DOCTYPE html>
<!--STATUS OK-->
<html><head><meta http-equiv=content-type content=text/html;charset=utf-8><meta http-equiv=X-UA-Compatible content=IE=Edge>
<meta content=always name=referrer>
<link rel=stylesheet type=text/css href=https://ss1.bdstatic.com/5eN1bjq8AAUYm2zgoY3K/r/www/cache/bdorz/baidu.min.css>
<title>百度一下，你就知道</title></head>
...

[root@localhost conf]# curl -L localhost:8086/rewrite/test
test_success

[root@localhost conf]# curl -L localhost:8086/rewrite/demo
demo_success
~~~



**关于 rewrite 指令的 flag 参数：**

1. **last**：内部重定向，重新进入 location 匹配。其实跟不加last结果一样；

   ~~~
   location /rewrite {
   	rewrite ^/rewrite/(test)\w*$ /$1 last;
   	rewrite ^/rewrite/(demo)\w*$ /$1 last;
   }
   
   location /test{
   	default_type text/plain;
   	return 200 test_success;
   }
   
   location /demo{
   	default_type text/plain;
   	return 200 demo_success;
   }
   ~~~

2. **break**：停止本次重写，继续执行当前 location 后续配置；

   ~~~
   location /rewrite {
   	rewrite ^/rewrite/(test)\w*$ /$1 break;
   }
   
   location /test{
   	default_type text/plain;
   	return 200 test_success;
   }
   
   # 如果访问 http://xxx/rewrite/test、http://xxx/rewrite/testabc等，则会去html下找test目录
   # 默认该地址是在 /usr/local/nginx/html/test 下找 index.html
   # 倘若 ../html/test下 不存在index.html，就报错404
   
   # 因为用了break，所以只会在当前rewrite中找是否有/test的uri地址（而不会输出/test的location块）
   # 只有 ../html/test下 存在index.html，才跳转到/test的location块，并返回200 test_success
   ~~~

3. **redirect**：302 临时重定向。具体使用场景：用在 replacement 变量不是以 "http://" 或 "https://" 开头的情况

   ~~~
   location /rewrite {
   	rewrite ^/rewrite/(test)\w*$ /$1 redirect;
   	rewrite ^/rewrite/(demo)\w*$ /$1 redirect;
   }
   
   location /test {
   	default_type text/plain;
   	return 200 test_success;
   }
   
   location /demo {
   	default_type text/plain;
   	return 200 demo_success;
   }
   ~~~

   当访问 http://192.168.200.133:8081/rewrite/testabc 请求会被临时重定向

   浏览器地址也会发生改变，变成 http://192.168.200.133:8081/test ，且状态码为302

   ~~~
   [root@localhost conf]# curl -iL localhost:8088/rewrite/testabc
   HTTP/1.1 302 Moved Temporarily
   Server: nginx/1.16.1
   Date: Thu, 07 Aug 2025 06:33:27 GMT
   Content-Type: text/html
   Content-Length: 145
   Location: http://localhost:8088/test
   Connection: keep-alive
   
   HTTP/1.1 200 OK
   Server: nginx/1.16.1
   Date: Thu, 07 Aug 2025 06:33:27 GMT
   Content-Type: text/plain
   Content-Length: 12
   Connection: keep-alive
   
   test_success
   ~~~

4. **permanent**：301 永久重定向。具体使用场景：用在 replacement 变量不是以 "http://" 或 "https://" 开头的情况

   ~~~
   location /rewrite {
     rewrite ^/rewrite/(test)\w*$ /$1 permanent;
     rewrite ^/rewrite/(demo)\w*$ /$1 permanent;
   }
   
   location /test {
     default_type text/plain;
     return 200 test_success;
   }
   
   location /demo {
     default_type text/plain;
     return 200 demo_success;
   }
   ~~~

   访问 http://192.168.200.133:8081/rewrite/testabc 请求会被永久重定向

   浏览器地址也会发生改变，变成 http://192.168.200.133:8081/test ，且状态码为301

   ~~~
   [root@localhost conf]# curl -iL localhost:8089/rewrite/testabc
   HTTP/1.1 301 Moved Permanently
   Server: nginx/1.16.1
   Date: Thu, 07 Aug 2025 06:39:38 GMT
   Content-Type: text/html
   Content-Length: 169
   Location: http://localhost:8089/test
   Connection: keep-alive
   
   HTTP/1.1 200 OK
   Server: nginx/1.16.1
   Date: Thu, 07 Aug 2025 06:39:38 GMT
   Content-Type: text/plain
   Content-Length: 12
   Connection: keep-alive
   
   test_success
   ~~~



总结（生产建议）：

- 迁移旧站点时，用 `301` 更利于搜索引擎收录
- 站内路径改写优先用 `last` 或 `break`
- 调试 rewrite 时打开 `rewrite_log on`



### 3. rewrite_log

rewrite_log 指令用于开启 URL 重写日志的输出功能（可用于监控 rewrite 怎么跳转，记录跳转信息）

| **语法**             | **默认值**       | **位置**                   |
| -------------------- | ---------------- | -------------------------- |
| rewrite_log on\|off; | rewrite_log off; | http、server、location、if |

开启 rewrite_log 后，与URL重写相关的日志 将以 notice 级别输出到 error_log 指令配置的日志文件中

~~~
server {
  rewrite_log on;
  error_log  logs/error.log notice;       # 设置日志级别为notice

  location ...{
    ...
  }
}
~~~

<img src="assets\1-8.png">



## 2、Rewrite 常见正则写法

**1、 常见正则写法**

~~~
# 1. ^/
# 含义：匹配所有以 / 开头的 URI（也就是所有请求，Nginx 里的 URI 都以 / 开头）
rewrite ^/ http://example.com;						# 👉 把所有请求跳转到 http://example.com

# 2. ^/$
# 含义：只匹配根路径 /（首页）
rewrite ^/$ /index.html break;						# 👉 访问 http://domain/ 时，返回 /index.html

# 3. ^/foo
# 含义：匹配所有以 /foo 开头的路径
rewrite ^/foo(.*) /bar$1 break;						# 👉 /foo/abc → /bar/abc

# 4. (.*)
# 含义：正则通配符，表示“任意字符，重复任意次”
rewrite ^/old/(.*)$ /new/$1 permanent;				# 👉 /old/page1 → /new/page1

# 5. \w+
# 含义：匹配一个或多个字母/数字/下划线
rewrite ^/user/(\w+)$ /profile/$1 break;			# 👉 /user/tom123 → /profile/tom123

# 6. \d+
# 含义：匹配一个或多个数字
rewrite ^/product/(\d+)$ /item?id=$1 break;			# 👉 /product/123 → /item?id=123
~~~

**2、实例**

1. 全站跳转

   ~~~
   server {
     listen 80;
     server_name old.com;
     rewrite ^/(.*)$ http://new.com/$1 permanent;
   }
   
   # 👉 所有 old.com 的请求 301 跳转到 new.com
   # 如：http://old.com/xxxyyyzzz --> http://new.com/xxxyyyzzz
   ~~~

2. 首页跳转

   ~~~
   location / {
     rewrite ^/$ /index.html break;
   }
   
   # 👉 访问 / 就返回 /index.html
   ~~~

3. SEO 优化（去掉 www）

   ~~~
   server {
     server_name www.example.com;
     rewrite ^/(.*)$ http://example.com/$1 permanent;
   }
   
   # 👉 访问 www.example.com/page ---> example.com/page 
   ~~~

4. 目录改写

   ~~~
   location /blog {
     rewrite ^/blog/(.*)$ /articles/$1 break;
   }
   
   # 👉 访问 /blog/post1 ---> /articles/post1
   ~~~

5. 短链接转发

   ~~~
   location /s {
     rewrite ^/s/(\w+)$ /redirect.php?id=$1 break;
   }
   
   # 👉 访问 /s/abc123 ---> /redirect.php?id=abc123
   ~~~



## 3、Rewrite 应用场景

**1、 域名跳转**

准备三个域名：

~~~
vim /etc/hosts

# 编辑如下内容：
127.0.0.1   www.itcast.cn
127.0.0.1   www.itheima.cn
127.0.0.1   www.itheima.com
~~~

通过 Nginx 实现访问 [www.itcast.cn](https://www.itcast.cn)

~~~
server {
  listen 80;
  server_name www.itcast.cn;

  location / {
    default_type text/html;
    return 200 '<h1>welcome to itcast</h1>';
  }
}
~~~



新建一个server，通过rewrite完成将 [www.itheima.com](https://www.itheima.com) 和 [www.itheima.cn](https://www.itheima.cn) 的请求跳转到 [www.itcast.cn](https://www.itcast.cn)

~~~
server {
  listen 80;
  server_name www.itheima.com www.itheima.cn;
  rewrite ^/ http://www.itcast.cn;
}
~~~

<img src="assets\1-9.png">



补充：如何在域名跳转的过程中携带请求的URI？ 

比如：访问 http://www.itheima.com/user/findByld 想要实现跳转到 http://www.itcast.cn/user/findById （想要实现后面携带请求的uri也要保留）

修改配置信息如下：

~~~
server {
  listen 80;
  server_name www.itheima.com www.itheima.cn;
  rewrite ^(.*) http://www.itcast.cn$1;
}
~~~

<img src="assets\1-10.png">



**2、域名镜像**

镜像网站 指定是将一个完全相同的网站分别放置到几台服务器上，并分别使用独立的URL进行访问。其中一台服务器上的网站叫主站，其他的为镜像网站



镜像网站 和 主站 没有太大的区别，可以把镜像网站理解为主站的一个备份节点

可以通过镜像网站提供网站在不同地区的响应速度。镜像网站可以平衡网站的流量负载、可以解决网络宽带限制、封锁等（常见在网站下载应用，有区分广东电信、湖南电信、北京电信等下载选项中）

<img src="assets/1-11.png">

域名镜像 和 网站镜像 比较类似，上述案例中将 [www.itheima.com](https://www.itheima.com) 和 [www.itheima.cn](https://www.itheima.cn) 都能跳转到 [www.itcast.cn](https://www.itcast.cn)

那么 [www.itcast.cn](https://www.itcast.cn) 我们就可以把它起名叫主域名，其他两个就是我们所说的镜像域名，当然如果不想把整个网站做镜像，只想为其中某一个子目录下的资源做镜像，可在location块中配置 rewrite 功能，比如：

访问 http://www.itheima.com/user/123 就会跳转到 http://www.itcast.cn/123

访问 http://www.itheima.com/emp/123 就会返回 "emp_success"

~~~
server {
  listen          80;
  server_name     www.itheima.cn www.itheima.com;
  
  location /user {
    rewrite ^/user(.*)$ http://www.itcast.cn$1;
  }
  
  location /emp{
    default_type text/html;
    return 200 '<h1>emp_success</h1>';
  }
}
~~~

<img src="assets\1-12.png">



**3、 独立域名**

一个完整的项目包含多个模块，比如：购物网站有商品搜索模块、商品详情模块 和 购物车模块等

那么如何为每一个模块设置独立的域名？需求如下：

| **模块**       | **访问地址**         |
| -------------- | -------------------- |
| 商品搜索模块   | search.itcast.com:81 |
| 商品详情模块   | item.itcast.com:82   |
| 商品购物车模块 | cart.itcast.com:83   |

当访问 http://search.itcast.com:81/123 则会跳转到 http://www.itcast.cn/search/123



~~~
server{
	listen 81;
	server_name search.itcast.com;
	rewrite ^(.*) http://www.itcast.cn/search$1;
}

server{
	listen 82;
	server_name item.itcast.com;
	rewrite ^(.*) http://www.itcast.cn/item$1;
}

server{
	listen 83;
	server_name cart.itcast.com;
	rewrite ^(.*) http://www.itcast.cn/cart$1;
}
~~~

~~~
# ps：仍需要在 /etc/hosts 文件下添加 host 以实现如上效果
sudo cat >> /etc/hosts <<EOF
127.0.0.1 search.itcast.com
127.0.0.1 item.itcast.com
127.0.0.1 cart.itcast.com
EOF
~~~



**4、 合并目录**

搜索引擎优化（SEO）是一种 **利用搜索引擎的搜索规则来提高目的网站在有关搜索引擎内排名的方式**

在创建自己的站点时，可以通过很多种方式来有效的提供搜索引擎优化的程度。【其中有一项就包含URL的目录层级（一般不要超过三层）】

如果URL的目录层级超过三层，不仅利于搜索引擎的搜索，也给客户端的输入带来了负担，但如果将所有的文件放在一个目录下又会导致文件资源管理混乱并且访问文件的速度也会随着文件增多而慢下来，这两个问题是相互矛盾的，那么使用 rewrite 如何解决上述问题？



举例：网站中有一个资源文件的访问路径是 /server/11/22/33/44/20.html 

也就是说 20.html 存在于 第5级 目录下，如果想要访问该资源文件，客户端的URL地址就要写成：http://192.168.200.133/server/11/22/33/44/20.html

~~~
server {
	listen 8083;
	server_name localhost;
  
	location /server {
		root html;
		index index.html;
	}
}
# 访问 http://192.168.200.133/server/11/22/33/44/20.html 才能正确拿到index.html结果
# 这种情况，非常不利于SEO搜索引擎优化的，同时客户端也不好记
~~~



因此可以使用 rewrite 我们可以进行如下配置：

~~~
server {
  listen 8083;
  server_name localhost;
  
  location /server{
  	# 重写规则，将/server-XXXX-XXXX-XXXX-XXXX.html格式的URL重写为/server/1/2/3/4.html
  	# 其中，([0-9]+)表示匹配一个或多个数字，后面的([0-9]+)同理
  	# 重写后的URL中的1/2/3/4分别对应原始URL中的四个数字组
  	rewrite ^/server-([0-9]+)-([0-9]+)-([0-9]+)-([0-9]+)-([0-9]+)\.html$ /server/$1/$2/$3/$4/$5.html last;
    root html;
  	index index.html;
	}
}
~~~

这样客户端只需要输入 http://localhost/server-11-22-33-44-20.html 就可以访问到 20.html 页面了。这里也充分利用了 rewrite 指令支持正则表达式的特性



**5、 防盗链**

前面在 **Nginx 入门** 最后已经介绍了防盗链相关的知识，在 rewrite 中的防盗链和之前的原理其实都是一样的

只不过通过 rewrite 可以将防盗链的功能进行完善，**当出现防盗链的情况，可以使用rewrite将请求转发到自定义的一张图片和页面，给用户比较好的提示信息**

下面就通过根据文件类型实现防盗链的一个配置实例：

~~~
# 定义一个location块，用于处理以/images开头的请求
location /images {
    # 验证请求的来源referrer，允许none、blocked以及来自www.baidu.com的请求
    valid_referers none blocked www.baidu.com;
    
    # 如果referrer验证失败
    if ($invalid_referer){
        #return 403;		# 返回403禁止访问状态码
        
        # 将请求重定向到/images/forbidden.png，并停止处理后续的请求
        rewrite ^/ /images/forbidden.png break;
    }
    root html;					# 设置根目录为html目录
}
~~~

