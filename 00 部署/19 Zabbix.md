# Zabbix

Zabbix 是一套企业级开源监控平台，主要用于监控服务器、网络设备、数据库、中间件、Web 服务、虚拟化、容器、云资源等对象的可用性、性能和异常事件

它的核心组成一般包括：

| 组件 | 作用 |
| --- | --- |
| Zabbix Server | 监控调度、数据接收、触发器计算、告警事件生成 |
| Zabbix Web | Web 管理界面，用于配置主机、模板、监控项、触发器、动作等 |
| Database | 存储配置、历史数据、趋势数据、事件数据 |
| Zabbix Agent / Agent2 | 部署在被监控主机上，采集系统指标并上报 |
| Zabbix Proxy | 分布式场景中代理采集，适合跨机房、跨网络区域 |



# 1、部署规划

## 1. 示例环境

| 角色 | 部署方式 | 主机名 | IP | 说明 |
| --- | --- | --- | --- | --- |
| Zabbix Server | Docker Compose | zabbix-server | 192.168.10.110 | 服务端、Web、MySQL |
| Linux 客户端 A | Docker Compose | linux-docker-agent-01 | 192.168.10.111 | Agent2 容器方式 |
| Linux 客户端 B | 原生安装 | linux-native-agent-01 | 192.168.10.112 | rpm/deb 安装 Agent2 |
| Windows 客户端 | 原生安装 | win-agent-01 | 192.168.10.113 | MSI 安装 Agent2 |

实际部署时替换为自己的 IP 和主机名即可



## 2. 端口规划

| 端口 | 方向 | 用途 |
| --- | --- | --- |
| 8080/tcp | 浏览器 -> Zabbix Web | Web 控制台 |
| 10051/tcp | Agent/Proxy -> Zabbix Server | 主动模式、Proxy、Trapper |
| 10050/tcp | Zabbix Server -> Agent | 被动模式采集 |
| 3306/tcp | Zabbix Server/Web -> MySQL | 数据库连接，建议只在 Docker 内部网络开放 |

防火墙建议：

- Zabbix 服务端开放 `8080/tcp` 和 `10051/tcp`
- 使用被动模式时，客户端开放 `10050/tcp` 给 Zabbix Server
- 使用主动模式时，客户端通常不需要对服务端开放 `10050/tcp`，只要能访问服务端 `10051/tcp`



## 3. 主动模式和被动模式怎么选

| 模式 | 数据流向 | 优点 | 适用场景 |
| --- | --- | --- | --- |
| 被动模式 | Server 主动连 Agent 的 10050 | 排查直观，服务端拉取 | 小规模、同一内网 |
| 主动模式 | Agent 主动连 Server 的 10051 | 减少服务端主动连接压力，穿越 NAT 更方便 | 多主机、大规模、跨网络 |

生产环境推荐优先使用主动模式，特别是跨机房、云服务器、客户端不方便开放端口的场景



# 2、服务端部署

采用 Docker-compose 方式部署



**创建目录**

```shell
mkdir -p /opt/zabbix
cd /opt/zabbix
```



**创建 .env**

```shell
cat > .env <<'EOF'
ZABBIX_VERSION=ubuntu-7.0-latest

MYSQL_ROOT_PASSWORD=ChangeRootPassword_123
MYSQL_DATABASE=zabbix
MYSQL_USER=zabbix
MYSQL_PASSWORD=ChangeZabbixPassword_123

PHP_TZ=Asia/Shanghai
ZBX_SERVER_NAME=Zabbix-Prod
EOF
```

> 上线前必须把 `MYSQL_ROOT_PASSWORD` 和 `MYSQL_PASSWORD` 换成强密码



**初始化 Zabbix Server 本地挂载目录**

先创建本地目录：

```shell
cd /opt/zabbix
mkdir -p zabbix-server-data
```

创建一个临时容器：

```shell
docker rm -f zabbix-server-init 2>/dev/null || true
docker create --name zabbix-server-init zabbix/zabbix-server-mysql:ubuntu-7.0-latest
```

使用 `docker cp` 把镜像内置的 `/var/lib/zabbix` 初始内容复制到当前项目目录：

