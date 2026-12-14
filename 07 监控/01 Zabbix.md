# Zabbix

直接说明：针对传统运维资产多（网络设备、SNMP、交换机、防火墙、传统机房等）Zabbix 仍然有价值；长期建设，尤其后面会监控 Docker、中间件、接口、服务性能等就采用 Prometheus



# 1、Zabbix 是什么

Zabbix 是一套企业级开源监控平台，主要用于监控服务器、网络设备、数据库、中间件、Web 服务、虚拟化、容器、云资源等对象的可用性、性能和异常事件



它的核心组成一般包括：

| 组件                  | 作用                                                     |
| --------------------- | -------------------------------------------------------- |
| Zabbix Server         | 监控调度、数据接收、触发器计算、告警事件生成             |
| Zabbix Web            | Web 管理界面，用于配置主机、模板、监控项、触发器、动作等 |
| Database              | 存储配置、历史数据、趋势数据、事件数据                   |
| Zabbix Agent / Agent2 | 部署在被监控主机上，采集系统指标并上报                   |
| Zabbix Proxy          | 分布式场景中代理采集，适合跨机房、跨网络区域             |

<img src="assets\1-1.png" width="70%">



## 1. Zabbix 的优势

- 开源免费，社区成熟，企业落地案例多
- 支持指标、日志、端口、进程、服务、SNMP、JMX、IPMI、HTTP、数据库等多种采集方式
- 自带大量官方模板，Linux、Windows、MySQL、Nginx、Docker、Kubernetes、网络设备等都能快速接入
- 告警能力完整，支持触发器、依赖关系、维护窗口、升级通知、恢复通知、确认通知
- 支持自动发现和自动注册，适合大规模主机批量接入
- 支持分布式 Proxy，适合多机房、多云、专线质量不稳定等场景
- Web UI 相对完整，运维人员不写代码也能完成大部分配置



## 2. 大厂通常用 Zabbix 做什么

大规模企业使用 Zabbix 时，一般不是只看 CPU、内存、磁盘这么简单，而是把它作为基础设施监控平台的一部分：

- 服务器基础监控：CPU、内存、磁盘、网卡、进程、端口、系统负载
- 中间件监控：MySQL、Redis、Nginx、Kafka、RabbitMQ、RocketMQ、Elasticsearch 等
- 网络设备监控：交换机、防火墙、负载均衡、专线链路，常用 SNMP
- 业务可用性监控：HTTP 探测、接口状态、关键 URL 响应时间
- 容器与虚拟化监控：Docker、Kubernetes、VMware、云主机
- 告警汇聚：把异常推送到钉钉、企业微信、飞书、短信、邮件、工单系统
- 容量规划：通过趋势数据判断磁盘、带宽、数据库容量增长情况



# 2、WEB 界面配置

- 访问 Zabbix Web 界面：<服务器端物理ip:8080> （我这里是：192.168.10.110:8080）

- 初始用户名/密码：`Admin` / `zabbix`

<img src="assets\1-2.png">



- 添加 客户端 agent（注：需要和配置 zabbix-agent 时配置的 Hostname 一致，前面有提到！）

<img src="assets\1-3.png">



- 可以在 Hosts 界面看到 client 呈现绿色的状态了，证明已经连接上agent了

<img src="assets\1-4.png">

<img src="assets\1-5.png">



- Docker 版的 Zabbix Server 默认会尝试监控自己（通过 127.0.0.1:10050，其 Availabiltiy 状态为红色）
- 但容器内通常没有运行 Zabbix Agent，导致连接失败
- 所以禁用自监控是最干净的解决方案

在 ==zabbix-web界面==，进入 **Data collection > Hosts**，找到名为 "Zabbix server" 的主机，点击 **Disable** 按钮（如果不需要的话也可以选择 **Delete**）

<img src="assets\1-6.png">



- 关于Zabbix服务器的MySQL数据库确实会随着监控Agent数量的增加而快速积累数据

- 可以 优化监控项配置（减少不必要的数据采集频率、禁用未使用的监控项 / 模板）

- 可以 使用内置的 **Housekeeper功能** 去配置清除过期数据，如下图所示：

- 也可以 手动清理sql数据

  ~~~mysql
  -- 删除超过30天的历史数据
  DELETE FROM history WHERE clock < UNIX_TIMESTAMP(DATE_SUB(NOW(), INTERVAL 30 DAY));
  DELETE FROM history_uint WHERE clock < UNIX_TIMESTAMP(DATE_SUB(NOW(), INTERVAL 30 DAY));
  
  -- 清理趋势数据（保留1年）
  DELETE FROM trends WHERE clock < UNIX_TIMESTAMP(DATE_SUB(NOW(), INTERVAL 1 YEAR));
  DELETE FROM trends_uint WHERE clock < UNIX_TIMESTAMP(DATE_SUB(NOW(), INTERVAL 1 YEAR));
  ~~~

<img src="assets\1-7.png" width="80%">



