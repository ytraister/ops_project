# 安装 GitLab

公司内网服务器安装一台 CentOS 7 虚拟机（主要用于 GitLab 专用）

虚拟机配置参数：4核 8G 200G，开放 8000 端口访问 GitLab 网址



## 1、下载并安装

```bash
# 安装依赖包
sudo yum install -y policycoreutils-python

sudo curl -LO https://packages.gitlab.com/gitlab/gitlab-ce/packages/el/7/gitlab-ce-15.8.1-ce.0.el7.x86_64.rpm/download.rpm
sudo rpm -ivh download.rpm

# 默认安装路径在：/opt/gitlab/
# 其他配置文件路径在：/etc/gitlab、/var/opt/gitlab、/var/log/gitlab
```



### 1. 修改配置文件

vim /etc/gitlab/gitlab.rb

```bash
# Web 服务端口配置：
external_url 'http://内网服务器ip:8000'

# nginx端口：
nginx['listen_port'] = 8000
nginx['listen_https'] = false

# ssh端口：
gitlab_rails['gitlab_shell_ssh_port'] = 2033
```

防火墙开启 8000、2033 端口



### 2. 应用配置并启动

```bash
gitlab-ctl reconfigure
gitlab-ctl restart
```



### 3. 修改GitLab root密码

```shell
# 查看默认root密码（仅24小时有效）
cat /etc/gitlab/initial_root_password

# 修改密码
gitlab-rake "gitlab:password:reset"
```



## 2、访问 GitLab Web

安装并配置 GitLab 后，打开 web 浏览器并输入服务器的 IP 地址或 hostname

```bash
http://Server-IP-Address-or-Hostname:port
```



## 3、GitLab 开机自启

```shell
[root@localhost ~]# find / -name "gitlab-runsvdir.service"
/usr/lib/systemd/system/gitlab-runsvdir.service
/sys/fs/cgroup/systemd/system.slice/gitlab-runsvdir.service
/etc/systemd/system/multi-user.target.wants/gitlab-runsvdir.service

[root@localhost ~]# systemctl enable gitlab-runsvdir.service
```



# GitLab 迁移

需求：将 阿里云ECS服务器里的 GitLab 迁移至公司内网使用

> ps：需要注意网络传输问题（公网ip开启端口映射 或者 使用堡垒机跳转）



安装 GitLab 15.8.1 版本（ps：内网 GitLab 跟阿里云ECS服务器里的 GitLab 版本需一致才能迁移成功）



## 1、备份原 GitLab 数据

暂停开发人员的 GitLab 代码上传、下拉操作。确保原 GitLab 服务器有足够的存储空间可以进行备份



备份时需要保持 GitLab 处于正常运行状态。以下操作都在原 GitLab 服务器上操作

~~~bash
# 可直接执行如下命令进行备份（该命令会备份gitlab仓库、数据库、用户、用户组、用户密钥、权限等信息）
gitlab-rake gitlab:backup:create

# 默认会将备份文件存放在：/var/opt/gitlab/backups目录下
# 名称类似为1530156812_2018_06_28_10.8.4_gitlab_backup.tar的压缩包

# 验证备份文件完整性
# 用tar命令测试解压（不实际提取文件，仅验证归档完整性）
tar tvf 1530156812_2018_06_28_10.8.4_gitlab_backup.tar
# 若 tar tvf 命令也提示 异常的 EOF 或 归档损坏：直接确认文件已损坏。重新备份
~~~



如下四个文件 通过上面的命令不会自动备份的，需要额外操作手动备份

- /etc/gitlab/gitlab.rb 							# 配置文件须备份
- /var/opt/gitlab/nginx/conf 				# nginx配置文件目录
- /etc/postfix/main.cf 					       # 邮件配置备份
- /etc/gitlab/gitlab-secrets.json		   # 数据库加密密钥等认证信息



备份失败的问题排查

~~~bash
# 1、目录权限异常（常见问题）
[root@masterecs1 gitlab]# ls -ld /var/opt/gitlab/backups/
drwx------ 2 git root 4096 12月 30 14:14 /var/opt/gitlab/backups/
[root@masterecs1 gitlab]# ls -ld /var/opt/gitlab/git-data/
drwx------ 3 git git 4096 3月  21 2023 /var/opt/gitlab/git-data/
[root@masterecs1 gitlab]# ls -ld /var/opt/gitlab/gitaly/
drwx------ 3 git root 4096 12月 30 11:21 /var/opt/gitlab/gitaly/

# 修复目录权限问题（确保 git 用户拥有完整读写执行权限）：
chown -R git:git /var/opt/gitlab/backups/
chown -R git:git /var/opt/gitlab/gitaly/