```shell
docker cp -a zabbix-server-init:/var/lib/zabbix/. ./zabbix-server-data/
```

删除临时容器：

```shell
docker rm zabbix-server-init
```

修正目录属主和基础权限。Zabbix 官方容器中的 `zabbix` 用户一般是 `uid=1997`、`gid=1995`，所以可以直接在宿主机上修改目录属主：

```shell
chown -R 1997:1995 ./zabbix-server-data
find ./zabbix-server-data -type d -exec chmod 0755 {} \;
find ./zabbix-server-data -type f -exec chmod 0644 {} \;
```

确认目录内容已经存在：

```shell
ls -la ./zabbix-server-data
find ./zabbix-server-data -maxdepth 3 -type d | sort
```



**创建 docker-compose.yml**

```yaml
services:
  zabbix-mysql:
    image: mysql:8.0
    container_name: zabbix-mysql
    restart: unless-stopped
    command:
      - --character-set-server=utf8mb4
      - --collation-server=utf8mb4_bin
      - --log-bin-trust-function-creators=1
    environment:
      MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD}
      MYSQL_DATABASE: ${MYSQL_DATABASE}
      MYSQL_USER: ${MYSQL_USER}
      MYSQL_PASSWORD: ${MYSQL_PASSWORD}
      TZ: ${PHP_TZ}
    volumes:
      - ./mysql-data:/var/lib/mysql
    networks:
      - zabbix-net
    healthcheck:
      test: ["CMD-SHELL", "mysqladmin ping -h 127.0.0.1 -uroot -p$${MYSQL_ROOT_PASSWORD} --silent"]
      interval: 10s
      timeout: 5s
      retries: 10

  zabbix-server:
    image: zabbix/zabbix-server-mysql:${ZABBIX_VERSION}
    container_name: zabbix-server
    restart: unless-stopped
    depends_on:
      zabbix-mysql:
        condition: service_healthy
    environment:
      DB_SERVER_HOST: zabbix-mysql
      MYSQL_DATABASE: ${MYSQL_DATABASE}
      MYSQL_USER: ${MYSQL_USER}
      MYSQL_PASSWORD: ${MYSQL_PASSWORD}
      MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD}
      ZBX_CACHESIZE: 512M
      ZBX_HISTORYCACHESIZE: 256M
      ZBX_TRENDCACHESIZE: 256M
      ZBX_VALUECACHESIZE: 256M
      ZBX_STARTPINGERS: 10
      ZBX_STARTPOLLERS: 10
      ZBX_STARTTRAPPERS: 10
    ports:
      - "10051:10051"
    volumes:
      - ./zabbix-server-data:/var/lib/zabbix
    networks:
      - zabbix-net

  zabbix-web:
    image: zabbix/zabbix-web-nginx-mysql:${ZABBIX_VERSION}
    container_name: zabbix-web
    restart: unless-stopped
    depends_on:
      zabbix-server:
        condition: service_started
    environment:
      DB_SERVER_HOST: zabbix-mysql
      MYSQL_DATABASE: ${MYSQL_DATABASE}
      MYSQL_USER: ${MYSQL_USER}
      MYSQL_PASSWORD: ${MYSQL_PASSWORD}
      ZBX_SERVER_HOST: zabbix-server
      ZBX_SERVER_NAME: ${ZBX_SERVER_NAME}
      PHP_TZ: ${PHP_TZ}
    ports:
      - "8080:8080"
    networks:
      - zabbix-net

networks:
  zabbix-net:
    driver: bridge
```

说明：

- `zabbix-server` 对外开放 `10051`，用于 Agent 主动模式、Proxy、Trapper
- `zabbix-web` 对外开放 `8080`，浏览器访问使用
- MySQL 不映射到宿主机，减少暴露面
- 三个容器在同一个 Docker bridge 网络 `zabbix-net` 内，通过服务名互联，例如 `DB_SERVER_HOST=zabbix-mysql`、`ZBX_SERVER_HOST=zabbix-server`
- 不指定 Docker 子网和容器固定 IP，由 Docker 自动分配，避免和宿主机、内网、其他 Compose 项目的网段冲突
- MySQL 数据持久化在当前目录的 `mysql-data`
- Zabbix Server 数据持久化在当前目录的 `zabbix-server-data`
- 服务端镜像默认使用 `ubuntu-7.0-latest`，比 `alpine-7.0-latest` 对老内核、老 Docker 环境更稳；如果确认宿主机环境较新，也可以改回 Alpine 标签



