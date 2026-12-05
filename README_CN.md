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
