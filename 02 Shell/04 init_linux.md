# init_linux.sh

整理了 `init_linux.sh` 脚本，Linux 服务器初始化时使用（可配合 ansible 批量初始化多台服务器）

对新服务器做统一初始化、安全加固、SSH 改端口、创建运维用户，并配置可审计的 sudo 运维方式



主要执行了这些策略：

1. **基础环境初始化**
   - 自动识别 CentOS / Ubuntu
   - CentOS 7 配置阿里云 yum 源
   - 安装常用工具，如 `vim`、`wget`、`net-tools`、`lrzsz`、`sudo`、`iptables` 等
2. **关闭默认防火墙和 SELinux**
   - 关闭 `firewalld`
   - 关闭 `ufw`
   - 关闭 SELinux
   - 后续统一使用 `iptables` 管理访问策略
3. **SSH 安全配置**
   - SSH 端口改为 `2033`
   - 禁止空密码登录
   - 禁止用户自定义 SSH 环境变量
   - 限制登录认证等待时间为 `300` 秒
   - 设置 SSH 日志和认证尝试次数
4. **iptables 访问控制**
   - 仅允许指定内网网段访问 `2033`
   - 当前允许：
     - `192.168.2.0/24`
     - `10.0.80.0/24`
   - 其他来源访问 `2033` 会被拒绝
   - 规则会在 CentOS / Ubuntu 上做持久化保存
5. **时间同步**
   - 设置时区为 `Asia/Shanghai`
   - 使用阿里云 NTP 时间源同步时间
   - 写入定时任务，周期同步系统时间
6. **创建运维用户**
   - 创建 `neewer` 用户
   - 创建家目录 `/home/neewer`
   - 锁定密码登录，仅允许 SSH 密钥登录
   - 自动生成 SSH 密钥，并将公钥写入 `authorized_keys`
7. **sudo 权限与审计**
   - `neewer` 可免密 sudo 执行大多数运维命令
   - 禁止进入 root shell，如 `sudo -i`、`sudo bash`、`sudo su -`
   - 禁止执行关机、重启类命令
   - sudo 操作记录到 `/var/log/sudo.log`
8. **命令习惯优化**
   - 设置 history 时间戳
   - 设置 root 命令提示符样式



**脚本如下**

~~~bash
#!/bin/bash
set -e

# =========================
# 基础变量
# =========================
SSH_PORT="2033"
LOGIN_GRACE_TIME="300"
TIME_SERVER="ntp1.aliyun.com"

# 允许访问 SSH 新端口的内网网段。
TRUST_NETS=(
    "192.168.2.0/24"
    "10.0.80.0/24"
)

INIT_USER="neewer"
INIT_USER_PASSWORD=""     # 如需设置密码，填明文；留空则锁定密码，仅允许密钥登录
INIT_USER_KEY_FILE="/root/${INIT_USER}-login.pem"

BASE_PACKAGES="vim zip unzip net-tools tree wget curl lrzsz bash-completion ntpdate sudo"

# =========================
# 输出函数
# =========================
log() {
    echo -e "\033[32m[INFO]\033[0m $*"
}

warn() {
    echo -e "\033[33m[WARN]\033[0m $*"
}

# =========================
# 检查 root
# =========================
check_root() {
    if [ "$(id -u)" -ne 0 ]; then
        echo "请使用 root 用户执行"
        exit 1
    fi
}

# =========================
# 识别系统
# =========================
detect_os() {
    OS_ID="unknown"
    OS_VERSION_ID=""

    if [ -f /etc/os-release ]; then
        . /etc/os-release
        OS_ID="$ID"
        OS_VERSION_ID="$VERSION_ID"
    fi

    log "当前系统: ${OS_ID} ${OS_VERSION_ID}"
}