**启动服务**

```shell
docker compose up -d
docker compose ps
```

查看日志：

```shell
docker logs -f zabbix-mysql
docker logs -f zabbix-server
docker logs -f zabbix-web
```

访问 Web：

```text
http://192.168.10.110:8080
```

默认账号：

```text
用户名：Admin
密码：zabbix
```

首次登录后立刻修改 `Admin` 密码



**服务端基础验证**

进入 server 容器：

```shell
docker exec -it zabbix-server sh
```

如果后续客户端已经安装，可以测试 Agent：

```shell
zabbix_get -s 192.168.10.111 -p 10050 -k agent.ping
zabbix_get -s 192.168.10.111 -p 10050 -k agent.version
```

返回 `1` 表示 Agent 存活



**备份与恢复**

备份 MySQL：

```shell
cd /opt/zabbix
docker exec zabbix-mysql sh -c 'mysqldump -uroot -p"$MYSQL_ROOT_PASSWORD" --single-transaction --routines --triggers zabbix' > zabbix_$(date +%F).sql
```

备份 Compose 配置和本地挂载目录：

```shell
tar czf zabbix_files_$(date +%F).tar.gz mysql-data zabbix-server-data docker-compose.yml .env
```

恢复时先停止服务：

```shell
docker compose down
```

再恢复数据目录或导入 SQL。生产环境建议定时备份数据库，并至少保留一份异地备份



# 3、客户端部署

## 1. 方式一：Docker部署 Agent2

该方式适合 Linux Docker 主机。优点是安装快、便于批量化；缺点是某些宿主机指标可能需要额外挂载目录或使用 `host` 网络



**创建目录**

在被监控客户端 `192.168.10.111` 上执行：

```shell
mkdir -p /data/zabbix-agent2
cd /data/zabbix-agent2
```



**创建 docker-compose.yml**

```yaml
services:
  zabbix-agent2:
    image: zabbix/zabbix-agent2:alpine-7.0-latest
    container_name: zabbix-agent2
    restart: unless-stopped
    init: true
    privileged: true
    network_mode: host
    environment:
      ZBX_HOSTNAME: linux-docker-agent-01
      ZBX_SERVER_HOST: 192.168.10.110
      #ZBX_LISTENPORT: 10052			# 默认监听Server的10051，若Server改了端口。需在此修改
      ZBX_PASSIVE_ALLOW: "true"
      ZBX_ACTIVE_ALLOW: "true"
      ZBX_METADATA: Linux Docker Agent2
      ZBX_TIMEOUT: 10
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
      - /var/run:/var/run:ro
      - /sys:/sys:ro
      - /proc:/host/proc:ro
      - /:/hostfs:ro
```

说明：

- `network_mode: host` 可以让 Agent 直接监听宿主机 `10050`，服务端被动检查更简单
- 使用 `network_mode: host` 时不要再写 `ports:`，Docker 会提示 `Published ports are discarded when using host network mode`，因为端口映射会被忽略
- `ZBX_HOSTNAME` 必须和 Zabbix Web 中添加主机时的主机名称一致。
- `ZBX_SERVER_HOST` 会同时生成允许访问的 Server 和主动检查 Server，通常不要再额外配置 `ZBX_ACTIVESERVERS`，否则可能出现 `ServerActive ... specified more than once`
- 挂载 `/var/run/docker.sock` 后，可以配合 Docker 模板监控容器



**启动 Agent2**

```shell
docker compose up -d
docker logs -f zabbix-agent2
```

本机验证：

```shell
docker exec -it zabbix-agent2 zabbix_agent2 -t agent.ping
docker exec -it zabbix-agent2 zabbix_agent2 -t agent.version
docker exec -it zabbix-agent2 zabbix_agent2 -t docker.info
```

服务端验证：

```shell
docker exec -it zabbix-server zabbix_get -s 192.168.10.111 -p 10050 -k agent.ping
```



**服务端Web 添加 Docker 客户端主机**

