# Sub2api

部署【sub2api】**AI API 网关平台 - 订阅配额分发管理**

官方地址：https://github.com/Wei-Shaw/sub2api/blob/main/README_CN.md



基础配置条件：

1. **系统**：Ubuntu Server 24.04 LTS 64 位（`amd64`）；Ubuntu 22.04 LTS 也可以
2. **部署方式**：Docker Compose
3. **最低测试配置**：2 vCPU / 4 GB RAM / 40 GB SSD
4. **个人或小团队生产**：4 vCPU / 8 GB RAM / 80 GB SSD
5. **较高并发**：8 vCPU / 16 GB RAM 起步，数据库最好独立部署（公司已采用该配置）
6. **建议有固定公网 IPv4、SSD、稳定出网**

用户在中国大陆时，可优先考虑新加坡、东京等区域；但最重要的是服务器能够正常访问 GitHub 和实际使用的上游 API（即：可以科学上网）



# 1、安装 Docker

参考地址：https://www.cnblogs.com/ag-chen/p/18677273



# 2、开始部署

## 1. 下载配置文件

下载 v0.2.16 的部署文件

~~~bash
mkdir -p /opt/sub2api
cd /opt/sub2api
curl -fLO https://raw.githubusercontent.com/Wei-Shaw/sub2api/v0.2.16/deploy/docker-compose.local.yml
curl -fLO https://raw.githubusercontent.com/Wei-Shaw/sub2api/v0.2.16/deploy/.env.example
~~~



准备配置文件

~~~bash
cp .env.example .env
chmod 600 .env
mkdir -p data postgres_data redis_data
~~~



## 2. 配置密码和密钥

生成安全密钥：

~~~bash
POSTGRES_PASSWORD="$(openssl rand -hex 24)"
REDIS_PASSWORD="$(openssl rand -hex 24)"
JWT_SECRET="$(openssl rand -hex 32)"
TOTP_ENCRYPTION_KEY="$(openssl rand -hex 32)"

sed -i "s/^POSTGRES_PASSWORD=.*/POSTGRES_PASSWORD=$POSTGRES_PASSWORD/" .env
sed -i "s/^REDIS_PASSWORD=.*/REDIS_PASSWORD=$REDIS_PASSWORD/" .env
sed -i "s/^JWT_SECRET=.*/JWT_SECRET=$JWT_SECRET/" .env
sed -i "s/^TOTP_ENCRYPTION_KEY=.*/TOTP_ENCRYPTION_KEY=$TOTP_ENCRYPTION_KEY/" .env
~~~



编辑管理员账号：

vim .env

~~~bash
# 至少确认以下配置：
SERVER_PORT=8080
TZ=Asia/Shanghai

POSTGRES_USER=sub2api
POSTGRES_PASSWORD=自动生成的密码
POSTGRES_DB=sub2api

REDIS_PASSWORD=自动生成的密码

ADMIN_EMAIL=你的管理员邮箱
ADMIN_PASSWORD=你的强密码
~~~



## 3. 启动服务

检查 Config 配置

~~~bash
docker compose -f docker-compose.local.yml config
# 如果没有 ERROR，说明 YAML 和环境变量基本正常
~~~



拉取镜像并启动

~~~bash
docker compose -f docker-compose.local.yml pull
docker compose -f docker-compose.local.yml up -d
~~~



查看状态

~~~bash
docker compose -f docker-compose.local.yml ps
~~~



查看应用日志

~~~bash
docker compose -f docker-compose.local.yml logs -f sub2api
~~~



## 4. 检查服务是否正常

先在服务器本机执行：

~~~bash
curl http://127.0.0.1:8080/health
~~~



如果返回成功结果，再从浏览器访问：

~~~bash
http://服务器公网IP:8080
~~~

如果浏览器无法访问，需要检查云服务器的安全组或防火墙，临时放行 TCP `8080` 等



Compose 会启动三个容器：

- `sub2api`
- `postgres`
- `redis`

PostgreSQL 和 Redis 默认只在 Docker 内部网络提供服务，不会直接暴露到公网，这样是正确的



