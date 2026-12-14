# Fail2ban

简介





# 1、安装





# 2、SSH





# 3、自定义

针对让 Fail2ban 去捕捉指定的日志文件等，去解析日志，获取有效信息（如：IP，登录状态等）



## 1. 背景

举例：sub2api AI网关中转平台（Docker方式安装的）

背景：公司自搭建 AI网关中转平台，用户根据 上有账号+分组 获取 Codex key 进行访问 AI。最近在管理员后台频繁看到有陌生邮件登录的痕迹，且都是海外IP（公司的邮箱采用固定格式。陌生邮件参考：admin@sub2api.local）

但目前该平台没有做黑名单策略，无法自动判断非公司邮箱登录会触发封禁等安全措施。因此改自研封禁IP方式

~~~json
# 抓取平台日志，其中登录格式如下：
{"log":"2026-12-04T16:02:59.549+0800\u0009INFO\u0009middleware/logger.go:82\u0009http request completed\u0009{\"service\": \"sub2api\", \"env\": \"production\", \"component\": \"http\", \"request_id\": \"4d050cc6-9ede-4151-844c-822065b6b0bd\", \"client_request_id\": \"\", \"path\": \"/api/v1/auth/login\", \"method\": \"POST\", \"component\": \"http.access\", \"status_code\": 401, \"latency_ms\": 4, \"client_ip\": \"39.107.84.11\", \"protocol\": \"HTTP/1.1\", \"method\": \"POST\", \"path\": \"/api/v1/auth/login\", \"completed_at\": \"2026-12-04T16:02:59.549+0800\"}\n","stream":"stdout","time":"2026-12-04T08:02:59.54961266Z"}
~~~

捕捉有效信息：/api/v1/auth/login、POST、401、39.107.84.11（某个海外IP）



## 2. 自定义信息

根据前面的 捕捉有效信息，配置如下参数

~~~bash
root@xxx:/opt/sub2api# cat /etc/fail2ban/filter.d/sub2api-login.conf
[Definition]
failregex = ^.*\\"path\\"\s*:\s*\\"/api/v1/auth/login\\".*\\"status_code\\"\s*:\s*401\b.*\\"client_ip\\"\s*:\s*\\"<HOST>\\".*$
            ^.*\\"path\\"\s*:\s*\\"/api/v1/auth/login\\".*\\"client_ip\\"\s*:\s*\\"<HOST>\\".*\\"status_code\\"\s*:\s*401\b.*$
ignoreregex =
~~~

![1796377076090](C:\Users\Administrator\AppData\Roaming\Typora\typora-user-images\1796377076090.png)



## 3. 封禁策略

针对访问 80, 443, 8080 端口进到登录界面的，且根据读取的 logpath 日志文件（捕捉有效信息），做封禁策略

~~~bash
root@xxx:/opt/sub2api# cat /etc/fail2ban/jail.d/sub2api-login.local 
[DEFAULT]
# 白名单（这些IP永远不会被封）
ignoreip = 38.71.22.160 113.108.63.150 45.251.64.212

[sub2api-login]
enabled = true
filter = sub2api-login

# 直接读取 docker 容器的日志文件
logpath = /var/lib/docker/containers/9a04f1de881aae8a6f86xxxa/*-json.log
backend = polling
maxlines = 20

# 封禁 80, 443, 8080 端口
port = 80,443,8080
chain = DOCKER-USER

maxretry = 1		# 错 1 次就封
findtime = 1d		# 时间窗口 1 天
bantime = 1w		# 封禁 1 周
~~~



**测试**

匹配到 48 个有效信息

> ps：这里拿 /tmp/401-test.log 进行测试（日志格式跟前面一样）

~~~bash
root@iZt4n9jzpvp9jgab50u6amZ:/opt/sub2api# fail2ban-regex /tmp/401-test.log /etc/fail2ban/filter.d/sub2api-login.conf
Running tests
=============
Use   failregex filter file : sub2api-login, basedir: /etc/fail2ban
Use         log file : /tmp/401-test.log
Use         encoding : UTF-8
Results
=======
Failregex: 48 total
|-  #) [# of hits] regular expression
|   1) [48] ^.*\\"path\\"\s*:\s*\\"/api/v1/auth/login\\".*\\"status_code\\"\s*:\s*401\b.*\\"client_ip\\"\s*:\s*\\"<HOST>\\".*$
`-
Ignoreregex: 0 total
Date template hits:
|- [# of hits] date format
|  [500] ExYear(?P<_sep>[-/.])Month(?P=_sep)Day(?:T|  ?)24hour:Minute:Second(?:[.,]Microseconds)?(?:\s*Zone offset)?
`-
Lines: 500 lines, 0 ignored, 48 matched, 452 missed
[processed in 0.06 sec]
Missed line(s): too many to print.  Use --print-all-missed to print all 452 lines
~~~



## 4. 启动服务

~~~bash
root@xxx:/opt/sub2api# sudo fail2ban-client reload sub2api-login || sudo systemctl restart fail2ban
OK

root@xxx:/opt/sub2api# systemctl status fail2ban
~~~



状态查询

一般查询封禁信息就看这~

~~~bash
root@xxx:/opt/sub2api# sudo fail2ban-client status sub2api-login
Status for the jail: sub2api-login
|- Filter
|  |- Currently failed: 0
|  |- Total failed:     0
|  `- File list:        /var/lib/docker/containers/9a04f1de881aae8a6f86767c16f05d98e1bbdc9c2f979269b3b4c6b8bfce173a/9a04f1de881aae8a6f86767c16f05d98e1bbdc9c2f979269b3b4c6b8bfce173a-json.log
`- Actions
   |- Currently banned: 13
   |- Total banned:     13
   `- Banned IP list:   14.153.187.11 39.107.84.11 43.255.119.10 156.226.169.46 13.196.178.221 35.75.193.162 45.39.199.221 156.224.76.10 43.255.119.5 43.255.119.13 43.255.119.11 43.255.119.18 43.255.119.4
~~~



## 5. 补充

手动封禁

~~~bash
root@xxx:/opt/sub2api# sudo fail2ban-client set sub2api-login banip 43.255.119.18
1
~~~



手动解禁

~~~bash
root@xxx:/opt/sub2api# sudo fail2ban-client set sub2api-login unbanip 43.255.119.18
~~~



