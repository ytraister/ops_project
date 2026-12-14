# Beszel

# 1、Beszel 介绍

Beszel 是一个轻量级的服务器监控平台，包含 Docker 统计信息、历史数据和警报功能

官网：https://beszel.dev/zh/guide/what-is-beszel



**架构**

Beszel 由两个主要组件组成：**中心 (hub)** 和 **代理 (agent)**

- **中心 (hub)**：一个基于 [PocketBase](https://pocketbase.io/) 构建的 Web 应用程序，提供用于查看和管理连接系统的仪表板；
- **代理 (agent)**：在您要监控的每个系统上运行，并将系统指标传递给中心；



**优点**

- **轻量级**：比主要解决方案更小，资源占用更少；
- **简单**：易于设置，无需公网暴露；
- **Docker 统计**：跟踪每个容器的 CPU、内存和网络使用历史；
- **警报**：可配置 CPU、内存、磁盘、带宽、温度、负载平均值和状态的警报；
- **多用户**：用户管理自己的系统。管理员可以在用户之间共享系统；



**相比较其他监控软件**

它告别传统监控软件的监控连接方式（服务器向客户端拉取监控数据。如：Prometheus、Zabbix）

而且传统监控连接方式需要客户端开放指定监控端口，会将监控端口进行暴漏在外网，着实不安全



# 2、Beszel 服务器端安装

Beszel 不用额外配置其他端口，它内部直接做跳转（默认会使用 45876 端口进行通信）

安装文档参考：https://beszel.dev/zh/guide/getting-started

~~~bash
mkdir /opt/beszel
cd /opt/beszel
vim docker-compose.yml

services:
  beszel:
    image: henrygd/beszel
    container_name: beszel
    restart: unless-stopped
    environment:
      - APP_URL=http://localhost:8090
    ports:
      - 8000:8090
    volumes:
      - ./beszel_data:/beszel_data
~~~



## 1. 启动 Dashboard

启动中心 (hub) 后，导航至 [http://服务器ip:8000](http://192.168.2.110:8000/)

根据系统提示创建帐户，并登录



## 2. 添加设备

这里以 Linux 系统进行演示。如下图所示，仅需三步：

1. 点击 Dashboard 右上角的 “添加系统”，选择安装方式；
2. 填写服务器基本信息（名称、主机/IP）；
3. 复制 Linux 安装命令到被监控端设备中运行即可；

<img src="assets\21-1.png" align="left" width="50%">



# 3、Beszel 客户端安装

Beszel 采用 "客户端主动出网、自动上传数据" 模式（逆向连接模式），无需暴漏端口



## 1. Linux 监控配置

从服务器 Dashboard 添加设备处，拷贝安装命令

~~~bash
cd /opt
curl -sL https://get.beszel.dev -o /tmp/install-agent.sh && chmod +x /tmp/install-agent.sh && /tmp/install-agent.sh -p 45876 -k "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJQeczCXTPIopYbPwDJUQSY/DlroioOWl5AnwY4914CE" -t "2958-5d07121b8e-1d19-c060f14ee9" -url "http://192.168.2.110:8000" --china-mirrors
# 将url地址改为服务器的ip地址和网页端口号即可
~~~



关于客户端卸载

~~~bash
systemctl stop beszel-agent 2>/dev/null
rm -f /etc/systemd/system/beszel-agent.service
systemctl daemon-reload
rm -rf /opt/beszel-agent
rm -rf /tmp/install-agent.sh
~~~



## 2. Windows Server 监控配置

手动安装 Agent 客户端，手动添加 key、Token、监控服务器IP+端口号 方式进行监控



**默认支持 Windows 端监控**

1、从服务器 Dashboard 添加设备处，拷贝安装命令。在被监控端以 powershell 方式运行即可

~~~bash
& iwr -useb https://get.beszel.dev -OutFile "$env:TEMP\install-agent.ps1"; & Powershell -ExecutionPolicy Bypass -File "$env:TEMP\install-agent.ps1" -Key "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJ2/+41BJqdJG4XJN9tKraT5if+33phmrsIYc3hNDb8i" -Port 45876 -Token "477170-07db049c-40fce2-1d8784e8" -Url "http://192.168.2.110:8000"
~~~

2、如果有多个磁盘，可以使用如下命令进行添加：

```bash
nssm set beszel-agent AppEnvironmentExtra "+EXTRA_FILESYSTEMS=D:,E:,F:"
```

```bash
# 实际操作如下
# 以管理员方式运行PowerShell
& "C:\Users\Administrator\AppData\Local\Microsoft\WinGet\Links\nssm.exe" set beszel-agent AppEnvironmentExtra "+EXTRA_FILESYSTEMS=D:"

# 重启服务
Restart-Service beszel-agent
```

3、关于客户端卸载

~~~bash
# 1. 强行停止服务
Stop-Service beszel-agent -ErrorAction SilentlyContinue

# 2. 使用绝对路径的 nssm 彻底强删服务（会把注册表里的痕迹一起抹掉）
& "C:\Users\Administrator\AppData\Local\Microsoft\WinGet\Links\nssm.exe" remove beszel-agent confirm

# 3. 删掉下载的二进制程序和临时文件
Remove-Item -Recurse -Force "C:\Users\Administrator\AppData\Local\Microsoft\WinGet\Links\beszel-agent.exe" -ErrorAction SilentlyContinue
~~~

> ps：而若想在 **Windows Server** 端运行，推荐使用下面的一键脚本



**更适配 Windows Server 端监控**

手动下载并传输 Agent 文件到 被监控服务器

下载地址: https://github.com/henrygd/beszel/releases/download/v0.18.7/beszel-agent_windows_amd64.zip

> 1、beszel-agent_windows_amd64.zip 解压后将该目录重命名为：**Beszel-Agent**；
>
> 2、将 **Beszel-Agent** 并放置在 C:\Program Files\ 中；
>
> 3、在 C盘 任意位置，复制如下cmd脚本（自行改Token、URL、Key）；
>
> 4、以管理员身份运行该脚本名。如果显示 “监控未运行”，则选择 序号3 更新配置即可；



保存并运行如下 cmd 脚本（Windows 也通用）：

~~~
@echo off
setlocal enabledelayedexpansion
:: =================【用户配置区域：在这里修改你的 Token、URL 和 Key】=================
set "BZ_TOKEN=40811cd-ea10cxxx-ad26c8c"
set "BZ_URL=http://192.168.2.110:8000"
set "BZ_KEY=ssh-ed25519 AAAAC3NzxxxJqdJG4XJN9tKraT5if+33phmrsIYc3hNDb8i"
:: ====================================================================================

cd /d "%~dp0"
cacls.exe "%SystemRoot%\system32\config\system" >nul 2>&1 || (echo [ERROR] 请右键选择“以管理员身份运行”！ & pause & exit /b)

:MENU
cls
echo ====================================================
echo              Beszel Agent 交互式管理脚本
echo ====================================================
set "INST=NO" & if exist "C:\Program Files\Beszel-Agent\beszel-agent.exe" set "INST=YES"
if "%INST%"=="YES" (echo [状态看板] 核心程序: 已就绪 — 路径: C:\Program Files\Beszel-Agent) else (echo [状态看板] 核心程序: 未就绪 — 请先将 exe 放入指定目录)
set "RUN=NO" & tasklist | findstr /i "beszel-agent.exe" >nul 2>&1 && set "RUN=YES"
if "%RUN%"=="YES" (echo [运行状态] 正在后台运行) else (echo [运行状态] 未运行)
echo ====================================================
if "%INST%"=="NO" (echo [提示] 请先手工将 'beszel-agent.exe' 放入 C:\Program Files\Beszel-Agent 目录下！ & pause & goto MENU)
echo.
echo 请选择您要执行的操作:
echo [1] 启动监控 (拉起后台任务)
echo [2] 关闭监控 (彻底结束进程)
echo [3] 覆盖配置 (重调参数/磁盘扫描)
echo [4] 彻底清除 (仅卸载自启任务/不删exe)
echo [5] 退出脚本
echo.
set /p "num_choice=请输入数字 (1-5): "
if "%num_choice%"=="1" goto START_AGENT
if "%num_choice%"=="2" goto STOP_AGENT
if "%num_choice%"=="3" goto UPDATE_CONFIG
if "%num_choice%"=="4" goto UNINSTALL_TASK
if "%num_choice%"=="5" goto EXIT
goto MENU

:UPDATE_CONFIG
echo. & echo [INFO] 开始扫描服务器本地磁盘...
set "EXTRA_DISKS="
for /f "tokens=2 delims==" %%d in ('wmic logicaldisk where "DriveType=3" get DeviceID /value 2^>nul') do (
    set "disk=%%d" & set "disk=!disk:~0,2!"
    if /i "!disk!" neq "C:" (
        if "!EXTRA_DISKS!"=="" (set "EXTRA_DISKS=!disk!") else (set "EXTRA_DISKS=!EXTRA_DISKS!,!disk!")
    )
)
echo @echo off> "C:\Program Files\Beszel-Agent\start.bat"
echo cd /d "C:\Program Files\Beszel-Agent">> "C:\Program Files\Beszel-Agent\start.bat"
if not "!EXTRA_DISKS!"=="" (
    echo [提示] 发现额外盘符: !EXTRA_DISKS! ，已自动添加。
    echo set EXTRA_FILESYSTEMS=!EXTRA_DISKS!>> "C:\Program Files\Beszel-Agent\start.bat"
)
:: 这里动态调用顶部的环境变量，确保生成的 start.bat 永远是最新的配置
echo "C:\Program Files\Beszel-Agent\beszel-agent.exe" --key "%BZ_KEY%" --listen :45876 --token "%BZ_TOKEN%" --url "%BZ_URL%">> "C:\Program Files\Beszel-Agent\start.bat"

echo [INFO] 正在配置系统开机自启任务与拉起后台进程...
schtasks /delete /tn "BeszelAgentTask" /f >nul 2>&1
schtasks /create /tn "BeszelAgentTask" /tr "\"C:\Program Files\Beszel-Agent\start.bat\"" /sc onstart /ru "NT AUTHORITY\SYSTEM" /f
taskkill /f /im beszel-agent.exe >nul 2>&1
schtasks /run /tn "BeszelAgentTask" >nul 2>&1
echo [SUCCESS] 配置生成完毕，后台监控已启动！ & goto GO_BACK

:START_AGENT
if "%RUN%"=="YES" (echo [INFO] Agent 已经在运行中。 & goto GO_BACK)
taskkill /f /im beszel-agent.exe >nul 2>&1
schtasks /run /tn "BeszelAgentTask" >nul 2>&1
echo [提示] 后台任务已成功激活。 & goto GO_BACK

:STOP_AGENT
if "%RUN%"=="NO" (echo [INFO] Agent 当前本来就没在运行。 & goto GO_BACK)
set /p "choice=确定要彻底停止并关闭监控进程吗? (y/n): "
if /i "%choice%"=="y" (
    taskkill /f /im beszel-agent.exe >nul 2>&1
    echo [INFO] 已成功停止。 & goto GO_BACK
)
goto MENU

:UNINSTALL_TASK
set /p "choice=确定要注销开机自启任务并停止进程吗? (y/n): "
if /i "%choice%" neq "y" goto MENU
taskkill /f /im beszel-agent.exe >nul 2>&1
schtasks /delete /tn "BeszelAgentTask" /f >nul 2>&1
echo [SUCCESS] 开机任务已彻底注销，后台进程已清理。
pause & goto MENU

:GO_BACK
echo ----------------------------------------------------
timeout /t 5
goto MENU

:EXIT
echo 感谢使用，脚本退出。
timeout /t 2 >nul
exit
~~~

> ps：目前该 Agent 监控客户端，不支持运行在 Windows 7 和 Windows Server 2008 R2 等较早版本
>
> 因为 Beszel Agent 是用 **Go 语言（Golang）** 编写的。Go 语言官方从 **Go 1.21** 版本开始，就彻底放弃了对 Windows 7 和 Windows Server 2008 R2 的支持。如果当前的 Beszel Agent（比如刚才脚本里下载的 v0.18.7）是用较新版本的 Go 语言编译出来的，它在 2008 R2 上就会直接闪退或报错



**更新任务计划程序**（避免服务运行3天后自动关闭）

cmd 输入命令：`taskschd.msc`，进入 任务计划程序。找到 **BeszelAgentTask** 程序

双击打开它并修改以下设置：

1. **取消勾选**：*“如果任务运行时间超过以下时间，停止任务”*（默认是3天，务必取消）
2. **勾选**：*“如果请求后任务未停止，则强行将其停止”*
3. **设置**：*“如果任务失败，按以下频率重新启动”* -> 设置为 **1 分钟**，尝试次数 **3 次**

<img src="assets\21-8.png">



## 3. Docker 容器监控配置

从服务器 Dashboard 添加设备处，拷贝安装命令

~~~bash
mkdir /opt/beszel-agent
cd /opt/beszel-agent
vim docker-compose.yml

services:
  beszel-agent:
    image: henrygd/beszel-agent
    container_name: beszel-agent
    restart: unless-stopped
    network_mode: host
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock:ro
      - ./beszel_agent_data:/var/lib/beszel-agent
      # monitor other disks / partitions by mounting a folder in /extra-filesystems
      # - /mnt/disk/.beszel:/extra-filesystems/sda1:ro
    environment:
      LISTEN: 45876
      KEY: 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJ2/+41BJqdJG4XJN9tKraT5if+33phmrsIYc3hNDb8i'
      TOKEN: 4251a-6077088a4-3e522-5aa9cb0c8
      HUB_URL: http://192.168.2.110:8000
      
docker compose up -d
~~~



关于客户端卸载

~~~bash
cd /opt/beszel-agent
docker compose down
rm -rf /opt/beszel-agent
~~~



# 4、监控数据查看

主界面查看所有信息

<img src="assets\21-2.png">



详细界面查看服务器详细运行信息

<img src="assets\21-3.png">



# 5、报警配置

采用 钉钉机器人 输出 Beszel 报警信息。由于官网默认没有钉钉的接口可以使用，参考如下网址修改脚本代码：

https://www.obsidianlyg.top/article/17c49705-90fc-8042-83ae-d824a9c66c3b



## 1. 配置机器人

1、钉钉群添加 机器人，获取 **Webhook地址**，设置关键词 **alert**

<img src="assets\21-4.png" align="left" width="60%">



2、编写 python 脚本（填入钉钉机器人的 **Webhook地址** Token值）

~~~python
[root@localhost /opt/beszel]# cat dingtalkService.py 
from http.server import BaseHTTPRequestHandler, HTTPServer
import urllib.request
import json
import sys
import re
import os

# 钉钉配置
ACCESS_TOKEN = 'cd192a3f86529518609c5a3ac4805a042974b894e681d13ddfeee3714b7d5e65'
DINGTALK_URL = f'https://oapi.dingtalk.com/robot/send?access_token={ACCESS_TOKEN}'
MAP_FILE_PATH = 'server_map.json'

def load_server_map():
    """实时读取外部文本配置"""
    if os.path.exists(MAP_FILE_PATH):
        try:
            with open(MAP_FILE_PATH, 'r', encoding='utf-8') as f:
                return json.load(f)
        except:
            pass
    return {}

def translate_message(title, message):
    title_str = title if title else ""
    message_str = message if message else ""
    
    # 1. 如果是上线通知直接拦截
    if "is up" in title_str.lower():
        return None

    # 2. 纠正访问链接 URL
    fixed_message = message_str.replace("http://localhost:8090", "http://192.168.2.110:8000")
    url_match = re.search(r'http[s]?://[^\s]+', fixed_message)
    url_str = url_match.group(0) if url_match else ""

    # 3. 直接通过 URL 里的 ID 匹配文本里的服务器别名
    server_map = load_server_map()
    raw_server_name = "未知设备"
    if url_str:
        url_id = url_str.split('/')[-1].strip()
        raw_server_name = server_map.get(url_id, f"集群设备(ID: {url_id})")

    # 4. 判断是离线还是指标超额，直接输出对应的干净内容
    if "is down" in title_str.lower():
        chinese_text = (
            f"[alert] 设备离线通知\n"
            f"========================\n"
            f"【警告设备】: {raw_server_name}\n"
            f"【当前状态】: Connection Failed (连接断开)\n"
            f"【故障描述】: 监控中心无法连接到该节点，请检查离线节点\n"
            f"【详情链接】: {url_str}"
        )
    else:
        # 提取指标和数值
        metric = "系统"
        if "memory" in title_str.lower() or "memory" in message_str.lower(): metric = "内存"
        elif "cpu" in title_str.lower() or "cpu" in message_str.lower(): metric = "CPU"
        elif "disk" in title_str.lower() or "disk" in message_str.lower(): metric = "磁盘"
        elif "bandwidth" in title_str.lower(): metric = "带宽"

        percent_match = re.search(r'\d+(\.\d+)?%', message_str)
        time_match = re.search(r'(\d+)\s+minutes', message_str)
        percent_str = percent_match.group(0) if percent_match else "高额"
        time_str = time_match.group(1) if time_match else "3"

        chinese_text = (
            f"[alert] 告警通知\n"
            f"========================\n"
            f"【服务器】: {raw_server_name}\n"
            f"【告警类型】: {metric} 超过阈值\n"
            f"【详细数据】: 过去 {time_str} 分钟内均值达 {percent_str}\n"
            f"【详情链接】: {url_str}"
        )
        
    return chinese_text

class ForwardRequestHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.send_header('Content-type', 'application/json')
        self.end_headers()
        self.wfile.write(json.dumps({'result': 'HTTP SERVER OK'}).encode())
 
    def do_POST(self):
        self.send_response(200)
        self.send_header('Content-type', 'application/json')
        self.end_headers()
        self.wfile.write(json.dumps({'result': 'SUCCESS'}).encode())

        try:
            content_length = int(self.headers.get('content-length', 0))
            raw_data = self.rfile.read(content_length).decode('utf-8')
            json_data = json.loads(raw_data)
            
            final_content = translate_message(json_data.get('title', ''), json_data.get('message', ''))
            if final_content is None: return
            
            req = urllib.request.Request(
                DINGTALK_URL, 
                data=json.dumps({'msgtype': 'text', 'text': {'content': final_content}}).encode('utf-8'), 
                headers={'Content-Type': 'application/json'}
            )
            with urllib.request.urlopen(req, timeout=5) as response:
                pass
        except Exception as e:
            print(f"处理转发时发生异常: {e}", file=sys.stderr)

def run_server():
    httpd = HTTPServer(('0.0.0.0', 8800), ForwardRequestHandler)
    httpd.serve_forever()

if __name__ == "__main__":
    run_server()
~~~

~~~bash
# server_map.json
# 使用如下json文件，将 beszel生成的专属服务器节点id 转化为 服务器节点名称
# 该id值，可通过访问agent监控详情页url地址找到对应值
[root@localhost /opt/beszel]# cat server_map.json
{
  "nexak92oxm0e7sr": "2.100 GitLab_App",
  "ucowkmw40qh081u": "2.105 GitLab_Web",
  "xs3ps2x1rbdafrd": "P1",
  "phi5ng90grbq74f": "Q7",
  "ns19onvv8upsk2v": "Q9",
  "3ui4kmvwobztx8d": "SZQ8"
}
~~~



## 2. 启动 dingtalk-service 容器

修改 docker-compose.yml（新增 **dingtalk-service** 用于与 Beszel监控 在同一网络下 输出报警信息到钉钉）

> ps：由于 Beszel 服务器端采用 Docker 方式部署，因此 钉钉python脚本需跟 Beszel 在同一 Docker网络 下

~~~yaml
[root@localhost /opt/beszel]# cat docker-compose.yml 
services:
  beszel:
    image: henrygd/beszel
    container_name: beszel
    restart: unless-stopped
    environment:
      - APP_URL=http://localhost:8090
    ports:
      - 8000:8090
    volumes:
      - ./beszel_data:/beszel_data

  dingtalk-service:
    image: python:3.10-slim
    container_name: dingtalk-service
    restart: unless-stopped
    working_dir: /app
    volumes:
      - .:/app
    command: python3 -u dingtalkService.py	 # -u 参数防止不刷缓存
    ports:
      - 127.0.0.1:8800:8800					 # 只允许宿主机本地通过 127.0.0.1 访问
~~~



## 3. 测试并应用

1、在 Beszel 服务器网页端，添加 **Webhook/推送通知** 地址（测试成功后，点击保存）：

~~~
generic://dingtalk-service:8800?template=json&disabletls=yes
~~~

<img src="assets\21-5.png">



2、回到 监控主页，点击某台服务器的最右边的 “🔔”，对其中一个或多个监控选项设置监控阈值



3、等待片刻，钉钉将输出类似如下信息

<img src="assets\21-6.png" align="left">



# 6、云服务器监控

以上的客户端部署方法都是监控内网机器的。而若想监控 云服务器且确保监控安全，需要执行如下操作：



## 1. 配置端口映射

将 192.168.2.110:8000 映射到 公司公网IP 的 36021 端口（端口自定义，越复杂越好）

并将 客户端（Agent）的连接方式修改，如下所示（Linux服务器）：

~~~bash
cd /opt
curl -sL https://get.beszel.dev -o /tmp/install-agent.sh && chmod +x /tmp/install-agent.sh && /tmp/install-agent.sh -p 45876 -k "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJQxxxxxxxxxioOWl5AnwY4914CE" -t "2958-5d07121b8e-1d19-c060f14ee9" -url "http://公司公网ip:36021" --china-mirrors
# 将url地址改为公司公网ip地址和映射端口号即可
~~~



## 2. 出口 IP 白名单锁定

云服务器出口 IP 白名单锁定。由于 Beszel 使用 Docker 方式部署的，因此使用 iptables 对其端口进行限制

在 Beszel 服务器中开启 iptables 防火墙，限制只有白名单IP才能访问监控端口，其他拉黑

路径在：/usr/local/iptables.sh

~~~bash
#!/bin/bash

iptables -F INPUT
iptables -F DOCKER-USER 2>/dev/null

iptables -A INPUT -i lo -j ACCEPT
iptables -A INPUT -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT
iptables -A INPUT -p tcp --dport 22 -s 192.168.2.0/24,10.0.80.0/24 -j ACCEPT
iptables -P INPUT DROP

iptables -A DOCKER-USER -i lo -j ACCEPT
iptables -A DOCKER-USER -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT
iptables -A DOCKER-USER -s 172.16.0.0/12 -j ACCEPT
iptables -A DOCKER-USER -p tcp --dport 8090 -s 120.25.246.91,120.77.54.37 -j ACCEPT
iptables -A DOCKER-USER -p tcp --dport 8090 -s 192.168.2.0/24,10.0.80.0/24 -j ACCEPT
iptables -A DOCKER-USER -m conntrack --ctstate NEW -j DROP
~~~



## 3. 服务端密码强度

确保 Beszel 网页后台（Hub）的管理员账号密码够复杂（大小写+特殊字符），防止被恶意自动化脚本扫描撞库

暂定密码：LWjM7EU_YqJEIC3



## 4. 后台的 Host/IP 用 Token 认领

在 Web 后台添加这些外网云服务器时，`Host/IP` 框里 **不要写云服务器的真实外网 IP**，改填写 Token 标识，这样 Hub 和 Agent 之间的安全咬合度最高

<img src="assets\21-7.png" align="left" width="50%">



# 7、补充：Windows较早版本监控

解决 Windows 7 和 Windows Server 2008 R2 等较早版本



使用纯脚本方式（非Beszel系统监控）

针对 旧版系统 监控磁盘空间、内存运行情况。超过阈值则报警（手动创建计划任务添加脚本每5分钟运行监测）

~~~
@echo off
setlocal enabledelayedexpansion

:: ================================= 配置区域 =================================
set "SERVER_NAME=Q7Hangfire"
set "MEM_LIMIT=85"
set "DISK_LIMIT=10"        :: 当磁盘空间小于10%时，触发报警
set "WEBHOOK_URL=https://oapi.dingtalk.com/robot/send?access_token=cd192a3f86529518609c5a3ac4805a042974b894e681d13ddfeee3714b7d5e65"
:: ============================================================================

echo [INFO] 开始检测系统状态...

:: 1. 动态获取物理内存数据
set "TotalMem=" & set "FreeMem="
for /f "tokens=2 delims==" %%i in ('wmic computersystem get TotalPhysicalMemory /value 2^>nul') do (
    set "str=%%i" & set "TotalMem=!str:~0,-1!"
)
for /f "tokens=2 delims==" %%i in ('wmic os get FreePhysicalMemory /value 2^>nul') do (
    set "str=%%i" & set "FreeMem=!str:~0,-1!"
)

:: 2. 计算内存使用率
set "tot_cut=%TotalMem:~0,-6%"
set /a TotalGB=%tot_cut% / 1024
set /a FreeGB=%FreeMem% / 1048576
set /a UsedGB=%TotalGB% - %FreeGB%
set /a MemPercent=%UsedGB% * 100 / %TotalGB%

:: 3. 获取 D 盘数据
for /f "tokens=2 delims==" %%i in ('wmic logicaldisk where "DeviceID='D:'" get FreeSpace /value 2^>nul') do (
    set "str=%%i" & set "FreeSpace=!str:~0,-1!"
)
for /f "tokens=2 delims==" %%i in ('wmic logicaldisk where "DeviceID='D:'" get Size /value 2^>nul') do (
    set "str=%%i" & set "Size=!str:~0,-1!"
)
set /a FreeDiskGB=%FreeSpace:~0,-6% / 1073
set /a SizeDiskGB=%Size:~0,-6% / 1073
set /a DiskPercent=%FreeDiskGB% * 100 / %SizeDiskGB%

echo [DEBUG] 当前内存使用率: %MemPercent%%% (阈值: %MEM_LIMIT%%%)
echo [DEBUG] 当前C盘剩余空间: %DiskPercent%%% (阈值: %DISK_LIMIT%%%)

:: 4. 判定触发逻辑
if %MemPercent% GTR %MEM_LIMIT% (
    set "ALARM_TYPE=内存 超过阈值"
    set "ALARM_DATA=过去 5 分钟内均值达 %MemPercent%.00%%"
    goto BUILD_FORMAT
)

if %DiskPercent% LSS %DISK_LIMIT% (
    set "ALARM_TYPE=磁盘 空间不足"
    set "ALARM_DATA=C盘剩余空间仅剩 %DiskPercent%%%, 剩余容量 %FreeDiskGB% GB"
    goto BUILD_FORMAT
)

echo [INFO] 系统状态正常，未达到报警条件。
goto END

:BUILD_FORMAT
:: 5. 精准拼装理想输出的文本格式（第一行直接固定为你100%合规的安全关键词）
set "LINE1=alert【服务器报警】 告警通知\n"
set "LINE2=========================\n"
set "LINE3=【服务器】: %SERVER_NAME%\n"
set "LINE4=【告警类型】: %ALARM_TYPE%\n"
set "LINE5=【详细数据】: %ALARM_DATA%"

set "MSG=%LINE1%%LINE2%%LINE3%%LINE4%%LINE5%"

:: 6. 生成 VBS 发送数据
echo [INFO] 正在发送通知...
set "VBS_PATH=%TEMP%\send_toast.vbs"
(
echo Dim Http, Url, Body, MsgText
echo Url = "%WEBHOOK_URL%"
echo MsgText = "%MSG%"
echo MsgText = Replace(MsgText, "\n", vbCrLf^)
echo Body = "{""msgtype"":""text"",""text"":{""content"":""" ^& MsgText ^& """}}"
echo Set Http = CreateObject("Msxml2.ServerXMLHTTP.6.0"^)
echo Http.open "POST", Url, False
echo Http.setRequestHeader "Content-Type", "application/json; charset=utf-8"
echo On Error Resume Next
echo Http.send Body
echo If Err.Number ^<^> 0 Then
echo     WScript.Echo "? 发送失败: " ^& Err.Description
echo Else
echo     WScript.Echo "? 发送成功，状态码: " ^& Http.Status
echo End If
) > "%VBS_PATH%"

cscript //nologo "%VBS_PATH%"
del /f /q "%VBS_PATH%" >nul 2>&1

:END
pause
~~~



计划任务操作添加如下图所示：

<img src="assets\21-9.png">

<img src="assets\21-10.png">