# Git

# 1、Git 简介

==Git 是一个开源的分布式版本控制软件==，用来管理项目版本。最初用于管理 Linux 内核开发

再具体一点，就是面向代码文件的版本控制，代码的任何修改历史都会被记录管理起来，意味着可以恢复到到以前的任意时刻状态

支持跨区域多人协作编辑，是团队项目开发的必备基础，所以 Git 也就成了程序员、运维人员的必备技能



**主要特点**

- 开源免费，使用广泛；
- 强大的文档（代码）的历史版本管理，直接记录完整快照（完整内容，而非差异），支持回滚、对比；
- 分布式多人协作的的代码协同开发，几乎所有操作都是本地执行的，支持代码合并、代码同步；
- 简单易用的分支管理，支持高效的创建分支、合并分支；



**Git 官网**

https://git-scm.com



# 2、Git 使用

注册一个 GitHub 或者 使用公司的 GitLab



以 公司的 GitLab 为例，创建一个空白项目（比如：myproject）

在这个空白项目里，会解释如何进行接下来的操作（三个操作场景可选）。内容如下：

~~~bash
# 全局环境配置（必须。告诉 Git 你是谁）
git config --global user.name "Administrator"
git config --global user.email "gitlab_admin_73232f@example.com"
~~~

~~~bash
# 场景一：从零开始新项目
# 适用情况：你已经在 GitLab 网页端建好了空项目，本地啥也没有
git clone git@192.168.2.105:root/myproject.git		# 把远程仓库完整的“下载”到本地
cd myproject
git switch --create main							# 创建一个叫 main 的新分支并切换过去
touch README.md										# 创建一个说明文档
git add README.md									# 把文件提交到暂存区
git commit -m "add README"							# 提交到本地版本库
git push --set-upstream origin main		# 把本地的 main 推送到远程 origin，并建立“绑定”关系
# 以后直接 git push 即可
~~~

~~~bash
# 场景二：推送本地已有的文件夹
# 适用情况：你本地已经写了一堆代码，但还没用 Git 管理，现在想传到 GitLab
cd existing_folder
git init --initial-branch=main			# 在当前文件夹初始化 Git 仓库，并指定主分支名为 main
git remote add origin git@192.168.2.105:root/myproject.git	# 告诉本地仓库，远程“总部”在哪
git add .								# 把文件夹里所有的代码文件都放入暂存区
git commit -m "Initial commit"			# 提交到本地版本库
git push --set-upstream origin main		# 推送到远程服务器
~~~

~~~bash
# 场景三：迁移已有的 Git 仓库
# 适用情况：你的代码以前在 GitHub 或其他服务器上，现在要搬家到这个新 GitLab
cd existing_repo
git remote rename origin old-origin		# 把原来的远程连接改名，腾出 origin 这个位置
git remote add origin git@192.168.2.105:root/myproject.git	# 连接到新的 GitLab 地址
git push --set-upstream origin --all	# 把本地所有的分支（不仅仅是 main）全部一次性推送到新库
git push --set-upstream origin --tags	# 把所有的版本标签（如 v1.0, v2.0）也搬过去
~~~



## 1. 简单上手

访问：https://git-scm.com/downloads 进行 Git 下载、安装（Windows、Linux 都可以）



### a. 初始化

~~~bash
# 1、创建一个本地目录（如："D:\test_workspace\"）

# 2、进入该目录，把这个目录变成Git可以管理的仓库（初始化文件夹）
# 鼠标右键，选择 “Open Git Bash here”，输入如下：
git init						# 在此目录下会生成一个.git隐藏文件夹

# 3、配置git身份（邮箱&姓名）
git config --global user.email "you@example.com"
git config --global user.name "Your Name"
~~~

<img src="assets/1-1.png">



### b. ssh免密配置

Github sshkey 免密登录参考：https://blog.csdn.net/I_loveCong/article/details/139862670

Gitlab sshkey 免密登录参考：https://blog.csdn.net/weixin_39939185/article/details/130636527



### c. 下载/上传代码仓库

- 下载远程仓库

```shell
# 如果之前 github 就有仓库，想要下载到本地，可以执行如下操作
git clone https://github.com/git用户名/项目名称.git
```



- 上传已有本地仓库