进入 Zabbix Web：

```text
数据采集 -> 主机 -> 创建主机
```

关键配置：

| 配置项 | 示例 |
| --- | --- |
| 主机名称 | linux-docker-agent-01 |
| 可见名称 | Linux Docker Agent 01 |
| 群组 | Linux servers |
| Interfaces | Agent，IP 填 `192.168.10.111`，端口 `10050` |
| 模板 | `Linux by Zabbix agent active（主动模式）` 或 `Linux by Zabbix agent（被动模式）` |

如果要监控 Docker，再关联 Docker 相关模板，例如 `Docker by Zabbix agent 2`。不同版本模板名称可能略有差异，以 Web 内实际模板名为准



## 2. 方式二：Linux原生 Agent2

原生安装适合物理机、虚拟机、关键业务服务器。采集系统指标更直接，服务管理、日志路径也更符合传统运维习惯



以 CentOS 7 环境为例：

```shell
rpm -Uvh https://repo.zabbix.com/zabbix/7.0/rhel/7/x86_64/zabbix-release-latest-7.0.el7.noarch.rpm
yum clean all
yum makecache
yum install -y zabbix-agent2
```



**配置 Agent2**

编辑配置文件：

```shell
cp /etc/zabbix/zabbix_agent2.conf /etc/zabbix/zabbix_agent2.conf.bak
vim /etc/zabbix/zabbix_agent2.conf
```

关键配置：

```ini
Server=192.168.10.110
ServerActive=192.168.10.110:10051
Hostname=linux-native-agent-01
HostMetadata=Linux Native Agent2
ListenPort=10050
Timeout=10
Include=/etc/zabbix/zabbix_agent2.d/*.conf
```

如果想优先使用主动模式，Web 中关联 `Linux by Zabbix agent active` 模板



**启动和开机自启**

```shell
systemctl enable --now zabbix-agent2
systemctl status zabbix-agent2
```

查看日志：

```shell
journalctl -u zabbix-agent2 -f
tail -f /var/log/zabbix/zabbix_agent2.log
```



**防火墙**

被动模式需要开放 `10050/tcp`：

```shell
firewall-cmd --permanent --add-port=10050/tcp
firewall-cmd --reload
```

如果只用主动模式，可以不开放 `10050/tcp`，但客户端必须能访问服务端：

```shell
nc -vz 192.168.10.110 10051
```



## 3. 方式三：Windows原生 Agent2

Zabbix 支持 Windows Agent 和 Windows Agent2。建议新环境优先安装 `Zabbix Agent2`，它对插件、主动模式和扩展能力支持更好

官方 MSI 方式支持图形安装和命令行静默安装。Agent2 最低系统要求为 Windows 10 或 Windows Server 2016及以上



**下载 MSI**

下载地址：https://www.zabbix.com/download_agents

```text
# 选择
# Version：7.0 LTS（建议）
# OS：Windows
# Agent：Agent 2
# Encryption：OpenSSL
# Package：MSI
# Architecture：amd64
```



**方法一：图形化安装**

双击 MSI 后按向导填写：

| 配置项 | 示例 |
| --- | --- |
| Host name | win-agent-01 |
| Zabbix server IP/DNS | 192.168.10.110 |
| Agent listen port | 10050 |
| Server or Proxy for active checks | 192.168.10.110:10051 |
| Add agent location to PATH | 建议勾选 |

安装完成后，服务会自动注册为 Windows 服务



**方法二：命令行安装**

在管理员 PowerShell 中执行：

```powershell
msiexec.exe /l*v "C:\zabbix_agent2_install.log" /i "C:\zabbix_agent2-7.0.30-windows-amd64-openssl.msi" /qn `
 SERVER=192.168.10.110 `
 SERVERACTIVE=192.168.10.110:10051 `
 HOSTNAME=win-agent-01 `
 LISTENPORT=10050 `
 ENABLEPATH=1
# MSI 文件名按你实际下载的版本替换
```



**Windows 防火墙**

如果使用被动模式，放行 `10050/tcp`：

```powershell
New-NetFirewallRule `
  -DisplayName "Zabbix Agent2 10050" `
  -Direction Inbound `
  -Protocol TCP `
  -LocalPort 10050 `
  -RemoteAddress 192.168.10.110 `
  -Action Allow
