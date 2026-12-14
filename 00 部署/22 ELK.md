# ELK

ELK 是由 Elasticsearch、Logstash 和 Kibana 三款开源软件组成的经典日志分析与管理解决方案

- **E** - Elasticsearch：**存储与检索引擎**。负责将海量日志数据建立索引并安全地存储起来。它支持超快速的分布式全文检索和数据分析；
- **L** - Logstash：**数据管道/传输管道**。负责动态地从各种渠道收集日志（如系统日志、应用日志、数据库日志），并对数据进行清洗、过滤、格式转换，最后统一输送到仓库（Elasticsearch）；
- **K** - Kibana：**可视化与管理平台**。为用户提供一个图形化操作界面。可通过它编写查询条件，并将复杂的日志数据一键生成柱状图、折线图、饼图或实时大屏；



# 1、初始化环境

整个 ELK 安装是基于 **Ubuntu 22.04** 和 **JDK11**环境 部署的：

1. ELK 均在一台测试机器上安装，单节点服务（服务器配置：4C 8G 200G）；
2. ELK 均采用 *.deb 方式安装，需要服务器能联网；
3. ELK 每个版本都要对应一致（这里采用 **7.10.0** 版本），避免冲突或者其它未知异常；



**安装 JDK 11环境**

~~~bash
# 1.更新apt 软件包仓库缓存
sudo apt update

# 2.安装 openjdk-11-jdk
sudo apt install -y openjdk-11-jdk

# 3.测试是否安装成功
java -version
javac -version
~~~



# 2、安装 Elasticsearch

## 1. 下载安装包并安装

~~~bash
# 1.下载安装包
wget https://artifacts.elastic.co/downloads/elasticsearch/elasticsearch-7.10.0-amd64.deb
wget https://artifacts.elastic.co/downloads/elasticsearch/elasticsearch-7.10.0-amd64.deb.sha512

# 2.安装
shasum -a 512 -c elasticsearch-7.10.0-amd64.deb.sha512
# 输出应显示 elasticsearch-7.10.0-amd64.deb: OK 表示验证成功

sudo dpkg -i elasticsearch-7.10.0-amd64.deb

# 3.查看安装文件的权限，确保所有者都是elasticsearch，如果不是可以授权
sudo chown -R elasticsearch:elasticsearch /usr/share/elasticsearch
sudo chown -R elasticsearch:elasticsearch /var/lib/elasticsearch
sudo chown -R elasticsearch:elasticsearch /var/log/elasticsearch
sudo chown -R elasticsearch:elasticsearch /etc/elasticsearch
~~~



## 2. 备份并修改配置文件

备份并修改 elasticsearch.yml 配置文件

~~~bash
sudo cp /etc/elasticsearch/elasticsearch.yml /etc/elasticsearch/elasticsearch.yml.bak
sudo vim /etc/elasticsearch/elasticsearch.yml
~~~

~~~bash
# 设置集群名称
cluster.name: my-es

# 设置节点名称
node.name: node-1

# 设置绑定地址（如果需要远程访问）
network.host: 0.0.0.0

# 设置HTTP端口
http.port: 9200

# 发现设置（单节点配置）
discovery.type: single-node

# ES安全机制（内网单机，暂不开启ES自身安全机制）
xpack.security.enabled: false
~~~



## 3. 启动并测试验证

ES 需要用 非root 用户启动

~~~bash
sudo systemctl daemon-reload
sudo systemctl enable --now elasticsearch.service
sudo systemctl status elasticsearch.service
~~~



访问验证

~~~bash
ops@ubuntu-2204:~$ sudo curl http://localhost:9200
{
  "name" : "node-1",
  "cluster_name" : "my-es",
  "cluster_uuid" : "E4dUvH0yQcKDh9vPK8HDWA",
  "version" : {
    "number" : "7.10.0",
    "build_flavor" : "default",
    "build_type" : "deb",
    "build_hash" : "51e9d6f22758d0374a0f3f5c6e8f3a7997850f96",
    "build_date" : "2020-11-09T21:30:33.964949Z",
    "build_snapshot" : false,
    "lucene_version" : "8.7.0",
    "minimum_wire_compatibility_version" : "6.8.0",
    "minimum_index_compatibility_version" : "6.0.0-beta1"
  },
  "tagline" : "You Know, for Search"
}
~~~