```shell
# 如果你在本地目录（如："D:\test_workspace\"）里存放了文件，想上传到github，可执行如下操作
# 1、关联你的github仓库
# 1）以http方式关联github仓库（如果提交代码，需要输入你的github仓库账号密码）
git remote add origin https://github.com/git用户名/仓库名.git

# 2）以ssh方式关联github仓库（如果提交代码，需要在github中有创建好的ssh密钥进行绑定）
git remote add origin git@github.com:git用户名/仓库名.git

# 2、添加文件或目录到仓库
git add .								# 添加所有
git add test.md							# 添加指定文件
git add "D:\test_workspace\test"		# 添加指定目录
  
# 3、把文件提交到仓库
git commit -m "描述文件"

# 4、把本地库的所有内容推送到远程库上
git push -u origin master

# 5、补充
# 1）如果关联的github仓库中有数据了，需要先拉取远程更改再合并操作
git pull origin main
git push -u origin master

# 2）若推送master分支失败，可能github默认使用main分支。修改master分支为main，再重新推送
git branch
git branch -m master main
git push -u origin main
```



### d. 关于 git remote / origin

~~~bash
git remote add origin https://github.com/git用户名/仓库名.git
git remote add origin git@github.com:git用户名/仓库名.git

# git remote add 用于添加远程仓库地址（其中 origin 表示将该远程仓库命名为该名称）
~~~

~~~bash
git push -u origin main

# 表示把本地main分支的所有内容推送到远程仓库，实现同步
# -u参数用于设置 "origin" 作为默认的远程仓库
# 以后可以直接使用 git push 而不需要指定远程仓库和分支了
~~~



## 2. 提交文件跟踪状态

继续在本地目录（如："D:\test_workspace\"），创建 myfile.txt 文件，写入"hello world"



### a. git status

查看当前 git状态

~~~bash
# 这时候，先查看git状态
$ git status
On branch master				# 目前在master分支上（稍后解释）
No commits yet					# 暂未commit提交信息
Untracked files:				# 发现一个myfile.txt文件，且暂未追踪
  (use "git add <file>..." to include in what will be committed)
        myfile.txt
# 可尝试git add命令，对文件进行跟踪
nothing added to commit but untracked files present (use "git add" to track)
~~~



### b. git add

提交 文件/目录 到暂存区

~~~bash
# 使用git add命令
$ git add myfile.txt			# git add .可以track所有目录里文件

--------------------------------------------------------------

# 再次查看git状态
$ git status
On branch master				# 目前在master分支上
No commits yet					# 暂未commit提交信息
Changes to be committed:		# git add后，追踪到文件夹里的myfile.txt文件了，待commit提交
  (use "git rm --cached <file>..." to unstage)
        new file:   myfile.txt
~~~



### c. git reset

将 文件/目录 撤离暂存区

~~~bash
# 可使用 "git reset HEAD <file>..." 撤出暂存区
$ git reset master myfile.txt
        
--------------------------------------------------------------

# 再次查看git状态
$ git status
# 位于分支 master
# 未跟踪的文件:
#   （使用 "git add <file>..." 以包含要提交的内容）
#
#       myfile.txt
提交为空，但是存在尚未跟踪的文件（使用 "git add" 建立跟踪）
~~~



### d. git commit

提交 文件/目录 到本地仓库

~~~bash
# 使用git commit -m "<描述文件>" 进行提交
$ git commit -m "first commit"
[master (root-commit) 7ddde54] first commit		# 首次提交myfile.txt文件
 1 file changed, 1 insertion(+)
 create mode 100644 myfile.txt
 
--------------------------------------------------------------
 
# 再次查看git状态
$ git status
On branch master
Your branch is ahead of 'origin/main' by 1 commit.
   (use "git push" to publish your local commits)
nothing to commit, working tree clean
~~~



### e. git push

从本地仓库推送 文件/目录 到远程 Git 仓库（如下举例：推送到 GitLab 仓库）

~~~bash
$ git push origin master
Username for 'http://192.168.2.168': root
Password for 'http://root@192.168.2.168': 
Counting objects: 4, done.
Delta compression using up to 4 threads.
Compressing objects: 100% (2/2), done.
Writing objects: 100% (3/3), 271 bytes | 0 bytes/s, done.
Total 3 (delta 0), reused 0 (delta 0)
To http://192.168.2.168/java/test.git
   af11d26..0d1f68f  master -> master
~~~



## 3. 关于分支

什么是 **分支（BRANCH）**？如下图所示：

