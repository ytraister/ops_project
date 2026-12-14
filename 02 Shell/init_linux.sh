#!/bin/bash

SSH_PORT="2033"
TIME_SERVER="ntp1.aliyun.com"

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

# 脚本执行参数选项
case "$1" in
	'centos')
		# CentOS 换源
        curl -o /etc/yum.repos.d/CentOS-Base.repo http://mirrors.aliyun.com/repo/Centos-7.repo
        yum makecache && yum -y install vim wget net-tools ntpdate ntp crontabs
		systemctl stop firewalld
		systemctl disable firewalld
		sync_time
		set_ssh
		set_selinux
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
		set_ps1
		echo "Init Success. System will restart in 5s..."
        sleep 5 && reboot
		;;
	*)
		echo "Usage: $0 {centos|ubuntu}"
		exit 1;
		;;
esac