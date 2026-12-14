# Linux 安全



# 堡垒机

详细见部署文档



# 



# 宝塔

暂未整理文档，详细查询资料进行部署



# 



# 安全防护工具



# 1、SSH

## Fail2Ban 插件

检测恶意ip持续不断的SSH暴力破解攻击服务器的，使用此插件对频繁ssh连接的ip进行拉黑

> 该插件还可以对其他端口进行管控，这里只简单配置对 SSH 的管控！！！



CentOS 安装

```bash
yum install fail2ban -y --allowerasing
systemctl start fail2ban
systemctl enable fail2ban
```

```bash
# 编辑配置文件 /etc/fail2ban/jail.local，添加以下内容来保护SSH

cat > /etc/fail2ban/jail.local << 'EOF'
[DEFAULT]
# 白名单（这些IP永远不会被封）
ignoreip = 127.0.0.1 38.71.22.160 183.47.49.2 172.18.0.0/16

# 封禁时间（秒）：-1 = 永久封禁
bantime = -1

# 检查时间（秒）：300 = 5分钟
findtime = 300

# 失败2次就封禁
maxretry = 2

[sshd]
enabled = true
port = 22
filter = sshd
logpath = /var/log/secure
backend = systemd
action = iptables-multiport[name=sshd, port="22", protocol=tcp, chain="INPUT"]
EOF
```



Ubuntu 安装

```
sudo apt update
sudo apt install fail2ban -y
sudo systemctl status fail2ban
```

```
# 编辑配置文件 /etc/fail2ban/jail.local，添加以下内容来保护SSH

cat > /etc/fail2ban/jail.local << 'EOF'
[DEFAULT]
# 白名单（这些IP永远不会被封）
ignoreip = 127.0.0.1 183.47.49.2 14.153.0.0/16 38.71.0.0/16 172.18.0.0/16

# 封禁时间（秒）：-1 = 永久封禁
bantime = -1

# 检查时间（秒）：300 = 5分钟
findtime = 300

# 失败2次就封禁
maxretry = 2

[sshd]
enabled = true
port = 22
filter = sshd
logpath = /var/log/auth.log
backend = systemd
action = iptables-multiport[name=sshd, port="22", protocol=tcp, chain="INPUT"]
EOF
```



重启服务。搭配原生 iptables 防火墙，直接跟底层防火墙进行管控 SSH

```bash
# 重启并查看 Fail2ban 的运行状态
systemctl restart fail2ban
systemctl status fail2ban
fail2ban-client status	 	
fail2ban-client status sshd	 # 若 Currently failed 是0，且 Total banned 也是0，说明现在安全

# 查看 iptables 规则（若查无信息说明暂无人攻击，目前状态安全）
iptables -L -n
iptables -L -n |grep f2b-sshd
```

```bash
# 查看 sshd 监狱（jail）的详细状态，包括当前被封禁的IP列表
fail2ban-client status sshd

# 查看登录日志
tail -f /var/log/secure				# centos
tail -f /var/log/auth.log			# ubuntu

# 恢复某个白名单ip
fail2ban-client set sshd unbanip 192.168.2.101
```



# 2、内存

## sysstat 插件

可以对历史内存占用情况分析

```bash
yum install -y sysstat
```

```bash
# 安装后需要开启数据收集功能，否则 sar 无法查看历史数据
vi /etc/sysconfig/sysstat

# 修改以下配置
# 是否启用数据收集，改为 true
ENABLED="true"

# 历史数据保留天数（默认28天，可以改大，如365）[citation:7]
HISTORY=28
```

```bash
systemctl start sysstat
systemctl enable sysstat
systemctl status sysstat

# 检查 /var/log/sa/ 目录是否有文件生成
ls -la /var/log/sa/

# 安装完成后，系统会自动在 /etc/cron.d/sysstat 中创建定时任务。数据文件存放在 /var/log/sa/ 目录
```



相关命令

```bash
# 查看当前实时 CPU 数据（每2秒刷新，共3次）
sar 2 3

# 查看当天的内存使用情况
sar -r

# 查看今天所有 CPU 统计数据
sar -P ALL

# 查看指定日期的历史数据（如当月22号）
sar -r -f /var/log/sa/sa22

# 查看指定时间段的历史数据（上午10点到下午2点）
sar -r -s 10:00:00 -e 14:00:00 -f /var/log/sa/sa22

# 输出到文件
sar -o /tmp/sar_data.out 60 10 >/dev/null 2>&1 &   		# 后台收集数据
sar -f /tmp/sar_data.out                           		# 读取数据文件
```





2、聊聊如果遇到DDoS攻击，如何在 5 分钟内恢复业务

https://cloud.tencent.com/developer/article/2574475?policyId=1004



# 3、系统

## ClamAV

https://aws.amazon.com/cn/blogs/china/deploy-clamav-on-ec2-with-realtime-scan-and-centralized-alarm/