在开发软件这条主线过程中，可能会慢慢增加版本（比如：0.1、0.2、0.3. .. 1.0）

比如：在 0.2版本中发现一个 bug 需要修复，那么项目管理者可能会单开一个分支（修bug分支）来处理这个bug，修复成功后就加入到软件主线上应用；

又比如：0.2-0.3版本之间有个新特性需要添加，同样的项目管理者可能会单开一个分支（新Feature分支）来添加新特性，一样的，新特性编写完成后就继续加入到软件主线上应用；

一个软件在开发过程中是会开出多个分支来处理事情的

<img src="assets/1-3.png" width="70%">

继续在本地目录（如："D:\test_workspace\"），操作 myfile.txt 文件



### a. 新建分支（branch）

```shell
$ git branch issue1

$ git branch
  issue1
* master				# 当前活跃分支位置
```

> 图解目前的历史记录：
>
> 创建了一个新的分支 issue1，但是当前活跃分支仍然在 master 节点上（==带*==）

<img src="assets/1-4.png">



### b. 切换分支（checkout）

```shell
# 切换到issue1分支，-b可以创建分支并切换，git switch是创建并切换（推荐）
$ git checkout issue1
Switched to branch 'issue1'

$ git branch
* issue1
  master
```

编辑 myfile.txt 文件，新增如下第二行：

```
hello,world
this line is from issue1 branch					# 新增的
```

```shell
$ git status
On branch issue1
no changes added to commit (use "git add" and/or "git commit -a")

$ git add myfile.txt

$ git commit -m "add new content"
[issue1 faa140b] add new content
 1 file changed, 2 insertions(+), 1 deletion(-)
```

> 图解目前的历史记录：
>
> 主线任务继续往前走，且 issue1 分支成为了活跃节点，但 master 分支仍留在原位

<img src="assets/1-5.png">





注意：当切换分支回到 master 分支上，那么 myfile.txt 文件将会回到原先只有 “hello world” 那一段文字内容，而新增的第二行内容将消失

```shell
$ git checkout master
Switched to branch 'master'

$ git status
On branch master
nothing to commit, working tree clean

cat myfile.txt
hello,world
```



### c. 合并分支（merge）

每一次合并都需要在 master分支 上进行操作

```shell
# 切换到master分支
$ git checkout master
Already on 'master'

# 合并分支（使用 merge 合并，需要坐落在master节点上进行操作）
$ git merge issue1
Updating 7ddde54..faa140b
Fast-forward
 myfile.txt | 3 ++-
 1 file changed, 2 insertions(+), 1 deletion(-)

--------------------------------------------------------------

$ git branch			# 查看当前分支
  issue1
* master

cat myfile.txt			# 合并成功，此时head在master上
hello,world
this line is from issue1 branch
```

> 图解目前的历史记录：
>
> 合并操作需要在 master 分支上进行（merge 的原因，需要坐落在master节点上进行操作），这时候 master 分支 相当于替换掉 issue1分支 了

<img src="assets/1-6.png">



### d. 删除分支

分支合并成功后，原先的 issue1 分支就可以不用了

```shell
$ git branch -d issue1		# 删除分支
Deleted branch issue1 (was faa140b).

$ git branch				# 查看分支，只剩下master分支了
* master

cat myfile.txt    
hello,world
this line is from issue1 branch
```

> 图解目前的历史记录：
>
> 只保留 master分支，且 master分支属于当前活跃分支

<img src="assets/1-7.png">



## 4. 并行操作

继续在本地目录（如："D:\test_workspace\"），操作 myfile.txt 文件



**》首先创建 issue2 分支和 issue3 分支，并切换到 issue2 分支：**

```shell
$ git checkout -b issue2
Switched to a new branch 'issue2'
$ git branch issue3
$ git branch
* issue2
  issue3
  main
  
# 补充：
git checkout -b 		# -b可以创建分支并切换
git switch				# git switch是创建并切换（推荐）
```

> 图解目前的历史记录：
>
> 开创两个分支（issue2、issue3），且活跃分支将替换到 issue2 中

<img src="assets/1-8.png">



**》接着，操作 issue2 分支：**

编辑 myfile.txt 文件，新增如下第三行：

```
hello,world
this line is from issue1 branch
new line from issue2							# 新增的
```

```shell
$ git add myfile.txt
$ git commit -m "add content from issue2"
[issue2 d630134] add content from issue2
 1 file changed, 2 insertions(+), 1 deletion(-)
```

