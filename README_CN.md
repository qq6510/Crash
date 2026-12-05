这个精简版的核心思路是：保留 ShellCrash 的安装入口和常用命令，把运行链路收敛为“用户维护 Mihomo YAML → Mihomo 校验并启动”，不再由 ShellCrash 生成、转换或覆写代理配置。

修改逻辑
以用户配置为准
配置固定放在 yamls/config.yaml。启动脚本将该文件直接传给 Mihomo；不做订阅转换、规则合并或配置重写。
中文说明 · 启动脚本

只保留单一核心运行链路
脚本按顺序查找可执行核心：临时目录、安装目录、系统 PATH，最后尝试从核心压缩包提取。之后用 Mihomo 的 -t 校验配置，再启动核心。
启动脚本 · 配置校验与启动

保留熟悉的操作入口
crash start/stop/restart/status/validate/debug 仍然可用；菜单只是把这些命令转发给启动脚本。
菜单脚本

不猜测、不接管主机防火墙策略
防火墙辅助脚本不创建通用劫持规则，避免误改设备网络；路由和透明代理由用户的 Mihomo YAML 及对应主机环境配置。
防火墙脚本

初始化只做必要的安装适配
建目录、保留已有 YAML、安装 crash 入口，并按环境注册 procd 或 systemd 服务；原有 SSH、设备内核补丁等与 Mihomo 主链路无关的操作不应混进来。
初始化脚本 · 服务注册

实现时的取舍
方法上采用的是先收窄职责，再保留兼容入口：核心启动、菜单、初始化和服务模板保留；订阅更新、Geo 下载、多内核切换等功能退出主流程。用户维护 YAML，也意味着这些旧功能不会再隐式改写配置。

不过目前不能把它视为已完成验收：我没有实际运行 sh -n 或设备冒烟测试。另有两点值得优先复核：启动脚本的运行状态检测可能把其他 Mihomo 进程也算作本服务；防火墙脚本注释提到 YAML 的 tun.auto-route，实际却读取 ShellCrash 配置变量，并没有解析 YAML。


# ShellCrash Mihomo 精简版

此分支仅保留 Mihomo 核心运行链路，并直接使用用户管理的 YAML 配置文件。

## 使用要求

- Linux、OpenWrt 或兼容的 Shell 环境
- 可用的 Mihomo，或 `CrashCore` / `CrashCore.tar.gz`
- 配置透明代理时需要防火墙管理权限

## 配置文件

将 Mihomo 配置放置到：

```text
yamls/config.yaml
```

启动脚本不会修改用户配置，也不会执行订阅转换或规则覆写。

## 命令

```text
crash start
crash stop
crash restart
crash status
crash validate
crash debug
```

此版本不包含订阅导入、内置规则集、Geo 数据库下载以及 Clash/Sing-box 内核切换功能。