# =========================
# CentOS 7 配置阿里云 yum 源
# =========================
set_centos7_repo() {
    if [ "$OS_ID" = "centos" ] && echo "$OS_VERSION_ID" | grep -q '^7'; then
        log "CentOS 7 配置阿里云 yum 源"

        mkdir -p /etc/yum.repos.d/backup
        mv /etc/yum.repos.d/*.repo /etc/yum.repos.d/backup/ 2>/dev/null || true

        curl -fsSL -o /etc/yum.repos.d/CentOS-Base.repo \
            http://mirrors.aliyun.com/repo/Centos-7.repo

        yum clean all
        yum makecache -y
    fi
}

# =========================
# 安装基础软件
# =========================
install_packages() {
    log "安装基础软件"

    if command -v yum >/dev/null 2>&1; then
        yum install -y epel-release 2>/dev/null || true
        yum install -y $BASE_PACKAGES iptables-services cronie crontabs ntp openssh-clients

    elif command -v apt-get >/dev/null 2>&1; then
        export DEBIAN_FRONTEND=noninteractive

        echo iptables-persistent iptables-persistent/autosave_v4 boolean true | debconf-set-selections 2>/dev/null || true
        echo iptables-persistent iptables-persistent/autosave_v6 boolean true | debconf-set-selections 2>/dev/null || true

        apt-get update
        apt-get install -y $BASE_PACKAGES cron iptables iptables-persistent netfilter-persistent openssh-client

    else
        echo "未找到 yum 或 apt-get，无法安装软件"
        exit 1
    fi
}

# =========================
# 关闭系统防火墙和 SELinux
# =========================
disable_firewall_selinux() {
    log "关闭 firewalld"

    systemctl stop firewalld 2>/dev/null || true
    systemctl disable firewalld 2>/dev/null || true

    log "关闭 ufw"

    if command -v ufw >/dev/null 2>&1; then
        ufw --force disable 2>/dev/null || true
    fi

    systemctl stop ufw 2>/dev/null || true
    systemctl disable ufw 2>/dev/null || true

    log "关闭 SELinux"

    if [ -f /etc/selinux/config ]; then
        sed -i 's/^SELINUX=.*/SELINUX=disabled/' /etc/selinux/config
    fi

    if command -v setenforce >/dev/null 2>&1; then
        setenforce 0 2>/dev/null || true
    fi
}

# =========================
# 配置 iptables
# =========================
set_iptables() {
    log "配置 iptables，仅允许指定内网网段访问 SSH 端口 ${SSH_PORT}"

    iptables -C INPUT -i lo -j ACCEPT 2>/dev/null || \
        iptables -I INPUT 1 -i lo -j ACCEPT

    iptables -C INPUT -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT 2>/dev/null || \
        iptables -I INPUT 2 -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT

    while iptables -D INPUT -p tcp --dport "$SSH_PORT" -j ACCEPT 2>/dev/null; do :; done
    while iptables -D INPUT -p tcp --dport "$SSH_PORT" -j DROP 2>/dev/null; do :; done

    for net in "${TRUST_NETS[@]}"; do
        iptables -C INPUT -p tcp -s "$net" --dport "$SSH_PORT" -j ACCEPT 2>/dev/null || \
            iptables -I INPUT 3 -p tcp -s "$net" --dport "$SSH_PORT" -j ACCEPT
    done

    iptables -C INPUT -p tcp --dport "$SSH_PORT" -j DROP 2>/dev/null || \
        iptables -A INPUT -p tcp --dport "$SSH_PORT" -j DROP

    if command -v service >/dev/null 2>&1; then
        service iptables save 2>/dev/null || true
    fi

    if command -v iptables-save >/dev/null 2>&1; then
        mkdir -p /etc/iptables
        iptables-save > /etc/iptables/rules.v4 2>/dev/null || true
    fi

    systemctl enable iptables --now 2>/dev/null || true
    systemctl enable netfilter-persistent --now 2>/dev/null || true
    netfilter-persistent save 2>/dev/null || true
}

# =========================
# 修改 sshd_config 配置项
# =========================
set_sshd_option() {
    local key="$1"
    local value="$2"
    local file="/etc/ssh/sshd_config"

    if grep -Eq "^#?${key}[[:space:]]+" "$file"; then
        sed -i "s|^#\?${key}[[:space:]].*|${key} ${value}|" "$file"
    else
        echo "${key} ${value}" >> "$file"
    fi
}