# 2、确保 gitaly 服务有正常 run 状态
[root@masterecs1 ~]# gitlab-ctl status

# 3、确保磁盘空间充足
[root@masterecs1 gitlab]# df -h
[root@masterecs1 gitlab]# du -sh /var/opt/gitlab/backups/
[root@masterecs1 gitlab]# du -sh /var/opt/gitlab/git-data/
~~~



## 2、迁移 GitLab 数据

1、在新 gitlab 服务器上停止相关数据连接服务

~~~bash
# 命令如下：
gitlab-ctl stop unicorn
gitlab-ctl stop sidekiq
gitlab-ctl stop puma
~~~



2、将 原GitLab服务器生成的备份文件 发送到 新服务器的相同目录下

~~~bash
# 在旧服务器上将备份文件发送到新服务器的gitlab备份路径中
scp /var/opt/gitlab/backups/15xxx_gitlab_backup.tar root@ip:/var/opt/gitlab/backups/

scp -P 2033 -C /var/opt/gitlab/backups/15xxx_gitlab_backup.tar root@ip:/var/opt/gitlab/backups/
~~~

~~~bash
# 在 新GitLab服务器上 备份主要文件
[root@localhost /var/opt/gitlab/backups]# cd /etc/gitlab/
[root@localhost /etc/gitlab]# mv gitlab.rb gitlab.rb.bak
[root@localhost /etc/gitlab]# cd /var/opt/gitlab/nginx/conf/
[root@localhost /var/opt/gitlab/nginx/conf]# ls
gitlab-health.conf  gitlab-http.conf  nginx.conf  nginx-status.conf 
[root@localhost /var/opt/gitlab/nginx/conf]# mkdir nginx-bak
[root@localhost /var/opt/gitlab/nginx/conf]# mv *.conf nginx-bak/
[root@localhost /var/opt/gitlab/nginx/conf]# cd /etc/postfix/ 
[root@localhost /etc/postfix]# mv main.cf main.cf.bak
[root@localhost /etc/postfix]# cd /etc/gitlab/
[root@localhost /etc/gitlab]# mv gitlab-secrets.json gitlab-secrets.json.bak
~~~