```

如果只使用主动模式，可以不放行入站 `10050`，但要确保 Windows 主机能访问 Zabbix Server 的 `10051`：

```powershell
Test-NetConnection 192.168.10.110 -Port 10051
```



**服务管理**

```powershell
Get-Service "*Zabbix*"
Restart-Service "Zabbix Agent 2"
```

查看配置文件，默认路径通常为：

```text
C:\Program Files\Zabbix Agent 2\zabbix_agent2.conf
```

查看日志：

```text
C:\Program Files\Zabbix Agent 2\zabbix_agent2.log
```



**服务端Web 添加 Windows 主机**

进入 Zabbix Web：

```text
数据采集 -> 主机 -> 创建主机
```

关键配置：

| 配置项 | 示例 |
| --- | --- |
| 主机名称 | win-agent-01 |
| 群组 | Windows servers |
| Interfaces | Agent，IP 填 `192.168.10.113`，端口 `10050` |
| 模板 | `Windows by Zabbix agent active` 或 `Windows by Zabbix agent` |

Windows 常见监控内容：

- CPU、内存、磁盘、网卡
- Windows Service 状态
- Windows Event Log
- 进程数量和指定进程是否存在
- 性能计数器，例如 IIS、MSSQL、RDS 等



# 4、Zabbix Web 主机接入流程

## 1. 创建主机

路径：数据采集 -> 主机 -> 创建主机

配置：

| 配置项 | 说明 |
| --- | --- |
| 主机名称 | 必须和 Agent 的 `Hostname` 一致 |
| 可见名称 | 展示名称，可以中文 |
| 群组 | Linux servers / Windows servers / 自定义业务组 |
| Interfaces | 被动模式需要 Agent interface；主动模式也建议保留 |
| 模板 | Linux/Windows 对应 active 或 passive 模板 |



## 2. 模板选择建议

| 客户端 | 推荐模板 |
| --- | --- |
| Linux 主动模式 | Linux by Zabbix agent active |
| Linux 被动模式 | Linux by Zabbix agent |
| Windows 主动模式 | Windows by Zabbix agent active |
| Windows 被动模式 | Windows by Zabbix agent |
| Docker 主机 | Docker by Zabbix agent 2 |

模板名称会随 Zabbix 版本略有变化，以页面实际名称为准



## 3. 验证数据

路径：监测 -> 最新数据			按主机过滤，查看是否出现 CPU、内存、磁盘、Agent ping 等指标

如果主机显示不可用，优先检查：

```shell
# 服务端测试被动模式
docker exec -it zabbix-server zabbix_get -s 客户端IP -p 10050 -k agent.ping