# =========================
# 配置 SSH
# =========================
set_ssh() {
    log "配置 SSH"

    cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak.$(date +%F)

    set_sshd_option "Port" "$SSH_PORT"
    set_sshd_option "PermitUserEnvironment" "no"
    set_sshd_option "LoginGraceTime" "$LOGIN_GRACE_TIME"
    set_sshd_option "PermitEmptyPasswords" "no"
    set_sshd_option "HostbasedAuthentication" "no"
    set_sshd_option "IgnoreRhosts" "yes"
    set_sshd_option "LogLevel" "INFO"
    set_sshd_option "MaxAuthTries" "6"

    sshd -t

    systemctl restart sshd 2>/dev/null || systemctl restart ssh 2>/dev/null
}

# =========================
# 配置时间同步
# =========================
sync_time() {
    log "配置时间同步"

    timedatectl set-timezone Asia/Shanghai 2>/dev/null || true

    local ntpdate_path
    local hwclock_path

    ntpdate_path="$(command -v ntpdate || true)"
    hwclock_path="$(command -v hwclock || true)"

    if [ -n "$ntpdate_path" ]; then
        "$ntpdate_path" "$TIME_SERVER" || true
    fi

    if [ -n "$hwclock_path" ]; then
        "$hwclock_path" -w || true
    fi

    if command -v crontab >/dev/null 2>&1 && [ -n "$ntpdate_path" ]; then
        (
            crontab -l 2>/dev/null | grep -v "$TIME_SERVER" || true
            echo "*/5 * * * * $ntpdate_path $TIME_SERVER >/dev/null 2>&1; $hwclock_path -w >/dev/null 2>&1"
        ) | crontab -
    fi

    systemctl enable crond --now 2>/dev/null || true
    systemctl enable cron --now 2>/dev/null || true
}

# =========================
# 设置 history 时间戳
# =========================
set_history() {
    log "设置 history 时间戳"

    grep -q '^export HISTTIMEFORMAT=' /etc/profile \
        && sed -i 's|^export HISTTIMEFORMAT=.*|export HISTTIMEFORMAT="%F %T `whoami` "|' /etc/profile \
        || echo 'export HISTTIMEFORMAT="%F %T `whoami` "' >> /etc/profile
}

# =========================
# 设置 root PS1
# =========================
set_ps1() {
    log "设置 root 命令提示符"

    grep -q '^export PS1=' /root/.bashrc \
        && sed -i 's|^export PS1=.*|export PS1="[\\e[37m][[\\e[32m]\\u[\\e[37m]@\\h [\\e[36m]\\w\\\\[\\e[37m]]\\\\$[\\e[0m] "|' /root/.bashrc \
        || echo 'export PS1="[\e[37m][[\e[32m]\u[\e[37m]@\h [\e[36m]\w\\[\e[37m]]\\$[\e[0m] "' >> /root/.bashrc
}

# =========================
# 配置 sudo 命令审计
# 只记录用户通过 sudo 执行的命令，不记录普通命令。
# =========================
set_sudo_audit() {
    log "配置 sudo 命令审计日志"

    cat >/etc/sudoers.d/00-sudo-audit <<'EOF'
Defaults logfile="/var/log/sudo.log"
Defaults log_year
Defaults log_host
Defaults loglinelen=0
EOF

    chmod 0440 /etc/sudoers.d/00-sudo-audit

    if command -v visudo >/dev/null 2>&1; then
        visudo -cf /etc/sudoers.d/00-sudo-audit
    fi

    touch /var/log/sudo.log
    chmod 0600 /var/log/sudo.log
}

# =========================
# 配置 sudo 禁止进入 root shell 以及关机重启命令
# 用全局 Cmnd_Alias，避免后续新增用户时 alias 重名冲突。
# =========================
set_sudo_deny_commands() {
    log "配置 sudo 禁止进入 root shell 以及关机重启命令"

    rm -f /etc/sudoers.d/00-root-shells

    cat >/etc/sudoers.d/00-deny-commands <<'EOF'
Cmnd_Alias ROOT_SHELLS = /bin/bash, /usr/bin/bash, /bin/sh, /usr/bin/sh, /bin/su, /usr/bin/su, /bin/zsh, /usr/bin/zsh, /bin/ksh, /usr/bin/ksh
Cmnd_Alias POWER_CMDS = /sbin/init 0, /usr/sbin/init 0, /sbin/init 6, /usr/sbin/init 6, /sbin/shutdown, /usr/sbin/shutdown, /sbin/reboot, /usr/sbin/reboot, /sbin/poweroff, /usr/sbin/poweroff, /sbin/halt, /usr/sbin/halt, /bin/systemctl reboot, /usr/bin/systemctl reboot, /bin/systemctl poweroff, /usr/bin/systemctl poweroff, /bin/systemctl halt, /usr/bin/systemctl halt
EOF

    chmod 0440 /etc/sudoers.d/00-deny-commands
}