数据主要位于：

- /opt/sub2api/data
- /opt/sub2api/postgres_data
- /opt/sub2api/redis_data

正式使用前建议配置定期备份，至少备份 PostgreSQL 数据和 `data` 目录



## 4. 常用管理命令

常用管理命令

~~~bash
cd /opt/sub2api

# 查看状态
docker compose -f docker-compose.local.yml ps

# 查看应用日志
docker compose -f docker-compose.local.yml logs --tail=100 sub2api

# 查看所有日志
docker compose -f docker-compose.local.yml logs --tail=100

# 重启应用
docker compose -f docker-compose.local.yml restart sub2api

# 重启全部服务
docker compose -f docker-compose.local.yml restart

# 停止服务
docker compose -f docker-compose.local.yml down

# 启动服务
docker compose -f docker-compose.local.yml up -d
~~~



检查数据库

~~~bash
docker compose -f docker-compose.local.yml exec postgres pg_isready
~~~



检查 Redis

~~~bash
docker compose -f docker-compose.local.yml exec redis redis-cli ping
~~~



# 3、常用日志分析

Sub2API 默认应用日志位于：

```text
/opt/sub2api/data/logs/sub2api.log
```

该文件是应用分析的主要日志来源。每行前面包含时间、级别和代码位置，末尾通常是结构化 JSON。它不是纯 JSON 文件，因此可以使用 `grep`、`awk` 和 `sed` 进行快速筛选。需要结构化统计时，应从每行末尾提取 JSON 对象后再解析。

先定义日志变量：

```bash
LOG_FILE="/opt/sub2api/data/logs/sub2api.log"
```



## 1. 分析上游账号和分组调用

先查看包含用户、分组、上游和账号字段的最近记录：

```bash
grep -Ei \
'account|subscription|credential|channel|provider|group_id|api_key_id|user_id|upstream' \
"$LOG_FILE" \
| tail -n 100
```

实际日志中可以看到以下字段：

- `user_id` 表示使用方用户
- `api_key_id` 表示下发的 API Key
- `group_id` 表示用户或 API Key 所属分组
- `provider` 表示上游提供商
- `model` 表示请求模型
- `account_id` 表示本次请求选择的上游账号 ID
- `upstream_status` 表示上游返回的状态码
- `retry_count` 和 `retry_limit` 表示上游重试情况



网关安全检查日志可以分析用户、Key、分组、模型和提供商：

```bash
grep 'security_audit.gateway_check_start' "$LOG_FILE" \
| grep '"path": "/v1/responses"' \
| tail -n 100
```



请求完成日志可以分析实际完成请求使用的上游账号：

```bash
grep 'http request completed' "$LOG_FILE" \
| grep '"path": "/v1/responses"' \
| grep '"account_id"' \
| tail -n 100
```



统计最近记录中的上游账号调用次数：

```bash
grep 'http request completed' "$LOG_FILE" \
| grep '"path": "/v1/responses"' \
| grep -o '"account_id": [0-9]*' \
| sort | uniq -c | sort -nr
```



统计分组调用次数：

```bash
grep 'security_audit.gateway_check_start' "$LOG_FILE" \
| grep '"path": "/v1/responses"' \
| grep -o '"group_id": [0-9]*' \
| sort | uniq -c | sort -nr
```



统计用户和 API Key 调用次数：

```bash
grep 'security_audit.gateway_check_start' "$LOG_FILE" \
| grep '"path": "/v1/responses"' \
| grep -oE '"(user_id|api_key_id)": [0-9]+' \
| sort | uniq -c | sort -nr
```



统计模型和提供商：

```bash
grep 'security_audit.gateway_check_start' "$LOG_FILE" \
| grep '"path": "/v1/responses"' \
| grep -oE '"(model|provider)": "[^"]+"' \
| sort | uniq -c | sort -nr
```



这些快速统计会把当前日志文件中的全部记录一起计算。需要限定时间时，先使用 `awk` 筛选日志开头的时间字段

例如筛选最近 24 小时：

