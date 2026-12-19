# 星炬堡垒 · Starwick Bastion

守住浮空城最后一盏星炬。三路敌军正冲向城门，拖动相同职业、相同星级的守卫即可合成。升级会立刻轰击落点所在整列。留到敌群压境时再合成，往往能逆转战局。

An original, offline, portrait merge tower defense game built with **Godot 4.6.2** and GDScript. The current interface is in Simplified Chinese. Touch and mouse both work.

<p>
  <img src="docs/home.png" width="30%" alt="浮空城主界面">
  <img src="docs/battle.png" width="30%" alt="三路防守">
  <img src="docs/merge.png" width="30%" alt="合成冲击">
</p>

## 从源码运行

用 Godot 4.6.2 标准版导入 `game/project.godot`，按 F5。资源均已随源码提供，首次打开需等待导入。也可在仓库根目录执行以下命令。

```sh
godot --headless --path game --import
godot --path game
```

## 第一局

1. 选择「开始守卫」，用晶石补充薄弱路线，点击「迎战」。
2. 按住守卫拖向目标，或先后点选两个格子。同种同星合成至最高五星，其他组合换位。点击空格可指定召唤位置。
3. 优先守住本列，跨列输出为 60%。首批守卫包括猎手、火法、冰法、雷法、重炮与炼金师。
4. 击败敌人获得晶石。满盘时可选中守卫回收或合成腾出空位。城防归零即告失败。暂停菜单中可查看图鉴。

## 验证与构建

```sh
godot --headless --path game --script res://tests/rules.gd
godot --headless --path game --script res://tests/controls.gd
godot --headless --path game --script res://tests/simulate.gd
```

安装同版本的官方导出模板后，在 Windows PowerShell 中运行以下命令。将路径换成本机的 Godot 控制台程序。附加 `-Android` 会使用编辑器中配置的 JDK、Android SDK 和本机调试签名生成 APK。

```powershell
./tools/build.ps1 -Godot 'D:\Godot\Godot_v4.6.2-stable_win64_console.exe' -Stage Local
```

构建写入 `builds/Local/`。Windows 版内嵌 PCK。Android 支持 arm64-v8a 和 x86_64，目前为测试包。构建产物不进入 Git。详细更新见 [更新记录](CHANGELOG.md)。

## 目录与许可

- `game/core` 负责固定步长战斗模拟与数值。`game/ui` 负责图集、绘制、反馈和音频。`game/tests` 是无头测试与截图入口。
- 项目代码、自制音频与本仓库原创图像采用 [MIT](LICENSE)。[美术记录](docs/art-direction.md) 包含内置 ImageGen 工具使用的完整提示词。
- [Starwick SC](game/fonts) 是 Noto Sans SC 的中文子集，遵循 [SIL OFL 1.1](game/credits/OFL.txt)。可用 `tools/font.py` 和 Noto Sans SC 可变字体重新构建，需安装 fontTools。
- 原创音乐和音效由 [score.py](tools/score.py) 合成，重新生成需要 Python、NumPy 和 SoundFile。
- [Godot 引擎许可](game/credits/Godot.txt) 与 [第三方声明](game/credits/Godot-third-party.txt) 随附。
