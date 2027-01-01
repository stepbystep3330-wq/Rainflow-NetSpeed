# Rainflow NetSpeed · 雨速

让 Mac 菜单栏里的云跟着下载速度下雨。下载越快，雨就越密，最后连成一道小瀑布。

![Rainflow-NetSpeed 菜单栏演示，使用模拟流量展示降雨、飘雪、断网和恢复](docs/demo.gif)

**macOS 13+** · **Apple Silicon 预编译版** · **Swift / AppKit**

## 下载 1.6

[下载 Apple Silicon 版（ZIP）](downloads/Rainflow-NetSpeed-macOS-1.6-arm64.zip?raw=true) · [DMG](downloads/Rainflow-NetSpeed-1.6-arm64.dmg?raw=true) · [PKG](downloads/Rainflow-NetSpeed-1.6-arm64.pkg?raw=true) · [SHA-256](downloads/SHA256SUMS.txt)

源码公开，允许非商业使用、修改和免费分享。商业用途须事先获得书面许可。详见[非商业使用许可](LICENSE.txt)。

## 用法

解压后将 `Rainflow-NetSpeed.app` 拖入「应用程序」并打开，菜单栏就会出现一朵云。

- 点开图标看最近 60 秒的接收速度曲线和峰值。
- 取消勾选「显示速度数字」，只留下天气图标。
- 选择「演示天气变化」，用约 14 秒预览不同状态。演示期间菜单里的曲线和读数仍来自真实流量。

| 天气 | 含义 |
| --- | --- |
| ☁️ 云 | 有网络连接，暂时没有接收流量 |
| 🌧️ 雨 → 瀑布 | 普通连接有流量。速度越快，雨滴越密、落得越快 |
| 🌨️ 雪 | 检测到 VPN、隧道或系统代理，且有接收流量 |
| ☀️ 太阳 | macOS 报告没有可用网络路径 |

## 读数和隐私

每半秒读取一次网卡的接收字节数。读数包括局域网和后台流量，可能与某个下载任务的速度不同。动画使用对数映射，在 100 MB/s 时达到上限，数字继续更新。

雨速不主动请求外部站点，曲线只保存在内存中。它只读取系统网络状态，不控制代理客户端。系统代理开启不代表服务一定可用，其他隧道也可能触发雪花。路由器在线但外网不可用时，太阳可能不会出现。

## 从源码构建

安装 Xcode 命令行工具后，在仓库根目录运行以下命令，按本机架构生成应用。

```sh
cd macos
zsh build.command
open Rainflow-NetSpeed.app
```

预编译版使用本地签名，未经 Apple 公证。系统可能阻止直接打开下载的应用。如遇拦截，可以检查源码后在本机构建。

[实现细节与检测范围](macos/README.md)