# 客户端测试主动模式连通性
nc -vz 192.168.10.110 10051
```



# 5、钉钉告警通知配置

Zabbix 7.0 支持 Webhook 媒介类型，可以直接在 Web 页面写 JavaScript 发送 HTTP 请求到钉钉机器人

> 以下内容还未实践过，具体等真需要配置了再详细研究



## 1. 创建钉钉群机器人

在钉钉群中操作：

```text
群设置 -> 机器人 -> 添加机器人 -> 自定义机器人
```

安全设置建议选择：

```text
加签
```

创建完成后保存两项：

```text
Webhook URL: https://oapi.dingtalk.com/robot/send?access_token=xxxx
Secret: SECxxxxxxxx
```



## 2. 创建 Zabbix 媒介类型

路径：告警 -> 媒介类型 -> 创建媒介类型

配置：

| 配置项 | 值 |
| --- | --- |
| 名称 | DingTalk |
| 类型 | Webhook |
| 已启用 | 勾选 |

参数添加如下：

| 参数名 | 值 |
| --- | --- |
| webhook | 钉钉机器人 Webhook URL |
| secret | 钉钉机器人加签 Secret |
| subject | `{ALERT.SUBJECT}` |
| message | `{ALERT.MESSAGE}` |
| send_to | `{ALERT.SENDTO}` |
| at_all | `false` |

其中 `send_to` 可以填写手机号，多个手机号用英文逗号分隔；如果不需要 @ 人，可以在用户媒介里写 `none`



## 3. Webhook 脚本

在媒介类型的 `脚本` 中填入：

```javascript
try {
    var params = JSON.parse(value),
        req = new HttpRequest(),
        url = params.webhook,
        mobiles = [];

    function required(name) {
        if (typeof params[name] !== 'string' || params[name].trim() === '') {
            throw 'Parameter "' + name + '" is required.';
        }
    }

    function hexToBase64(hex) {
        var raw = '',
            i;

        for (i = 0; i < hex.length; i += 2) {
            raw += String.fromCharCode(parseInt(hex.substr(i, 2), 16));
        }

        return btoa(raw);
    }

    function appendQuery(targetUrl, key, val) {
        return targetUrl + (targetUrl.indexOf('?') === -1 ? '?' : '&') + key + '=' + encodeURIComponent(val);
    }

    required('webhook');
    required('subject');
    required('message');

    if (typeof params.send_to === 'string' && params.send_to.trim() !== '' && params.send_to.trim() !== 'none') {
        mobiles = params.send_to.split(',').map(function (item) {
            return item.trim();
        }).filter(function (item) {
            return item !== '';
        });
    }

    if (typeof params.secret === 'string' && params.secret.trim() !== '') {
        var timestamp = (new Date()).getTime().toString(),
            stringToSign = timestamp + '\n' + params.secret,
            sign = hexToBase64(hmac('sha256', params.secret, stringToSign));

        url = appendQuery(url, 'timestamp', timestamp);
        url = appendQuery(url, 'sign', sign);
    }

    req.addHeader('Content-Type: application/json; charset=utf-8');

    var body = {
        msgtype: 'markdown',
        markdown: {
            title: params.subject,
            text: params.message
        },
        at: {
            atMobiles: mobiles,
            isAtAll: String(params.at_all).toLowerCase() === 'true'
        }
    };

    var response = req.post(url, JSON.stringify(body));

    if (req.getStatus() < 200 || req.getStatus() >= 300) {
        throw 'HTTP status ' + req.getStatus() + ': ' + response;
    }

    var result = JSON.parse(response);

    if (result.errcode !== 0) {
        throw 'DingTalk API error: ' + response;
    }

    return 'OK';
}
catch (error) {
    Zabbix.log(3, '[ DingTalk Webhook ] failed: ' + error);
    throw 'DingTalk notification failed: ' + error;
}
```

> 该脚本使用了 Zabbix JavaScript 内置的 `hmac()` 和 `btoa()`，适用于 Zabbix 7.0。若使用 6.0，建议改用外部 Python 脚本媒介，或者升级到支持这些函数的版本



## 4. 配置消息模板

在 `DingTalk` 媒介类型的 `消息模板` 中配置

问题告警：

```text
主题：
Problem: {EVENT.NAME}

消息：
### Zabbix 监控报警

- 告警主机：{HOST.NAME}
- 主机地址：{HOST.IP}
- 告警等级：{EVENT.SEVERITY}
- 告警名称：{EVENT.NAME}
- 监控项目：{ITEM.NAME}
- 当前取值：{ITEM.LASTVALUE}
- 发生时间：{EVENT.DATE} {EVENT.TIME}
- 事件 ID：{EVENT.ID}

请及时处理。
```

恢复通知：

```text
主题：
Resolved: {EVENT.NAME}

消息：
### Zabbix 告警恢复

- 恢复主机：{HOST.NAME}
- 主机地址：{HOST.IP}
- 告警等级：{EVENT.SEVERITY}
- 告警名称：{EVENT.NAME}
- 当前取值：{ITEM.LASTVALUE}
- 恢复时间：{EVENT.RECOVERY.DATE} {EVENT.RECOVERY.TIME}
- 持续时间：{EVENT.DURATION}
- 事件 ID：{EVENT.ID}
```

更新通知：

```text
主题：
Updated: {EVENT.NAME}

消息：
### Zabbix 告警更新

