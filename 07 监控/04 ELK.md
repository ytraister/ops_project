# ELK

ELK 是由 Elasticsearch、Logstash 和 Kibana 三款开源软件组成的经典日志分析与管理解决方案

- **E** - Elasticsearch：**存储与检索引擎**。负责将海量日志数据建立索引并安全地存储起来。它支持超快速的分布式全文检索和数据分析；
- **L** - Logstash：**数据管道/传输管道**。负责动态地从各种渠道收集日志（如系统日志、应用日志、数据库日志），并对数据进行清洗、过滤、格式转换，最后统一输送到仓库（Elasticsearch）；
- **K** - Kibana：**可视化与管理平台**。为用户提供一个图形化操作界面。可通过它编写查询条件，并将复杂的日志数据一键生成柱状图、折线图、饼图或实时大屏；



关于 ELK 的安装参考【00 部署】目录下的 22 ELK.md 文档



# 1、Filebeat + ELK

已知，ELK 单机部署完成（服务器配置：4C 4G 200G）+ 三个软件的版本皆为：7.10.0



**现有需求：**

在公司内网 Ubuntu 服务器部署日志分析平台，持续采集阿里云 ECS Windows Server 上 IIS 承载的 Q7 Hangfire 应用日志，完成解析、筛选、存储，并在 Kibana 查看。这里采集的是应用输出的 txt 文件，不是 IIS W3C 访问日志



**主链路：**

~~~
阿里云 ECS Windows/IIS
    ↓ Filebeat
VPN 或受限公网 mTLS							// 采用 公网+mTLS证书 方式
    ↓
Logstash：接收、解析、过滤、缓冲
    ↓
Elasticsearch：存储、索引、生命周期管理
    ↓
Kibana：检索、图表、告警
~~~



**Q7 Hangfire 应用日志拥有两种实际例子：**

```bash
# 带 TraceId：
2026-11-10 16:00:45.2440 | TraceId=abc123 | INFO | 任务执行完成

# 不带 TraceId：
2026-11-10 17:21:57.0607 | DEBUG | RECEIVE rabbitmq://...
```



## 1. mTLS 证书生成

mTLS 证书生成（公网传输加密）

使用私有 CA 签发三套证书：CA、Logstash 服务端、Filebeat 客户端

> PS：证书 SAN 中**必须包含公网 IP 或域名**，否则 TLS 校验失败 



在 ELK 服务器上创建证书目录并生成：

~~~bash
sudo mkdir -p /etc/elk-certs && cd /etc/elk-certs
~~~

~~~bash
# 1.生成私有 CA
sudo openssl req -x509 -newkey rsa:4096 -keyout ca.key -out ca.crt -days 3650 -nodes -subj "/CN=Q7-ELK-CA"
~~~

~~~bash
# 2.生成 Logstash 服务端证书
sudo openssl req -newkey rsa:4096 -keyout logstash.key -out logstash.csr -nodes -subj "/CN=logstash.q7.internal"

# 2.1 创建临时 SAN 配置文件（SAN 填公司公网 IP 或域名）
echo "subjectAltName=IP:192.168.2.98" > /tmp/san.cnf

# 2.2 执行签发命令
sudo openssl x509 -req -in logstash.csr -CA ca.crt -CAkey ca.key -CAcreateserial -out logstash.crt -days 3650 -extfile /tmp/san.cnf

# 2.3 清理临时文件（可选。签发完成后删除临时文件）
rm -rf /tmp/san.cnf
~~~

~~~bash
# 3.生成 Filebeat 客户端证书
sudo openssl req -newkey rsa:4096 -keyout filebeat.key -out filebeat.csr -nodes -subj "/CN=filebeat.q7.aliyun"
sudo openssl x509 -req -in filebeat.csr -CA ca.crt -CAkey ca.key -CAcreateserial -out filebeat.crt -days 3650
~~~



权限收紧：

~~~bash
# 检查权限
ls -l /etc/elk-certs/

# 确保 logstash 用户对 logstash.crt、logstash.key、ca.crt 至少有读权限
sudo chmod 644 /etc/elk-certs/logstash.crt /etc/elk-certs/ca.crt
sudo chmod 640 /etc/elk-certs/logstash.key
sudo chown logstash:logstash /etc/elk-certs/logstash.key /etc/elk-certs/logstash.crt /etc/elk-certs/ca.crt
~~~