> 图解目前的历史记录：
>
> master、issue3分支 还在原地。issue2分支 已经新增内容成功提交信息，且成为活跃分支

<img src="assets/1-9.png">



**》然后，操作 issue3分支：**

```shell
# 切换到issue3分支
$ git checkout issue3
Switched to branch 'issue3'

$ git branch
  issue2
* issue3
  master
```

编辑 myfile.txt 文件，新增如下第三行：

```
hello,world
this line is from issue1 branch
new line from issue3							# 新增的
```

```shell
$ git add myfile.txt

$ git commit -m "add content from issue3"
[issue3 027ea68] add content from issue3
 1 file changed, 2 insertions(+), 1 deletion(-)
```

> 图解目前的历史记录：
>
> 这样就可以在不同分支上（issue2、issue3）进行开发，然后再请求合并。

<img src="assets/1-10.png">



## 5. 解决合并冲突

如上图，issue2、issue3分支 已经可以实现单独开发

但这两个分支上对文件内容的改变又不一样，合并必然出现报错、冲突！！！

刚好 git 的持续集成（CI）特性可以解决这一问题：把 issue2分支 和 issue3分支 的修改合并到master



继续在本地目录（如："D:\test_workspace\"），操作 myfile.txt 文件



**》首先回到主线 master，执行与 issue2 的合并**

```shell
# 切换master分支后，与issue2分支合并
$ git checkout master
Switched to branch 'master'

$ git branch
  issue2
  issue3
* master

# 合并分支（使用merge合并，需要坐落在master节点上进行操作）
$ git merge issue2					
Updating faa140b..d630134
# 分支合并成功，issue2新增的部分相对于只在master分支上新增一行，无冲突
Fast-forward
 myfile.txt | 3 ++-
 1 file changed, 2 insertions(+), 1 deletion(-)
 
cat myfile.txt
hello,world
this line is from issue1 branch
new line from issue2
```

> 图解目前的历史记录：
>
> 原 master分支 与 issue2的分支 只是最后一行新增的问题，而执行了分支合并操作后，issue2分支 的内容也同样被 master分支 使用了，且活跃分支变成 master分支

<img src="assets/1-11.png">



**》继续操作，将 issue3 分支合并到 master上**

```shell
# 仍然在master分支上操作
$ git branch
  issue2
  issue3
* master

$ git merge issue3
Auto-merging myfile.txt
CONFLICT (content): Merge conflict in myfile.txt
Automatic merge failed; fix conflicts and then commit the result.
# 出现冲突！ 自动化合并分支失败。需要修改并提交结果以修复问题
```

```shell
# 查看 myfile.txt 文件，发现git给我们找到问题所在
cat myfile.txt
hello,world
this line is from issue1 branch
<<<<<<< HEAD
new line from issue2
=======
new line from issue3
>>>>>>> issue3
```

```shell
# 这里我们手动修复（手动处理冲突），更改为如下内容：
cat myfile.txt
hello,world
this line is from issue1 branch
new line from issue2
new line from issue3
```

```shell
# 紧接着，增加文件追踪、提交文件
$ git add myfile.txt

$ git commit -m "merge issue3"		# 提交成功，冲突解决
[master ac0cae8] merge issue3

$ git branch
  issue2
  issue3
* master
```

> 图解目前的历史记录：
>
> 对 issue3分支 进行合并（手动解决冲突），完成后活跃分支变成 master分支，且文件内容包含 issue2、issue3 所新增的内容。issue2、issue3分支 在原地不动，主线往前走，新的分支在 master分支上

<img src="assets/1-12.png">



## 6. 用rebase合并

合并 issue3分支 的时候，使用 **rebase** 可以使提交的历史记录显得更简洁

==merge 合并分支需要先坐落在master分支上才能操作，而 rebase 合并则直接在当前分支操作即可==

```shell
# 现在暂时取消刚才的合并
$ git reset --hard HEAD~
HEAD is now at d630134 add content from issue2

$ git branch
  issue2
  issue3
* master

cat myfile.txt
hello,world
this line is from issue1 branch
new line from issue2
```

> 图解目前的历史记录：
>
> 回退到上一步操作（issue2 与 master分支合并成功的位置），如下图所示：

<img src="assets/1-11.png">