- 告警主机：{HOST.NAME}
- 告警名称：{EVENT.NAME}
- 更新人：{USER.FULLNAME}
- 更新时间：{EVENT.UPDATE.DATE} {EVENT.UPDATE.TIME}
- 更新内容：{EVENT.UPDATE.MESSAGE}
- 当前状态：{EVENT.STATUS}
- 事件 ID：{EVENT.ID}
```



## 5. 给用户添加钉钉媒介

路径：用户 -> 用户 -> Admin -> 媒介 -> 添加

配置：

| 配置项 | 示例 |
| --- | --- |
| 类型 | DingTalk |
| 收件人 | `none` 或手机号，例如 `13800138000` |
| 启用时间 | `1-7,00:00-24:00` |
| 严重性 | 按需勾选 |
| 已启用 | 勾选 |

如果想 @ 某个人，`收件人` 填手机号，同时钉钉群里该手机号需要能匹配到成员



## 6. 创建触发器动作

路径：告警 -> 动作 -> 触发器动作 -> 创建动作

动作：

| 配置项 | 示例 |
| --- | --- |
| 名称 | Send problem to DingTalk |
| 条件 | 触发器严重性 >= 一般严重 |
| 操作 | 发送消息给用户 Admin，媒介 DingTalk |
| 恢复操作 | 发送恢复消息给用户 Admin |
| 更新操作 | 发送更新消息给用户 Admin |

建议：

- 先只对测试主机启用，确认消息格式无误后再放开到全部主机
- 生产环境按主机组拆分动作，例如数据库组、中间件组、基础设施组
- 配合维护窗口，避免发布期间大量误报



## 7. 测试钉钉告警

在媒介类型页面可以直接点击 `测试`

测试参数示例：

| 参数 | 值 |
| --- | --- |
| webhook | 真实钉钉 Webhook |
| secret | 真实 SEC 开头密钥 |
| subject | Zabbix test |
| message | `### Zabbix 测试消息\n\n这是一条测试告警。` |
| send_to | none |
| at_all | false |

也可以人为触发一个告警，例如临时停止客户端 Agent：

```shell
systemctl stop zabbix-agent2
```

恢复：

```shell
systemctl start zabbix-agent2
```



# 6、常见问题排查

## 1. 主机显示不可用

检查服务端是否能连客户端：

```shell
docker exec -it zabbix-server zabbix_get -s 客户端IP -p 10050 -k agent.ping
```

检查客户端配置：

```shell
grep -E '^(Server|ServerActive|Hostname)=' /etc/zabbix/zabbix_agent2.conf
```

常见原因：

- Web 主机名称和 Agent `Hostname` 不一致
- 客户端防火墙没有放行 `10050`
- 服务端 IP 没有写入 Agent 的 `Server`
- 主动模式模板和被动模式配置混用



## 2. Agent 主动模式报 host not found

日志类似：

```text
no active checks on server: host [xxx] not found
```

说明 Agent 上报的 `Hostname` 在 Zabbix Web 里不存在。处理方式：

- 修改 Agent 的 `Hostname`
- 或者在 Web 中把主机名称改成 Agent 上报的名称



## 3. 钉钉返回签名错误

检查：

- `secret` 是否是 `SEC` 开头的加签密钥
- Webhook URL 是否完整包含 `access_token`
- Zabbix Server 容器时间是否准确
- 钉钉机器人安全设置是否选择了加签

查看 Zabbix Server 时间：

```shell
docker exec -it zabbix-server date
```



## 4. 钉钉返回关键词不匹配

如果机器人安全设置同时开启了 `自定义关键词`，消息内容必须包含对应关键词。建议只使用 `加签`，不要同时启用关键词，避免告警因为内容不匹配发送失败



# 7、生产建议

- 服务端不要长期使用跨大版本漂移的标签，建议固定到 LTS 系列标签，例如 `ubuntu-7.0-latest`，或进一步固定到明确小版本标签
- MySQL 密码、钉钉 Webhook、Secret 不要提交到 Git 仓库
- 大规模环境建议使用 Zabbix Proxy，避免所有 Agent 直接连总部 Server
- 历史数据和趋势数据要设置保留周期，避免数据库无限膨胀
- 告警动作按主机组、严重性、业务线拆分，避免一个动作覆盖所有场景
- 对发布、巡检、批量重启设置维护窗口
- 定期备份数据库和 Compose 配置
- Windows 服务器建议优先主动模式，减少入站端口暴露