## 4. 修改系统资源配置文件

结合前面介绍，服务器配置是：4C 8G 200G

~~~bash
# 1.编辑文件 limits.conf
sudo vim /etc/security/limits.conf

# 添加以下内容（设置 nofile 和 nproc 限制）：
elasticsearch soft nofile 65536
elasticsearch hard nofile 65536
elasticsearch soft nproc 4096
elasticsearch hard nproc 4096
~~~

~~~bash
# 2.编辑 sysctl.conf
sudo vim /etc/sysctl.conf

# 添加以下内容（调整虚拟内存和最大映射数）：
vm.max_map_count=262144

# 3.使配置生效
sudo sysctl -p
~~~

~~~bash
# 4.修改jvm.options 文件
sudo vim /etc/elasticsearch/jvm.options

# 修改以下内容，7.10.0版本中默认1G，8.x版本默认更大
-Xms4g 		# 初始堆大小 
-Xmx4g 		# 最大堆大小
~~~



修改完成后重启验证

~~~bash
sudo systemctl restart elasticsearch.service
sudo systemctl status elasticsearch.service
~~~



# 3、安装 Kibana

## 1. 下载安装包并安装

~~~bash
# 1. 下载安装文件
wget https://artifacts.elastic.co/downloads/kibana/kibana-7.10.0-amd64.deb
wget https://artifacts.elastic.co/downloads/kibana/kibana-7.10.0-amd64.deb.sha512

# 2. 安装
shasum -a 512 -c kibana-7.10.0-amd64.deb.sha512
# 输出应显示 kibana-7.10.0-amd64.deb: OK

sudo dpkg -i kibana-7.10.0-amd64.deb
~~~



## 2. 备份并修改配置文件

备份并修改 kibana.yml 配置文件

~~~bash
sudo cp /etc/kibana/kibana.yml /etc/kibana/kibana.yml.bak
sudo vim /etc/kibana/kibana.yml
~~~

~~~bash
# 设置服务器端口和地址
server.port: 5601
server.host: "0.0.0.0"  		# 允许远程访问，生产环境建议使用具体IP

# 设置 Elasticsearch 连接地址
elasticsearch.hosts: ["http://localhost:9200"]  # 指向你的 ES 地址

# 中文汉化
i18n.locale: "zh-CN"

# 可选：设置 Elasticsearch 用户名和密码（如果 ES 启用了安全认证。前面已关闭，所以可忽略）
# elasticsearch.username: "kibana_system"
# elasticsearch.password: "your_password"
~~~



## 3. 修改系统资源配置文件

Kibana 默认1G内存，可根据实际情况修改（可选）

~~~bash
sudo vim /etc/default/kibana

NODE_OPTIONS="--max-old-space-size=512"  		# 调整为512MB
~~~



## 4. 启动并测试验证

~~~bash
sudo systemctl daemon-reload
sudo systemctl enable --now kibana.service
sudo systemctl status kibana.service
~~~



打开浏览器，访问：http://<服务器ip>:5601

> ps：若有开启防火墙，需开放端口5601



# 4、安装 Logstash

## 1. 下载安装包并安装

~~~bash
# 下载安装包命令
sudo wget https://artifacts.elastic.co/downloads/logstash/logstash-7.10.0-amd64.deb
sudo wget https://artifacts.elastic.co/downloads/logstash/logstash-7.10.0-amd64.deb.sha512

# 开始安装
shasum -a 512 -c logstash-7.10.0-amd64.deb.sha512

# 校验成功出现 logstash-7.10.0-amd64.deb: OK
sudo dpkg -i logstash-7.10.0-amd64.deb
~~~



## 2. 备份并修改配置文件

备份并修改 logstash.yml 配置文件

```bash
sudo cp /etc/logstash/logstash.yml /etc/logstash/logstash.yml.bak
sudo vim /etc/logstash/logstash.yml
```

```bash
# 开启持久化队列（保证断电恢复的核心）
queue.type: persisted
path.queue: /var/lib/logstash/queue
queue.max_bytes: 4gb
```



权限设置

