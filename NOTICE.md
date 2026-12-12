# 来源与许可

本仓库由 YG917 整理，提供个人配置与启动模式分离脚本。

- LarpCity 上游：<https://github.com/larpcity/larp>，GNU GPL v3。
- `config/options.ini` 来自本地 LarpCity 安装包，保留其说明文字，目标帧率设置为 30。
- `config/controls.ini` 基于 LarpCity 的键位配置格式与示例，保留本地使用者的键位值；移除了无法普遍保证的“提示完全一致”表述。
- `config/user.ps1` 和启动入口整理自本地配置，发布时补上助手模式显式启用、普通模式清除继承开关及相对路径处理。
- `install.ps1` 与安装烟雾测试是发布整理时添加的脚本。

运行器基线：LarpCity `v1.3.1-rc.3-test1`，提交 `d0b5a76e3d39`。
原运行器 SHA-256：`5A7BE57C84856E824AAFC5548E96465D745C50F70F0A83334598E24C07F5E3D5`。
这里只记录来源和兼容基线，不分发该运行器或宣称其属于本项目开发。

本仓库采用 GPL-3.0，完整条款见 LICENSE。没有打包 GTA VI 游戏代码、素材、存档、游戏镜像、原生日志、第三方图形运行库或远程进程加载工具。
