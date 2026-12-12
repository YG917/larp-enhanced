# Larp 配置与启动增强包

为 [Larp](https://github.com/larpcity/larp) 提供中文界面预设、自定义键鼠布局、NVIDIA 图形启动配置，以及独立的普通和助手启动入口。

## 功能

- 中文语言与键鼠预设：WASD 移动、Space 冲刺、F 上车、E 交互、Tab 武器轮、Backspace 返回。
- 普通启动关闭 mods，助手启动启用 mods；两个入口共用游戏进度。
- 安装时备份原配置，保留已有 `user.ps1` 内容，支持重复安装。
- 支持上游 `-Intro`、`-SeriesS` 启动参数。

## 安装

环境：Windows x64、Windows PowerShell 5.1、LarpCity **v1.3.1-rc.3-test1**（`d0b5a76e3d39`）。

退出游戏，下载并解压 [安装包](https://github.com/YG917/larp-enhanced/releases/latest)，在解压目录执行：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\install.ps1 -LarpRoot 'E:\Games\Larp'
```

将路径替换为 Larp 安装目录。添加 `-KeepControls -KeepOptions` 可保留现有键位和画面设置。

安装后在 Larp 目录使用：

| 入口 | 模式 |
| --- | --- |
| `GTA6.cmd` | 普通游戏，关闭 mods |
| `GTA6助手.cmd` | 启用 mods，配合 [GTA6 Assistant](https://github.com/YG917/gta6-assistant) 使用 |

## 配置

- 默认目标帧率：30。
- NVIDIA 预设：Streamline 后端、管线等待 8 ms、DirectStorage 暂存 128 MB。
- 预设环境：i7-14700KF、RTX 5070 Ti 16 GB、2560×1440、NVMe。
- 键位见 [controls.ini](config/controls.ini)，启动参数见 [user.ps1](config/user.ps1)。DLSS、插帧和 Reflex 在 Larp 的 F10 菜单中设置。

安装后的启动配置位于 `larp-enhanced.ps1`。备份位于 `enhancement-backups`；按对应 `manifest.json` 中的文件清单即可恢复安装前配置。

## 测试

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\install-smoke.ps1
```

## 许可证

[GPL-3.0](LICENSE)。上游与配置来源见 [NOTICE.md](NOTICE.md)。