~~~bash
sudo chown -R logstash:logstash /var/lib/logstash/queue
sudo chmod -R u+rwX /var/lib/logstash/queue
~~~



## 3. Logstash 核心配置文件

可先了解。安装运行时可忽略该配置项

Logstash 核心配置文件位置在：/etc/logstash/conf.d/*.conf

~~~bash
# 给予文件目录权限
sudo chown -R logstash:logstash /etc/logstash/conf.d/*.conf
~~~



后续有相关配置文件（接收、解析、过滤、缓冲等），可写入 /etc/logstash/conf.d/ 目录下

~~~bash
# 在配置文件写入后，可在 Logstash 【启动前】检查下文件中是否有语法错误，能更快排错

# 例如：
sudo -u logstash /usr/share/logstash/bin/logstash --path.settings /etc/logstash -t -f /etc/logstash/conf.d/xxx.conf
~~~

> ps：需要在 Logstash 启动前测试语法问题。否则服务启动时再测试会抢占进程资源



关于 Logstahs 的核心配置文件讲解，往下翻看【6、Logstash 核心配置文件】



## 4. 启动服务

~~~bash
sudo systemctl daemon-reload
sudo systemctl enable --now logstash
sudo systemctl status logstash
~~~



# 5、Docker方式部署ELK

服务器配置依旧是：4C 8G 200G



在 `/opt/elk/` 下，需要事先准备的是 bind mount 使用的目录和文件：

~~~bash
/opt/elk/
├── docker-compose.yml
├── .env
├── config/
│   └── logstash/
│   	└── pipeline/					# 后期可把logstash的核心配置文件放这
└── data/
    ├── elasticsearch/
    ├── elasticsearch-logs/
    ├── logstash/
    ├── logstash-logs/
    └── kibana/
~~~



1、创建目录及配置目录权限：

~~~bash
cd /opt/elk

sudo install -d -o root -g root -m 0755 \
  /opt/elk \
  /opt/elk/config \
  /opt/elk/config/logstash \
  /opt/elk/config/logstash/pipeline \
  /opt/elk/certs

sudo install -d -o 1000 -g 0 -m 0770 \
  /opt/elk/data/elasticsearch \
  /opt/elk/data/elasticsearch-logs \
  /opt/elk/data/logstash \
  /opt/elk/data/logstash-logs \
  /opt/elk/data/kibana
~~~

~~~bash
sudo chown -R 1000:0 /opt/elk/data
sudo chmod -R u+rwX,g+rX,o-rwx /opt/elk/data
~~~



2、配置 Logstash 文件权限：

~~~bash
sudo chown -R root:root /opt/elk/config

sudo find /opt/elk/config -type d -exec chmod 755 {} \;
sudo find /opt/elk/config -type f -exec chmod 644 {} \;
~~~



3、准备环境变量文件：

sudo vim /opt/elk/.env

~~~bash
# Copy this file to .env and replace the password before starting.
ELASTIC_VERSION=7.17.26
ELASTIC_PASSWORD=replace-with-a-long-random-password

# Published host ports. Restrict source addresses with the host firewall
# and the Alibaba Cloud security group.
LOGSTASH_BEATS_PORT=5044
KIBANA_PORT=5601
~~~



4、准备 Logstash 运行时配置文件：

sudo vim /opt/elk/config/logstash/logstash.yml

~~~bash
http.host: 0.0.0.0
http.port: 9600

path.data: /usr/share/logstash/data
path.queue: /usr/share/logstash/data/queue
path.logs: /var/log/logstash
path.config: /usr/share/logstash/pipeline

queue.type: persisted
queue.max_bytes: 4gb

pipeline.workers: 2
pipeline.ordered: auto
pipeline.batch.size: 250
pipeline.batch.delay: 50

config.reload.automatic: true
config.reload.interval: 10s
~~~



5、编写 docker-compose.yml 文件

~~~yaml
services:
  elasticsearch:
    image: docker.elastic.co/elasticsearch/elasticsearch:${ELASTIC_VERSION:-7.17.26}
    container_name: q7-elasticsearch
    restart: unless-stopped
    init: true
    environment:					# es环境配置（对应es的elasticsearch.yml）
      cluster.name: q7-elk
      node.name: elasticsearch
      discovery.type: single-node
      bootstrap.memory_lock: "true"
      xpack.security.enabled: "true"
      ELASTIC_PASSWORD: ${ELASTIC_PASSWORD:?Set ELASTIC_PASSWORD in .env before starting}
      ES_JAVA_OPTS: -Xms2g -Xmx2g	# es JVM 堆内存固定为 2GB
      TZ: Asia/Shanghai
    ulimits:						# 允许 es 锁定内存，配合bootstrap.memory_lock使用
      memlock:
        soft: -1
        hard: -1
      nofile:						# 提高进程可打开文件数量，避免大量索引或日志文件导致文件句柄不足
        soft: 65536
        hard: 65536
    mem_limit: 3g					# 容器内存硬上限
    mem_reservation: 2g				# Docker调度时的内存预留值
    stop_grace_period: 1m			# 停止容器时最多等待 1 分钟，让 es 有机会正常关闭和刷新数据
    volumes:
      - ./data/elasticsearch:/usr/share/elasticsearch/data
      - ./data/elasticsearch-logs:/usr/share/elasticsearch/logs
    healthcheck:
      # 健康检查（容器内部访问 es 的 9200 端口，并使用 elastic 用户检查集群是否达到 yellow 状态）
      test:
        - CMD-SHELL
        - >-
          curl -fsS -u "elastic:$${ELASTIC_PASSWORD}"
          http://localhost:9200/_cluster/health?wait_for_status=yellow
          >/dev/null || exit 1
      interval: 20s					# 每 20 秒检查一次
      timeout: 10s					# 单次检查最多等待 10 秒
      retries: 20					# 连续失败 20 次后标记为不健康
      start_period: 30s				# 启动后的前 30 秒不计入失败次数
    networks:
      - q7-elk
    logging:
      driver: json-file				# 使用 Docker 默认 JSON 日志驱动
      options:						# 单个容器日志文件最大50MB，最多3个，避免Docker日志占满磁盘
        max-size: 50m
        max-file: "3"

  logstash:
    image: docker.elastic.co/logstash/logstash:${ELASTIC_VERSION:-7.17.26}
    container_name: q7-logstash
    restart: unless-stopped
    init: true
    depends_on:
      elasticsearch:
        condition: service_healthy
    environment:
      LS_JAVA_OPTS: -Xms1g -Xmx1g
      ELASTIC_PASSWORD: ${ELASTIC_PASSWORD:?Set ELASTIC_PASSWORD in .env before starting}
      TZ: Asia/Shanghai
    ulimits:
      nofile:
        soft: 65536
        hard: 65536
    mem_limit: 1536m
    mem_reservation: 1g
    stop_grace_period: 1m
    ports:
      # 仅允许阿里云 ECS 的固定私网/公网地址访问此端口，并同步配置安全组。
      - "${LOGSTASH_BEATS_PORT:-5044}:5044"
    volumes:
      - ./data/logstash:/usr/share/logstash/data
      - ./data/logstash-logs:/var/log/logstash
      - ./config/logstash/logstash.yml:/usr/share/logstash/config/logstash.yml:ro
      - ./config/logstash/pipeline:/usr/share/logstash/pipeline:ro
    healthcheck:
      test:
        - CMD-SHELL
        - curl -fsS http://localhost:9600/_node/pipelines >/dev/null || exit 1
      interval: 20s
      timeout: 10s
      retries: 15
      start_period: 30s
    networks:
      - q7-elk
    logging:
      driver: json-file
      options:
        max-size: 50m
        max-file: "3"

  kibana:
    image: docker.elastic.co/kibana/kibana:${ELASTIC_VERSION:-7.17.26}
    container_name: q7-kibana
    restart: unless-stopped
    init: true
    depends_on:
      elasticsearch:
        condition: service_healthy
    environment:
      SERVER_NAME: kibana
      SERVER_HOST: 0.0.0.0
      ELASTICSEARCH_HOSTS: http://elasticsearch:9200
      ELASTICSEARCH_USERNAME: elastic
      ELASTICSEARCH_PASSWORD: ${ELASTIC_PASSWORD:?Set ELASTIC_PASSWORD in .env before starting}
      XPACK_MONITORING_UI_CONTAINER_ELASTICSEARCH_ENABLED: "true"
      TZ: Asia/Shanghai
    mem_limit: 768m
    mem_reservation: 512m
    ports:
      # 由宿主机防火墙/安全组限制管理网段访问。
      - "${KIBANA_PORT:-5601}:5601"
    volumes:
      - ./data/kibana:/usr/share/kibana/data
    healthcheck:
      test:
        - CMD-SHELL
        - curl -fsS http://localhost:5601/api/status >/dev/null || exit 1
      interval: 20s
      timeout: 10s
      retries: 15
      start_period: 45s
    networks:
      - q7-elk
    logging:
      driver: json-file
      options:
        max-size: 50m
        max-file: "3"

networks:
  q7-elk:
    driver: bridge
~~~



6、启动服务

~~~bash
cd /opt/elk

docker compose config
docker compose up -d
docker compose ps
docker compose logs --tail=100 logstash
~~~



# 6、Logstash 核心配置文件

补充 **4、安装 Logstash** 中关于 /etc/logstash/conf.d/*.conf 下的配置文件说明



## 1. 最简构造：三个区块

一个 Logstash 管道配置由三个核心区块组成，每个区块内可以定义一个或多个插件：

~~~bash
input {
  # 定义数据从哪里来
}

filter {
  # 定义如何解析、修改数据（可选）
}

output {
  # 定义数据到哪里去
}
~~~



## 2. 各区块注解与使用

1、**input 区块**
负责接收数据。常用插件如 `file`（读文件）、`beats`（接收 Filebeat 数据）、`http` 等。一个 input 区块内可以配置多个同类型或不同类型的插件，互不干扰。例如同时监听两个 HTTP 端口：

~~~bash
input {
  http { port => 3333 tags => "gateway" }
  http { port => 4444 tags => "billing" }
}
~~~



2、**filter 区块**
负责数据处理，是 Logstash 最灵活的部分。常用插件包括 `grok`（正则解析日志）、`mutate`（字段增删改）、`date`（时间解析）等。**注意**：filter 是按顺序执行的，后一个 filter 处理的是前一个 filter 修改后的数据



3、**output 区块**
负责发送数据。当前需要连接带认证的 Elasticsearch，典型配置如下：

~~~bash
output {
  elasticsearch {
    hosts => ["http://localhost:9200"]
    user => "你的写入账号"
    password => "你的密码"
    index => "你的索引名"
  }
}
~~~



## 3. 多个配置文件的“冲突”问题

**核心机制**：`conf.d/` 目录下的所有 `.conf` 文件会被 **拼接成一个整体**，然后按 **文件名字典序** 依次解析。这意味着：

1. **不是独立管道**：如果在 `01-input.conf` 里定义了一个 `file` 输入，又在 `02-output.conf` 里定义了一个 `elasticsearch` 输出，它们 **会被视为同一个管道**，那个 file 输入的数据会流向那个 ES 输出；
2. **真正的风险：重复处理**：如果有两个配置文件，各自都写了完整的 `input` + `filter` + `output`，拼接后，**所有 input 的数据都会流经所有 filter 和所有 output**。例如 `input1` 的数据不仅会按 `output1` 写出，还会被 `output2` 再写一遍，造成重复；

**建议的做法**：利用文件名字典序来组织逻辑，而不是让每个文件都自成一体。常见约定是：

~~~bash
/etc/logstash/conf.d/
├── 00-inputs.conf      		# 所有输入源集中在这里
├── 10-filters.conf     		# 所有过滤逻辑集中在这里
└── 30-outputs.conf     		# 所有输出目标集中在这里
~~~



## 4. Logstash 启动前测试语法问题

~~~bash
# 先关闭 logstash 服务
sudo systemctl stop logstash

# 测试语法
sudo -u logstash /usr/share/logstash/bin/logstash --path.settings /etc/logstash -t -f /etc/logstash/conf.d/java_service_logs.conf

# 再开启 logstash 服务
sudo systemctl start logstash
~~~



# 7、补充

文献参考：

https://blog.csdn.net/qq_34846877/article/details/148620726

https://blog.csdn.net/qq_34846877/article/details/148669971

https://cloud.tencent.com/developer/article/2654575