~~~bash
# 在旧服务器上，拷贝如下文件到新服务器的gitlab，进行替换
scp /etc/gitlab/gitlab.rb root@ip:/etc/gitlab/
scp /var/opt/gitlab/nginx/conf/*.conf root@ip:/var/opt/gitlab/nginx/conf/
scp /etc/postfix/main.cf root@ip:/etc/postfix/
scp /etc/gitlab/gitlab-secrets.json root@ip:/etc/gitlab/
~~~



3、恢复数据

~~~bash
# 进入你的备份目录
cd /var/opt/gitlab/backups

# 修改权限
chmod 777 /var/opt/gitlab/backups/15xxx_gitlab_backup.tar

# 恢复数据（恢复指定的备份文件名称，指定文件不需要 '_gitlab_backup.tar' 后缀）
gitlab-rake gitlab:backup:restore BACKUP=15xxx
~~~



## 3、校验 GitLab 数据

~~~bash
# 验证恢复是否成功（检查用户、项目、仓库是否完整恢复）
sudo gitlab-rake gitlab:check SANITIZE=true
~~~



重启 GitLab

~~~bash
gitlab-ctl restart
~~~

浏览器访问新服务器的地址进行查看是否迁移成功



补充

若出现网页没正常显示，可以查看以下几个问题

1、nginx.pid 是否被占用（需删除旧的 nginx.pid）；

2、nginx 存放 conf 的目录是否存在；

3、核实下 /etc/gitlab/gitlab.rb 里的 nginx 指定的 external_url 网址是否正确；

4、nginx 目录是否属于 gitlab-www 用户组；

~~~bash
chown -R gitlab-www:gitlab-www /var/opt/gitlab/nginx/
~~~



## 4、脚本定期备份数据

需考虑 GitLab 数据大小、第一次备份所使用的时间（备份速度快可考虑7天备份一次、否则就30天备份一次）

GitLab 自身没有增量备份功能，需配合第三方工具使用（暂不考虑）



可编辑 /etc/gitlab/gitlab.rb 配置文件，来修改备份相关信息

~~~bash
# 设置备份文件存放路径
gitlab_rails['manage_backup_path'] = true
gitlab_rails['backup_path'] = "/var/opt/gitlab/backups"

# 设置备份过期时间
gitlab_rails['backup_keep_time'] = 604800		# 以秒为单位（7天）
~~~

~~~bash
# 修改成功后，执行如下命令重载配置文件
gitlab-ctl reconfigure
~~~



可通过 crontab 来定时备份

~~~bash
# 设置 crond 开机自启
systemctl enable crond

# 可选每周日凌晨2点备份
[root@gitlab ~]# crontab -e
0 2 * * * /opt/gitlab/bin/gitlab-rake gitlab:backup:create CRON=1 >> /var/opt/gitlab/backups/backup.log 2>&1

# CRON=1参数将告诉备份脚本禁止所有进度输出。这样就不会收到带有作业输出的冗余CRON电子邮件
~~~



# GitBlit 迁移

需求：将 内网的GitBlit  迁移至 内网GitLab

> ps：同样的。安装了 GitLab 15.8.1 版本



## 1、准备工作

1、安装 GitLab

参考前面安装步骤（略）



2、配置 ssh 密钥

~~~
ssh-keygen -t rsa -C 'root@newerhome.com' -f ~/.ssh/gitlab-rsa
~~~

> ps：拷贝 ~/.ssh/gitlab-rsa.pub 到 GitLab 的 SSHKeys 配置项中

<img src="assets\9-1.png">



3、配置 ~/.ssh/config

~~~
Host 192.168.2.105
HostName 192.168.2.105
Port 2033
User git
IdentityFile ~/.ssh/id_rsa
~~~



4、测试

~~~
[root@localhost ~]# ssh -T -p 2033 git@192.168.2.105
Welcome to GitLab, @root!
~~~



## 2、开始迁移

1、登录并创建组

登录到 Gitlab，http://192.168.2.105:8000 创建一个 Group（以 test 为例）



2、克隆项目

以克隆 192.168.2.142:10101/Test 项目为例

<img src="assets\9-2.png">

~~~
[root@localhost ~]# cd /opt

[root@localhost /opt]# git clone --mirror http://admin@192.168.2.142:10101/r/Test.git
# 输入密码：admin

[root@localhost /opt]# ls
gitlab  Test.git

[root@localhost /opt]# cd Test.git/

[root@localhost /opt/Test.git]# git push --mirror ssh://git@192.168.2.105:2033/test/Test.git
Counting objects: 33, done.
Delta compression using up to 4 threads.
Compressing objects: 100% (25/25), done.
Writing objects: 100% (33/33), 4.72 KiB | 0 bytes/s, done.
Total 33 (delta 2), reused 0 (delta 0)
remote: 
remote: 
remote: The private project test/Test was successfully created.
remote: 
remote: To configure the remote, run:
remote:   git remote add origin ssh://git@192.168.2.105:2033/test/Test.git
remote: 
remote: To view the project, visit:
remote:   http://192.168.2.105/test/Test
remote: 
remote: 
remote: 
To ssh://git@192.168.2.105:2033/test/Test.git
 * [new branch]      master -> master
 * [new branch]      refs/meta/gitblit/reflog -> refs/meta/gitblit/reflog
~~~



3、返回到 GitLab 查看效果

<img src="assets\9-3.png">



## 3、批量导入用户

1、找到 GitBlit 如下路径，让 AI 解析 userconfig 文件，导出 xlsx 文件格式

<img src="assets\9-4.png">

<img src="assets\9-5.png">



2、获取 GitLab Token

登录 GitLab -> 点击头像 -> **Settings** -> **Access Tokens** -> 创建一个具有 `api` 权限的 Token



3、编写如下 python 文件，一键导入用户（参考 AI 给出的代码）

CentOS 安装 Python3 参考：https://blog.csdn.net/weixin_47649808/article/details/125943619

~~~bash
# 安装插件
pip install pandas openpyxl requests
~~~

~~~python
import pandas as pd
import requests
import time

# --- 配置信息 ---
GITLAB_URL = "http://192.168.2.105:8000"
PRIVATE_TOKEN = "glpa..." 						# 在GitLab后台生成的Access Token
DEFAULT_PWD = "NewPassword123!"       			# 初始统一密码
HEADERS = {"PRIVATE-TOKEN": PRIVATE_TOKEN}

# 读取你导出的人员表
# 注意：确保文件名和路径正确
df = pd.read_excel("test.xlsx", engine="openpyxl")

def get_or_create_group(group_name):
    """如果Group不存在则创建，返回Group ID"""
    search_url = f"{GITLAB_URL}/api/v4/groups?search={group_name}"
    res = requests.get(search_url, headers=HEADERS).json()
    for g in res:
        if g['name'] == group_name:
            return g['id']
    
    # 创建新组
    create_url = f"{GITLAB_URL}/api/v4/groups"
    data = {"name": group_name, "path": group_name.lower().replace(" ", "-"), "visibility": "internal"}
    new_group = requests.post(create_url, headers=HEADERS, data=data).json()
    return new_group.get('id')

def create_user(username, display_name, email):
    """创建用户并返回 User ID"""
    url = f"{GITLAB_URL}/api/v4/users"
    data = {
        "email": email,
        "username": username,
        "name": display_name if pd.notna(display_name) else username,
        "password": DEFAULT_PWD,
        "skip_confirmation": "true",
        "reset_password": "true" # 强制首次登录改密码
    }
    res = requests.post(url, headers=HEADERS, data=data)
    if res.status_code == 201:
        return res.json()['id']
    elif res.status_code == 409: # 用户已存在，尝试获取ID
        user_res = requests.get(f"{GITLAB_URL}/api/v4/users?username={username}", headers=HEADERS).json()
        return user_res[0]['id'] if user_res else None
    return None

def add_user_to_group(group_id, user_id):
    """将用户加入组，设为开发者权限(Developer=30)"""
    url = f"{GITLAB_URL}/api/v4/groups/{group_id}/members"
    data = {"user_id": user_id, "access_level": 30}
    requests.post(url, headers=HEADERS, data=data)

# --- 主逻辑 ---
print("开始迁移...")
for index, row in df.iterrows():
    username = str(row['用户名']).strip()
    display_name = row['显示名称']
    teams = str(row['所属团队']).split(';') if pd.notna(row['所属团队']) else []
    
    # 模拟生成邮箱 (Gitblit导出若无邮箱，需补全)
    email = f"{username}@yourcompany.com" 
    
    # 1. 创建用户
    uid = create_user(username, display_name, email)
    if uid:
        print(f"处理用户: {username} (ID: {uid})")
        # 2. 处理所属团队 (GitLab Groups)
        for team_name in teams:
            team_name = team_name.strip()
            if team_name:
                gid = get_or_create_group(team_name)
                if gid:
                    add_user_to_group(gid, uid)
                    print(f"  - 已加入群组: {team_name}")
    time.sleep(0.1)

print("迁移完成！")
~~~



4、修改用户属性，禁止创建组

~~~python
import requests

# --- 配置信息 ---
GITLAB_URL = "http://192.168.2.105:8000"
PRIVATE_TOKEN = "glpa..." 						# 必须是管理员级别的Token
HEADERS = {"PRIVATE-TOKEN": PRIVATE_TOKEN}

def restrict_group_creation():
    # 1. 获取所有用户 (per_page=100 是为了减少请求次数)
    # 提示：如果你的用户超过 100 个，需要做分页处理
    url = f"{GITLAB_URL}/api/v4/users?per_page=100"
    users = requests.get(url, headers=HEADERS).json()
    
    print(f"开始检查共 {len(users)} 个用户...")

    for user in users:
        username = user['username']
        is_admin = user.get('is_admin', False)
        
        # 排除 admin 和具有管理员权限的用户
        if username == 'admin' or is_admin:
            print(f"  [跳过] 管理员用户: {username}")
            continue
        
        # 2. 修改用户属性，禁止创建组
        user_id = user['id']
        update_url = f"{GITLAB_URL}/api/v4/users/{user_id}"
        data = {"can_create_group": "false"}
        
        res = requests.put(update_url, headers=HEADERS, data=data)
        
        if res.status_code == 200:
            print(f"  [成功] 已禁止用户 '{username}' 创建群组")
        else:
            print(f"  [失败] 用户 '{username}' 修改失败: {res.text}")

if __name__ == "__main__":
    restrict_group_creation()
~~~



5、若用户初始化密码登录失败，执行如下命令进行重置

~~~bash
[root@localhost ~]# gitlab-rails console -e production

# 定义你要统一设置的临时密码
new_pwd = 'NewPassword123!'

# 获取所有普通用户（排除 root）
users = User.human.where.not(username: 'root')

puts "开始重置 #{users.count} 个用户的密码..."

users.each do |u|
  begin
    u.password = new_pwd
    u.password_confirmation = new_pwd
    
    # 在 15.x 版本中，通过将过期时间设为 nil 来取消强制修改密码
    u.password_expires_at = nil
    
    if u.save
      puts "成功: #{u.username}"
    else
      puts "失败: #{u.username} - #{u.errors.full_messages.join(', ')}"
    end
  rescue => e
    puts "异常: #{u.username} - #{e.message}"
  end
end

exit
~~~



6、用户登录 GitLab，自行修改密码

1. 点击右上角头像；
2. 选择 Edit profile；
3. 左边栏，选择 Password；



# 补充

## 1、修改 GitLab root密码

~~~bash
# 进入控制台
gitlab-rails console

# 查询root用户账号信息并赋值给u
u=User.find(1)

# 设置密码
u.password='root123456'					# 密码需设置高级

# 保存设置
u.save!
~~~



## 2、Jenkins 下拉 GitLab 代码报错500

记录一次 jenkins 添加 gitlab 需要下拉代码时，gitlab 修改网络选项（允许外部请求）出现报错 500 状态码

参考：https://developer.aliyun.com/article/1038848

<img src="assets\9-6.png">



解决方法如下：

~~~bash
# 进入gitlab Rails 控制台
gitlab-rails console -e production

# 依次执行如下命令：
# 1. 获取当前的设置对象
s = ApplicationSetting.last

# 2. 尝试清空已知的加密字段（跳过刚才报错的那个）
s.runners_registration_token_encrypted = nil
s.error_tracking_access_token_encrypted = nil

# 3. 强制修改你想开启的网络设置（避开 UI 保存动作）
s.allow_local_requests_from_web_hooks_and_services = true
s.allow_local_requests_from_system_hooks = true

# 4. 强制保存，忽略验证错误
s.save(validate: false)

# 5. 验证是否生效
puts "Local network requests allowed: #{s.allow_local_requests_from_web_hooks_and_services}"

exit
~~~



## 3、GitLab 服务占用内存过大

私有化部署GitLab，后期发现内存、磁盘占用过高，经过查询是 GitLab 中 Prometheus 的问题

```shell
# 在 gitlab.rb 文件中，找到prometheus相关信息
vim /etc/gitlab/gitlab.rb
```

```ruby
# 可将Prometheus进行停止，取消注释，修改为false
# prometheus['enable'] = true
prometheus['enable'] = false
```

```ruby
# 也可根据需要修改GitLab中Prometheus默认存储天数，默认保留15天，超过这个天数的会自动删除
# prometheus['flags'] = {
#   'storage.tsdb.path' => "/var/opt/gitlab/prometheus/data",	# 默认储存路径，可修改
#   'storage.tsdb.retention.time' => "3d",		# 默认保留天数是15d,这里修改为3d,代表保留3天
#   'config.file' => "/var/opt/gitlab/prometheus/prometheus.yml"
# }
```



最后重新加载配置并启动

```shell
gitlab-ctl stop
gitlab-ctl reconfigure
gitlab-ctl start
```



当然，如果需要用 Prometheus 来监控 GitLab，最好还是加大 GitLab 服务器的内存、存储等配置



## 4、GitLab 绑定 Ldap认证登录

Ldap 的安装与配置参考之前的文章



我这里 Ldap服务器 的ip地址是：192.168.9.128 端口：389（测试用）

Ldap 中用户、组的架构如下图所示：

<img src="assets/9-7.png">



编辑 /etc/gitlab/gitlab.rb 文件，添加如下配置：

```ruby
gitlab_rails['ldap_enabled'] = true
gitlab_rails['ldap_servers'] = YAML.load <<-'EOS'
main: # 'main' is the GitLab 'provider ID' of this LDAP server
    label: 'LDAP'
    host: '192.168.9.128'
    port: 389
    uid: 'uid'
    method: 'plain'                         # 加密方式，可选："tls" or "ssl" or "plain" 
    bind_dn: 'cn=admin,dc=ss,dc=com'        # Ldap管理员账号
    password: '123456'                      # Ldap管理员密码
    active_directory: false
    allow_username_or_email_login: true
    block_auto_created_users: false         # 是否阻止自动创建
    base: 'ou=People,dc=ss,dc=com'                                 # 查询的基础DN
    # user_filter: '(memberOf=cn=gitlab,ou=gitlab,dc=ss,dc=com)'
    # 过滤条件筛选用户，这里让gitlab组的成员可以访问使用
    attributes:
       username: ['uid', 'userid', 'sAMAccountName']
       email: ['mail', 'email', 'userPrincipalName']
       name: 'cn'
       first_name: 'givenName'
       last_name:  'sn'
EOS
```

```shell
# 配置完之后，重新执行GitLab的配置
gitlab-ctl reconfigure
```



测试：

重新访问 GitLab 登录页面，会发现增加了LDAP登录的选项

使用 LDAP用户登录 后，可以在 GitLab 管理员 root 账号下看到已经新添了成员：caiwu1

（提示：如果重新登录 GitLab 出现报错422，烦请删除浏览器缓存或更换其他浏览器再去访问！）

<img src="assets/9-8.png">

至此，GitLab 中 LDAP 认证配置完成