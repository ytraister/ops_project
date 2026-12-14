# 1、服务器初始化配置

~~~bash
#!/bin/bash

SSH_PORT="2033"
TIME_SERVER="ntp1.aliyun.com"
# 添加或删除信任网段，用空格隔开
TRUST_NETS=(
    "192.168.2.0/24"
    "10.0.21.0/24"
    "10.0.50.0/24"
    "10.0.80.0/24"
    "10.0.24.0/23"
)

# 文字高亮
function set_ps1() {
    echo 'export PS1="\[\e[37m\][\[\e[32m\]\u\[\e[37m\]@\h \[\e[36m\]\w\[\e[37m\]]\\$\[\e[0m\] "' >> /root/.bashrc
}

# 同步时间
function sync_time() {
    timedatectl set-timezone Asia/Shanghai
    if [ -f /usr/bin/apt ]; then
        # Ubuntu 逻辑：使用系统自带同步
        timedatectl set-ntp true
    else
        # CentOS 逻辑：维持原有的 ntpdate
        local ntpdate_path=$(type -p ntpdate)
        local hwclock_path=$(type -p hwclock)
		
		# 强制写入 crontab，不弹出编辑器
        (crontab -l 2>/dev/null | grep -v "ntpdate"; echo "*/5 * * * * $ntpdate_path $TIME_SERVER > /dev/null 2>&1; $hwclock_path -w") | crontab -
        $ntpdate_path $TIME_SERVER && $hwclock_path -w
    fi
}

# ssh配置
function set_ssh() {
	cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak
    sed -i "s/^#\?Port.*/Port ${SSH_PORT}/" /etc/ssh/sshd_config
    systemctl restart sshd
}

# selinux配置
function set_selinux() {
	if [ -f /etc/selinux/config ]; then
        sed -i 's/^SELINUX=.*/SELINUX=disabled/' /etc/selinux/config
        setenforce 0 2>/dev/null
    fi
}

# 防火墙配置
function set_firewalld() {
	systemctl enable firewalld --now
    # 使用循环遍历信任网段
    for net in "${TRUST_NETS[@]}"; do
        firewall-cmd --permanent --add-rich-rule="rule family='ipv4' source address='$net' port port='${SSH_PORT}' protocol='tcp' accept"
    done
	
	firewall-cmd --permanent --remove-service=ssh
	# Firewalld 富规则实现防爆破 (每分钟限制 3 次连接)
	firewall-cmd --permanent --add-rich-rule="rule family='ipv4' port port='${SSH_PORT}' protocol='tcp' log prefix='ssh_brute_force' level='notice' limit value='3/m' accept"
    firewall-cmd --reload
}

function set_ufw() {
	# 使用循环遍历信任网段
    for net in "${TRUST_NETS[@]}"; do
        ufw allow from "$net" to any port ${SSH_PORT} proto tcp
    done
	
	# 防爆破（限制连接速率。如果一个 IP 地址在 30 秒内尝试建立 6 次以上的连接，它将拒绝该 IP 的连接请求）
	ufw limit ${SSH_PORT}/tcp
    # 非交互式开启，防止脚本卡死
    echo "y" | ufw enable
}

# 脚本执行参数选项
case "$1" in
	'centos')
		# CentOS 换源
        curl -o /etc/yum.repos.d/CentOS-Base.repo http://mirrors.aliyun.com/repo/Centos-7.repo
        yum makecache && yum -y install vim wget net-tools ntpdate ntp crontabs
		sync_time
		set_ssh
		set_selinux
		set_firewalld
		set_ps1
		echo "Init Success. System will restart in 5s..."
        sleep 5 && reboot
		;;
	'ubuntu')
		# Ubuntu 换源。且关闭安装交互界面，设置默认即可
		cp /etc/apt/sources.list /etc/apt/sources.list.bak
        sed -i 's/[a-z.]*archive.ubuntu.com/mirrors.aliyun.com/g' /etc/apt/sources.list
        sed -i 's/[a-z.]*security.ubuntu.com/mirrors.aliyun.com/g' /etc/apt/sources.list
        export DEBIAN_FRONTEND=noninteractive
        apt update && apt install -y vim wget net-tools cron
		sync_time
		set_ssh
		set_ufw
		set_ps1
		echo "Init Success. System will restart in 5s..."
        sleep 5 && reboot
		;;
	*)
		echo "Usage: $0 {centos|ubuntu}"
		exit 1;
		;;
esac
~~~

> ps：
>
> 1、运行方式：./xxx_init.sh centos
>
> 2、验证白名单：for i in {1..10}; do nc -zv [IP] 2033; done	如果全部 succeeded，说明白名单生效
>
> 3、验证限速：在非白名单的机器（如手机热点）上执行同样的测试。你应该会发现第 4 次或第 7 次连接开始出现延迟或拒绝
>
> 4、关闭防火墙防爆破方式：vnc方式连接到云服务器/虚拟机，然后重启防火墙即可重新刷新限制规则。或者执行添加信任网段命令：ufw insert 1 allow from 192.168.10.0/24 to any port 2033 proto tcp 插入到最前