# =========================
# 统一校验 sudoers 配置
# 单独校验 sudoers.d 中的 alias 文件会出现未使用/未定义警告，
# 所以在所有 sudoers.d 文件写完后统一校验主配置。
# =========================
validate_sudoers() {
    log "校验 sudoers 总配置"

    if command -v visudo >/dev/null 2>&1; then
        visudo -cf /etc/sudoers
    fi
}

# =========================
# 创建普通运维用户
# - 创建家目录
# - 加入 wheel/sudo 组
# - 配置免密 sudo
# - 生成较短的 Ed25519 SSH 密钥对，并把公钥写入 authorized_keys
# =========================
create_user() {
    log "创建普通运维用户: ${INIT_USER}"

    if id "$INIT_USER" >/dev/null 2>&1; then
        warn "用户 ${INIT_USER} 已存在"
    else
        useradd -m -d "/home/${INIT_USER}" -s /bin/bash "$INIT_USER"
    fi

    mkdir -p "/home/${INIT_USER}"
    chown -R "${INIT_USER}:${INIT_USER}" "/home/${INIT_USER}"
    chmod 700 "/home/${INIT_USER}"

    if getent group wheel >/dev/null 2>&1; then
        usermod -aG wheel "$INIT_USER"
        sed -i 's/^# %wheel/%wheel/' /etc/sudoers 2>/dev/null || true
    fi

    if getent group sudo >/dev/null 2>&1; then
        usermod -aG sudo "$INIT_USER"
    fi

    if [ -n "$INIT_USER_PASSWORD" ]; then
        echo "${INIT_USER}:${INIT_USER_PASSWORD}" | chpasswd
    else
        passwd -l "$INIT_USER" >/dev/null 2>&1 || true
    fi

    log "配置 ${INIT_USER} 免密 sudo"

    cat >"/etc/sudoers.d/${INIT_USER}" <<EOF
${INIT_USER} ALL=(ALL) NOPASSWD: ALL, !ROOT_SHELLS, !POWER_CMDS
EOF

    chmod 0440 "/etc/sudoers.d/${INIT_USER}"

    log "为 ${INIT_USER} 生成 SSH 密钥"

    mkdir -p "/home/${INIT_USER}/.ssh"
    chmod 700 "/home/${INIT_USER}/.ssh"

    rm -f "$INIT_USER_KEY_FILE" "${INIT_USER_KEY_FILE}.pub"

    if ssh -Q key 2>/dev/null | grep -qx ssh-ed25519; then
        ssh-keygen -q -t ed25519 -f "$INIT_USER_KEY_FILE" -N "" -C "${INIT_USER}@$(hostname)-$(date +%Y%m%d%H%M%S)"
    else
        warn "当前 OpenSSH 不支持 ed25519，降级使用 RSA 2048"
        ssh-keygen -q -t rsa -b 2048 -f "$INIT_USER_KEY_FILE" -N "" -C "${INIT_USER}@$(hostname)-$(date +%Y%m%d%H%M%S)"
    fi

    touch "/home/${INIT_USER}/.ssh/authorized_keys"

    if [ -f "${INIT_USER_KEY_FILE}.pub" ]; then
        grep -qxF "$(cat "${INIT_USER_KEY_FILE}.pub")" "/home/${INIT_USER}/.ssh/authorized_keys" 2>/dev/null || \
            cat "${INIT_USER_KEY_FILE}.pub" >> "/home/${INIT_USER}/.ssh/authorized_keys"
    fi

    chmod 600 "/home/${INIT_USER}/.ssh/authorized_keys"
    chown -R "${INIT_USER}:${INIT_USER}" "/home/${INIT_USER}/.ssh"

    chmod 600 "$INIT_USER_KEY_FILE"
    chmod 644 "${INIT_USER_KEY_FILE}.pub" 2>/dev/null || true

    log "SSH 私钥临时生成在: ${INIT_USER_KEY_FILE}"
}