# 3、主机接入流程

## 1. 创建主机

路径：数据采集 -> 主机 -> 创建主机

配置：

| 配置项     | 说明                                             |
| ---------- | ------------------------------------------------ |
| 主机名称   | 必须和 Agent 的 `Hostname` 一致                  |
| 可见名称   | 展示名称，可以中文                               |
| 群组       | Linux servers / Windows servers / 自定义业务组   |
| Interfaces | 被动模式需要 Agent interface；主动模式也建议保留 |
| 模板       | Linux/Windows 对应 active 或 passive 模板        |



## 2. 模板选择建议

| 客户端           | 推荐模板                       |
| ---------------- | ------------------------------ |
| Linux 主动模式   | Linux by Zabbix agent active   |
| Linux 被动模式   | Linux by Zabbix agent          |
| Windows 主动模式 | Windows by Zabbix agent active |
| Windows 被动模式 | Windows by Zabbix agent        |
| Docker 主机      | Docker by Zabbix agent 2       |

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



# 4、自定义key + 邮件通知

案例：

当客户端机器登录人数超过两个人时就发出报警信息

- 在客户端（10.111）配置自定义key，获取当前登录到客户端机器的用户人数；
- 添加该自定义key为模板，并在服务端（10.110）web界面关联此模板到客户端机器上；
- 再通过邮件方式发送到管理员邮箱作为告警通知（发现问题通知、问题解决通知）；



## 1. 创建自定义key

### a. 命令行配置

客户端（10.111）操作

- 监控登录用户数；
- 查看服务器已使用内存；

```shell
[root@client ~]# cd /etc/zabbix/zabbix_agentd.d
[root@client /etc/zabbix/zabbix_agentd.d]# vim userparameter_login.conf
[root@client /etc/zabbix/zabbix_agentd.d]# cat userparameter_login.conf 
UserParameter=login.user,who | wc -l
UserParameter=custom.mem.used,free -m | awk '/Mem/{print $3}'
[root@client /etc/zabbix/zabbix_agentd.d]# systemctl restart zabbix-agent
```



服务端（10.110）测试

```shell
[root@localhost ~]# docker exec zabbix-server zabbix_get -s 192.168.10.111 -k "agent.ping"
1

[root@localhost ~]# docker exec -it zabbix-server /bin/bash
20db624976a0:~$ zabbix_get -s '192.168.10.111' -p 10050 -k 'login.user'
2
20db624976a0:~$ zabbix_get -s '192.168.10.111' -p 10050 -k 'custom.mem.used'
181
```



### b. web界面配置

**1) 创建模板**

1、点击 **数据采集** > **模板** > **创建模板**

<img src="assets/1-8.png">

<img src="assets/1-9.png">



**2) 创建监控项**

找到搜索名称，应用后找到刚刚的模板，然后选择（**监控项**），点击右上角创建监控项

<img src="assets/1-10.png">

<img src="assets/1-11.png">

<img src="assets/1-12.png">



**3) 创建触发器**

回到刚刚的界面，选择（**触发器**），开始创建触发器

<img src="assets/1-13.png">



**4) 创建图形**

回到刚刚的界面，选择（**图形**），开始创建图形

<img src="assets/1-14.png">



**5) 模板关联**

选择主机（client）进行关联模板

<img src="assets/1-15.png">

关联成功后，可以在 **监测** > **主机** 中看到已添加的模板，再点击 **图形** 即可显示图表（用条件检索搜索关键词）

<img src="assets/1-16.png">



## 2. 邮件报警设置

### a. 配置zabbix报警媒介

在 zabbix-web界面 依次点开：**告警** > **媒介** > **Email**（开启Email）

<img src="assets/1-17.png">

配置邮件发送服务器（我这里选用的是163自用邮箱作为测试，163如何开启smtp服务请自查）

<img src="assets/1-18.png">

然后进行测试，看看收件人邮箱是否收到邮件

<img src="assets/1-19.png">

<img src="assets/1-20.png">



### b. 配置邮件接收地址

在 zabbix-web界面 依次点开：**用户** > **用户** > **Admin**

<img src="assets/1-21.png">

在 报警媒介中，输入要接收的邮件的邮箱地址

<img src="assets/1-22.png">



### c. 配置邮件发送触发动作

在 zabbix-web界面 依次点开：**告警** > **动作** > **触发器动作** > **创建动作** （给动作设置名称，并添加条件）

<img src="assets/1-23.png">



配置服务发现发送信息内容：

```
告警主机:{HOST.NAME}
告警地址:{HOST.IP}
监控项目:{ITEM.NAME}
监控取值:{ITEM.LASTVALUE}
告警等级:{TRIGGER.SEVERITY}
当前状态:{TRIGGER.STATUS}
告警信息:{TRIGGER.NAME}
告警时间:{EVENT.DATE} {EVENT.TIME}
事件ID:{EVENT.ID}
```

<img src="assets/1-24.png">



