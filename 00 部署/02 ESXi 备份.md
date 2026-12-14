# ESXi 备份



# 1、不备份会出现的问题

当 ESXi 服务器出现突然断电，重启后将可能会出现虚拟机的 vmx 核心文件丢失情况；

当有勒索病毒入侵虚拟机，夺取了重要数据、更改登录密码，导致数据或虚拟机无法登录的情况；



针对虚拟机的 vmx 核心文件丢失问题，排查操作如下：



# 2、排查虚拟机出现 vmx 丢失情况

提示：

无法加载配置文件“/vmfs/volumes/5d03f34e-d0dadxxxxxx/Neewer_git服务器/Neewer_git服务器.vmx”

<img src="assets\2-1.png">



这些虚拟机显示 “无效” 且无法删除 / 登录

核心原因是 **虚拟机文件（.vmx/.vmdk 等）损坏、存储路径失效，或 ESXi 主机重启后丢失了虚拟机配置关联**



以下是分步骤解决方法：



## 1. 先排查 “无效” 的直接原因

检查存储路径是否存在



打开 ESXi 网页端→存储→找到虚拟机所在的存储（比如：vsanDatastore ）→进入存储浏览器

查看 /vmfs/volumes/5d03f34e-d0dadxxxxxx/ 路径下，那些 “无效” 虚拟机的 .vmx 文件是否还存在：

- 若文件 **不存在**：说明存储损坏 / 文件丢失，无法恢复，只能删除无效条目；
- 若文件 **存在**：说明 ESXi 配置关联失效，可尝试重新注册虚拟机；

<img src="assets\2-2.png">



## 2. 解决 “无法删除无效虚拟机” （若文件不存在）

如果直接右键删除，提示删除失败，用以下命令行方式强制清理：

通过 ESXi Shell（SSH）删除无效配置

- 先通过 ssh root@192.168.xxx.xxx 登录 ESXi Shell

- 列出所有虚拟机配置文件：

  ```bash
  vim-cmd vmsvc/getallvms  	# 找到“无效”虚拟机对应的VMID（比如显示为“invalid”的条目）
  ```

- 强制移除无效虚拟机（替换VMID为实际数值）：

  ```bash
  vim-cmd vmsvc/unregister <VMID>  # 解除注册
  
  # 若仍无法删除，直接删除配置文件（需确认文件已损坏）：
  rm -rf /vmfs/volumes/存储路径/无效虚拟机文件夹/
  ```



## 3. 尝试恢复可访问的虚拟机（若文件存在）

如果存储中 `.vmx ` 文件还在，尝试重新注册：

1. 打开 ESXi 网页端→**虚拟机**→**创建 / 注册虚拟机**→选择 **注册现有虚拟机**；
2. 浏览存储，找到 “无效” 虚拟机的`.vmx ` 文件→选中后完成注册；
3. 注册后启动虚拟机，若仍提示 “无效”，说明 `.vmx` 文件损坏，只能重建（即：重装）；



## 4. 特殊情况（若文件存在）

如下图所示特殊情况：

虚拟机后缀 vmx 还有一串乱码，一般来说删除该乱码，保留 vmx 格式可以重新恢复注册虚拟机使用

<img src="assets\2-2.png">



但是，如上图目录下还有一个 README.TXT 文件，查看后发现是虚拟机中了勒索病毒（易在同网段下扩散）

<img src="assets\2-3.png">



遇到这种问题，需要及时断网，再而告知上级该现象出现，最后再讨论判断如何解决（最高效的就是删除重装）



## 5. 后续预防（避免搬迁后出现）

1. 搬迁前 **关闭所有虚拟机** 再关机，避免强制断电导致文件损坏；
2. 搬迁后检查存储连接状态（ESXi → 存储 → 确认存储 “已挂载”）；
3. 定期备份虚拟机配置和数据（比如导出 OVF 模板）；



针对 “无效” 虚拟机，大概率是存储文件损坏或丢失导致的，若文件已不存在，直接通过 SSH 强制删除无效条目