# 2、测试网络连通性&发送告警

~~~shell
#!/bin/bash
to="zhangsan@1.com"
cc="lisi@1.com"
n=0              		# 连续失败次数计数器
status_var=1     		# 当前状态：1=通，0=不通
max_failures=10  		# 连续失败多少次后发告警邮件
retry_interval=300 		# 重发邮件的间隔（秒）

while true
do
  # Ping测试
  ping -c 1 192.168.1.207 > /dev/null 2>&1
  
  if [ $? -ne 0 ]; then
    # Ping失败
    let n++
    
    if [ $status_var -eq 1 ]; then
      # 状态从通变为不通
      status_var=0
      echo "网络中断：ping不通" | mail -s "网络连通性告警" -c $cc $to
    elif [ $n -ge $max_failures ] && [ $((n % max_failures)) -eq 0 ]; then
      # 连续失败达到阈值，且是阈值的倍数时发送邮件（避免重复发送）
      echo "持续ping不通（连续失败 $n 次）" | mail -s "网络持续中断告警" -c $cc $to
      sleep $retry_interval
    fi
    
  else
    # Ping成功
    if [ $status_var -eq 0 ]; then
      # 状态从不通变为通
      status_var=1
      echo "状态恢复：ping通" | mail -s "网络恢复通知" -c $cc $to
    fi
    n=0  # 重置失败计数器
    sleep 5
  fi
  
  # 每次循环等待1秒，避免过于频繁的ping
  sleep 1
done
~~~



# 3、仿Linux文本界面登录

写一个系统用户交互登录界面脚本，仿linux文本界面登录

~~~shell
#!/bin/bash
IP=`ifconfig ens33|egrep -w "inet"|awk '{print $2}'`

#1、清屏
clear
#2、输出提示信息
echo "CentOS Linux 8 (Core)"
echo -e "Kernel `uname -r` on an `uname -m`\n"

echo -e "Web console: https://localhost:9090/ or https://$IP:9090/ \n"

#3、交互输入登陆名
echo -n "$HOSTNAME login: "
read account

#4、交互输入密码
read -s -t30 -p "Password: " pw
echo
~~~



# 4、内存使用率

~~~shell
#!/bin/bash
mem_total=`free -m |grep -i "mem" |tr -s ' '|cut -d' ' -f2`
mem_used=`free -m |grep -i "mem" |tr -s ' '|cut -d' ' -f3`

# 整数输出
echo "内存使用率：$((mem_used * 100 / mem_total))%"

# 浮点数输出
echo "内存使用率：`echo "scale=2;$mem_used*100/$mem_total" |bc`%"
~~~



# 5、平滑关闭服务进程

~~~shell
#!/bin/bash
if [ -f /var/run/$1.pid ];then
  PID=`cat /var/run/$1.pid`
  process_num=`ps aux |grep $PID |wc -l`
  if [ $process_num -ge 2 ];then
    kill -s QUIT $PID
    echo "killing $1 now"
  else
    echo "service $1 is close"
    rm -f /var/run/$1.pid
  fi
else
  echo "service $1 is close"
fi
~~~



# 6、扫描本地网络中存活的机器

~~~shell
#!/bin/bash

netsub="192.168.0."

echo "开始扫描网段: ${netsub}0/24"
echo "=========================="

for ip in {1..254}
do
    (
        if ping -c 1 -W 1 $netsub$ip &>/dev/null; then
            echo "$netsub$ip 在线"
        fi
    ) &
done | sort -V

# 等待所有后台任务完成
wait
echo "=========================="
echo "扫描完成"
~~~

~~~shell
# 有 ( ) - 并发执行（快）
( ping ... ) &
~~~



# 7、动态监控网卡流量

~~~shell
#!/bin/bash
# 判断用户是否传参
if [ -z "$1"] || [ "$1" == "--help" ];then
  cat << EOF
$0 网卡名称
--help 打印帮助菜单
EOF
fi