```bash
SINCE="$(date -d '24 hours ago' '+%Y-%m-%dT%H:%M:%S')"

awk -v since="$SINCE" 'substr($0, 1, 19) >= since' "$LOG_FILE" \
| grep 'http request completed' \
| grep '"path": "/v1/responses"'
```



## 2. 分析 API 调用情况

查看 HTTP 请求完成日志：

```bash
grep 'http request completed' "$LOG_FILE" \
| tail -n 100
```

请求完成日志中的常用字段如下：

- `path` 可以统计不同接口的调用量
- `method` 表示请求方法
- `status_code` 可以统计成功和失败比例
- `latency_ms` 可以分析接口耗时
- `client_ip` 可以分析来源 IP
- `request_id` 可以串联一次请求的多个日志
- `account_id` 可以确认请求实际使用的上游账号
- `platform` 可以确认上游平台
- `model` 可以分析模型使用情况



查看 Responses API 调用：

```bash
grep 'http request completed' "$LOG_FILE" \
| grep '"path": "/v1/responses"' \
| tail -n 100
```



统计 Responses API 的状态码：

```bash
grep 'http request completed' "$LOG_FILE" \
| grep '"path": "/v1/responses"' \
| grep -o '"status_code": [0-9]*' \
| sort | uniq -c | sort -nr
```



统计请求路径：

```bash
grep 'http request completed' "$LOG_FILE" \
| grep -o '"path": "[^"]*"' \
| sort | uniq -c | sort -nr | head -n 30
```



统计最近日志中的平均和最大响应耗时：

```bash
grep 'http request completed' "$LOG_FILE" \
| grep '"path": "/v1/responses"' \
| grep -o '"latency_ms": [0-9]*' \
| awk '{sum += $2; if ($2 > max) max = $2; n++} END {if (n > 0) printf "count=%d average_ms=%.2f max_ms=%d\n", n, sum/n, max; else print "count=0"}'
```



查看登录失败：

```bash
grep 'http request completed' "$LOG_FILE" \
| grep '"path": "/api/v1/auth/login"' \
| grep '"status_code": 401' \
| tail -n 100
```



统计登录失败来源 IP：

```bash
grep 'http request completed' "$LOG_FILE" \
| grep '"path": "/api/v1/auth/login"' \
| grep '"status_code": 401' \
| grep -o '"client_ip": "[^"]*"' \
| sort | uniq -c | sort -nr
```



## 3. 分析并发量

`http request completed` 是请求结束时写入的日志。它适合统计完成量和延迟。单靠完成日志无法直接得到某一瞬间的精确在途请求数，可以结合以下数据判断



查看当前容器资源和进程数量：

```bash
docker stats --no-stream sub2api
docker top sub2api
```



查看宿主机当前与 80 或 8080 端口相关的已建立连接：

```bash
sudo ss -Htan state established \
| awk '$4 ~ /:(80|8080)$/ || $5 ~ /:(80|8080)$/ {n++} END {print n+0}'
```



按分钟统计 Responses API 的完成请求量，可以观察流量峰值：

```bash
grep 'http request completed' "$LOG_FILE" \
| grep '"path": "/v1/responses"' \
| cut -c1-16 \
| sort | uniq -c | tail -n 60
```

同一请求的 `latency_ms` 可以用于估算请求持续时间。应用日志中的 `gateway_check_start` 和 `gateway_check_done` 只表示网关安全检查阶段，不能单独作为完整上游请求的并发指标

如果需要精确的实时并发量，建议增加应用指标或使用 Nginx `stub_status`、Prometheus 指标。日志方式适合分析历史请求量、延迟和失败情况



## 4. 分析近一天 WARN 日志

使用日志第一列的时间筛选最近 24 小时：

```bash
SINCE="$(date -d '24 hours ago' '+%Y-%m-%dT%H:%M:%S')"

awk -v since="$SINCE" \
'substr($0, 1, 19) >= since && $0 ~ / WARN /' \
"$LOG_FILE"
```



统计近一天 WARN 总数：

