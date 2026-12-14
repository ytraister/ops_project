# Terraform

Terraform 是由 HashiCorp 开发的开源基础设施即代码（Infrastructure as Code, IaC）工具，可安全高效地构建、变更和版本管理云与本地资源。它通过人类可读的配置文件 （HCL 语法）定义基础设施，支持多云平台统一管理，已拥有超过 3000 个官方和社区提供的 Provider



核心优势：

- 多云支持：统一管理 AWS、Azure、GCP、阿里云等平台资源；
- 不可变基础设施：降低配置漂移风险；
- 依赖自动解析：智能处理资源 创建/销毁 顺序；
- 状态管理：通过状态文件追踪资源变更历史；



官网地址：https://developer.hashicorp.com/terraform



# 1、安装

Ubuntu 安装方式

~~~bash
# 添加从 HashiCorp 服务器下载的 GPG 公钥
curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo apt-key add -

# 添加 HashiCorp 软件源
sudo apt-add-repository "deb [arch=amd64] https://apt.releases.hashicorp.com $(lsb_release -cs) main"

# 安装 Terraform
sudo apt-get install -y terraform
~~~



Centos 安装方式

~~~bash

~~~



# 2.、核心工作流程





# 3、常用方法介绍





参考：https://blog.csdn.net/achi010/article/details/153691695