配置服务恢复发送信息内容：

```
告警主机:{HOST.NAME}
告警地址:{HOST.IP}
监控项目:{ITEM.NAME}
监控取值:{ITEM.LASTVALUE}
告警等级:{TRIGGER.SEVERITY}
当前状态:{TRIGGER.STATUS}
告警信息:{TRIGGER.NAME}
告警时间:{EVENT.DATE} {EVENT.TIME}
事件ID:{EVENT.ID}
```

<img src="assets/1-25.png">



### d. 测试

新开终端，服务器远程ssh登陆到客户端机器

<img src="assets/1-26.png">

过一会，zabbix界面就监测到登录人数大于2的报警了

<img src="assets/1-27.png">

接着就会调用触发器，给收件人发送报警邮件。当然，当服务器断开ssh连接，将收到报警恢复的邮件

<img src="assets/1-28.png">



# 5、设置企业微信脚本告警

```python
[root@client ~]# cat wechat.py
#!/usr/bin/python
#_*_coding:utf-8 _*_

import urllib,urllib2
import json
import sys
import simplejson

reload(sys)
sys.setdefaultencoding('utf-8')

def gettoken(corpid,corpsecret):
    gettoken_url = 'https://qyapi.weixin.qq.com/cgi-bin/gettoken?corpid=' + corpid + '&corpsecret=' + corpsecret
    print  gettoken_url
    try:
        token_file = urllib2.urlopen(gettoken_url)
    except urllib2.HTTPError as e:
        print e.code
        print e.read().decode("utf8")
        sys.exit()
    token_data = token_file.read().decode('utf-8')
    token_json = json.loads(token_data)
    token_json.keys()
    token = token_json['access_token']
    return token
 
 
 
def senddata(access_token,user,subject,content):
 
    send_url = 'https://qyapi.weixin.qq.com/cgi-bin/message/send?access_token=' + access_token
    send_values = {
        "touser":user,    				# 企业号中的用户帐号，在zabbix用户Media中配置，如果配置不正常，将按部门发送
        "toparty":"2",    				# 企业号中的部门id
        "msgtype":"text", 				# 消息类型
        "agentid":"1000004",    		# 企业号中的应用id
        "text":{
            "content": subject + '\n' + content
           },
        "safe":"0"
        }
	# send_data = json.dumps(send_values, ensure_ascii=False)
    send_data = simplejson.dumps(send_values, ensure_ascii=False).encode('utf-8')
    send_request = urllib2.Request(send_url, send_data)
    response = json.loads(urllib2.urlopen(send_request).read())
    print str(response)
 
 
if __name__ == '__main__':
    user = str(sys.argv[1])     		# zabbix传过来的第一个参数
    subject = str(sys.argv[2])  		# zabbix传过来的第二个参数
    content = str(sys.argv[3])  		# zabbix传过来的第三个参数
    
    corpid =  'ww5f5150b0de2932ea'   	# CorpID是企业号的标识
    corpsecret = 'IynwOZ6zXSA51XDuA06eEoBkRcXlos6JvO4VXY8wYO0'
    # corpsecretSecret是管理组凭证密钥
    accesstoken = gettoken(corpid,corpsecret)
    senddata(accesstoken,user,subject,content)
```

<img src="assets/1-29.png">

<img src="assets/1-30.png">

<img src="assets/1-31.png">

```
故障告警【Warning】

当前时间：{DATE} {TIME}
告警时间：{EVENT.DATE} {EVENT.TIME}
告警主机：{HOST.NAME}
主机IP： {HOST.IP}
告警等级：{TRIGGER.SEVERITY}
告警信息：{TRIGGER.NAME}
问题详情：{ITEM.NAME}: {ITEM.VALUE}
当前状态: {TRIGGER.STATUS}
事件ID： {EVENT.ID}
```



<img src="assets/1-32.png">

```
告警恢复【OK】

当前时间：{DATE} {TIME}
告警时间：{EVENT.DATE} {EVENT.TIME}
告警主机：{HOST.NAME}
主机IP： {HOST.IP}
告警等级：{TRIGGER.SEVERITY}
告警信息：{TRIGGER.NAME}
问题详情：{ITEM.NAME}: {ITEM.VALUE}
当前状态: {TRIGGER.STATUS}
事件ID： {EVENT.ID}
```



<img src="assets/1-33.png">

```
Updated problem: {EVENT.NAME}

{USER.FULLNAME} {EVENT.UPDATE.ACTION} problem at {EVENT.UPDATE.DATE} {EVENT.UPDATE.TIME}.
{EVENT.UPDATE.MESSAGE}

Current problem status is {EVENT.STATUS}, acknowledged: {EVENT.ACK.STATUS}.
```



# 6、设置钉钉脚本告警

可具体查看 部署文档。参考：[zabbix实现钉钉告警_钉钉告警系统默认信息-CSDN博客](https://blog.csdn.net/pufaqi/article/details/81779511)