```shell
# 切换到issue3分支后，对master执行rebase
$ git checkout issue3
Switched to branch 'issue3'

$ git branch
  issue2
* issue3
  master

# 出现冲突！ 自动化合并分支失败。需要修改并提交结果以修复问题
$ git rebase master
Auto-merging myfile.txt
CONFLICT (content): Merge conflict in myfile.txt
error: could not apply 027ea68... add content from issue3
# 告知需要自行修复问题后以解决问题
hint: Resolve all conflicts manually, mark them as resolved with
# 告知后续操作步骤
hint: "git add/rm <conflicted_files>", then run "git rebase --continue".
hint: You can instead skip this commit: run "git rebase --skip".
hint: To abort and get back to the state before "git rebase", run "git rebase --abort".
hint: Disable this message with "git config advice.mergeConflict false"
Could not apply 027ea68... add content from issue3

# 翻译如上后续操作步骤：
# 当您解决了此问题后，执行 "git rebase --continue"。
# 如果您想跳过此补丁，则执行 "git rebase --skip"。
# 要恢复原分支并停止变基，执行 "git rebase --abort"。
```

```shell
# 查看 myfile.txt 文件，发现git给我们找到问题所在
# 和merge时的操作相同，需要手动修改在myfile.txt发生冲突的部分
cat myfile.txt
hello,world
this line is from issue1 branch
<<<<<<< HEAD
new line from issue2
=======
new line from issue3
>>>>>>> 027ea68 (add content from issue3)
```

```shell
# 同样的，这里我们手动修复（手动处理冲突），更改为如下内容：
cat myfile.txt
hello,world
this line is from issue1 branch
new line from issue2
new line from issue3
```

```shell
# 紧接着，增加文件追踪、提交文件
$ git add myfile.txt
# rebase的时候，修改冲突后的提交不是使用commit命令，而是执行rebase —-continue指令
# 若要取消rebase，指定 -—abort选项 即：git rebase --abort

# 按i进入insert模式，输入<comment>，Esc后:wq保存并退出
$ git rebase --continue
[detached HEAD 12c8057] this is a rebase from issue3. add content from issue3
 1 file changed, 2 insertions(+), 1 deletion(-)
Successfully rebased and updated refs/heads/issue3.
```

<img src="assets/1-13.png">

> 图解目前的历史记录：
>
> 使用 rebase 合并后，原先 issue3分支 就走到主线上了，同 master分支一起合并，变成一个线性的发展流程，使提交的历史记录显得更简洁

<img src="assets/1-14.png">



且接下来，在 master分支 的 issue3分支 就可以 fast-forward 合并了，切换到master分支后执行合并

```shell
$ git checkout master
Switched to branch 'master'

# 切换到master分支，查看到的内容还是跟issue2合并的结果
cat myfile.txt
hello,world
this line is from issue1 branch
new line from issue2

$ git merge issue3	 	# 执行 merge合并
Updating 972d502..079c1de
Fast-forward
 myfile.txt | 1 +
 1 file changed, 1 insertion(+)

cat myfile.txt	 		# 最后发现 myfile.txt的最终内容 和 merge是一样的
hello,world
this line is from issue1 branch
new line from issue2
new line from issue3
```



## 7. tag标签

git tag 命令用于打标签。使用标签，可以标记提交历史上的特定点为重要提交

~~~bash
# 1.新建tag
git tag -a v1.0 -m"Release v1.0"

# 2.查看tag
git tag

# 3.显示tag附注信息
git show v1.0

# 4.提交本地tag到远程仓库
git push origin v1.0

# 5.提交本地所有tag到远程仓库
git push origin --tags

# 6.删除本地tag
git tag -d v1.0

# 7.删除远程tag
git tag push origin :refs/tags/v1.0

# 8.获取远程版本
git fetch origin tag v1.0
~~~



# 3、GitHub 使用

前面都是在本地运行的 Git命令，本节将学习 GitHub 使用教程，熟悉使用 GitHub



首先访问 Github官网，登录注册后，新建一个Repo（代码仓库）

新建成功后，将呈现如下界面：

<img src="assets/1-15.png" width="80%">



这里将解释下基本功能：

- About：填写有关你这个Repo的信息；

- Code：将展示目前仓库里的代码内容；

- Issues：提交bug 和 feature request，可以分配给其他人处理，也可以加 labels等等；

