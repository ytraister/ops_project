# Shell 基础

1、使用 双引号 定义变量

~~~
a="192.168.2.100"
~~~

2、命令执行结果赋值给变量

~~~
# 对需要获取命令结果的变量内容赋值的常见方法有两种
# 变量名=`ls`   		  # ``反撇号
# 变量名=$(ls)   		  # $(命令)

cmd1=`ls`
cmd2=$(pwd)
cmd3=$(date +%F)		# +%F 等同于 +%Y-%m-%d

echo $cmd1				# anaconda-ks.cfg logs message.sh
echo $cmd2				# /root
echo $cmd3				# 2026-04-27
~~~

3、清空文件内容

~~~
cat /dev/null > messages
# 读取空设备里面的内容，重定向到某个文件（代表对文件进行清空操作）
~~~

4、运算符

1）`$((运算符))` 或者 `$[运算符]`		# 更推荐第二个写法：`$[运算符]`	

2）expr + , - , * , / , % 			 			 # 对应：加、减、乘、除、取余

3）let 多用于 ++ 或 -- 的情况

~~~
# 计算 (2+3)*5

# 方法一（更推荐）：
$[(2+3)*5]

# 方法二：
expr `expr 2 + 3` \* 5				# 注意有空格

# 总结：整数运算 `$(())` 或 `$[]`，若有++或--的情况，建议使用 `let`
~~~



# 1、符号分类

Shell脚本中有很多种符号：()、(())、[]、[[]]、{}



| 符号    | 核心用途                     | 记忆口诀   |
| :------ | :--------------------------- | :--------- |
| `( )`   | 数组、子shell、数学 `$(( ))` | **小圆扩** |
| `[ ]`   | 条件判断（传统）             | **中方断** |
| `[[ ]]` | 条件判断（增强，支持正则）   | **双方猛** |
| `{ }`   | 序列、变量边界               | **大花变** |
| `$( )`  | 命令替换，取结果             | **钱括命** |

常用组合示例

~~~
# 1. 循环 + 序列
for i in {1..100}; do
  sum=$((sum + i))
done

# 2. 条件判断 + 正则
if [[ $ip =~ ^[0-9]+\. ]]; then
  echo "IP以数字开头"
fi

# 3. 命令替换 + 数组
files=($(ls *.sh))
for f in "${files[@]}"; do
  echo $f
done
~~~



# 2、特殊变量

在Shell中存在一些特殊且重要的变量，例如：$0、$1、$#，我们称之为特殊位置参数变量

要从命令行、函数或脚本执行等处传递参数时，就需要在Shell脚本中使用位置参数变量



**$0**

语法：`$0`，含义：特指当前脚本的文件名



**$n**

语法：`$n`，含义：用于接收shell脚本文件执行时传入的参数

~~~
$0			# 用于获取当前脚本文件名称

$1 $2 $3 $4 $5 $6 $7 $8 $9 ${10} ${11} ${12} ...	# 代表输入的第1个参数到第12个参数...
# 第10及以上就用 数字+{ }，比如数字12：${12}
~~~

~~~
[root@localhost ~]# cat test.sh 
#!/bin/bash
echo $0
echo "输入的第一个参数：$1"
echo "输入的第二个参数：$2"
echo "输入的第11个参数：${11}"

[root@localhost ~]# ./test.sh 11 22 33 44 55 66 77 88 99 1010 1111
./test.sh
输入的第1个参数：11
输入的第2个参数：22
输入的第11个参数：1111
~~~



**$#**

语法：`$#`，含义：获取shell脚本所有输入参数的个数（输入2个就是2个）

~~~
echo 参数个数：$#
echo "参数个数：${#}"
~~~

~~~
[root@localhost ~]# cat test.sh
#!/bin/bash
echo "输入的参数个数：$#"

[root@localhost ~]# ./test.sh abc cba nba mba
输入的参数个数：4
~~~



**\$* 和 $@**

语法：`$*`、`$@`，含义：都是获取所有传入参数，用于后续输出所有参数

区别：正常来说 `$*`、`$@` 都是直接输出结果；但在循环遍历的时候， `"$*"` 就是将这些拼接起来的字符串（整体输出）、而 `"$@"` 则是一个数组，可一个个取值循环

~~~
[root@localhost ~]# cat test.sh 
#!/bin/bash
echo $*
echo $@
echo "------"

for i in "$*"
do
  echo $i
done
echo "------"
for i in "$@"
do
  echo $i
done
~~~

~~~
[root@localhost ~]# bash test.sh nihao 123 hello abc 456
nihao 123 hello abc 456
nihao 123 hello abc 456
------
nihao 123 hello abc 456
------
nihao
123
hello
abc
456
~~~



**$?**

语法：`$?`，含义：用于获取上一个shell命令的退出状态码，或者是函数的返回值（==返回0表示成功==，非0不成功）

~~~
# 举例
[root@localhost ~]# echo "hello"
hello
[root@localhost ~]# echo $?
0       								# 上一条肯定执行成功，这就会得到0
~~~



**$$**

语法：`$$`，含义：用于获取当前shell环境的进程ID号

```shell
# 举例
[root@localhost ~]# ps aux | grep bash
root       1413  0.0  0.0 115680  2228 pts/0    Ss   14:53   0:00 -bash
root       1848  0.0  0.0 112816   980 pts/0    S+   17:25   0:00 grep --color=auto bash
[root@localhost ~]# echo $$
1413
```



# 3、条件判断

基本语法

~~~
语法格式一：
# [ 条件表达式 ]，注意：判断语句两边必须保留一个空格

语法格式二：
# [[ 条件表达式 ]]  支持正则表达式，注意：判断语句两边必须保留一个空格

语法格式三：
# test 条件表达式				# 多用于终端

# 强调：以上判断语句，如果判断为真（返回为0），反之则返回（非0）
~~~



**字符串比较**

~~~
= 		# 是否相等
!=		# 是否不相等
-z 		# 是否为空字符串(zero)  	     字符串长度为0，就成立
-n		# 是否为非空字符串(not zero)	只要字符串非空，就是成立
~~~

~~~
[root@localhost ~]# AAA=hello
[root@localhost ~]# BBB=world
[root@localhost ~]# test -z $AAA		# 该字符是否为空字符串
[root@localhost ~]# echo $?				# 判断刚刚的test命令是否正确（0表示真，非0表示假）
1										# 输出非0，表示假，表示该字符不为空

[root@localhost ~]# test -n $AAA		# 该字符是否为非空字符串
[root@localhost ~]# echo $?				# 判断刚刚的test命令是否正确（0表示真，非0表示假）
0										# 输出0，表示真，表示该字符不为空

[root@localhost ~]# [ $AAA = $BBB ]
[root@localhost ~]# echo $?
1

[root@localhost ~]# [ $AAA != $BBB ]
[root@localhost ~]# echo $?
0
~~~



**整数间比较**

在 Shell 中，`-eq`、`-ne`、`-gt`、`-lt`、`-ge` 和 `-le` 用于数值比较。常用于测试两个数字是否相等、不等、大小关系

~~~
-lt		# 小于
-le		# 小于等于
-eq		# 等于
-ne		# 不等于
-gt		# 大于
-ge		# 大于等于
~~~

~~~
# 23是否大于等于22
[ 23 -ge 22 ]
~~~



**按照文件权限进行判断**

~~~
-r		# 有读权限
-w		# 有写权限
-x		# 有执行权限
~~~

~~~
# 判断是否有读权限
[root@localhost ~]# test -r /etc/passwd
[root@localhost ~]# echo $?
0

# 判断是否有写权限
[root@localhost ~]# test -w /tmp/testfile
[root@localhost ~]# echo $?
1

# 判断是否有执行权限
[root@localhost ~]# test -x /bin/bash
[root@localhost ~]# echo $?
0
~~~

~~~
# helloworld.sh是否具有写权限
[ -w helloworld.sh ]
~~~



**按照文件类型进行判断**

~~~
-f		# 文件存在并且是一个常规的文件(file)
-e		# 文件存在
-d		# 文件存在并且是一个目录(directory)
-L		# link，文件是否为软链接文件（快捷方式）
-s		# 判断文件是否有内容（大小），非空文件条件满足
~~~

~~~
test -e file				# 只要文件存在条件为真
[ -d /shell01/dir1 ]		# 判断目录是否存在，存在条件为真
[ ! -d /shell01/dir1 ]		# 判断目录是否存在,不存在条件为真
[[ -f /shell01/1.sh ]]		# 判断文件是否存在，并且是一个普通的文件

# ps: 强调判断过程中，如果前面添加了一个！代表取反
~~~

~~~
# -s 判断文件是否有内容（大小），非空文件条件满足
# 说明1：-s表示非空，! -s 表示空文件
# 说明2：1.sh文件里有内容的
[root@localhost ~]# echo "222" > 1.sh
[root@localhost ~]# cat 1.sh 
222

[root@localhost ~]# test -s 1.sh		# 文件是否有内容
[root@localhost ~]# echo $?				# 判断刚刚的test命令是否正确（0表示真，非0表示假）
0										# 输出0，表示真，表示有内容
[root@localhost ~]# test ! -s 1.sh		# 文件是否没内容
[root@localhost ~]# echo $?				# 判断刚刚的test命令是否正确（0表示真，非0表示假）
1										# 输出非0，表示假，表示没有内容

[root@localhost ~]# touch aaa			# 新建文件
[root@localhost ~]# cat aaa
[root@localhost ~]# test -s aaa			# 文件是否有内容
[root@localhost ~]# echo $?				# 判断刚刚的test命令是否正确（0表示真，非0表示假）
1										# 输出非0，表示假，表示没有内容
~~~

~~~
# /home/laoshi/cls.txt目录中的文件是否存在
[ -e /home/laoshi/cls.txt ]
~~~



**两文件新旧对比**

通过新旧比较，了解两个文件的创建信息。新旧：指的是文件创建时间

注意：新旧比较必须使用特定的字符，不能直接使用大于号或小于号

~~~
-nt：new than
-ot：old than
-ef：equal file