# 如果用户没有传参，则退出脚本
[ $# -lt 1 ]&&exit 1

# 第一次取值
# 1、获得当前网卡流量 初始化值
NIC_RX=`ifconfig $1|grep "RX packets"|tr -s " "|cut -d " " -f6`
NIC_TX=`ifconfig $1|grep "TX packets"|tr -s " "|cut -d " " -f6`

# 休息一秒开始循环
sleep 1


# 循环开始监控网卡流量 监控频率 1s
while :
  do
     # 2、监控当前网络的流量,第二次取值
     NIC_RX_1=`ifconfig $1|grep "RX packets"|tr -s " "|cut -d " " -f6`
     NIC_TX_1=`ifconfig $1|grep "TX packets"|tr -s " "|cut -d " " -f6`  
     
     # 3、制作输出
     # 3.1、清屏输出下文
     clear
     echo -e "\t$1 网卡流量监控"
     echo "----------------------------------------"
     echo -e "网卡: $1\n"
     # 3.2、运算得出结论
      echo -e "发送:\t$((NIC_TX_1-NIC_TX))B/s\t接收:\t$((NIC_RX_1-NIC_RX))B/s"
     
     # 重新赋值网卡初始化流入流出变量
     NIC_RX=$NIC_RX_1
     NIC_TX=$NIC_TX_1
     
     # 休眠1秒,进入下一次循环
     sleep 1
done
~~~



# 8、Mysql 备份

~~~shell
#!/bin/bash
# MySQL数据库备份脚本

BACKUP_DIR="/backup/mysql"
DATE=$(date +%Y%m%d_%H%M%S)
RETENTION_DAYS=7  # 备份保留天数

# MySQL连接配置
MYSQL_USER="backup_user"
MYSQL_PASSWORD="your_password"
MYSQL_HOST="localhost"

# 创建备份目录
mkdir -p $BACKUP_DIR/$DATE

echo "$(date) - 开始数据库备份" >> $BACKUP_DIR/backup.log

# 获取所有数据库列表（排除系统数据库）
DATABASES=$(mysql -h$MYSQL_HOST -u$MYSQL_USER -p$MYSQL_PASSWORD -e "SHOW DATABASES;" | grep -Ev "(Database|information_schema|performance_schema|mysql)")

for DB in $DATABASES; do
    echo "备份数据库: $DB"
    
    # 备份单个数据库
    mysqldump -h$MYSQL_HOST -u$MYSQL_USER -p$MYSQL_PASSWORD \
        --single-transaction --routines --triggers $DB > $BACKUP_DIR/$DATE/${DB}.sql
    
    # 压缩备份文件
    gzip $BACKUP_DIR/$DATE/${DB}.sql
    
    # 验证备份文件
    if [ -s $BACKUP_DIR/$DATE/${DB}.sql.gz ]; then
        echo "✓ $DB 备份成功"
    else
        echo "✗ $DB 备份失败"
    fi
done

# 清理旧备份
find $BACKUP_DIR -name "20*" -type d -mtime +$RETENTION_DAYS -exec rm -rf {} \;

echo "$(date) - 备份完成，文件保存在: $BACKUP_DIR/$DATE" >> $BACKUP_DIR/backup.log

# 发送备份报告（需要配置邮件）
# mail -s "MySQL备份报告" admin@company.com < $BACKUP_DIR/backup.log
~~~



# 9、磁盘空间清理

~~~shell
#!/bin/bash
# 磁盘空间清理脚本

LOG_FILE="/var/log/disk_clean.log"
THRESHOLD=80  # 磁盘使用率阈值

echo "$(date) - 开始磁盘清理" >> $LOG_FILE

# 检查根分区使用率
usage=$(df / | awk 'NR==2 {print $5}' | sed 's/%//')

if [ $usage -gt $THRESHOLD ]; then
    echo "磁盘使用率 ${usage}%，超过阈值 ${THRESHOLD}%，开始清理..." >> $LOG_FILE
    
    # 清理日志文件（保留最近7天）
    find /var/log -name "*.log" -type f -mtime +7 -delete
    echo "已清理7天前日志文件" >> $LOG_FILE
    
    # 清理临时文件
    rm -rf /tmp/*
    rm -rf /var/tmp/*
    echo "已清理临时文件" >> $LOG_FILE
    
    # 清理包管理器缓存
    if command -v apt-get &> /dev/null; then
        apt-get clean
        echo "已清理APT缓存" >> $LOG_FILE
    elif command -v yum &> /dev/null; then
        yum clean all
        echo "已清理YUM缓存" >> $LOG_FILE
    fi
    
    # 清理系统日志（journal）
    journalctl --vacuum-time=7d 2>/dev/null
    
    # 重新检查使用率
    new_usage=$(df / | awk 'NR==2 {print $5}' | sed 's/%//')
    echo "清理完成，当前磁盘使用率: ${new_usage}%" >> $LOG_FILE
else
    echo "磁盘使用率 ${usage}%，未超过阈值，无需清理" >> $LOG_FILE
fi
~~~



# 10、统计可登录账户有多少个

~~~bash
#!/bin/bash

# 方法 1:
grep "bash$" /etc/passwd | wc -l

# 方法 2:
awk -F: '/bash$/{count++} END{print count}' /etc/passwd
~~~



# 11、自动创建相应的账户及配置密码

若用户不输入账户名, 则提示必须输入账户名并退出脚本；

若用户不输入密码, 则统一使用默认的 123456 作为默认密码；

~~~bash
#!/bin/bash

read -e -p "请输入用户名: " user

# 使用‐z 可以判断一个变量是否为空,如果为空,提示用户必须输入账户名,并退出脚本,退出码为 2
if [ -z $user ];then
   	echo "您必须输入账户名"
 	exit 2
fi

# 使用 stty ‐echo 关闭 shell 的回显功能
# 使用 stty  echo 打开 shell 的回显功能
stty -echo
read -p "请输入密码: " pass
stty echo
pass=${pass:‐123456}
useradd "$user"
echo "$pass" | passwd --stdin "$user"
~~~



