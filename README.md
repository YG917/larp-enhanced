# Larp 配置与启动增强包

版本：v1.0.0。

整理自 YG917 实际使用的 Larp 配置：中文界面、个人键鼠布局、NVIDIA 图形启动参数，以及普通游戏和独立助手两个入口。本仓库提供配置和脚本，运行器使用 [LarpCity 上游](https://github.com/larpcity/larp)。

原使用基线为 **LarpCity v1.3.1-rc.3-test1**，提交 [`d0b5a76e3d39`](https://github.com/larpcity/larp/commit/d0b5a76e3d39)。原安装包的 `BUILD.txt` 仍写 rc.2，版本以实际运行日志为准。本仓库没有修改 Larp 引擎，也不包含运行器、游戏文件、存档或显卡运行库。

## 安装

需要 Windows x64、Windows PowerShell 5.1，以及已经配置好并能正常启动的 Larp 安装。先退出游戏，在本仓库目录执行：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\install.ps1 -LarpRoot 'E:\Games\Larp'
```

安装会备份受影响的原文件到目标目录的 `enhancement-backups`，然后写入配置与入口。已有 `user.ps1` 内容保留，仅增加一段带标记的配置引用；重复安装不会重复追加。`controls.ini` 和 `options.ini` 默认使用本仓库预设；要保留自己的版本，可加 `-KeepControls -KeepOptions`。

安装器不更改 `bin\launch.ps1`。上游更新通常保留用户配置；更新后请重新确认键位和图形选项是否仍适用。

## 使用

在 Larp 安装目录双击：

| 入口 | 行为 |
| --- | --- |
| `GTA6.cmd` | 普通启动，清除继承的助手开关，并禁用 Larp 的 mods 加载。 |
| `GTA6助手.cmd` | 显式启用 mods，需要先安装独立的 [gta6-assistant](https://github.com/YG917/gta6-assistant)。 |

两个入口支持上游 `-Intro` 和 `-SeriesS` 参数。助手入口使用上游的 mods 加载方式；mods 目录中的其他插件也可能加载，请自行管理。普通和助手入口使用同一份正常游戏存档，切换入口不会复制或重置进度。

上游启动脚本会先清空 `LARP_*`，再加载 `user.ps1`。本包通过 `GTA6_WITH_ASSISTANT=1` 传递模式，在配置加载阶段明确设置 `LARP_NO_MODS=0` 或 `1`。独立助手仓库采用相同约定，可以按任意顺序安装。

## 预设内容与适用范围

- 中文语言；默认目标帧率 30，纹理流预算采用上游默认值。
- 保留原使用者的自定义键位：WASD 移动、Space 冲刺、F 上车、E 交互、Tab 武器轮、Backspace 返回等。完整设置见 [controls.ini](config/controls.ini)。键位名称和画面提示可能随游戏情境或上游版本变化。
- 图形参数来自 **i7-14700KF、RTX 5070 Ti 16 GB、2560×1440、NVMe** 的使用环境：Streamline 后端、管线等待 8 ms、DirectStorage 暂存 128 MB。
- AMD、Intel、其他 NVIDIA 显卡及未来 Larp 版本未实测。其他硬件请先审阅安装后的 `larp-enhanced.ps1`，尤其是强制 Streamline 的两行；这些数值不构成性能提升保证。
- DLSS 模式、插帧倍数、Reflex 等仍在 Larp 的 F10 菜单中设置。这个包不附带或自动下载第三方图形 DLL。

## 恢复原配置

退出游戏，找到需要恢复的 `enhancement-backups\<时间-编号>`：按 `manifest.json` 的文件清单，将备份文件复制回 Larp 根目录。`existed=false` 表示安装前没有该文件，可按清单移除对应的新文件。若安装后又有自己的修改，请先另存。

## 验证与许可

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\install-smoke.ps1
```

测试使用仓库 `build` 内的假 Larp 目录，不启动游戏；覆盖备份、保留原脚本、重复安装、入口参数和普通／助手环境切换。实测范围见 [验证记录](docs/VALIDATION.md)，来源见 [NOTICE.md](NOTICE.md)。

按 GNU GPL v3 发布，见 [LICENSE](LICENSE)。LarpCity 及其贡献者保留上游文件的版权。独立助手采用其仓库内声明的许可。