# 3、使用 GhettoVCB 备份

在专业运维眼中，**“快照（Snapshot）不等于备份”** 是一条铁律！！！

而且，使用 备份 比 快照 更加的安全、高效、可恢复性强。快照更适合开发测试、升级补丁前后的临时回滚



对比了市面上多款适合 ESXi 的备份工具，如：Veeam、傲梅等 都是付费且免费版可备份的服务器数量不多

而使用 **GhettoVCB**（开源脚本）。可直接运行在 ESXi 主机上，它通过创建快照、复制 VMDK 文件再删除快照的方式实现全量备份；完全免费，不依赖外部 API，支持备份到本地或 NFS 挂载



参考文章：http://roamnote.com/play-with-code/%E4%BD%BF%E7%94%A8-ghettovcb-%E5%A4%87%E4%BB%BD-vmware-esxi-%E8%99%9A%E6%8B%9F%E6%9C%BA/



## 1. 安装软件

ghettoVCB 下载连接：https://github.com/lamw/ghettoVCB/releases

推荐本地下载再上传到 ESXi 存储中进行离线安装

由于我的 ESXi 版本是6.5，所以下载了 [ghettoVCB - 2023_09_29](https://github.com/lamw/ghettoVCB/releases/tag/2023_09_29) zip包

~~~bash
# 安装（一定要绝对路径安装）
[root@localhost:/opt] esxcli software vib install -d /vmfs/volumes/5d03d9ca-6b4ecd91-0be9-801844e184aa/ios/vghetto-ghettoVCB-of
fline-bundle-7x.zip -f
Installation Result
   Message: Operation finished successfully.
   Reboot Required: false
   VIBs Installed: virtuallyGhetto_bootbank_ghettoVCB_1.0.0-0.0.0
   VIBs Removed: 
   VIBs Skipped:
   
# 检查文件
[root@localhost:~] ls /opt/ghettovcb/
bin                                                  ghettoVCB-vm_backup_configuration_template
ghettoVCB-restore_vm_restore_configuration_template  ghettoVCB.conf
~~~



## 2. 定义配置

1、找到 /opt/ghettovcb/ghettoVCB.conf 配置文件



配置文件解释

~~~bash
# 核心备份路径设置
VM_BACKUP_VOLUME=/vmfs/volumes/...			# 备份文件的存储路径
DISK_BACKUP_FORMAT=thin		  # 备份出的磁盘格式。thin表示精简配置（只占用实际数据大小的空间）推荐！
VM_BACKUP_ROTATION_COUNT=3	  # 备份保留份数。表示每台虚拟机只保留最近的3次备份，旧的会被自动删除

# 电源管理（在线或关机备份）
POWER_VM_DOWN_BEFORE_BACKUP=0		# 备份前是否强制关机。0表示不关机（热备份），1表示关机备份
ENABLE_HARD_POWER_OFF=0				# 如果正常关机失败，是否强制关机
ITER_TO_WAIT_SHUTDOWN=3				# 关机重试次数
POWER_DOWN_TIMEOUT=5				# 关机超时时间（分钟）

# 备份技术参数
ENABLE_COMPRESSION=0	# 是否压缩备份文件。0不压缩（默认），因为VMDK压缩非常耗 CPU，通常不建议开启
VM_SNAPSHOT_MEMORY=0	# 快照是否包含内存状态。0 表示不包含。包含内存会导致备份速度极慢
VM_SNAPSHOT_QUIESCE=0				# 是否对文件系统进行“静默”（Quiesce）。0表示关闭，直接打快照
ALLOW_VMS_WITH_SNAPSHOTS_TO_BE_BACKEDUP=0  # 若虚拟机已有手动创建的快照，是否允许备份。0表示不备份
# 若虚拟机安装了VMware Tools，建议 VM_SNAPSHOT_QUIESCE=1，增加数据一致性

# NFS 网络存储自动挂载
ENABLE_NON_PERSISTENT_NFS=0			# 是否开启临时挂载。1 表示备份开始时挂载 NFS，结束后卸载
UNMOUNT_NFS=0						# 备份任务结束后，是否卸载（断开）NFS网络存储。0表示不卸载
NFS_SERVER=172.30.0.195				# NFS 服务器的 IP 地址
NFS_VERSION=nfs						# NFS 版本（nfs3 或 nfs4）
NFS_MOUNT=/nfsshare					# 远程 NFS 服务器的共享目录路径
NFS_LOCAL_NAME=nfs_storage_backup	# 挂载到 ESXi 本地显示的名称
NFS_VM_BACKUP_DIR=mybackups			# 存储在 NFS 上的子目录名称

# 其他与邮件告警
SNAPSHOT_TIMEOUT=15					# 允许创建快照的最大等待时间（分钟）
EMAIL_ALERT=0						# 备份结束后是否发送邮件。0 关闭
EMAIL_LOG=0							# 是否在邮件里包含详细日志
EMAIL_SERVER=auroa.primp-industries.com
EMAIL_SERVER_PORT=25
EMAIL_DELAY_INTERVAL=1
EMAIL_USER_NAME=
EMAIL_USER_PASSWORD=
EMAIL_TO=auroa@primp-industries.com
EMAIL_ERRORS_TO=
EMAIL_FROM=root@ghettoVCB
WORKDIR_DEBUG=0						# 调试模式，0 关闭。开启后会保留临时工作文件，用于排错
VM_SHUTDOWN_ORDER=					# 批量操作时的虚拟机关机顺序
VM_STARTUP_ORDER=					# 批量操作时的虚拟机启动顺序
~~~



2、根据需要，自定义 ghettoVCB.conf 配置文件

> ps：实际应用场景，建议备份在一块不联网的存储服务（如：群晖 或 NFS 中）

~~~bash
vi /opt/ghettovcb/default.conf

VM_BACKUP_VOLUME=/vmfs/volumes/dell/backup
DISK_BACKUP_FORMAT=thin
VM_BACKUP_ROTATION_COUNT=3
POWER_VM_DOWN_BEFORE_BACKUP=0
VM_SNAPSHOT_QUIESCE=0
VM_SNAPSHOT_MEMORY=0
ALLOW_VMS_WITH_SNAPSHOTS_TO_BE_BACKEDUP=1
ENABLE_NON_PERSISTENT_NFS=0
UNMOUNT_NFS=0
SNAPSHOT_TIMEOUT=15
~~~



4、创建存储目录

~~~bash
mkdir -p /vmfs/volumes/dell/backup
~~~



5、创建虚拟机列表

为了方便管理，可以创建一个文本文件（例如 `vms.txt`），写上要备份的虚拟机名字（每行一个）：

<img src="assets\2-4.png">

~~~bash
vi /opt/ghettovcb/vms.txt

2.100 GitLab
2.101 Zabbix
2.103 ZFile\+VPN					# 若有特殊符号 需要加反斜杠（不建议使用特殊符号，可用_代替）
...									# 若有中文字符 建议最好是替换成英文
~~~

~~~bash
# 若虚拟机列表名称执意要有中文字符
# 查看目前所有的虚拟机列表
[root@localhost:/opt/ghettovcb/bin] vim-cmd vmsvc/getallvms
Vmid             Name             		File         								...
344    		2.69 Ubuntu 测试环境   		 [dell] Ubuntu 测试环境/Ubuntu 测试环境.vmx		...
346    		2.100 GitLab			   [dell] GitLab/GitLab.vmx						...
347    		2.70 Windows 爬虫        	  [dell] Windows 爬虫/Windows 爬虫.vmx          ...
357    		2.103 ZFile_VPN            [dell] ZFile/ZFile.vmx                       ...  
361    		2.101 Zabbix               [dell] Zabbix/Zabbix.vmx          			...

# 拷贝Name中的名字到vms.txt文件中（ps：尽管里面有空格也不要删除它）
# 若删除中文里的空格等 可能会出现如下2.69的情况 这样备份工具就识别不出来了
[root@localhost:/opt/ghettovcb/bin] cat ../vms.txt
2.69 Ubuntu 测�环�
2.70 Windows 爬虫
~~~



## 3. 运行测试

1、先进行 “模拟运行”（Dry Run）

在正式备份前，运行模拟命令。它不会真的复制文件，但会检查路径和配置是否正确：

~~~bash
cd /opt/ghettovcb/bin/
./ghettoVCB.sh -f ../vms.txt -g ../default.conf -d dryrun
~~~

<img src="assets\2-5.png">



2、手动正式备份

~~~bash
cd /opt/ghettovcb/bin/
./ghettoVCB.sh -f ../vms.txt -g ../default.conf
# 输出 "backed up OK!" 即备份成功
~~~

<img src="assets\2-6.png">

<img src="assets\2-7.png">



3、验证

<img src="assets\2-8.png">

~~~bash
cd /vmfs/volumes/dell/backup

ls -lh 2.101\ Zabbix/2.101\ Zabbix-2026-01-08_17-59-20/
du -sh 2.101\ Zabbix/2.101\ Zabbix-2026-01-08_17-59-20/
~~~

<img src="assets\2-9.png">

<img src="assets\2-10.png">

> ps：如上图所示，只会备份虚拟机已使用的磁盘大小（原因是配置了：DISK_BACKUP_FORMAT=thin）



## 4. 终止备份

~~~bash
# 查找所有 vmkfstools 进程
ps | grep vmkfstools | grep -v grep | awk '{print $1}'

# 强制终止所有 vmkfstools 进程
ps | grep vmkfstools | grep -v grep | awk '{print $1}' | xargs kill -9
~~~



## 5. 恢复测试

1、开机虚拟机，随便编辑文本，手动创建快照（以如上图所示的 2.101 Zabbix 举例）

~~~bash
[root@localhost ~]# echo "hello" > ./a.txt
[root@localhost ~]# ls
anaconda-ks.cfg  a.txt
~~~

<img src="assets\2-11.png">



2、手动正式备份

~~~bash
cd /opt/ghettovcb/bin/
./ghettoVCB.sh -f ../vms.txt -g ../default.conf
# 输出 "backed up OK!" 即备份成功
~~~

<img src="assets\2-12.png">



3、验证恢复

在 ESXi UI 管理界面，点击【创建/注册虚拟机】，选择【注册现有虚拟机】，选择【backup】中的虚拟机

<img src="assets\2-13.png">



发现创建成功，开机测试

<img src="assets\2-14.png">

<img src="assets\2-15.png">

<img src="assets\2-16.png">

> ps：进行备份后，原虚拟机里创建的快照将会消失



4、补充

1. 为什么备份后，原虚拟机里创建的快照将会消失？

   原因是：在 ghettoVCB 的标准脚本逻辑中，**不支持 **跳过合并直接备份

   若带着快照备份，备份出来的文件将是不完整的，恢复后虚拟机大概率无法启动(因为缺少快照链的关联信息)

   

   参考之前的备份配置参数：

   `ALLOW_VMS_WITH_SNAPSHOTS_TO_BE_BACKEDUP=1`，意思是 “ **允许 **备份带有快照的虚拟机（通过合并方式）”；如果设为 `0`，脚本看到你有快照会直接报错拒绝备份，而不会去删你的快照

   

   若非常依赖手动快照（比如做实验时经常回滚）怎么办？

   如果在备份配置文件中设置了 `VM_BACKUP_ROTATION_COUNT=3`，那么你其实拥有 3 个历史版本的 “大快照”（完整镜像），这比 ESXi 内部的细碎快照更可靠！！！

   

2. 如果遇到如下图所示的无法注册虚拟机问题。原因是虚拟机名称存在特殊符号，需要如下操作才能解决。所以建议还是不使用特殊符号，改 下划线(_) 进行替代即可

<img src="assets\2-17.png">

~~~bash
cd /vmfs/volumes/dell/backup/
mv 2.103\ ZFile\\\+VPN/ 2.103\ ZFile\+VPN/

cd 2.103\ ZFile\+VPN/
mv 2.103\ ZFile\\\+VPN-2026-01-09_09-41-57/ 2.103\ ZFile\+VPN-2026-01-09_09-41-57/
~~~



## 6. 脚本备份

1、确保创建了虚拟机列表

~~~bash
vi /opt/ghettovcb/vms.txt

2.100 GitLab
2.101 Zabbix
2.103 ZFile\+VPN			# 若有特殊符号 需要加反斜杠（不建议使用特殊符号。虚拟机命名时可用_代替）
...
~~~



2、编写 Shell 执行脚本

~~~bash
vi /opt/ghettovcb/auto_backup.sh

#!/bin/sh

# 定义路径变量
GHETTO_PATH="/opt/ghettovcb/bin/ghettoVCB.sh"
VM_LIST="/opt/ghettovcb/vms.txt"
CONFIG_FILE="/opt/ghettovcb/default.conf"
LOG_DIR="/vmfs/volumes/dell/backup/logs"

# 自动创建日志目录
mkdir -p ${LOG_DIR}

# 定义本次备份的日志文件名（带日期）
LOG_FILE="${LOG_DIR}/ghettoVCB-$(date +%Y-%m-%d_%H-%M-%S).log"

# 执行备份
# -f: 虚拟机列表, -g: 配置文件, -l: 日志输出路径
${GHETTO_PATH} -f ${VM_LIST} -g ${CONFIG_FILE} -l ${LOG_FILE}

# 备份完成后，可以清理 30 天前的旧日志（可选）
find ${LOG_DIR} -name "*.log" -mtime +30 -exec rm {} \;
~~~

~~~bash
chmod +x /opt/ghettovcb/auto_backup.sh
~~~



3、设置定时任务

编辑 ESXi 本地的定时任务文件

~~~bash
vi /var/spool/cron/crontabs/root

0 2 * * * /bin/sh /opt/ghettovcb/auto_backup.sh

# :wq! 强制保存退出（ESXi中crontab文件为只读模式）
~~~



让任务生效

~~~bash
# 由于 ESXi 的限制，需要杀掉 `crond` 进程并让它自动重启以加载新配置：
kill $(cat /var/run/crond.pid)
crond
~~~



让定时任务重启不丢失

~~~bash
# ESXi 重启后 /var/spool/cron/crontabs/root 会复原
# 要彻底该问题解决，需要将如下命令写入到 /etc/rc.local.d/local.sh：
vi /etc/rc.local.d/local.sh

# 重启后自动把备份任务加回 cron
# 在 exit 0 之前加入
/bin/kill $(cat /var/run/crond.pid)
/bin/echo "0 2 * * * /bin/sh /opt/ghettovcb/auto_backup.sh" >> /var/spool/cron/crontabs/root
/bin/crond
~~~



4、提醒

很多用户备份了几年，结果需要恢复时发现 GhettoVCB 脚本报错或者 VMDK 文件损坏

建议每隔一两个月，尝试恢复一台不重要的虚拟机，确保流程走通



# 4、关于 ESXi 监控虚拟机问题

如下图所示，出现 ESXi 服务器跟虚拟机的监控连接出问题。100% 是 ESXi 服务器的问题，执行下面代码即可：

<img src="assets\2-18.png">

~~~bash
# 先停止 hostd
/etc/init.d/hostd stop

# 等待 10 秒，确保进程完全退出
sleep 10

# 删除 hostd 缓存文件（关键！清空旧数据）
rm -rf /var/run/vmware/hostd/*
rm -rf /var/lib/vmware/hostd/stats/* 2>/dev/null

# 重新启动 hostd
/etc/init.d/hostd start

# 等待 1 分钟，让 hostd 重新采集虚拟机数据
sleep 60
~~~