# =========================
# 打印本次生成的私钥内容，自行存储
# =========================
print_user_key() {
    if [ -f "$INIT_USER_KEY_FILE" ]; then
        echo
        echo "==================== ${INIT_USER} SSH PRIVATE KEY BEGIN ===================="
        cat "$INIT_USER_KEY_FILE"
        echo "===================== ${INIT_USER} SSH PRIVATE KEY END ====================="
    else
        warn "未找到本次生成的私钥文件: ${INIT_USER_KEY_FILE}"
    fi
}

# =========================
# 主函数
# =========================
main() {
    check_root
    detect_os

    set_centos7_repo
    install_packages
    disable_firewall_selinux
    set_iptables
    sync_time
    set_ssh
    set_history
    set_ps1
    set_sudo_audit
    set_sudo_deny_commands
    create_user
    validate_sudoers

    log "初始化完成"
    log "SSH 新端口: ${SSH_PORT}"
    log "sudo 审计日志: /var/log/sudo.log"
    log "请保存下面打印的私钥内容，后续可使用: ssh -i ${INIT_USER}-login.pem -p ${SSH_PORT} ${INIT_USER}@服务器IP"
	log "若出现私钥文件权限问题，使用该命令修改为只读即可：chmod 600 ${INIT_USER}-login.pem"
    print_user_key
    log "后续登录请使用 ansible_port=${SSH_PORT}"
}

main "$@"
~~~



ps：若不需要注册用户、配置iptables时，可注释主函数里的函数调用，如下所示

~~~bash
main() {
    check_root
    detect_os

    set_centos7_repo
    install_packages
    disable_firewall_selinux
    #set_iptables
    sync_time
    set_ssh
    set_history
    set_ps1
    #set_sudo_audit
    #set_sudo_deny_commands
    #create_user
    #validate_sudoers

    log "初始化完成"
    log "SSH 新端口: ${SSH_PORT}"
    #log "sudo 审计日志: /var/log/sudo.log"
    #log "请保存下面打印的私钥内容，后续可使用: ssh -i ${INIT_USER}-login.pem -p ${SSH_PORT} ${INIT_USER}@服务器IP"
	#log "若出现私钥文件权限问题，使用该命令修改为只读即可：chmod 600 ${INIT_USER}-login.pem"
    #print_user_key
    log "后续登录请使用 ansible_port=${SSH_PORT}"
}
~~~



**两种装机方式**

可直接拷贝如下脚本在目标服务器上运行，也可通过 ansible 批量对多台服务器运行初始化操作

```bash
# 针对 普通shell装机 方式
chmod +x /root/init_linux.sh
./root/init_linux.sh

# 执行完 init.sh 初始化脚本后，需手动删除 root/neewer-login.pem root/neewer-login.pem.pub

------------------------------------------------------------------------------------------

# 针对 ansible装机 方式
ansible all -m script -a "/root/init.sh"

# 执行完 init.sh 初始化脚本后，再执行如下两个脚本：
# 1、【主控机】将自动拉回每台机器私钥，以如下方式进行存储
# ./keys/192.168.1.10/root/neewer-login.pem
# ./keys/192.168.1.11/root/neewer-login.pem
ansible all -m fetch -a "src=/root/neewer-login.pem dest=./keys/"

# 2、删除私钥、公钥备份文件
ansible all -m shell -a "rm -f /root/neewer-login.pem /root/neewer-login.pem.pub"
```



**iptables防火墙策略**

当需要额外配置 iptables 策略时，可执行如下操作进行添加端口或限制

~~~bash
# 举例如下：
# centos
iptables -I INPUT -p tcp --dport 8080 -j ACCEPT
iptables -I INPUT -p tcp --dport 9000 -s 192.168.2.0/24 -j ACCEPT
service iptables save
cat /etc/sysconfig/iptables

------------------------------------------------------------------------------------------

# ubuntu
iptables -I INPUT -p tcp --dport 8080 -j ACCEPT
netfilter-persistent save
cat /etc/iptables/rules.v4
~~~