- Pull requests：比如在主线main中，新开了一个特性1分支，完成特性1分支的代码后需要申请合并回主线；

  <img src="assets/1-16.png">

- Actions：可以run test，测试你的代码；

- Projects：可以管理你的项目；

- Wiki：类似一个有关于你项目的百科；

- Security：诸如代码安全扫描等；

- Insights：查看项目数据报表等；

- Settings：设置你的项目；

- Release：回到你Repo的主页，可以发布1.0版本你的release，你的代码被打包成zip；



## 1. 简单案例

将第二节内容的本地项目，上传至 GitHub

```shell
$ git checkout master
Switched to branch 'master'

$ git branch
  issue2
  issue3
* master

# 首先将远程仓库的地址添加到本地仓库，并将其命名为 "origin"
$ git remote add origin https://github.com/ytraister/test_workspace.git

# 将当前分支（默认是master）重命名为main（main属于git的命名优先级选项）
$ git branch -M main

# 将本地的"main"分支推送到远程仓库"origin"。-u参数用于设置"origin"作为默认的远程仓库
$ git push -u origin main
info: please complete authentication in your browser...
Enumerating objects: 9, done.
Counting objects: 100% (9/9), done.    
Delta compression using up to 4 threads
Compressing objects: 100% (4/4), done. 
Writing objects: 100% (9/9), 712 bytes | 89.00 KiB/s, done.  
Total 9 (delta 0), reused 0 (delta 0), pack-reused 0 (from 0)
To https://github.com/ytraister/test_workspace.git
 * [new branch]      main -> main
branch 'main' set up to track 'origin/main'.
# 以后可以直接使用git push而不需要指定远程仓库和分支
# 这个命令会将本地的"main"分支的内容推送到远程仓库，实现同步
```

此时，返回浏览器刷新页面。就会看到 myfile.txt 文件 已成功上传至 GitHub 上



## 2. 相关命令

### a. push

```shell
# 在main branch上，修改 mytext.txt 文件
cat myfile.txt
hello,world
this line is from issue1 branch
new line from issue2
new line from issue3
new line from main from local device			# 本地新增

$ git add myfile.txt
$ git commit -m "change file, to be pushed to origin"
[main 10e9b74] change file, to be pushed to origin
 1 file changed, 2 insertions(+), 1 deletion(-)

$ git push
Enumerating objects: 5, done.
Counting objects: 100% (5/5), done.
Delta compression using up to 4 threads
Compressing objects: 100% (2/2), done.
Writing objects: 100% (3/3), 317 bytes | 317.00 KiB/s, done.
Total 3 (delta 0), reused 0 (delta 0), pack-reused 0 (from 0)
To https://github.com/ytraister/test_workspace.git
   d630134..10e9b74  main -> main
branch 'main' set up to track 'origin/main'.
```

检查 Github 上的文件，发现已经更新

<img src="assets/1-17.png" width="80%">

> ps：如果遇到网络不佳，可以尝试 `git credential-cache exit` 清除 Git 缓存，再重新push



### b. pull

```shell
# 在Github上修改txt
# 新增：new line from main from github online
# 设置commit信息：Update myfile.txt from github

# 在本地main branch上，检查txt
$ git pull
remote: Enumerating objects: 5, done.
remote: Counting objects: 100% (5/5), done.
remote: Compressing objects: 100% (2/2), done.
remote: Total 3 (delta 1), reused 0 (delta 0), pack-reused 0 (from 0)
Unpacking objects: 100% (3/3), 932 bytes | 8.00 KiB/s, done.
From https://github.com/ytraister/test_workspace
   10e9b74..972d502  main       -> origin/main
Updating 10e9b74..972d502
Fast-forward
 myfile.txt | 3 ++-
 1 file changed, 2 insertions(+), 1 deletion(-)
 
cat myfile.txt
hello,world
this line is from issue1 branch
new line from issue2
new line from main from local device
new line from main from github online		# GitHub远端新增
```



### c. fetch

只是将远程仓库的变更下载到本地，不会自动合并到当前分支