file1 -nt file2		# 比较file1是否比file2新	
file1 -ot file2 	# 比较file1是否比file2旧
file1 -ef file2		# 比较是否为同一个文件，或者用于判断硬连接，是否指向同一个inode
~~~

~~~
test file1 -nt file2
[ file1 -ot file2 ]
~~~



**逻辑判断**

逻辑判断符号：逻辑与、逻辑或

- 逻辑与：-a 或 &&，and缩写；
- 逻辑或：-o 或 ||，or缩写；

~~~
-a 或 &&  	(and 逻辑与) 	  # 两个条件同时满足，整个大条件为真
-o 或 ||	   	(or 逻辑或)	  # 两个条件满足任意一个，整个大条件为真
~~~

~~~
[ 表达式1 -a 表达式2 ]		# 两个条件同时满足，整个大条件为真
[ 表达式1 ] && [ 表达式2 ]	# 两个条件同时满足，整个大条件为真

故事：女孩子，自身条件比较好，要求男方必须要有车 且 有房，牵手成功
[ 有车 -a 有房 ]

-------------------------------------------------------------------------------------

[ 表达式1 -o 表达式2 ]		# 两个条件满足任意一个，整个大条件为真
[ 表达式1 ] || [ 表达式2 ]	# 两个条件满足任意一个，整个大条件为真

故事：女孩子，自身条件一般，要求男方必须要有车 或 有房，牵手成功
[ 有车 -o 有房 ]
~~~

~~~
# 多条件判断：
# && 表示前一条命令执行成功时，才执行后一条命令
# || 表示前一条命令执行失败时，才执行后一条命令
[ condition ] && echo ok || echo notok
ok
[ condition ] && [] || echo notok
notok
~~~



# 4、流程结构

## 1. if 选择结构

**if 结构**

~~~
# 写法1：
if [ condition ];then
	command
fi

# 写法2：
[ 条件 ] && command
~~~

~~~
# 案例1：上网吧案例，如果用户年龄大于等于18岁，可以正常上网

#!/bin/bash
# 定义一个变量age，用于获取年龄
age=19

# 使用if结构进行条件判断
if [ $age -ge 18 ]; then
  echo "已成年，可以正常上网"
fi
~~~

~~~
# 案例2：磁盘使用率告警

#!/bin/bash
# 获取当前硬盘使用百分比
disk_usage=$(df / |grep / |tr -s ' ' |cut -d ' ' -f5)

# 去掉百分号
disk_usage_no_percent=$(echo "$disk_usage" |tr -d '%')

# 设置硬盘使用警告阈值
threshold=80

# 判断硬盘使用是否超过阈值
if [ $disk_usage_no_percent -gt $threshold ]; then
  echo "警告：磁盘使用超过 $threshold % ! 当前使用：$disk_usage"
fi
~~~



**if...else 结构**

~~~
# 写法1：
if [ condition ];then
  command1
else
  command2
fi

# 写法2：
[ 条件 ] && command1 || command2
~~~

~~~
# 案例：上网吧案例，如果用户年龄大于等于18岁，可以正常上网；反之，则好好学习，天天向上！

#!/bin/bash
# 定义一个变量用于保存年龄
age=19

# 使用if...else进行判断
if [ $age -ge 18 ]; then
  echo "已成年，可以正常上网"
else
  echo "未成年，回家好好学习，天天向上"
fi
~~~

~~~
#!/bin/bash
# 提示用户输入年龄信息
read -p "请输入你的年龄：" age

# 使用if...else进行判断
if [ $age -ge 18 ]; then
  echo "已成年，可以正常上网"
else
  echo "未成年，回家好好学习，天天向上"
fi
~~~



**if...elif...else 结构**

~~~
if [ condition1 ];then
  command1
elif [ condition2 ];then
  command2
else
  command3
fi
~~~

~~~
# 案例1：判断数字位于哪个范围，10以内，10-20之间，20以上

#!/bin/bash
# 接收要判断的数字
read -e -p "请输入一个数字：" num		# -p显示提示信息、-e可编辑输入内容

# 对num进行判断
if [ $num -lt 10 ]; then
  echo '您输入的数字小于10'
elif [ $num -ge 10 -a $num -le 20 ]; then
  echo '您输入的数字位于10~20之间'
else
  echo '您输入的数字大于20'
fi
~~~

~~~
# 案例2：判断当前主机是否和远程主机是否 ping 通

#!/bin/bash
# 获取远程主机的IP地址（定义变量让用户自己输入）
read -e -p "请输入你要ping的远程主机IP:" IP

# 使用ping命令来判断是否和远程主机互通
ping -c1 $IP &>/dev/null			   # &>/dev/null表示不输出结果。而用$?去判断是否执行成功
if [ $? -eq 0 ];then
  echo "当前主机和远程主机 $IP 是互通的"	
else
  echo "当前主机和远程主机 $IP 是不通的"
fi
~~~

~~~
# 案例3：判断一个进程是否存在

#!/bin/bash
# 定义变量
read -e -p "请输入需要判断的进程名(httpd):" process

# 通过命令来查看进程是否存在
pgrep $process &>/dev/null

# 通过命令执行的状态来判断是否存在
if [ $? -eq 0 ];then
  echo "进程 $process 存在"
else
  echo "进程 $process 不存在"
fi
~~~

~~~
# 案例4：判断用户是否存在

#!/bin/bash
read -p "请输入需要判断的用户名：" user
id $user &>/dev/null
test $? -eq 0 && echo "该$user存在" || echo "该$user不存在"
~~~



**if 嵌套结构**

if 嵌套就是用于解决多层次判断问题，语法也比较简单，就是一个 if 语句中又嵌入了一个 if 语句

~~~
if [ condition1 ];then
  command1		
  if [ condition2 ];then
    command2
  fi
else
  if [ condition3 ];then
    command3
  elif [ condition4 ];then
    command4
  else
    command5
  fi
fi
~~~

~~~
# 案例1：判断 vsftpd 软件包是否安装，如果没有则自动安装（yum源 已配好）

# rpm -q 软件名称，就可以判断软件是否已安装

#!/bin/bash
rpm -q vsftpd &>/dev/null
if [ $? -eq 0 ];then
  echo "vsftpd已经安装"
else
  echo "该软件包没有安装，正在安装...."
  yum install -y vsftpd &> /dev/null

  if [ $? -eq 0 ];then
    echo "vsftpd安装成功"
  else
    echo "vsftpd安装失败"
  fi
fi
~~~

~~~
# 案例2：判断当前内核主版本是否为5，且次版本是否大于等于14；如果都满足则输出当前内核版本

#!/bin/bash
kernel=`uname -r`
var1=`echo $kernel|cut -d. -f1`
var2=`echo $kernel|cut -d. -f2`

# 写法1：
test $var1 -eq 5 -a $var2 -ge 14 && echo $kernel || echo "当前内核版本不符合要求"

# 写法2：
[ $var1 -eq 5 -a $var2 -ge 14 ] && echo $kernel || echo "当前内核版本不符合要求"

# 写法3：
[[ $var1 -eq 5 && $var2 -ge 14 ]] && echo $kernel || echo "当前内核版本不符合要求"
~~~



## 2. case 选择结构

作用：case 主要用于多分支判断，用于替代多分支的 if...elif...else 结构

if...elif...else 如果是2个分支或3个分支，一般可以使用 if...elif...else 结构

如果分支判断结构超过3个分支，一般建议采用 case 多分支结构



case 语句为多选择语句。可以用 case 语句匹配一个值与一个模式，如果匹配成功，执行相匹配的命令



~~~
case var in					# 定义变量 var 代表是变量名
  pattern 1)                # 匹配
    command1         		# 匹配成功后，需要执行的语句
  ;;                   	    # 两个分号代表命令结束
  pattern 2)
    command2
  ;;
  pattern 3)
    command3
  ;;
  *)                        # default，不满足以上模式，默认执行*)下面的语句
    command4
  ;;
esac						# esac表示case语句结束
~~~

~~~
# 案例1：当给程序传入start、stop、reload三个不同参数时分别执行相应命令

#!/bin/bash
case $1 in
  start|S)							# start|S，代表$1要么匹配start，要么匹配S
    echo "service is running...."
  ;;
  stop|T)
    echo "service is stoped..."
  ;;
  reload|R)
    echo "service is restart..."
  ;;
  *)
    echo "请输入你要的动作"
  ;;
esac
~~~

~~~
# 案例2：脚本提示让用户输入需要管理的服务名，然后提示用户需要对服务做什么操作，如启动，关闭，重启等

#!/bin/bash

# 提示用户输入要管理的服务名称
read -p "请输入要管理的服务名称(如vsftpd)：" service
case $service in
  vsftpd)
    # 如果用户输入了ftp软件名称，则继续提示用户输入要执行的操作
    read -e -p "请输入您要执行的操作：" action
    
    # 引入case语句，实现对软件进行启停操作
    case $action in
      start)
        systemctl start vsftpd
      ;;
      stop)
        systemctl stop vsftpd
      ;;
    esac
  ;;
  firewalld)
    read -e -p "请输入您要执行的操作：" action
    case $action in
      start)
        systemctl start firewalld
		;;
	  stop)
		systemctl stop firewalld
	  ;;
	esac
  ;;
esac
~~~



## 3. while 循环

**特点：**==条件为真就进入循环；条件为假就退出循环==



~~~
while 表达式
  do
    command...
  done
	
while [ 1 -eq 1 ]
  do
    command
    command
    ...
  done
~~~

~~~
# 打印1-5数字

#!/bin/bash
i=1
while [ $i -le 5 ]
do
  echo $i
  let i++
done
~~~

~~~
# 案例1：1-100累加的和

#!/bin/bash
i=1
sum=0
while [ $i -le 100 ]
do
  let sum+=i
  let i++
done
echo "1-100的和：$sum"
~~~

~~~
# 案例2：用while循环计算1-100的偶数和

#!/bin/bash
sum=0
i=2
while [ $i -le 100 ]
do
  let sum+=i
  let i+=2