```bash
SINCE="$(date -d '24 hours ago' '+%Y-%m-%dT%H:%M:%S')"

awk -v since="$SINCE" \
'substr($0, 1, 19) >= since && $0 ~ / WARN / {n++} END {print n+0}' \
"$LOG_FILE"
```



按事件名称统计 WARN：

```bash
SINCE="$(date -d '24 hours ago' '+%Y-%m-%dT%H:%M:%S')"

awk -v since="$SINCE" \
'substr($0, 1, 19) >= since && $0 ~ / WARN /' \
"$LOG_FILE" \
| sed -E 's/^[^[:space:]]+[[:space:]]+WARN[[:space:]]+[^[:space:]]+[[:space:]]+([^[:space:]]+).*/\1/' \
| sort | uniq -c | sort -nr
```



分析上游 503 和重试：

```bash
SINCE="$(date -d '24 hours ago' '+%Y-%m-%dT%H:%M:%S')"

awk -v since="$SINCE" \
'substr($0, 1, 19) >= since && $0 ~ / WARN / && $0 ~ /upstream_status/' \
"$LOG_FILE" \
| grep -E 'upstream_status|account_id|retry_count|retry_limit' \
| tail -n 100
```



统计近一天的上游状态码：

```bash
SINCE="$(date -d '24 hours ago' '+%Y-%m-%dT%H:%M:%S')"

awk -v since="$SINCE" \
'substr($0, 1, 19) >= since && $0 ~ / WARN /' \
"$LOG_FILE" \
| grep -o '"upstream_status": [0-9]*' \
| sort | uniq -c | sort -nr
```



当前日志中的 `openai.pool_mode_same_account_retry` 表示同一个上游账号出现失败后正在重试

它通常包含 `account_id`、`upstream_status`、`retry_count`、`retry_limit` 和 `retry_delay`，适合定位上游账号故障和重试压力

查看近一天 WARN 的完整上下文：

```bash
SINCE="$(date -d '24 hours ago' '+%Y-%m-%dT%H:%M:%S')"

awk -v since="$SINCE" \
'substr($0, 1, 19) >= since && $0 ~ / WARN /' \
"$LOG_FILE" \
| less
```



## 5. 数据库日志导出分析

~~~bash
cd /opt/sub2api

docker exec -it sub2api-postgres psql -U sub2api -d sub2api \
-c "\copy (
SELECT *
FROM ops_error_logs
WHERE created_at >= NOW() - INTERVAL '3 days'
ORDER BY created_at DESC
) TO '/tmp/error_logs_last3days.csv' WITH CSV HEADER"

docker exec -it sub2api-postgres ls -lh /tmp/error_logs_last3days.csv

docker cp sub2api-postgres:/tmp/error_logs_last3days.csv ./error_logs_last3days.csv
~~~



## 6. 日志分析注意事项

- `sub2api.log` 会持续增长，应确认应用自身的日志轮转是否正常
- 历史压缩日志通常位于 `/opt/sub2api/data/logs/*.gz`，可以使用 `zgrep` 搜索
- Docker `json-file` 是标准输出和标准错误的包装日志，适合容器故障排查。应用分析优先使用 `sub2api.log`
- `security_audit.gateway_check_start` 和 `security_audit.gateway_check_done` 是网关检查阶段日志。完整请求应以 `http request completed` 为准
- `account_id` 是应用内部账号 ID。需要查看账号名称、类型和状态时，应结合 Sub2API 数据库或管理后台查询
- `client_ip` 依赖应用正确处理 Nginx 的 `X-Forwarded-For`。如果全部显示为代理地址，应先检查反向代理和应用的真实客户端 IP 配置
- 统计命令默认会读取整个当前日志文件。分析时间范围时应先用 `awk` 筛选时间，或者对历史压缩日志使用 `zgrep`



# 4、反向代理

改用 80 端口调用访问 Sub2API 服务

> Sub2API 服务默认是采用 8080 端口访问的。境外服务器用 8080 这种非标端口，很容易丢包，改 80 访问~



## 1. Nginx 服务操作

安装 Nginx，配置 conf 如下

