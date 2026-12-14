# 1panel

# 1、1panel 介绍

**1Panel** 是一款现代化的开源 Linux 服务器运维管理面板，同时也是轻量级的 AI 管理平台

通过直观易用的 Web 界面，1Panel 帮助用户轻松掌控服务器全局：无论是 AI 智能体与本地大模型，还是网站、数据库、容器、文件及计划任务，所有核心运维场景均能一站式高效管理

> 仅适合宿主机本地部署，用于查看本地 服务 / 应用 等。不适合监测其他服务器



**产品优势**

- 全栈 AI 管理：提供从底层硬件到智能体（Metal-to-Agent）的统一管理平台，集成 AI 门户、AI 网关等（新版）；
- 高效可视化运维：通过 Web 图形界面，轻松实现主机监控、文件管理、数据库管理、容器管理等功能，让 Linux 服务器管理化繁为简；
- 快速建站：深度集成 WordPress 与 Halo 等主流建站程序，一键完成域名绑定、SSL证书配置，降低建站门槛；
- 精选应用商店：内置高质量开源应用商店，提供一键安装与升级服务，轻松扩展服务器功能；
- 企业级安全：基于容器技术部署应用，有效减少漏洞暴露面。同时提供防火墙、日志审计等安全功能；
- 一键数据备份：支持一键备份与恢复，并可对接多种云端存储，确保数据安全，永不丢失；



# 2、1panel 安装

GitHub Release 链接：https://github.com/1Panel-dev/1Panel/releases

安装文档参考：https://docs.fit2cloud.com/1panel/installation/online-installation



## 1. 交互式安装

执行以下安装脚本，根据命令行提示完成安装

~~~bash
bash -c "$(curl -sSL https://resource.fit2cloud.com/1panel/package/v2/quick_start.sh)"
~~~



## 2. 非交互式安装

~~~bash
# 如需由安装脚本自动安装 Docker，请显式开启
PANEL_NON_INTERACTIVE=true \
PANEL_LANG=zh \
PANEL_INSTALL_DIR=/opt \
PANEL_PORT=18080 \
PANEL_ENTRANCE=panelEntrance \
PANEL_USERNAME=panelAdmin \
PANEL_PASSWORD='ChangeMe_123456' \
PANEL_INSTALL_DOCKER=y \
PANEL_DOCKER_MODE=auto \
PANEL_CONFIGURE_ACCELERATOR=n \
PANEL_REPLACE_DAEMON_JSON=n \
bash -c "$(curl -sSL https://resource.fit2cloud.com/1panel/package/v2/quick_start.sh)"
~~~

| 环境变量                      | 说明                                                         |
| ----------------------------- | ------------------------------------------------------------ |
| `PANEL_NON_INTERACTIVE`       | 启用非交互模式，可设置为 `true`、`1`、`y`、`yes`             |
| `PANEL_LANG`                  | 设置安装语言，支持 `en`、`zh`、`fa`、`pt-BR`、`ru`           |
| `PANEL_INSTALL_DIR`           | 设置安装目录，需使用绝对路径，默认 `/opt`                    |
| `PANEL_PORT`                  | 设置面板端口，未设置时随机生成可用端口                       |
| `PANEL_ENTRANCE`              | 设置安全入口，支持 3-30 位字母、数字、下划线                 |
| `PANEL_USERNAME`              | 设置面板用户名，支持 3-30 位字母、数字、下划线               |
| `PANEL_PASSWORD`              | 设置面板密码，支持 8-30 位字母、数字及 `_!@#$%*,.?` 特殊字符 |
| `PANEL_INSTALL_DOCKER`        | 是否安装 Docker，可设置为 `y` 或 `n`，非交互模式默认 `n`     |
| `PANEL_DOCKER_MODE`           | Docker 安装方式，支持 `auto`、`builtin`、`online`            |
| `PANEL_CONFIGURE_ACCELERATOR` | 是否配置 Docker 镜像加速，可设置为 `y` 或 `n`，非交互模式默认 `n` |
| `PANEL_REPLACE_DAEMON_JSON`   | 当 `/etc/docker/daemon.json` 已存在时，是否替换该文件，可设置为 `y` 或 `n`，非交互模式默认 `n` |

安装成功后，控制台会打印面板访问信息，可通过浏览器访问 1Panel

~~~bash
http://目标服务器 IP 地址:目标端口/安全入口
~~~

