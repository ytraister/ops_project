#!/bin/bash

# 确保脚本以 root 权限运行
if [ "$EUID" -ne 0 ]; then
  echo "请使用 root 权限（或 sudo）运行此脚本！"
  exit 1
fi

echo "开始配置自定义 iptables 防火墙..."

# ==========================================
# 1. 创建并写入 iptables 规则脚本
# ==========================================
cat << 'EOF' > /usr/local/iptables.sh
#!/bin/bash

# 》宿主机
iptables -F INPUT
iptables -A INPUT -i lo -j ACCEPT
iptables -A INPUT -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT

# 》ssh
iptables -A INPUT -p tcp --dport 2033 -s 192.168.2.0/24,10.0.80.0/24 -j ACCEPT
iptables -P INPUT DROP
EOF

# 给 iptables 脚本赋予执行权限
chmod +x /usr/local/iptables.sh
echo "[成功] 已生成并赋权: /usr/local/iptables.sh"


# ==========================================
# 2. 创建并写入 systemd 服务文件
# ==========================================
cat << 'EOF' > /etc/systemd/system/custom-firewall.service
[Unit]
Description=Custom Pure IPTables Firewall Rules
After=network.target network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/local/iptables.sh
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF

echo "[成功] 已生成服务文件: /etc/systemd/system/custom-firewall.service"


# ==========================================
# 3. 重新加载 systemd 并启用服务
# ==========================================
systemctl daemon-reload
systemctl enable custom-firewall.service
systemctl start custom-firewall.service

echo "[成功] 防火墙服务已设为开机自启！"
echo "提示：你可以执行 'systemctl status custom-firewall.service' 来查看服务运行状态"