```
# 处理长链接
map $http_upgrade $connection_upgrade {
    default upgrade;
    ''  close;
}

server {
    listen 80 default_server;
    listen [::]:80 default_server;
    server_name _;
    
    client_max_body_size 256m;
    
    access_log /var/log/nginx/sub2api.access.log;
    error_log /var/log/nginx/sub2api.error.log warn;
    
    # 拦截非正常的 HTTP 方法 (仅允许常用的 GET, POST, PUT, DELETE, OPTIONS, HEAD)
    if ($request_method !~ ^(GET|POST|PUT|DELETE|OPTIONS|HEAD)$ ) {
        return 444; # 444 是 Nginx 特有的，直接断开连接，不返回任何内容
    }

    # 拦截试图作为代理的 CONNECT 请求
    if ($request_method = CONNECT) {
        return 444;
    }
    
    location / {
        proxy_pass http://127.0.0.1:8080;
        proxy_http_version 1.1;
        
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection $connection_upgrade;
        
        proxy_buffering off;
        proxy_request_buffering off;
        
        proxy_connect_timeout 60s;
        proxy_send_timeout 900s;
        proxy_read_timeout 900s;
    }
}
```

```
nginx -t
nginx -s reload
```



## 2. Sub2API 容器端操作

当前 Compose 使用：

```
${BIND_HOST:-0.0.0.0}:${SERVER_PORT:-8080}:8080
```

这会让 8080 直接暴露到所有网卡。为了确保所有公网流量都经过 Nginx，编辑：

```
cd /opt/sub2api
vi .env
```

修改：

```
# 保持 Sub2API 容器端口的不变
BIND_HOST=127.0.0.1						# 改宿主机端口（将原有的 0.0.0.0 暴漏ip禁用）
SERVER_PORT=8080						# 不变
```

重新创建 Sub2API 容器：

```
docker compose -f docker-compose.local.yml up -d --force-recreate --no-deps sub2api
```

检查端口：

```
sudo ss -ltnp | grep -E ':(80|8080)\b'
```

预期结果类似：

```
0.0.0.0:80
127.0.0.1:8080
```



访问 Nginx 代理

```
curl -i http://127.0.0.1/health
```



## 3. 后期升级

后期改用 443端口 + 证书形式。修改 Nginx 配置如下：

```
# 处理长链接
map $http_upgrade $connection_upgrade {
    default upgrade;
    ''  close;
}

# 1. 原来的 80 端口，现在只负责跳转到 443
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    server_name _;

    # 将所有 HTTP 请求永久重定向到对应的 HTTPS 地址
    return 301 https://$host$request_uri;
}

# 2. 新增的 443 端口服务器块
server {
    listen 443 ssl http2 default_server;
    listen [::]:443 ssl http2 default_server;
    server_name _;

    # 证书路径，请替换为你实际的文件名
    ssl_certificate     /etc/nginx/ssl/your_domain.pem;
    ssl_certificate_key /etc/nginx/ssl/your_domain.key;

    # 推荐的 SSL 安全配置
    ssl_session_timeout 1d;
    ssl_session_cache shared:SSL:10m;
    ssl_session_tickets off;
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384;
    ssl_prefer_server_ciphers on;

    client_max_body_size 256m;
    access_log /var/log/nginx/sub2api.access.log;
    error_log /var/log/nginx/sub2api.error.log warn;

    location / {
        proxy_pass http://127.0.0.1:8080;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection $connection_upgrade;
        proxy_buffering off;
        proxy_request_buffering off;
        proxy_connect_timeout 60s;
        proxy_send_timeout 900s;
        proxy_read_timeout 900s;
    }
}
```



# 5、Fail2ban

Fail2ban 可以解析指定的应用日志，从日志中提取 IP、请求路径、HTTP 状态码等字段，再按照自定义策略执行封禁



## 1. 场景背景

目前 Sub2API 管理员后台发现陌生邮箱频繁尝试登录，且来源多为海外 IP

平台本身没有按照公司邮箱格式自动设置黑名单，因此通过 Fail2ban 解析登录失败日志并封禁来源 IP