done
echo "1-100的偶数和为:$sum"
~~~

~~~
# 案例3：模拟一个多任务维护界面。当执行程序时先显示总菜单，然后进行选择后做相应维护监控操作

#!/bin/bash
while true; do
    echo "f)分区 d)磁盘 m)内存 u)负载 q)退出"
    read -e -p "请选择: " opt
    echo ""
    
    case $opt in
        f)  fdisk -l 2>/dev/null ;;
        d)  df -h ;;
        m)  free -m ;;
        u)  uptime ;;
        q)  exit 0 ;;
        *)  echo "无效输入" ;;
    esac
    echo ""
    read -p "按回车继续..."
    echo ""
done
~~~



## 4. for 循环

**for循环结构**

for 循环主要用于高效循环以及列表结构的或者数组结构的遍历操作

> ps：遍历：所谓的遍历操作就是把列表 或 数组中的每一个元素查询出来



**列表循环**

在Shell脚本中，可通过 {} 来表示一个范围区间，或者通过空格来表示多个值的情况，都称之为列表

~~~
# 方式一：
for variable in {list}
do
  command 
  command
  …
done

# 方式二：
for variable in a b c
do
  command
  command
done
~~~

~~~
for var in {1..10};do echo $var;done
for var in 1 2 3 4 5;do echo $var;done
for var in `seq 10`;do echo $var;done
for var in $(seq 10);do echo $var;done
for var in {0..10..2};do echo $var;done
for var in {2..10..2};do echo $var;done
for var in {10..1};do echo $var;done
for var in {10..1..-2};do echo $var;done
for var in `seq 10 -2 1`;do echo $var;done

# 注：{开始..结束..步长}
# 步长就是元素与元素之间的差值
# 比如：{1..10..2}：1 3 5 7 9

# `seq 开始...步长...结束`：用于生成列表元素
~~~



**不带列表循环**

作用：专门用于接收所有的外部传递过来的参数。比如：`sh  脚本.sh 参数1 参数2 参数3`

~~~
for variable
do
  command 
  command
  …
done
~~~

~~~
#!/bin/bash
echo "脚本后面有 $# 个参数"
for var
do
echo $var
done

# 执行脚本：
bash test.sh 10 20 30 40

# for 变量 in 列表，列表遍历操作
# for 变量没有in，则代表遍历所有外部传入进来的参数
~~~



**类C风格循环**

~~~
for (( expr1;expr2;expr3 ))
do
  command
  command
  …
done
# expr1：定义变量并赋初值
# expr2：循环条件
# expr3：决定循环变量如何改变，决定循环什么时候退出
~~~

~~~
for (( i=1;i<=5;i++ ))
do
  echo $i
done
~~~



案例：计算1-100之间所有奇数的和

~~~
#!/bin/bash
sum=0
for i in {1..100..2}
do
  sum=$[ $i + $sum ]
done
echo "1-100的奇数和为:$sum"

----------------------------------------------------------

#!/bin/bash
sum=0
for ((i=1;i<=100;i+=2))
do
  let sum=sum+i
done
echo "1-100的奇数和为:$sum"

----------------------------------------------------------

#!/bin/bash
sum=0
for ((i=1;i<=100;i++))
do
	if [ $[$i%2] -ne 0 ];then
		let sum=sum+$i
	fi
done
echo "1-100的奇数和是:$sum"
~~~



**循环中的几个关键词**

作用：以下三个关键词都是用于 终止 或 跳出循环结构



- continue：继续；表示中止本次循环，继而进入下一次循环；

  一个循环要循环5次，第3次的时候continue，第3次不需要执行，直接进入第4次循环

- break：终止；表示终止整个循环结构；

  一个循环要循环5次，第3次的时候break，则循环直接终止，后面的第4、第5次都不需要执行了

- exit：表示终止Shell脚本的执行；

  一个shell文件，有20行代码，第5行，执行了exit，则整个脚本强制终止



案例：continue 与 break

我有5个苹果，中午把这5个苹果都吃掉。吃第1个苹果，吃第2个苹果...吃第5个苹果 => 循环过程

① 比如吃到第3个苹果的时候，发现苹果有虫，这个苹果不吃了，跳过本次循环。进入下一次循环 => continue

② 准备吃到第4个苹果的时候，发现已经吃饱了，第4、第5个苹果不吃，终止整个循环 => break

~~~
#!/bin/bash
for i in {1..5}
do
  if [ $i -eq 3 ]; then
    echo "不好，有虫！这个苹果不吃了！"
    continue
  fi
  echo "正在吃第 $i 个苹果"
done
# 正在吃第 1 个苹果
# 正在吃第 2 个苹果
# 不好，有虫！这个苹果不吃了！
# 正在吃第 4 个苹果
# 正在吃第 5 个苹果

#!/bin/bash
for i in {1..5}
do
  if [ $i -eq 4 ]; then
    echo "已经吃饱了，后面的苹果不吃了"
    break
  fi
  echo "正在吃第 $i 个苹果"
done
# 正在吃第 1 个苹果
# 正在吃第 2 个苹果
# 正在吃第 3 个苹果
# 已经吃饱了，后面的苹果不吃了
~~~



# 5、函数

解决代码重用问题（让代码可以重复使用）



## 1. 系统函数

**basename**

basename 命令会删除掉所有的前缀（包括最后一个 '/' 字符），然后将字符串显示出来

~~~
basename string/pathname

# 可选项
# suffix为后缀，如果suffix被指定了，basename会将pathname或string中的suffix去掉
~~~

~~~
# 截取该 /home/laoshi/banzhang.txt 路径的文件名称
[root@localhost ~]$ basename /home/laoshi/banzhang.txt
banzhang.txt

[root@localhost ~]$ basename /home/laoshi/banzhang.txt .txt
banzhang

# 还可以做提取使用
[root@localhost ~]$ basename english-teacher -teacher
english
~~~

~~~
#!/bin/bash
# 请把/opt/test/目录下所有的后缀为.txt文件，改成后缀为.sh
dir="/opt/test/"