~~~bash
# 验证 logstash 用户能否读取私钥
sudo -u logstash cat /etc/elk-certs/logstash.key > /dev/null && echo "READ OK"
~~~



将 `ca.crt`、`filebeat.crt`、`filebeat.key` 安全传输到阿里云 ECS 上（例如 `C:\Program Files\Filebeat\`）



## 2. Logstash 管道配置

Logstash 管道配置（数据流入 + 数据过滤 + 数据流出）



创建 /etc/logstash/conf.d/q7-app.conf：

~~~bash
input {
  beats {                       # 接收 Filebeat 使用的 Beats 协议
    port => 5044                # Ubuntu 本机监听的 TCP 端口
    ssl => true                 # 7.10 对应插件的 TLS 开关

    # Logstash 出示给 Filebeat 的服务端证书
    ssl_certificate => "/etc/elk-certs/logstash.crt"

    # 与服务端证书配对的私钥，logstash 服务账号必须可读
    ssl_key => "/etc/elk-certs/logstash.key"

    # 用来验证客户端证书的受信任 CA
    ssl_certificate_authorities => ["/etc/elk-certs/ca.crt"]

    # 强制客户端提供证书，并验证证书是否受信任
    ssl_verify_mode => "force_peer"
  }
}

filter {
  # ==================== 拆分日志头与完整正文 ====================
  # 针对Q7 Hangfire 应用日志的格式。拆分成两类：
  if [message] =~ /\A[^|\r\n]+\|\s*TraceId=/ {
    # 格式一：时间 | TraceId=xxx | 级别 | 正文
    dissect {
      mapping => {
        "message" => "%{log_time} | TraceId=%{trace_id} | %{log_level} | %{[@metadata][body]}"
      }
    }
  } else {
    # 格式二：时间 | 级别 | 正文
    dissect {
      mapping => {
        "message" => "%{log_time} | %{log_level} | %{[@metadata][body]}"
      }
    }
  }

  # 清理字段并将正文放回 message
  if "_dissectfailure" not in [tags] {
    mutate {
      strip => ["log_time", "trace_id", "log_level"]
      lowercase => ["log_level"]

      # 正文保留完整异常堆栈及其换行
      replace => {
        "message" => "%{[@metadata][body]}"
      }
    }

    # 保留原始四位小数时间，仅将解析副本转换为毫秒精度
    ruby {
      code => '
        value = event.get("log_time")

        if value.is_a?(String)
          event.set(
            "[@metadata][parse_time]",
            value.sub(/(?<=\.\d{3})\d+/, "")
          )
        end
      '
    }

	# 用日志发生时间替换采集时间
    date {
      match => [
        "[@metadata][parse_time]",
        "yyyy-MM-dd HH:mm:ss.SSS"
      ]
      timezone => "Asia/Shanghai"
      target => "@timestamp"
    }

	# 时间解析成功：状态、日期列、时分秒和索引日期
    if "_dateparsefailure" not in [tags] {
      mutate {
        replace => {
          "[event][parse_status]" => "success"
        }
      }

      ruby {
        code => '
          # 拆分原始北京时间，展示到秒
          value = event.get("log_time")

          event.set("log_date", value[0, 10])
          event.set("log_time_hms", value[11, 8])

          # 按北京时间的日志发生日期命名索引
          day = event.get("@timestamp").time.getlocal("+08:00").strftime("%Y.%m.%d")
          event.set("[@metadata][index_day]", day)
        '
      }
    }
  }

  # ==================== 标记解析失败 ====================
  if "_dissectfailure" in [tags] or "_dateparsefailure" in [tags] {
    mutate {
      replace => {
        "[event][parse_status]" => "failed"
      }
    }
  }

  # ==================== 文件名与正文展示 ====================
  ruby {
    init => 'require "json"'

    code => '
      # 保留完整路径，另外提取文件名
      path = event.get("[log][file][path]")

      if path.is_a?(String)
        filename = path.tr(92.chr, "/").split("/").last
        event.set("[log][file][name]", filename)
      end

      # 默认直接展示正文，保留已有的异常堆栈换行
      text = event.get("message")

      if text.is_a?(String)
        event.set("message_display", text)

        # 尝试格式化正文末尾的请求或响应 JSON
        marker = /(?:RequestJson|ResponseJson)=/.match(text)

        if marker
          begin
            payload = JSON.parse(marker.post_match.strip)

            formatted = marker.pre_match.rstrip +
              "\n" + marker[0] + "\n" +
              JSON.pretty_generate(payload)

            event.set("message_display", formatted)
          rescue JSON::ParserError
            # JSON 不完整或带有其他尾部文字时，保留原文
          end
        end
      end
    '
  }
}

output {
  # 正常日志和解析失败日志分别写入
  if [event][parse_status] == "success" {
    elasticsearch {
      hosts => ["http://localhost:9200"]
      ilm_enabled => false
      index => "q7-app-logs-%{[@metadata][index_day]}"
    }
  } else {
    elasticsearch {
      hosts => ["http://localhost:9200"]
      ilm_enabled => false
      index => "q7-app-parse-failed-%{+yyyy.MM.dd}"
    }
  }
}
~~~



验证配置并重启 Logstash：

~~~bash
# 暂停 Logstash 服务
sudo systemctl stop logstash

# 验证测试
sudo /usr/share/logstash/bin/logstash --path.settings /etc/logstash --config.test_and_exit -f /etc/logstash/conf.d/q7-app.conf

# 配置测试通过（看到 Configuration OK）后，重启 Logstash 服务让配置生效：
sudo systemctl restart logstash
sudo systemctl status logstash
~~~



## 3. 阿里云 ECS 上的 Filebeat 配置

### a. 安装 Filebeat

从 Elastic 官网下载与 ELK 服务器 **相同主版本号** 的 Filebeat Windows 安装包

下载地址：https://www.elastic.co/cn/downloads/past-releases/filebeat-7-14-2



选择下载：**Windows ZIP 64-bit 压缩包文件**。并自行解压并安装到 `C:\Program Files\Filebeat\`



### b. 配置 filebeat.yml

编辑 C:\Program Files\Filebeat\filebeat.yml 文件：

~~~yaml
# ==================== 应用日志采集 ====================
filebeat.inputs:
  - type: filestream			# 较新的文件采集输入类型（适合持续写入、滚动生成和大量历史文件的场景）
    enabled: true				# 启用输入
    id: q7-app-logs				# 唯一值（filebeat依赖 id 来追踪每个文件的读取进度）
	# ps：改id相当于重新读取文件了（慎重考虑修改）。官方表示：永远不要更改输入的 ID，否则会导致重复的事件
	
    paths:						# 要扫描的文件路径（后续有其他文件加入，再补充即可）
      - 'C:/ServerAPP/Q7_HttpJob/Logs/2026-11-*/*.txt'
	  #- 'C:/ServerAPP/Q7_HttpJob/Logs/2026-12-*/*.txt'
	  #- 'C:/ServerAPP/Q7_HttpJob/Logs/2027-*/*.txt'
      
    # 开启递归扫描。当前配置中的通配符会递归搜索子目录
    prospector.scanner.recursive_glob: true

    encoding: utf-8

    # 每 10 秒扫描一次目录，检测是否有新文件、新目录等（识别文件是否有新增内容）
    prospector.scanner.check_interval: 10s

    # 文件没有新增内容达到该时间后关闭句柄
    close.on_state_change.inactive: 2m

    # ==================== 多行异常合并 ====================
    # 时间开头表示一条新日志，其余行追加到上一条日志
    parsers:
      - multiline:
          type: pattern
          pattern: '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}\.'
          negate: true
          match: after
          timeout: 2s
          max_lines: 2000

    # ==================== 业务标识 ====================
    fields:
      log_type: q7_app
      service:
        name: q7-hangfire
        environment: prod

    fields_under_root: true

# ==================== 磁盘队列 ====================
# 当 Logstash 暂时不可用、网络中断、Logstash 处理速度跟不上时，Filebeat 会把已经读取的事件暂存在磁盘队列中
queue.disk:
  max_size: 50GB				# 最多使用 50GB 磁盘空间
  segment_size: 1GB				# 磁盘队列按 1GB 左右的分段文件管理

# ==================== Logstash 输出 ====================
output.logstash:
  hosts: ["183.47.49.2:15044"]
  worker: 2						# 使用 2 个输出 worker 并行发送数据，提高吞吐量
  bulk_max_size: 1024			# 每批最多发送 1024 条事件

  # 双向 TLS
  ssl.verification_mode: full
  ssl.certificate_authorities:
    - 'C:/Program Files/Filebeat/certs/ca.crt'
  ssl.certificate: 'C:/Program Files/Filebeat/certs/filebeat.crt'
  ssl.key: 'C:/Program Files/Filebeat/certs/filebeat.key'

# ==================== Filebeat 自身日志 ====================
logging.level: info
logging.to_files: true

logging.files:
  path: 'C:/ProgramData/Filebeat/logs'
  name: filebeat
  rotateeverybytes: 10485760
  keepfiles: 7
~~~



### c. 启动与自检

以管理员身份打开 PowerShell：

~~~powershell
cd "C:\Program Files\Filebeat"
.\install-service-filebeat.ps1

.\filebeat.exe test config -c .\filebeat.yml	# 验证 filebeat.yml 配置文件语法
.\filebeat.exe test output -c .\filebeat.yml	# 验证到 Logstash 的 TLS 连接是否正常

sc.exe start filebeat
~~~



查看日志确认无报错：

~~~powershell
Get-Content "C:\Program Files\Filebeat\logs\filebeat" -Tail 50
~~~



## d. 补充

如果需要清理日志数据重新拉取的话，需要进行如下操作：

1、关闭 Filebeat 服务（以 Windows 中的服务举例。`Stop-Service filebeat`）；

2、卸载服务（以 Windows 中的服务举例。`.\uninstall-service-filebeat.ps1`）；

3、备份旧服务（以 Windows 中的服务举例。分别备份：C:\ProgramData\filebeat、C:\Program Files\Filebeat）；

4、在 Kibana 中清理旧的索引；

5、重装并重启服务（参考【c. 启动与自检】。确保原有的 certs 目录、filebeat.yml 的存在 ）；



## 4. Kibana 可视化配置

### a. 创建索引模式

Kibana → Stack Management → Index Patterns → Create index pattern：

- 名称：`q7-app-logs-*`
- 时间字段：`@timestamp`



### b. 推荐检索与看板

在 Discover 中直接使用：

| 场景                    | KQL 查询                                                     |
| :---------------------- | :----------------------------------------------------------- |
| 按 TraceId 追踪完整链路 | `trace_id: "9da71aad8e944284b4a2adf0ae4a6d23"`               |
| 只看异常                | `log_level: "warn" or log_level: "error"`                    |
| 按业务关键字搜索        | `log_content: "MCF 异步预检"`                                |
| 统计错误趋势            | 可视化：Date Histogram（@timestamp）+ Filter `log_level: "error"` |



建议创建 Dashboard 包含：

- **日志级别分布饼图**（terms on `log_level`）
- **Error 趋势折线图**（按时间分桶，filter error）
- **Top TraceId 表格**（发现高频异常任务）



## 5. 后期维护

1. **防火墙安全：**开启防火墙（5044出口端口仅限阿里云ECS服务器连接、5601仅内网使用、9200 & 9300不公开）；
2. **生命周期：**建议正常日志先保留 30 天、解析失败日志 7 天；
3. **监控与告警：**观察采集延迟、队列增长、解析失败比例、CPU、内存、Swap、磁盘等；
4. **ES 与 Kibana 安全：**开启 ES 与 Kibana 的安全访问认证机制（密码登录操作）；



## 6. 关于Docker部署+Filebeat

Docker 部署 ELK 服务，详细操作看【00 部署 - 22 ELK.md】文档



这里补充 Docker版ELK + Filebeat 的操作（待实际部署验证）：

1、还是在宿主机上生成 mTLS 证书

~~~bash
# 将以下证书文件，传输到 /opt/elk/certs/ 下。该文件对应映射容器里 ./certs:/etc/elk-certs:ro
/opt/elk/certs/
├── ca.crt
├── logstash.crt
└── logstash.key

# 将 ca.crt、filebeat.crt、filebeat.key 传输到阿里云 ECS 上（例如 `C:\Program Files\Filebeat\`）
~~~

~~~bash
# 修改 /opt/elk/certs/ 目录权限
sudo chown root:root /opt/elk/certs/ca.crt
sudo chown root:root /opt/elk/certs/logstash.crt
sudo chown 1000:0 /opt/elk/certs/logstash.key

sudo chmod 644 /opt/elk/certs/ca.crt
sudo chmod 644 /opt/elk/certs/logstash.crt
sudo chmod 600 /opt/elk/certs/logstash.key
~~~



2、修改 docker-compose.yml 文件，补充字段如下

~~~bash
services:
  elasticsearch:
    ...

  logstash:
    ...
    volumes:
	  ...
      - ./certs:/etc/elk-certs:ro				# 补充此处
~~~



3、将编写好的 Logstash 管道配置文件 q7-app.conf 存放至 /opt/elk/config/logstash/pipeline/ 下

~~~bash
# 需要修改原 q7-app.conf 配置文件内容如下：

output {
  if [event][parse_status] == "success" {
    elasticsearch {
      hosts => ["http://elasticsearch:9200"]			# 改localhost为elasticsearch
      user => "elastic"									# 新增es安全认证账号
      password => "${ELASTIC_PASSWORD}"					# 新增es安全认证登录密码
      ilm_enabled => false
      index => "q7-app-logs-%{[@metadata][index_day]}"
    }
  } else {
    elasticsearch {
      hosts => ["http://elasticsearch:9200"]			# 改localhost为elasticsearch
      user => "elastic"									# 新增es安全认证账号
      password => "${ELASTIC_PASSWORD}"					# 新增es安全认证登录密码
      ilm_enabled => false
      index => "q7-app-parse-failed-%{+yyyy.MM.dd}"
    }
  }
}
~~~



4、重启服务

~~~bash
docker compose down
docker compose run --rm --no-deps logstash --config.test_and_exit	# 验证logstash管道文件
docker compose up -d

docker exec q7-logstash ls -l /etc/elk-certs
docker compose logs --tail=50 logstash
docker compose exec -T logstash \
  sh -c 'curl -fsS -u "elastic:$ELASTIC_PASSWORD" http://elasticsearch:9200/'
~~~



5、在客户端机器，运行 Filebeat 服务。然后回到宿主机，登录 Kibana 看板，查看【索引管理】是否有读取到数据

~~~bash
cd "C:\Program Files\Filebeat"
.\install-service-filebeat.ps1
Start-Service filebeat
.\filebeat.exe test config -c .\filebeat.yml	# 验证 filebeat.yml 配置文件语法
.\filebeat.exe test output -c .\filebeat.yml	# 验证到 Logstash 的 TLS 连接是否正常
~~~



## 7. 索引生命周期

针对 ELK 收集到的索引数据进行 “生命周期” 处理



在【Kibana】中，找到【开发工具】，依次操作如下：

**1、创建 ILM 策略（保留 150 天后删除）**

~~~bash
# 创建一个名为 logs_150d_delete 的策略。它只包含一个 delete 阶段，索引存在满 150 天后会被删除

PUT _ilm/policy/logs_150d_delete
{
  "policy": {
    "phases": {
      "delete": {
        "min_age": "150d",
        "actions": {
          "delete": {}
        }
      }
    }
  }
}
~~~



**2. 将策略应用到现有索引**

~~~bash
# 把策略关联到当前已有的日志索引上。比如 Logstash 输出索引名类似 q7-app-logs-* 执行：

PUT q7-app-logs-*/_settings
{
  "index": {
    "lifecycle": {
      "name": "logs_150d_delete"
    }
  }
}
~~~

执行后，这些索引就会开始受该 ILM 策略管理



**3、验证效果**

方案一：执行完后，可以通过 【Kibana】 的 【Stack Management 】> 【索引生命周期策略】 查看策略状态；

方案二：在【Kibana】 的 【Dev Tools】 中运行 `GET q7-app-logs-*/_ilm/explain` 来确认索引是否已成功关联；



# 2、其他监控程序配合ELK

待补充