默认 sub2api.log 应用日志有关于 /api/v1/auth/login 信息的抓取。但是其文件太大了（涵盖很多信息），不适合

因此，改用 Nginx 的 access.log 日志进行获取 /api/v1/auth/login 信息再做判断



Nginx 的 access.log 日志示例如下：

~~~bash
# 举例如下：
root@localhost:/etc/nginx# tail -n 3 /var/log/nginx/sub2api.access.log
10.0.80.22 - - [07/Dec/2026:16:56:47 +0800] "POST /api/v1/auth/login HTTP/1.1" 401 81 "http://192.168.2.112/login" "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36"
10.0.80.22 - - [07/Dec/2026:16:56:48 +0800] "POST /api/v1/auth/login HTTP/1.1" 401 81 "http://192.168.2.112/login" "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36"
10.0.80.22 - - [07/Dec/2026:16:56:49 +0800] "POST /api/v1/auth/login HTTP/1.1" 401 81 "http://192.168.2.112/login" "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36"
~~~

主要捕捉以下信息：

- 请求路径是 `/api/v1/auth/login`
- 请求方法是 `POST`
- HTTP 状态码是 `401`



## 2. 自定义过滤器

创建 /etc/fail2ban/filter.d/nginx-sub2api-login.conf

~~~bash
sudo tee /etc/fail2ban/filter.d/nginx-sub2api-login.conf > /dev/null <<'EOF'
[Definition]
# 拦截登录失败 401
failregex = ^<HOST> .* "POST /api/v1/auth/login(?:\?[^"]*)? HTTP/[^"]+" 401\b
# 拦截试图做代理、非法的请求方法
            ^<HOST> .* "(?:CONNECT|PROPFIND|PRI) .*" (?:400|444) \d+
# 拦截返回 400 的乱码请求 (用转义表示二进制字符)
            ^<HOST> .* "\\x[0-9a-fA-F]+.*" 400 \d+
ignoreregex =
EOF
~~~

`<HOST>` 是 Fail2ban 用于提取 IPv4、IPv6 或主机名的占位符



## 3. 创建 jail

创建 /etc/fail2ban/jail.d/nginx-sub2api-login.local

~~~bash
sudo tee /etc/fail2ban/jail.d/nginx-sub2api-login.local > /dev/null <<'EOF'
[nginx-sub2api-login]
enabled = true
filter = nginx-sub2api-login
logpath = /var/log/nginx/sub2api.access.log
backend = auto

# 公司办公出口、服务器管理出口和 Docker 内网地址不会被封禁
ignoreip = 127.0.0.1/8 172.18.0.0/16 38.71.22.160 113.108.63.150 45.251.64.212

# 解释：同一个 IP 在 1 天内触发 2 次匹配，就封禁 1 周
maxretry = 2
findtime = 1d
bantime = 1w

action = iptables-multiport[name=nginx-sub2api-login, port="80", protocol=tcp, chain="INPUT"]
EOF
~~~



## 4. 测试过滤器

~~~bash
LOG_FILE="/var/log/nginx/sub2api.access.log"
sudo fail2ban-regex "$LOG_FILE" /etc/fail2ban/filter.d/nginx-sub2api-login.conf
~~~

成功匹配时，`fail2ban-regex` 的 `Failregex` 命中数应大于 0，并且匹配内容中应能提取到正确的客户端 IP



## 5. 启动、重载和状态检查

~~~bash
sudo fail2ban-client reload || sudo systemctl restart fail2ban
sudo systemctl status fail2ban
sudo fail2ban-client status nginx-sub2api-login
~~~



典型状态输出包含过滤器失败计数和当前封禁列表

```bash
Status for the jail: nginx-sub2api-login
|- Filter
|  |- Currently failed: 0
|  |- Total failed:     0
|  `- File list:        /var/log/nginx/sub2api.access.log
`- Actions
   |- Currently banned: 1
   |- Total banned:     1
   `- Banned IP list:   14.153.187.11
```

`Total failed` 表示过滤器识别到的失败记录数量。手动执行 `banip` 不会增加这个计数，但会增加封禁列表中的 IP



验证与查看：

~~~~bash
sudo fail2ban-client status nginx-sub2api-login
sudo iptables -L -n --line-numbers | grep -A10 -B2 f2b-nginx-sub2api-login
~~~~



## 6. 手动封禁和解禁

手动封禁一个 IP

```bash
sudo fail2ban-client set nginx-sub2api-login banip 43.255.119.18
```

ps：手动封禁使用当前 jail 的 `bantime`。本示例中的封禁时间是 1 周



批量封禁一组 IP

```bash
for ip in 43.255.119.18 43.255.119.10 156.226.169.46
do
  sudo fail2ban-client set nginx-sub2api-login banip "$ip"
done
```



手动解禁一个 IP

```bash
sudo fail2ban-client set nginx-sub2api-login unbanip 43.255.119.18
```



# 7、服务迁移

## 1. 背景说明

当需要将 Sub2API 服务迁移至其他服务器上部署时，其实可以只备份其数据即可，服务依旧重装

主要需要备份的数据有：PostgreSQL 数据库里面的数据表等 + 已有项目中的 /data 目录

~~~bash
# PostgreSQL 中的数据主要有：
- 后台创建的分组
- 用户账号
- 用户密码哈希
- 用户所属分组
- 订阅和额度
- 上游账号
- API Key
- 用量和配置记录

# /data目录下的数据主要有（相关配置文件、日志等）：
root@iZt4n9jzpvp9jgab50u6amZ:/opt/sub2api/data# ls
config.yaml  logs  model_pricing.json  model_pricing.sha256  pages  plugins
~~~



## 2. 备份操作

在 旧服务器上操作，建议先停止应用，阻止继续产生新数据：

~~~bash
cd /opt/sub2api
docker compose -f docker-compose.local.yml stop sub2api
~~~

导出完整数据库：

~~~bash
docker compose -f docker-compose.local.yml exec -T postgres \
  sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Fc' \
  > /root/sub2api.dump
~~~

同时复制应用数据目录：

~~~bash
tar -czf /root/sub2api-data.tgz -C /opt/sub2api data
~~~

检查备份文件：

~~~bash
ls -lh /root/sub2api.dump /root/sub2api-data.tgz
sha256sum /root/sub2api.dump /root/sub2api-data.tgz
~~~



把这两个文件传到新服务器：

~~~bash
scp /root/sub2api.dump root@新服务器IP:/root/
scp /root/sub2api-data.tgz root@新服务器IP:/root/
~~~



## 3. 迁移同步操作

在 新服务器上，正常下载 SubApi 应用（暂不启动服务），如：

~~~bash
mkdir -p /opt/sub2api
cd /opt/sub2api
curl -sSL https://raw.githubusercontent.com/Wei-Shaw/sub2api/main/deploy/docker-deploy.sh | bash

docker pull weishaw/sub2api:latest
docker pull postgres:18-alpine
docker pull redis:8-alpine
~~~



先部署新环境，但暂时只启动 PostgreSQL 和 Redis：

~~~bash
cd /opt/sub2api

docker compose -f docker-compose.local.yml up -d postgres redis
~~~

导入数据库：

~~~bash
cat /root/sub2api.dump | docker compose -f docker-compose.local.yml exec -T postgres \
  sh -c 'pg_restore -U "$POSTGRES_USER" -d "$POSTGRES_DB" \
  --clean --if-exists --no-owner --exit-on-error'
~~~

恢复应用数据目录：

~~~bash
tar -xzf /root/sub2api-data.tgz -C /opt/sub2api
~~~

最后启动应用：

~~~bash
docker compose -f docker-compose.local.yml up -d sub2api
docker compose -f docker-compose.local.yml ps
~~~



然后登录后台检查用户数量、分组、用户密码登录、上游账号和订阅信息。验证管理员账号密码、用户账号密码是否正常同步，然后使用个人账号去新建 API key 去连接使用 AI 进行验证

当然，最后还是要做 Nginx的反向代理 + Fail2ban ip过滤操作（详细看 **4、反向代理** + **5、Fail2ban**）