for f in $(ls /opt/test/*.txt); do
  filename=$(basename $f .txt)
  dist_filename="${filename}.sh"
  mv $f $dir$dist_filename
done
~~~



**dirname**

从给定的 包含绝对路径 的文件名中去除文件名（非目录的部分），然后返回剩下的路径（目录部分）

```bash
dirname <文件绝对路径>
```

~~~
# 获取 banzhang.txt 文件的路径
[root@localhost ~]$ dirname /home/laoshi/banzhang.txt
/home/laoshi
~~~



... 等其他系统函数



## 2. 自定义函数

基本语法	

~~~
# 声明
[function] funname[()]
{
  Action;
  [return int;]
}

# 调用
funname
~~~

> 注意：
>
> 1）必须在调用函数地方之前，先声明函数，shell脚本是逐行运行的；
>
> 2）若有return，return后跟数值n（n的取值在0-255）。且函数的返回值只能通过 $? 系统变量获得；
>
> 3）该return，不是传统意义上理解的函数返回值，而是代表函数返回的执行状态；



~~~
#!/bin/bash
# 自定义一个函数
function sum(){
  let s=$1+$2
  return $s
}

sum 100 200				# 函数的调用不需要用()，与java、python等不同
echo $?					# 该sum返回值为44而不是300，因为值超过了255
~~~

~~~
#!/bin/bash
function sum(){
  let s=$1+$2
  echo $s
}

result=`sum 100 200`	# 这时的sum函数作为命令来被调用
echo $result			# 可正常输出值为300
~~~

~~~
# 阶乘
#!/bin/bash

if [ $# -ne 1 ];then
  echo "输入的参数错误！只允许输入一个大于0的整数！"
  exit 1
fi

function jiecheng(){
  n=$1
  if [ $n -le 1 ];then
    echo 1						# 当n<=1时，输出函数的返回值为1
    return 0					# 这里返回的是函数的执行状态
  elif [ $n -gt 1 ];then
    let pre_n=$n-1
    temp=`jiecheng $pre_n`
    let result=$n*$temp
    echo $result
    return 0
  fi
}

jiecheng $1
~~~



# 6、正则

在 Linux 操作系统中，Shell 正则表达式可以用于复杂数据处理（检索、替换、删除）



用于描述字符串匹配规则的文本模式，由 **普通字符**（如 `a-z`）和 **元字符**（如 `\d`）组成

- **核心功能**：
  - **匹配**：检查字符串是否符合规则（如：验证邮箱）
  - **提取**：从文本中抓取特定内容（如：提取电话号码）
  - **替换**：批量修改文本（如：替换日期格式）
- **正则表达式语法结构**：`/pattern/flags`
  - **pattern**：匹配规则（如：`\d{3}` 匹配3位数字）
  - **flags**：修饰符（如：`i` 忽略大小写，`g` 全局匹配）



## 1. 核心元字符与功能

1. 字符匹配

   | 元字符 | 说明                               | 示例              |
   | :----- | :--------------------------------- | :---------------- |
   | \d     | 匹配数字（`[0-9]`）                | `\d{3}` → "123"   |
   | \w     | 匹配单词字符（字母、数字、下划线） | `\w+` → "hello_1" |
   | \s     | 匹配空白符（空格、制表符等）       | `\s+` → " "       |
   | .      | 匹配任意字符（除换行符）           | `a.c` → "abc"     |
   | [ ]    | 匹配括号内任意字符                 | `[aeiou]` → "a"   |

2. 量词（重复匹配）

   | 量词 | 说明         | 示例                            |
   | :--- | :----------- | :------------------------------ |
   | *    | 0次 或 多次  | `a*` → "" 或 "aaa"              |
   | +    | 1次 或 多次  | `\d+` → "123"                   |
   | ?    | 0次 或 1次   | `colou?r` → "color" 或 "colour" |
   | {n}  | 精确匹配 n次 | `\w{3}` → "abc"                 |

3. 边界与位置

   | 符号 | 说明     | 示例                      |
   | :--- | :------- | :------------------------ |
   | ^    | 匹配行首 | `^Hello` → 行首的 "Hello" |
   | $    | 匹配行尾 | `end$` → 行尾的 "end"     |
   | \b   | 单词边界 | `\bcat\b` → 独立的 "cat"  |



## 2. 基本正则 vs 扩展正则

基本正则表达式（BRE） vs  扩展正则表达式（ERE）



1. 核心区别

| 特性         | BRE（基本正则）              | ERE（扩展正则）                                              |
| :----------- | :--------------------------- | :----------------------------------------------------------- |
| **启用方式** | 默认模式（如 `grep`、`sed`） | 需加 `-E`（如 `grep -E` 或 `egrep`） 或 加 `-r`（如 `sed -r`） |
| **量词语法** | 需转义：`\+`、`\?`、`\{n\}`  | 直接支持：`+`、`?`、`{n}`                                    |
| **逻辑或**   | 不支持 `|`                   | 支持 `|`                                                     |
| **分组括号** | 需转义：`\( \)`              | 直接支持：`( )`                                              |

2. 示例对比

- 匹配 "color" 或 "colour"：
  - **BRE**：`grep "colou\?r" file.txt`
  - **ERE**：`grep -E "colou?r" file.txt`
- 匹配连续 3~5个数字：
  - **BRE**：`grep "[0-9]\{3,5\}" file.txt`
  - **ERE**：`grep -E "[0-9]{3,5}" file.txt`



## 3. 高级功能

1. 分组与回溯引用

   - **分组 `( )`**：将多个字符视为一个单元

   ```
   (ab)+  					# 匹配 "ab"、"abab"
   ```

   - **回溯引用 `\1`**：引用分组内容

   ```
   <(\w+)>.*<\/\1>  		# 匹配成对标签如 "<div>...</div>"
   ```

   > - 引用前面的分组括号中的模式所匹配字符，而非模式本身；
   > - \1 表示从左侧起第1个左括号以及与之匹配右括号之间的模式所匹配到的字符；
   > - \2 表示从左侧起第2个左括号以及与之匹配右括号之间的模式所匹配到的字符，以此类推；
   > - \\& 表示前面的分组中所有字符；

   流程分析如下图所示：

   <img src="assets/1-1.png">

   案例：

   ```shell
   [root@client ~]# cat test4.txt 
   Hello world Hello world
   Hiiii world Hiiii world
   Hello world Heiii wwww
   Hello world He
   
   # 1、匹配所有包含 He 的行（ \( \)：将He标记为一个组 ）
   [root@client ~]# grep "\(He\)" test4.txt 
   Hello world Hello world
   Hello world Heiii wwww
   Hello world He
   
   # 2、匹配包含2个 He 的行，中间可以有任意内容
   # 详细点就是：
   # \(He\) 是说：先找到"He"这个组合，记作\1"
   # .* 是说：中间可以有任何内容【由于 Hello world He 最后He后面没有值，所以没有匹配到】
   # \1 是说：然后要再次出现刚才记住的那个\1
   [root@client ~]# grep "\(He\).*\1" test4.txt 
   Hello world Hello world
   Hello world Heiii wwww
   
   # 3、匹配包含1个He、两个wo 的行
   # 详细点就是：
   # \(He\) 是说：先找到"He"这个组合，记作\1"
   # .* 是说：中间可以有任何内容
   # \(wo\) 是说：先找到"wo"这个组合，记作\2"
   # \2 是说：然后要再次出现刚才记住的那个\2
   [root@client ~]# grep "\(He\).*\(wo\).*\2" test4.txt 
   Hello world Hello world
   
   # grep的-o、-w解释：
   # -o：仅输出匹配的部分
   # -w：匹配完整字符
   ```

   <img src="assets/1-2.png">

   

2. 零宽断言（环视）

   | 语法       | 说明                      | 示例                              |
   | :--------- | :------------------------ | :-------------------------------- |
   | `(?=exp)`  | 匹配后面是 `exp` 的位置   | `\d+(?=px)` → "100px" 中的 "100"  |
   | `(?<=exp)` | 匹配前面是 `exp` 的位置   | `(?<=\$)\d+` → "$200" 中的 "200"  |
   | `(?!exp)`  | 匹配后面不是 `exp` 的位置 | `\d{3}(?!\d)` → "123a" 中的 "123" |

   ```shell
   # ps：	grep -E 不支持 (?=px) 这种零宽断言
   # 举例：
   [root@client ~]# echo "100px" >> test.txt
   [root@client ~]# grep -P '\d+(?=px)' test.txt 				# 需要配合 -P 参数使用，
   100px
   
   [root@client ~]# echo '$200' >> test.txt
   [root@client ~]# grep -P '(?<=\$)\d+' test.txt 
   $200
   
   [root@client ~]# echo '123a' > test.txt 
   [root@client ~]# grep -P '\d{3}+(?!\d)' test.txt 
   123a
   ```

   

3. 贪婪 vs 非贪婪

   **贪婪模式**（默认）：尽可能多匹配

```
a.*b  			# 匹配 "axxbxxb" 中的整个字符串
```

​		**非贪婪模式**（加 `?`）：尽可能少匹配

```
a.*?b  			# 匹配 "axxbxxb" 中的 "axxb"
```



## 4. 案例

```shell
# 匹配邮箱
^\w+([-+.]\w+)*@\w+([-.]\w+)*\.\w+([-.]\w+)*$

# 提取HTML标签内容
<div>(.*?)<\/div>  			# 非贪婪匹配

# 匹配手机号
^1[3-9]\d{9}$

# 提取url域名
https?://([^/]+)

# 删除HTML标签
<\/?[^>]+>

# 匹配中文
[\u4e00-\u9fa5]

# 替换日期格式（YYYY-MM-DD → DD/MM/YYYY）
(\d{4})-(\d{2})-(\d{2}) \3/\2/\1
```

```bash
# 提取磁盘使用率超过 80% 的分区
df -h | awk '$5 ~ /[8-9][0-9]%|100%/ {print $0}'

# 提取特定日期的 SSH 登录尝试
grep "Jan   8" /var/log/secure | grep "sshd"

# 筛选出错误日志中的 URL
127.0.0.1 - - [09/Jan/2025:10:00:01 +0000] "GET /page1.html HTTP/1.1" 404 512
192.168.0.1 - - [09/Jan/2025:10:00:02 +0000] "POST /api/v1/login HTTP/1.1" 200 1024
10.0.0.1 - - [09/Jan/2025:10:00:03 +0000] "GET /page2.html HTTP/1.1" 404 128
127.0.0.1 - - [09/Jan/2025:10:00:04 +0000] "GET /page3.html HTTP/1.1" 404 256
10.0.0.2 - - [09/Jan/2025:10:00:05 +0000] "GET /index.html HTTP/1.1" 200 2048
192.168.0.2 - - [09/Jan/2025:10:00:06 +0000] "GET /page1.html HTTP/1.1" 404 512
127.0.0.1 - - [09/Jan/2025:10:00:07 +0000] "GET /favicon.ico HTTP/1.1" 404 64
192.168.0.3 - - [09/Jan/2025:10:00:08 +0000] "GET /robots.txt HTTP/1.1" 404 32

grep "404" error.log | awk '{print $7}' | sort | uniq -c | sort -nr
```



# 7、常用命令工具

## 1. cut 切片

cut 用于列的截取

```bash
# 语法
cut [选项参数] filename

# 说明：默认分隔符是制表符

# 常见选项
-c:		# 以字符为单位进行分割,截取
-d:		# 自定义分隔符，默认为制表符\t
-f:		# 与-d一起使用，指定截取哪个区域
```

```bash
# 举例说明
cut -d: -f1 1.txt 			# 以:冒号分割，截取第1列内容
cut -d: -f1,6,7 1.txt 		# 以:冒号分割，截取第1,6,7列内容
cut -c4 1.txt 				# 截取文件中每行第4个字符
cut -c1-4 1.txt 			# 截取文件中每行的1-4个字符
cut -c4-10 1.txt 			# 截取文件中每行的4-10个字符
cut -c5- 1.txt 				# 从第5个字符开始截取后面所有字符
```



案例

```bash
[root@localhost ~]# cat article.txt
1:Tom:23:Beijing
2:Jack:24:Zhengzhou
3:Rose:25:Shenzhen

[root@localhost ~]# cut -d: -f2 article.txt 
Tom
Jack
Rose
[root@localhost ~]# cut -d: -f2,3 article.txt 
Tom:23
Jack:24
Rose:25
[root@localhost ~]# cut -c1 article.txt 
1
2
3
[root@localhost ~]# cut -c1-2 article.txt 
1:
2:
3:
[root@localhost ~]# cut -c3- article.txt 
Tom:23:Beijing
Jack:24:Zhengzhou
Rose:25:Shenzhen
```



## 2. sort 排序

sort 用于排序。它将文件的每一行作为一个单位，从首字符向后，依次按ASCII码值进行比较，最后将他们排序

```bash
# 语法
sort 文件名称			 		# 默认升序排列
sort -r 文件名称		 		# 降序排列

# 常见选项
-u							   # uniq去除重复行
-r							   # reverse降序排列，默认是升序
-o							   # 将排序结果输出到文件中,类似重定向符号>
-n							   # 以数字排序，默认是按字符排序
-t							   # 分隔符
-k							   # 第N列
-R							   # Rand随机排序，每次运行的结果均不同
```

```bash
# 举例说明
sort -n -t: -k3 1.txt			# 按照用户的uid进行升序排列
sort -nr -t: -k3 1.txt 			# 按照用户的uid进行降序排列
sort -n 2.txt 					# 按照数字排序
sort -nu 2.txt 					# 按照数字排序并去重
sort -nr 2.txt 					# 按照数字进行降序排列
sort -nru 2.txt                 # 按照数字进行降序排列并去重
sort -n 2.txt -o 3.txt 			# 按照数字排序并将结果重定向到文件
sort -R 2.txt                   # 随机排序
sort -u 2.txt 					# 去除重复行
```



案例

```bash
[root@localhost ~]# cat nums.txt 
5
3
6
2
1
[root@localhost ~]# sort -n nums.txt 
1
2
3
5
6
[root@localhost ~]# sort -nr nums.txt 
6
5
3
2
1
```



## 3. uniq 去重

uniq 用于去除连续的重复行

```bash
# 常见选项：
-i				# 忽略大小写，a和A系统会认为是同一个字符
-c				# 在每一行的前面显示该行在文件中出现的次数
-d				# 只显示重复行
```

```bash
# 举例说明：
uniq 2.txt 
uniq -d 2.txt 
uniq -dc 2.txt 
```

> ps：重点记住 -c 即可！！！且一般需要和 sort 命令搭配使用



案例

在 CentOS 的服务器上，运维团队检测到多次失败的登录尝试，怀疑存在潜在的恶意入侵。为了提高服务器的安全性，运维团队需要快速找到频繁失败登录的IP地址，以便采取进一步的安全措施（如阻止IP、加强认证机制等）

```bash
# 第一步：从日志中提取失败登录的IP地址
grep "Failed password" /var/log/secure |cut -d' ' -f12	# 以空格分隔符，提取日志中第11个字段

# 第二步：统计重复的IP地址
grep "Failed password" /var/log/secure |cut -d' ' -f12 |uniq -c

# 第三步：按登录失败次数排序
grep "Failed password" /var/log/secure |cut -d' ' -f12 |uniq -c |sort -nr
```



## 4. tee 双向输出

tee 是从标准输入读取并写入到标准输出（即屏幕）和文件，即：双向覆盖重定向（屏幕输出|文本输入）

其等价于 echo 输出到屏幕 + echo > 重定向到指定文件

```bash
# 常见选项：
-a				# 双向追加重定向
```



案例

```bash
# 查看并保存系统状态
top -bn 1 | tee system_status.log

# ps：运行top 命令一次，输出系统当前的状态后退出，不会进行持续刷新
```

```bash
# 将输出追加到文件中
echo "hello world" | tee -a log.txt
```



## 5. diff 文件比较

diff 是 Linux 中用于比较两个文件或目录内容的工具

它逐行比较文件内容，并输出文件之间的差异，帮助用户识别两个文件在何处不同

`diff` 主要用于文件比较和合并，可以生成补丁文件，以便在需要时将一个文件的修改应用到另一个文件上

```bash
# 语法
diff [选项] 文件1 文件2

#　默认情况下 diff 的输出格式为正常格式，其符号含义如下：
<			# 表示 文件1 中的内容
>			# 表示 文件2 中的内容
c			# 表示修改（change）
a			# 表示增加（add）
d			# 表示删除（delete）
```



案例

```bash
# 比较file1.txt 和 file2.txt文件区别
[root@localhost ~]# echo "2" > file1.txt
[root@localhost ~]# echo "2026" > file2.txt
[root@localhost ~]# diff file1.txt file2.txt 
1c1
< 2
---
> 2026

# 备注说明 1c1 ：
1左边文件行号
c（change）修改
1右边文件的行号
```

```bash
# 比较dir1 和 dir2目录区别
# diff也可以用于比较两个目录中的文件差异，默认会递归地比较子目录
diff -r dir1 dir2								# -r选项代表递归操作
```

```bash
# 生成补丁文件（保证两个文件内容高度一致）
# 通过 diff 的统一格式，可以生成补丁文件，之后可以通过 patch 命令应用补丁
diff -u original_file.txt modified_file.txt > changes.patch

# 生成的 changes.patch 文件包含了所有差异。可以通过 patch 命令将补丁应用到原始文件
patch original_file.txt < changes.patch			# -u选项以统一模式显示差异
```



## 6. paste 内容合并

paste 是 Linux 中用于 **逐行合并文件** 的命令行工具。它能够将多个文件的内容按行拼接，输出到标准输出或另一个文件中。与 `cat` 不同，`paste` 是将每个文件中的行拼接在一起，而不是逐文件合并

一般用于多日志合并分析

```BASH
# 常用选项
-d						# delimiter，自定义间隔符，默认是tab
-s						# 串行处理，非并行
```



案例

```
# 准备文件
[root@localhost ~]# cat file1.txt 
a
b
c
[root@localhost ~]# cat file2.txt 
1
2
3
```

```bash
# 案例1——逐行合并
[root@localhost ~]# paste file1.txt file2.txt
a       1
b       2
c       3
```

```bash
# 案例2—使用自定义分隔符
# 使用 -d 选项可以指定分隔符，而不是默认的 tab。例如，用逗号作为分隔符：
[root@localhost ~]# paste -d',' file1.txt file2.txt
a,1
b,2
c,3
```

```bash
# 案例3——使用 -s 选项可以将文件内容串行拼接，即将文件的所有行拼接为一行
[root@localhost ~]# paste -s file1.txt
a       b       c
```



运维场景：在服务器上进行日志分析时，可将不同日志文件的内容按行合并，以便比较同一时间段内发生的事件

解决方案：使用 `paste` 工具将多个日志文件按行拼接在一起，方便对比分析

```bash
paste /var/log/messages /var/log/secure
2025-01-03 10:03:00   ERROR + Failed passwod
```



小结：

paste主要作用就是把文件进行（逐行）合并，最好行数一致

实际生产环境中，通过把一些日志、文件进行逐行合并，方便分析



## 7. tr 字符替换

tr 用于字符转换，替换和删除；主要用于 ==删除文件中控制字符== 或进行 ==字符转换== 

主要用于字符删除与替换操作（如：cpu 95% => 95，去掉%百分号）



基本语法

```bash
# 用法1：命令的执行结果交给tr处理，其中set1用于查询，set2用于转换处理
# 注：'set1'要替换或处理的字符集，'set2'将字符替换为的目标字符集
commands | tr 'set1' 'set2'

# 用法2：tr处理的内容来自文件，记住要使用"<"标准输入
tr 'set1' 'set2' < filename

# 用法3：匹配string1进行相应操作，如删除操作
tr options 'set1' < filename

# 常用选项：
-d (--delete): 删除输入中指定的字符
-s (--squeeze-repeats)				# 将相邻的重复空白字符压缩成一个空白字符
									# 如：'hello       world' => 'hello world'
```



案例

```bash
# 小写转大写
[root@localhost ~]# echo "hello world" |tr "a-z" "A-Z"
HELLO WORLD

# 删除文本中的数字字符
[root@localhost ~]# echo "my number is 123456" |tr -d '0-9'
my number is

# 压缩重复字符
[root@localhost ~]# echo "too    many    spaces" |tr -s ' '
too many spaces

# 字符删除和转换结合使用
[root@localhost ~]# echo "linux 1234 commands" |tr -d '0-9' |tr 'a-z' 'A-Z'
LINUX  COMMANDS
```



使用场景：

运维人员在处理日志文件时，发现日志中存在大量无关的数字字符（如时间戳中的数字），这些字符使日志难以分析。运维可通过删除这些数字字符来简化日志内容

```bash
# 使用 tr 删除日志文件中的数字字符
cat /var/log/messages | tr -d '0-9'
```



对比：

- **tr**：适合简单的**字符级别**转换（大小写、删除空格等）；
- **sed**：适合**行级别**的文本替换和修改配置文件；
- **修改 SELinux 配置**：必须用 `sed` 或 `awk`，不能用 `tr`；



## 8. read 读取控制台输入

基本语法

```shell
read(选项)(参数)

# 选项：
# -p：指定读取值时的提示符
# -t：指定读取值时等待的时间（秒）
# -e：可编辑的输入

# 参数：
# 变量：指定读取值的变量名
```



案例

```shell
#!/bin/bash

# 从1开始到n所有数字的和，n可以由用户输入
read -e -p "请输入一个大于1的数字：" n

i=1
sum=0
while [ $i -le $n ];do
  let sum=sum+i
  let i++
done
echo "从1到$n的数字之和为：$sum"
```



## 9. find 查找

基本语法

```bash
find 路径范围 选项1 选项1的值 [选项2 选项2 的值…]

# 选项
# -name：按照文档名称进行搜索（支持模糊搜索）、* : 通配符，匹配任意个任意字符
# -type：按照文档的类型进行搜索，文档类型的值，f（file)表示文件，d(directory)表示⽂件夹
# -size：用于根据文件大小查找⽂件。格式为 [+/-]n[单位]
	》 + 和 - 前缀：	
	• +n ：查找大于 n 的文件
	• -n ：查找小于 n 的文件
	》 单位说明:
	• c ：字节（默认单位）
	• k ：千字节（KB）
	• M ：兆字节（MB）
	• G ：吉字节（GB）
	• b ：512字节块（不常⽤）
# -mtime：用于根据⽂件的修改时间（modification time）来筛选文件,参数值是⼀个整数，表示天数
	• -mtime +n ：查找修改时间超过 n 天前的文件
	• -mtime -n ：查找修改时间在 n 天以内的文件
	• -mtime n ：查找修改时间正好是 n 天前的文件
# -exec：用于对 find 查找到的文件执行指定的命令
	它的语法比较特殊，需要用 {} 表示查找到的文件，并用 \; 结束命令
	例如：查找所有 .log 文件并删除
	find /var/log -name "*.log" -exec rm -f {} \;
```



案例

```bash
# 案例1
# 需求⼀：在/etc目录下查找所有后缀为 .conf 的⽂件，将结果保存到 /opt/config_list.txt 
# 需求⼆：在用户主目录(~)下查找所有超过 1KB 的 .sh 脚本文件

find /etc -name "*.conf" -type f > /opt/config_list.txt
find ~ -name "*.sh" -type f -size +1k
```

```bash
# 案例2
# 需求⼀：统计 /opt/config_list.txt 文件的总行数（即找到的 .conf 文件数量） 
# 需求⼆：查看 /var/log/yum.log 的最后20行内容，并统计其中包含 "Installed" 关键词的行数

wc -l /opt/config_list.txt 
tail -20 /var/log/yum.log |grep "Installed" |wc -l
```

```bash
# 案例3
# 某服务器日志目录 /tmp 需要定期清理和备份
# - 创建 5 个不同日期的日志文件
# - 将 3 天前的日志文件复制到 old_logs 目录
# - 删除 3 天前的日志文件

[root@localhost /tmp]# touch 1.log
[root@localhost /tmp]# touch 2.log
[root@localhost /tmp]# touch 3.log
[root@localhost /tmp]# touch 4.log
[root@localhost /tmp]# touch 5.log

[root@localhost /tmp]# touch -d "2026-04-09 14:00" 1.log
[root@localhost /tmp]# touch -d "2026-04-08 14:00" 2.log
[root@localhost /tmp]# touch -d "2026-04-06 14:00" 3.log
[root@localhost /tmp]# touch -d "2026-04-05 14:00" 4.log
[root@localhost /tmp]# touch -d "2026-04-04 14:00" 5.log

[root@localhost /tmp]# ls -lh
总用量 0
-rw-r--r-- 1 root root 0 4月   9 14:00 1.log
-rw-r--r-- 1 root root 0 4月   8 14:00 2.log
-rw-r--r-- 1 root root 0 4月   6 14:00 3.log
-rw-r--r-- 1 root root 0 4月   5 14:00 4.log
-rw-r--r-- 1 root root 0 4月   4 14:00 5.log

[root@localhost /tmp]# find ./ -mtime +3 -type f
./4.log
./5.log

[root@localhost /tmp]# mkdir old_logs
[root@localhost /tmp]# ls
1.log  2.log  3.log  4.log  5.log  old_logs
[root@localhost /tmp]# find ./ -mtime +3 -type f -exec cp {} old_logs/ \;
[root@localhost /tmp]# ls old_logs/
4.log  5.log
[root@localhost /tmp]# find ./ -mtime +3 -type f -exec rm -rf {} \;
[root@localhost /tmp]# ls
1.log  2.log  3.log  old_logs
```

```bash
# 案例4
# 1. 创建一个名为 `project_team` 的用户组；
# 2. 创建三个用户：`alice`、`bob` 和 `charlie`，并将他们的默认 Shell 设置为 `/bin/bash`；
# 3. 将这三个用户加入 `project_team` 用户组；
# 4. 检查用户和用户组是否配置正确；
# 5. 删除 `charlie` 用户，并将其从 `project_team` 组中移除；

[root@localhost ~]# groupadd project_team

[root@localhost ~]# useradd -s /bin/bash alice
[root@localhost ~]# useradd -s /bin/bash bob
[root@localhost ~]# useradd -s /bin/bash charlie

[root@localhost ~]# usermod -G project_team alice
[root@localhost ~]# usermod -G project_team bob
[root@localhost ~]# usermod -G project_team charlie

[root@localhost ~]# grep project_team /etc/group
project_team:x:1000:alice,bob,charlie

[root@localhost ~]# userdel -rf charlie
[root@localhost ~]# grep project_team /etc/group
project_team:x:1000:alice,bob
```



# 8、三剑客

## 1. grep

- **作用**：在文件中搜索指定模式的文本行，支持正则表达式
- **典型用途**：日志分析、配置文件检查、数据过滤等

```shell
grep [选项] "模式" [文件...]

# 模式：可以是普通字符串或正则表达式
# 文件：支持单个文件、多个文件或通配符（如 *.log）
```

| 选项    | 说明                               | 示例                          |
| :------ | :--------------------------------- | :---------------------------- |
| -i      | 忽略大小写                         | grep -i "error" log.txt       |
| -v      | 反向匹配（显示不包含模式的行）     | grep -v "debug" log.txt       |
| -n      | 显示行号                           | grep -n "warning" log.txt     |
| -c      | 统计匹配行数                       | grep -c "404" access.log      |
| -r / -R | 递归搜索目录                       | grep -r "main()" /src         |
| -l      | 只列出匹配的文件名                 | grep -l "TODO" *.py           |
| -L      | 列出不匹配的文件名                 | grep -L "TODO" *.py           |
| -w      | 匹配完整字符                       | grep -w "int" code.c          |
| -A n    | 显示匹配行及后n行                  | grep -A 2 "panic" syslog      |
| -B n    | 显示匹配行及前n行                  | grep -B 1 "fatal" error.log   |
| -C n    | 显示匹配行前后各n行                | grep -C 3 "timeout" debug.log |
| -E      | 使用扩展正则表达式（等同 `egrep`） | grep -E "[0-9]+" data.txt     |
| -o      | 仅输出匹配的部分                   | grep -o "[0-9]\+" data.txt    |

> 补充：　`egrep` = `grep -E：<扩展的正则表达式>` （除了< , \> , \b 使用其他正则都可以去掉\）



**案例**

```shell
[root@client ~]# cat test.txt 
aaa
bbbbb
AAAaaa
BBBBASDABBDA

# 1、显示test.txt文件中包含b字符串的这行，并显示该行之后的2行内容（-A<显示行数>）
[root@client ~]# grep -A2 b test.txt 
bbbbb
AAAaaa
BBBBASDABBDA

# 2、显示test.txt文件中包含b字符串的这行，并显示该行之前的1行内容（-B<显示行数>）
[root@client ~]# grep -B1 b test.txt 
aaa
bbbbb

# 3、显示test.txt文件中包含b字符串的这行，并显示该行的前后各1行内容（-C<显示行数>）
[root@client ~]# grep -C1 b test.txt 
aaa
bbbbb
AAAaaa

# 4、统计匹配到aaa字符串的行数（-c：统计匹配的行数）
[root@client ~]# grep -c aaa test.txt
2

# 5、显示包含AAA或bbb字符串的行内容（-e：实现多个选项间的逻辑or关系）
[root@client ~]# grep -e AAA -e bbb test.txt 
bbbbb
AAAaaa

# 6、显示包含b字符串的行，忽略大小写并显示匹配到的行号（-i：忽略字符大小写、-n：显示匹配行的行号）
[root@client ~]# grep -in b test.txt 
2:bbbbb
4:BBBBASDABBDA

# 7、只显示匹配到ASDA字符串的字符串内容（-o：只显示匹配到的字符串）
[root@client ~]# grep -o ASDA test.txt 
ASDA

# 8、显示除匹配到aaa字符串行的其他行（-v：反向查找，只打印不匹配的行）
[root@client ~]# grep -v aaa test.txt 
bbbbb
BBBBASDABBDA

# 9、只显示完整匹配到aaa字符串的行（-w：匹配整个单词）
[root@client ~]# grep -w aaa test.txt 
aaa

-----------------------------------------------------------

[root@client ~]# cat a.txt 
aaa

# 10、从a.txt文件中提取到需要匹配的内容，再从test.txt文件中进行匹配输出（-f file：从file获取匹配到的内容）
[root@client ~]# grep -f a.txt test.txt 
aaa
AAAaaa
```

```shell
# 统计某个文件夹下的文件个数
ls -l |grep "^-" |wc -l

# 搜索日志中的错误（-i忽略大小写，-n显示行号）
grep -n -i "error" /var/log/syslog

# 统计代码中的函数调用（-c统计匹配的行数）
grep -c "function_name(" *.c

# 提取IP地址（-E使用正则，-o只显示匹配到的字符串）
grep -Eo "[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}" access.log

# 过滤注释行（如 # 开头的行）
grep -v "^#" config.conf

# 递归搜索并高亮关键词
grep -r --color=auto "TODO" ~/projects/

# 如何仅显示匹配的文件名（不显示具体行）
grep -l "pattern" *.txt

# 如何用正则匹配 IP 地址（如 192.168.1.1）
grep -Eo '([0-9]{1,3}\.){3}[0-9]{1,3}' file
```



## 2. awk

- **作用**：文本和数据处理工具，支持逐行扫描、模式匹配和格式化输出
- **核心特性**：
  - 按行处理文本，支持正则表达式 和 字段分割
  - 内置编程语法（变量、循环、条件判断等）
  - 适合处理结构化数据（如：日志、CSV 文件）

```bash
awk [选项] 'pattern {action}' [文件]
```

| 选项 | 说明                           | 示例                        |
| :--- | :----------------------------- | :-------------------------- |
| -F   | 指定字段分隔符（默认空格/TAB） | awk -F: '{print $1}' file   |
| -v   | 定义变量                       | awk -v num=10 '{print num}' |
| -f   | 从脚本文件读取命令             | awk -f script.awk file      |



**内置变量**

| 变量     | 说明                                                 | 示例                                            |
| :------- | :--------------------------------------------------- | :---------------------------------------------- |
| $0       | 当前整行记录                                         | awk '{print $0}' file                           |
| \$1,$n   | 第 1 到第 n 个字段                                   | awk '{print $1,\$3}' file                       |
| NR       | 当前行号（从 1 开始）                                | awk '{print NR, $0}' file                       |
| NF       | 当前行的 **字段** 数                                 | awk '{print NF}' file                           |
| FS       | 输入字段分隔符（默认空格）                           | awk 'BEGIN{FS=":"}{...}'                        |
| OFS      | 输出字段分隔符（默认空格）                           | awk 'BEGIN{OFS="-"}{...}'                       |
| FILENAME | 当前文件名                                           | awk '{print FILENAME}' file                     |
| BEGIN    | 在读取任何输入行 **之前** 执行（常用于初始化变量）   | awk 'BEGIN{动作} {每行动作} END{汇总动作}' file |
| END      | 在读取所有输入行 **之后** 执行（常用于汇总计算结果） | awk 'BEGIN{动作} {每行动作} END{汇总动作}' file |



**模式与动作**

》模式类型：

```shell
正则匹配：/pattern/
awk '/error/{print $0}' log.txt  		# 匹配含 "error" 的行

条件表达式：
awk '$3 > 100 {print $1}' data.txt  	# 第3列大于100时输出第1列

范围模式：start_pattern, end_pattern
awk '/start/,/end/{print}' file  		# 匹配从 "start" 到 "end" 的行
```

》动作示例：

```shell
打印字段：
awk '{print $1, $NF}' file  				# 输出第1列和最后一列

计算统计：
awk '{sum+=$1} END{print sum}' data.txt  	# 累加第1列并输出总和
```



**常用函数**

| 函数             | 说明                          | 示例                         |
| :--------------- | :---------------------------- | :--------------------------- |
| length(s)        | 返回字符串长度                | awk '{print length($0)}'     |
| sub(r, s)        | 替换第一个匹配的 `r` 为 `s`   | awk '{sub(/old/, "new")}1'   |
| gsub(r, s)       | 全局替换 `r` 为 `s`           | awk '{gsub(/ /, "-")}1'      |
| split(s, a, sep) | 按 `sep` 分割字符串到数组 `a` | awk '{split($0, a, ":")}'    |
| substr(s, p, n)  | 从位置 `p` 截取 `n` 个字符    | awk '{print substr($1,1,3)}' |



**案例**

```shell
# 1、提取特定列
# 提取 /etc/passwd 的用户名和 UID
awk -F: '{print $1, $3}' /etc/passwd

# 2、统计日志状态码
# 统计 Nginx 日志中每种状态码出现的次数
# {stat[$9]++}：每行处理时，以第9列（状态码）为键，统计出现次数(有++进行累加处理)
# END{...}：处理完所有行后，遍历 stat 数组并打印结果
awk '{stat[$9]++} END{for(code in stat) print code, stat[code]}' access.log

# 3、过滤数据
# 搜索每行，输出第 3 列大于 100 的行
awk '$3 > 100 {print $0}' data.txt

# 4、使用 BEGIN/END
# 计算文件总行数和平均字段数
# BEGIN{print "Start"}：开始时打印提示
# {total+=NF}：累计每行的字段数（NF）
# END{...}：最后输出总行数（NR）和平均字段数
awk 'BEGIN{print "Start"} {total+=NF} END{print "Lines:", NR, "Avg:", total/NR}' file

# 5、数组去重
# 统计文件中不同 IP 出现的次数
awk '{ips[$1]++} END{for(ip in ips) print ip, ips[ip]}' access.log | sort -nr

-----------------------------------------------------------

高级技巧

# 1、多分隔符
# 同时以空格和冒号分隔
awk -F'[ :]' '{print $1, $3}' file

# 2、自定义输出格式
# 格式化输出（类似 printf）
awk '{printf "Name: %-10s Age: %2d\n", $1, $2}' data.txt

# 3、结合shell变量
# 传递 Shell 变量到 AWK
name="Alice"; awk -v user="$name" '$1 == user {print $0}' users.txt
```

```shell
# BEGIN/END 使用
# 1、统计文件数
awk 'BEGIN{print "开始处理文件"} {print "正在处理第",NR,"行"} END{print "处理完成，总行数:", NR}' file.txt
开始处理文件
正在处理第 1 行
正在处理第 2 行
...
处理完成，总行数: 10

# 2、计算数字总和
# seq 1 5会生成5行数字（1 到 5），然后每行第1列数进行累加
seq 1 5 | awk 'BEGIN{sum=0} {sum+=$1} END{print "总和:", sum}'

# 3、字段处理（echo -e表示启用转义字符）
echo -e "a 10\nb 20" | awk 'BEGIN{print "名称 价格"} {print $1, "$"$2} END{print "------\n统计结束"}'
名称 价格
a $10
b $20
------
统计结束
```

```shell
# 如何统计 /etc/passwd 中不同 shell 的使用次数
awk -F: '{shells[$NF]++} END{for(s in shells) print s,shells[s]}' /etc/passwd
/bin/sync 1
/bin/bash 1
/sbin/nologin 17
/sbin/halt 1
/sbin/shutdown 1

# 如何用 awk 实现 if-else 逻辑（如判断数字大小）
awk '{if($1>10) print "High"; else print "Low"}' file

# 如何用 BEGIN 和 END 块输出处理前后的信息
awk 'BEGIN{print "Start"} {print $0} END{print "END"}' file

# 如何用 awk 生成 CSV 格式的输出
awk 'BEGIN{OFS=","} {print $1,$2,$3}' file
```

```shell
# 使用awk打印文件的第3到第5行
awk 'NR>=3 && NR<=5' filename

# 使用awk统计文件的行数
awk 'END{print NR}' filename

# 使用awk计算文件中数字列的总和
awk '{sum+=$1} END{print sum}'

# 使用awk打印最长行的长度
awk '{if(length>max) max=length} END{print max}' filename

# 使用awk反转行中的字段顺序
awk '{for(i=NF;i>0;i--) printf "%s ",$i;print ""}' filename

# 使用awk替换文件中的文本
awk '{gsub(/old/,"new");print}' filename

# 使用awk计算文件中每行的单词数
awk '{print NF}' filename

# 使用awk打印包含特定模式的行及其后两行
awk '/pattern/{print;getline;print;getline;print}' filename

# 使用awk实现类似grep -c的功能
awk '/pattern/{count++} END{print count}' filename

# 使用awk将逗号分隔文件转换为制表符分隔
awk -F',' '{print $1"\t"$2}' filename.csv
```

```shell
# 使用awk计算文件的行数、字数和字符数
awk '{chars+=length;words+=NF} END{print NR,words,chars}' filename

# 使用awk打印文件的偶数行
awk 'NR%2==0' filename

# 使用awk实现类似head -10的功能
awk 'NR<=10' filename

# 使用awk实现类似tail -10的功能
awk '{a[NR]=$0} END{for(i=NR-9;i<=NR;i++) print a[i]}' filename

# 使用awk统计单词频率
awk '{for(i=1;i<=NF;i++) count[$i]++} END{for(word in count) print word,count[word]}' filename

# 使用awk计算列的平均值
awk '{sum+=$1} END{print sum/NR}' filename

# 使用awk合并两个文件
awk 'NR==FNR{a[NR]=$0;next}{print a[FNR],$0}' file1 file2

# 使用awk提取URL的域名部分
awk -F/ '{print $3}' urls.txt

# 使用awk格式化输出为表格
awk '{printf "%-20s %-10s\n", $1, $2}' filename

# 使用awk处理多行记录
awk 'BEGIN{RS=""; FS="\n"} {print $1}' multi_line.txt
```



## 3. sed

- **作用**：流式文本编辑器（Stream Editor），用于对文本进行 **非交互式** 的逐行处理（读取、修改、输出）
- **核心特性**：
  - 按行处理，支持正则表达式
  - 不直接修改源文件，默认输出到屏幕（需 `-i` 选项才修改文件）

```shell
sed [选项] '命令' 文件名
```

| 选项 | 说明                                         |
| :--- | :------------------------------------------- |
| -n   | 仅显示处理后的行（抑制默认输出）             |
| -i   | 直接修改文件内容（危险操作！建议先备份）     |
| -e   | 执行多条命令（如 `sed -e 'cmd1' -e 'cmd2'`） |
| -r   | 使用扩展正则表达式（ERE）                    |



**常用命令**

》增删改查

| 命令 | 说明     | 示例                                            |
| :--- | :------- | :---------------------------------------------- |
| p    | 打印行   | `sed -n '1,3p' file`（打印1-3行）               |
| d    | 删除行   | `sed '2d' file`（删除第2行）                    |
| a    | 行后追加 | `sed '2a Hello' file`（第2行后加"Hello"）       |
| i    | 行前插入 | `sed '3i World' file`（第3行前插"World"）       |
| c    | 替换整行 | `sed '2c NewLine' file`（第2行替换为"NewLine"） |
| s    | 替换文本 | `sed 's/old/new/g' file`（全局替换old为new）    |

》查找与替换

```shell
# 基本替换：
sed 's/old/new/' file    	# 每行第一个old替换为new
sed 's/old/new/g' file   	# 全局替换

# 限定行范围：
sed '2,5s/old/new/g' file  	# 仅替换2-5行的old为new

# 使用分隔符（可替换/为其他字符，如#、|），用于避免路径中的 / 冲突（因为路径本身包含 /）：
sed 's#/path#/new/path#g' file
sed 's/\/path/\/new\/path/g' file		# 等价写法（需转义 /，很麻烦）
```



**高级用法**

》正则表达式

- 匹配数字：`sed -n '/[0-9]/p' file`
- 匹配空行：`sed '/^$/d' file`（删除空行）

》分组与引用

- 使用 `\( \)` 分组，`\1`、`\2` 引用：

  ```shell
  echo "123 abc" | sed 's/\([0-9]\+\) \([a-z]\+\)/\2 \1/'
  # 输出：abc 123
  
  ```

》多命令组合

- 用分号 `;` 或 `-e` 连接多个命令：

  ```shell
  sed '1d; s/foo/bar/g' file
  sed -e '1d' -e 's/foo/bar/g' file		# 等价写法（-e 和 ；的用法一致）
  
  ```



**案例**

》文件操作

```shell
# 删除空行
sed '/^$/d' file

# 注释某行（如注释第3行）
sed '3s/^/#/' file

```

》文本替换

```shell
# 替换日期格式（YYYY-MM-DD → DD/MM/YYYY）
# 基本正则表达式 BRE（需转义）
sed 's/\([0-9]\{4\}\)-\([0-9]\{2\}\)-\([0-9]\{2\}\)/\3\/\2\/\1/g' file

# 扩展正则表达式ERE（简化写法 需用-r参数）
sed -r 's/([0-9]{4})-([0-9]{2})-([0-9]{2})/\3\/\2\/\1/g' file

# 因为替换格式为DD/MM/YYYY，所以/需要转义字符\/这样来转义，若替换格式为DD-MM-YYYY，那么结果如下：
sed -r 's/([0-9]{4})-([0-9]{2})-([0-9]{2})/\3-\2-\1/g' file

```



**注意事项**

1. **备份文件**：用 `-i.bak` 生成备份（如 `sed -i.bak 's/old/new/' file`）
2. **特殊字符转义**：如 `*`、`[`、`/` 需用 `\` 转义
3. **性能问题**：处理大文件时避免频繁写入，可结合管道使用

```shell
# 如何用 sed 删除第 5 到第 10 行
sed '5,10d' file

# 如何用 sed 在匹配 pattern 的行后插入新行
sed '/pattern/a\new_Line' file

# 如何用 sed 仅打印第 10 到第 20 行
sed -n '10,20p' file

# 如何用 sed 替换多个模式（如同时替换 a 和 b）
sed -e 's/a/A/g' -e 's/b/B/g' file

# 如何用 sed 实现大小写转换（如 Hello → HELLO）
sed 's/.*/\U&/' file

```



## 4. 简单案例

1、检索本机的IP

```shell
ifconfig ens33 |grep -w inet | tr -d '[a-zA-Z]' |tr -s ' ' |cut -d' ' -f2 |xargs echo "ip:"
```



2、搜索文件用什么命令? 格式是怎么样的?

```shell
# find <指定目录> <指定条件> <指定动作>
# 举例：
find / -name "string*"
```



3、分别使用 xargs 和 exec 实现这样的需求：把当前目录下所有后缀名为 .txt 的文件的权限修改为 777

```shell
find ./ -type f -name '*.txt' |xargs chmod 777

# {} 会被替换成找到的文件名
# + 会把多个文件一次性传给 chmod
# \; 每次找到一个文件就执行一次 chmod
find ./ -type f -name "*.sh" -exec chmod 777 {} +
find ./ -type f -name "*.sh" -exec chmod 777 {} \;
```



4、查找系统中名为 example.txt 的文件，并显示其绝对路径

```shell
find / -name example.txt -printf '%P\n' 2>/dev/null
```



5、在某个指定文件夹中搜索出最大的文件

```shell
find 文件夹 -type f -print0 |xargs -0 du -h |sort -hr |head -1
# 解析：
# -print0：用 NUL 字符（\0） 作为分隔符输出文件名，而不是换行符
# xargs -0：接收 find 的输出，再根据 -0 进行分隔（和 -print0 配套）

# 其他方法：
find 文件夹 -type f -exec ls -lhS {} + | head -1
find 文件夹 -type f -exec du -h {} + | sort -hr | head -1

# 仅输出文件名称
find 文件夹 -type f -print0 | xargs -0 du -h | sort -hr | head -1 | awk '{print $2}' | xargs -n1 basename
```



6、查找当前目录下所有大于10MB的文件，并将它们移动到/backup目录

```shell
find . -type f -size +10M -exec mv {} /backup/ \

find . -type f -size +10M -print0 | xargs -0 -I{} mv {} /backup/
# -print0 和 -0 配合，避免文件名里有空格时出错
# -I{} 指定占位符，{} 会被替换成文件名
```



7、在当前目录下的所有文本文件中查找并替换特定文本，查找info替换为ins

```shell
find . -type f -name "*.txt" -exec sed -i 's/info/ins/g' {} +

find . -type f -name "*.sh" -print0 |xargs -0 -I{} sed -i 's/info/ins/g' {}
```



8、已知 test.txt 文件，请取出文件的5-15行内容

```shell
sed -n '5,15p' test.txt
```



9、在 /etc/fstab 文件中查找所有以 UUID= 开头的行，并删除它们

```shell
sed -i '/^UUID=/d' /etc/fstab
```



10、编写一个命令，将/home/user/documents目录中的文件按照它们的创建时间进行排序 (最新的文件在最前)

```shell
stat -c '%Y %n' /home/user/documents/* |sort -nr |cut -d' ' -f2-

# stat：显示文件的详细信息
# -c '%Y %n'：自定义输出格式：
	# %Y：文件的 最后修改时间（以 Unix 时间戳表示，即自 1970-01-01 以来的秒数）
	# %n：文件名
#/home/user/documents/*：匹配 documents 下的所有文件和文件夹（不含隐藏文件）

# -f2-：提取第2个字段到最后一个字段
```



11、查找 /var/log/syslog 文件中包含"error"的行，并统计这些行中每个不同错误消息的出现次数

```shell
grep "error" /var/log/syslog | cut -d' ' -f4- | sort | uniq -c
```



12、过滤出当前系统ip

```shell
ip a |egrep -o "([0-9]{1,3}\.){3}([0-9]{1,3})" |egrep -v "\.(0|1|255)$"
```



13、过滤出邮箱

```shell
echo "12345@qq.com" |egrep "(\w+@\w+)\.(com|cn|edu|edu\.cn|top)"
```



14、写出统计 /home 目录下所有文件个数和所有文件总行数的指令

```shell
find /home -type f | wc -l

find /home -type f -exec cat {} + | wc -l
```



15、统计ip 访问情况，要求分析nginx 访问日志(access.log)，找出访问页面数量在前2 位的ip

```shell
awk '{print $1}' access.log | sort | uniq -c | sort -nr | head -2
```



16、统计连接到服务器的各个ip 情况，并按连接数从大到小排序

```shell
netstat -an | grep ESTABLISHED | awk -F " " '{print $5}' | cut -d ":" -f1 | sort | uniq -c| sort -nr
```



19、分析日志t.log(访问量)，将各个ip 地址截取，并统计出现次数，并按从大到小排序

```shell
# http://192.168.200.10/index1.html
# http://192.168.200.10/index2.html
# http://192.168.200.20/index1.html
# http://192.168.200.30/index1.html
# http://192.168.200.40/index1.html
# http://192.168.200.30/order.html
# http://192.168.200.10/order.html

cut -d'/' -f3 t.log |sort |uniq -c |sort -nr

awk -F'/' '{print $3}' t.log |sort |uniq -c |sort -nr
```



20、计算 t.log 第二列的和并输出

```shell
# 张三40
# 李四50
# 王五60

egrep -o '[0-9]+' t2.txt |awk '{sum+=$1} END {print sum}'
```



21、查找系统中所有大于100MB的文件

```shell
[root@localhost ~]# find / -size +100M -type f
/proc/kcore
find: ‘/proc/72185/task/72185/fdinfo/6’: No such file or directory
find: ‘/proc/72185/fdinfo/5’: No such file or directory
/var/cache/yum/x86_64/7/updates/gen/primary_db.sqlite
/var/cache/yum/x86_64/7/updates/gen/filelists_db.sqlite
/usr/lib/locale/locale-archive

# 忽略错误输出
[root@localhost ~]# find / -type f -size +100M 2>/dev/null
/proc/kcore
/var/cache/yum/x86_64/7/updates/gen/primary_db.sqlite
/var/cache/yum/x86_64/7/updates/gen/filelists_db.sqlite
/usr/lib/locale/locale-archive

```



22、查找过去7天内被修改过的文件

```shell
find / -type f -mtime -7
```



23、查找并删除所有名为 "temp.txt" 的文件

```shell
find / -name "temp.txt" -exec rm {} \;
```



24、查找所有权限为777的文件

```shell
find / -type f -perm 777
```



25、查找所有空目录

```shell
find / -type d -empty
```



26、查找并统计当前目录下每种文件类型的数量

```shell
find . -type f | awk -F'.' '{print $NF}' |sort |uniq -c
```



27、查找所有软链接文件

```shell
find / -type l
```



28、查找并压缩所有.log文件

```shell
find / -name "*.log" -exec gzip {} \;
```



29、对文件内容进行数字排序

```shell
sort -n filename
```



30、对CSV文件的第二列进行排序

```shell
sort -t',' -k2 filename.csv

# -t','：指定分隔符为逗号 ,，适合 CSV 文件
# -k2：按第 2 列排序
```



31、去除重复行并排序

```shell
sort filename |uniq
```



32、对IP地址进行排序

```shell
192.168.100.10
192.168.22.10
192.168.30.20
192.168.20.30
192.168.40.40
192.168.97.30
192.168.200.30
192.168.99.30
192.168.100.10
192.168.200.30
192.168.200.199
192.168.200.1
192.168.200.10
192.168.1.10
10.0.0.1
192.168.1.2

sort -t . -k1,1n -k2,2n -k3,3n -k4,4n -u ip_list.txt
# -t .：以点 . 作为字段分隔符
# -k 1,1n -k 2,2n -k 3,3n -k 4,4n：
	# 按 1～4 个字段依次排序
	# n 表示按数字大小排序，而不是字典序
# -u：去重
```



33、按第三列数字倒序排序

```shell
sort -k3nr filename
# -k 1,1n -k 2,2n -k 3,3n -k 4,4n：
	# 按 1～4 个字段依次排序
	# n 表示按数字大小排序，而不是字典序
# -r：倒序
```



34、合并两个已排序的文件

```shell
sort -m file1 file2
```



## 5. 综合案例

**场景1**：给定 access.log，请完成以下任务：

- 用 grep 提取所有 GET 请求的 IP 地址
- 用 awk 统计每个 IP 的访问次数
- 用 sed 将日志中的时间格式从 [10/Oct/2023] 改为 2023-10-10

```shell
grep "GET" access.log |grep -Eo '([0-9]{1,3}\.){3}[0-9]{1,3}'
awk '{ips[$1]++} END{for(ip in ips) print ip,ips[ip]}' access.log
sed -r 's/([0-9]{2})\/([A-Za-z]{3})\/([0-9]{4})/\3-\2-\1/' access.log | awk '{gsub(/Oct/,"10"); print}'		# 写法1
sed -r 's#([0-9]{2})/([A-Za-z]{3})/([0-9]{4})#\3-\2-\1#' access.log |awk '{gsub(/Oct/,"10"); print}'		# 写法2
```



**场景2**：处理 users.csv 文件，完成以下任务：

1. 将 `LastName,FirstName,Age,Email` 格式转为 `FirstName LastName (Age) <Email>`

   输入示例：

   - Smith,John,28,john@example.com
   - Doe,Jane,35,jane@example.com

2. 过滤出年龄大于 30 的用户

3. 将结果按年龄降序排序

```shell
awk -F, '$3>30 {printf "%s %s (%d) <%s> \n",$2,$1,$3,$4}' users.csv |sort -t '(' -k2 -nr
# sort命令解析：	-t指定分隔符为 ( 、-k2按第2个字段排序（即 ( 后的内容 、 -n按数值大小排序 、 -r降序
```