```shell
# 继续在Github上修改txt
# 新增：learn how to fetch
# 设置commit信息：Update myfile.txt from github too

# git fetch：只是将远程仓库的变更下载到本地，不会自动合并到当前分支
$ git fetch
remote: Enumerating objects: 5, done.
remote: Counting objects: 100% (5/5), done.
remote: Compressing objects: 100% (2/2), done.
remote: Total 3 (delta 1), reused 0 (delta 0), pack-reused 0 (from 0)
Unpacking objects: 100% (3/3), 936 bytes | 7.00 KiB/s, done.
From https://github.com/ytraister/test_workspace
   972d502..72f8d0f  main       -> origin/main

# 使用 git diff 对比两个文件（本地和远端的差异）
$ git diff main origin/main
diff --git a/myfile.txt b/myfile.txt
index dc1d936..5d9502d 100644
--- a/myfile.txt
+++ b/myfile.txt
@@ -3,3 +3,4 @@ this line is from issue1 branch
 new line from issue2
 new line from main from local device
 new line from main from github online
+learn how to fetch								# 发现异常处
```

总结：`git pull = git fetch + git merge`



### d. clone

```shell
# 如果发现要下载别人的代码到本地，可以使用 git clone命令
$ git clone https://github.com/youyve/clash-cli-linux-backup.git
Cloning into 'clash-cli-linux-backup'...
remote: Enumerating objects: 25, done.
remote: Counting objects: 100% (25/25), done.
remote: Compressing objects: 100% (20/20), done.
remote: Total 25 (delta 4), reused 25 (delta 4), pack-reused 0 (from 0)
Receiving objects: 100% (25/25), 13.59 MiB | 92.00 KiB/s, done.
Resolving deltas: 100% (4/4), done.
```



# 4、Git 报错问题解决



## 1. git clone 报错

若执行 `git clone xxx` 命令出现报错：==Recv failure: Connection was reset==

需要关闭已有的梯子，在 windows 网络设置里找到 **代理**，打开 **手动设置代理**，地址填写 **127.0.0.1**，端口填写 **7890**

再到终端，输入命令如下：

```shell
git config --global http.proxy http://127.0.0.1:7890
```

然后查看是否设置成功，命令如下：

```shell
git config --global -l
```

配置完成后，即可开用！



## 2. git 大文件限制

我上传的 jdk 文件 > 100M，被 git 限制上传了，出现如下报错：

<img src="assets/1-18.png">



解决办法，借助 Git 大文件存储技术（==Git LFS==）：

> Git LFS（Git Large File Storage），即：Git大文件存储技术，相当于Git的一种插件式增强工具。
>
> 简单讲，它是在 Git仓库 使用这些文件的 **指针** 代替 **实际文件**，而把实际文件存储在远程端LFS服务器，同时在本地仓库中实时追踪这些文件的变动。

```shell
# 1、安装 Git LFS
git lfs install

# 2、追踪大文件
git lfs track "07 Jenkins（待完善）/install/jdk-8u221-linux-x64.tar.gz"

# 3、重新添加文件
# .gitattributes 是 Git 仓库中的一个 配置文件，用于定义 Git 如何处理特定文件或路径。
# git add .gitattributes 是将 .gitattributes 文件 添加到 Git 的暂存区，使其变更能被提交。
git add .gitattributes
git add "07 Jenkins（待完善）/install/jdk-8u221-linux-x64.tar.gz"
git commit -m "add JDK via LFS"

# 4、推送
git push origin main
```

```shell
# 补充：
# 上面第二步骤，也可以追踪这些 `*.后缀` 的大文件（作全局扫描追踪）
git lfs track "*.bin"
git lfs track "*.tar.gz"

# 然后第三步骤，重新添加文件
git add .gitattributes
git add .						# 把大文件也进行add
git commit -m "xxx"
```



注：要是使用了 ==Git-LFS== 管理，还依然推送失败，那么可能文件已经超过了 Git 的历史限制。

如果在 Git 历史中已经提交了相同的大文件，并且它们的大小超过了限制，可能需要重写 Git 历史来将它们迁移到 LFS。可以使用 `git lfs migrate` ：

```shell
git lfs migrate import --include="xxx"
```

然后再执行 推送

```shell
git push origin main
```



## 3. 删除大文件提交记录

有些过大的大文件可能提交失败，可以做删除不上传到 Gitlab 上

```
# 查看git状态
git status

# 重置暂存区但保留工作目录中的文件
git reset

# 删除了所有未跟踪的文件和目录（即删除本地整个目录。看情况使用，实在不行再执行，然后重新clone）
git clean -fd
```

参考：[解决Git大文件提交问题：删除记录、重写历史并回收空间-CSDN博客](https://blog.csdn.net/qq_44741577/article/details/136022408)

