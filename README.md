# 宝石方块 HD 高清重制版 | Magic Jewelry HD Remake

**Remake by Shine Zhong · 2026** · [B 站 / Bilibili：钟桐学](https://space.bilibili.com/520608909)

[简体中文](#中文) · [English](#english)

## 中文

### 项目介绍

《宝石方块 HD 高清重制版》是对经典 FC/NES 消除游戏《Magic Jewelry》（宝石方块）的非官方免费同人 HD 重制。使用 Godot 4.5.1 重新编写游戏逻辑，将原版低分辨率画面重制为高清宝石、界面、动态背景与精灵动画，并在保留经典玩法和音乐体验的基础上，加入现代平台操作与视觉效果。游戏内图片均为本项目重新制作，未直接使用原版图片素材。它是独立运行的现代游戏，而非原版模拟器或简单的画面放大滤镜。

- **当前版本：** V1.2.0
- **支持平台：** Windows x64、Android（测试版）
- **开发引擎：** Godot 4.5.1 / GDScript / GL Compatibility

### 原版机制还原

重制版的经典模式以 FC/NES 原作的实际游戏逻辑为基准，保留了原版的核心规则，并对关键行为进行了对照验证。

- **棋盘与消除规则：** 保留 6×13 的可见棋盘、六种普通宝石、每组三颗宝石，以及横向、纵向、斜向三个以上同色宝石的消除机制；消除后宝石下落，产生后续连锁。
- **魔法宝石与关卡：** 每消除 70 颗宝石，奖励一列魔法宝石并推进关卡；魔法宝石落在普通宝石上时，会消除棋盘中相同种类的宝石。
- **计分与难度：** 按原版重建消除计分、连续消除奖励、连锁倍率、宝石下降速度和难度递进；经典模式为无尽模式，直到棋盘溢出。
- **计数循环：** 保留原版分数、宝石数及关卡的计数与显示回卷行为，避免长期游戏时擅自改成一套不同的数值逻辑。
- **音乐与配色：** 保留原版音乐切换顺序（16 个音乐轨道循环）及八阶段主配色循环。重制版重新设计色彩的明暗、饱和度与辅助色，而非直接沿用低分辨率原版画面。
- **游戏结束与隐藏续关：** 保留游戏结束时棋盘逐格填充的表现，并还原原版 RCM 隐藏续关机制。

<details>
<summary><strong>原版隐藏续关秘籍（点击展开）</strong></summary>

经典模式游戏结束并完成棋盘填充后：

1. 手柄按住 Select（Switch Pro 的 − 键）和右方向键，再按 Start（＋键）；键盘按住 Ctrl 和右方向键，再按 Enter。
2. 进入重制的 RCM 隐藏标志界面。
3. 松开按键，再按一次 Start 或 Enter，即可清空棋盘继续游戏，保留原有分数、消除数量、关卡、下降速度和魔法宝石奖励进度。

为保持正式最高分的公平性，重制版将使用隐藏续关的本局标记为辅助游玩，续关后的成绩不再计入正式最高分。远征模式不提供此秘籍。

</details>

### 重制新增与优化

- **新增远征模式：** 完成五列魔法宝石的挑战。
- 重制高清宝石、菜单和场景，提供纽约、中国长城、巴黎三套动态地标背景。
- 关卡切换时，背景与音乐同步渐变过渡。
- 得分飘字、流星、烟花及连续得分时的手柄震动反馈。
- 支持键盘、手柄和移动端触屏；Windows 支持全屏和窗口模式，Android 支持横竖屏适配与自定义屏幕按键。
- 支持十种界面语言：简体中文、繁体中文、日语、韩语、英语、法语、德语、俄语、西班牙语、葡萄牙语。

### v1.2.0 更新

- 自定义屏幕按键：支持分别拖动、调整大小、横竖屏独立保存和恢复默认；重新调整默认间距，修复重复触发、遮挡与连发问题。
- 新增背景自动切换或固定纽约、长城、巴黎的设置；优化竖屏背景、长城山雾及树冠动态，暂停时背景动物继续活动。
- 新增实时连锁四档浮字反馈，刷新本局纪录时飞入连锁面板；优化竖屏流星轨迹及魔法宝珠明暗辉光。
- 优化圆形宝石的玫红色调，增强与橙红菱形宝石的辨识度。
- 音乐鉴赏新增可拖动进度滑块，适当调整播放增益；优化电脑版三角钻石光标、菜单与返回按钮间距。
- 统一暂停和游戏结束窗口，新增文案适配十种语言；Android 正式发布包采用独立 ARM64 / x86_64 架构，支持覆盖升级。

### 下载与运行

成品发布后可从 [Releases（发行版）](https://github.com/clolushine/magic-jewelry-remake/releases) 获取对应平台的安装包。

| 平台 | 运行方式 |
| --- | --- |
| Windows x64 | 解压 Windows ZIP，双击 `Magic Jewelry.exe`；无需安装 Godot 或原版游戏模拟器。 |
| Android | 下载对应架构的 APK：ARM64 适用于大多数安卓手机，x86_64 主要适用于安卓模拟器。安装后打开游戏即可。已进行 Android 15 模拟器测试，尚未覆盖所有实体设备。 |
| Godot 源码 | 使用 Godot 4.5.1 打开根目录的 `project.godot`，等待资源导入完成，按 F5 运行。 |

### 游戏操作

| 按键 | 功能 |
| --- | --- |
| ← / → | 左右移动 |
| ↓ | 加速下落 |
| ↑ / Z / X | 轮换宝石排列；按住 Shift 反向轮换 |
| Space（空格） | 立即落下 |
| P | 暂停 / 继续 |
| R | 重新开始一局 |
| Esc | 先暂停，再按一次返回标题 |
| M | 切换声音 |
| F11 / Alt + Enter | 切换窗口 / 全屏 |

手柄支持方向键、摇杆、宝石轮换、落下、暂停与重开。Android 支持自定义屏幕按键（位置、大小、横竖屏分开保存）；不同手柄的实际按键标识可能不同，请以游戏内提示为准。

### 源码开发与导出

1. 安装 Godot 4.5.1（标准版即可，无需 Mono/.NET 版）。
2. 打开仓库根目录的 `project.godot`。
3. 等待资源导入，按 F5 运行。
4. 导出 Windows 或 Android 前安装对应的 Godot 导出模板。Android 还需配置 Android SDK 和 JDK；导出测试 APK 可使用 Android Test（通用）或 Android ARM64 / Android x86_64 独立架构预设，正式签名请使用自己的密钥。导出前创建目标构建目录。

如需自动打包 Windows 版本，可使用 Python 3 运行：

```powershell
python tools/build_magic_jewelry.py --godot "PATH_TO_GODOT_CONSOLE_EXE"
```

`tests/` 包含回归测试脚本。继承 `SceneTree` 的独立测试可通过 Godot 命令行运行；涉及画面效果的测试需要图形环境。例如：

```powershell
godot --headless --path . --script res://tests/hidden_continue_runtime.gd --audio-driver Dummy -- --qa-profile
```

本仓库不包含原版 ROM、模拟器、历史构建产物、开发缓存或私有测试资料。

### 开源许可

本项目由 Shine Zhong 自行编写的原创程序源代码，以及其自行创作或重制且有权授权的原创美术、图片素材（包括原创宝石、界面、动画精灵、背景及图标），均按 [MIT License](LICENSE) 的条款开放，适用于 v1.2.0 中的相应内容。此许可仅授予作者实际拥有的权利，不涵盖音乐、音效、第三方字体、原版游戏、第三方素材、商标或不属于作者的其他权利。第三方内容仍须依法另行取得许可。

### 原作与版权声明

- 原作：《Magic Jewelry》（FC/NES，1990），黄信维（Hwang Shinwei）开发，RCM 发行。
- 音乐：保留游戏原有曲目，详见 [曲目与鸣谢（CREDITS）](CREDITS.md)。原曲、编曲与录音的相关权利归各自权利人所有。

本项目为非官方、非商业性质的免费同人重制作品，与原作开发商、发行商及音乐权利人没有官方合作或授权关系。原版游戏及第三方素材的相关权利归其权利人所有，公开仓库并不意味着第三方素材已获得再分发许可。

---

## English

### About

Magic Jewelry HD Remake is an unofficial, free fan-made high-definition remake of the classic FC/NES matching puzzle game Magic Jewelry. Rebuilt in Godot 4.5.1 with rewritten game logic, redesigned HD gems, interfaces, animated backgrounds and sprites, it preserves the classic gameplay and musical experience while introducing modern controls and visual effects. All in-game image assets were newly created for this project; no original-game image assets are directly used. It is a standalone modern game, not an emulator or a simple upscaling filter.

- **Current version:** V1.2.0
- **Platforms:** Windows x64 and Android (test build)
- **Engine:** Godot 4.5.1 / GDScript / GL Compatibility

### Faithful recreation of the original mechanics

Classic mode is based on the original FC/NES game's actual rules. Key gameplay behavior has been checked against the original.

- **Board and matching:** The visible 6×13 board, six normal gem types and three-gem columns are retained. Three or more matching gems in a horizontal, vertical or diagonal line clear; gravity can then create additional chains.
- **Magic gems and stages:** Every 70 cleared gems awards a magic column and advances the stage. Landing a magic column on a normal gem clears gems of that type across the board.
- **Scoring and difficulty:** The original scoring, consecutive-clear bonuses, chain multipliers, falling-speed progression and difficulty curve are recreated. Classic mode remains endless until the board overflows.
- **Counter rollover:** The original counter and display rollover behavior for score, gems and stages is retained, rather than replacing the long-run progression with different numerical rules.
- **Music and palettes:** The original music order (a 16-track cycle) and eight-stage primary palette cycle are retained. Brightness, saturation and supporting colors are redesigned for the HD artwork.
- **Game over and hidden continue:** The board-filling game-over effect and the original hidden RCM continue mechanism are recreated.

<details>
<summary><strong>Original hidden continue cheat (click to reveal)</strong></summary>

After game over in Classic mode and after the board-filling animation finishes:

1. On a controller, hold Select (− on a Switch Pro controller) and Right, then press Start (+). On a keyboard, hold Ctrl and Right, then press Enter.
2. The recreated hidden RCM logo screen appears.
3. Release the keys or buttons, then press Start or Enter once more to clear the board and continue, retaining the current score, gems cleared, stage, falling speed and progress toward the next magic column.

To keep legitimate high scores fair, the remake marks the run as assisted once the hidden continue is used. Scores earned after continuing do not update the official high score. The cheat is unavailable in Expedition mode.

</details>

### Modern additions and improvements

- **New Expedition mode:** Complete the challenge of five magic columns.
- Redesigned HD gems, menus and scenes with animated New York, Great Wall of China and Paris landmark backgrounds.
- Smooth background and music transitions between stages.
- Floating score feedback, meteors, fireworks and controller vibration for consecutive scoring.
- Keyboard, controller and touchscreen support; windowed/fullscreen modes on Windows and portrait and landscape layouts with customizable on-screen buttons on Android.
- Ten interface languages: Simplified Chinese, Traditional Chinese, Japanese, Korean, English, French, German, Russian, Spanish and Portuguese.

### What's new in v1.2.0

- Customizable on-screen buttons: drag and resize individual controls, save separate portrait/landscape layouts and restore defaults; improved default spacing, input deduplication and repeat timing.
- Choose automatic or fixed New York, Great Wall or Paris backgrounds; improved portrait framing, Great Wall mist and foliage motion, and ambient animals during pause.
- Four-tier live chain feedback with record-merging animation, improved portrait meteors and pulsing magic-reward gems.
- Refined the round gem's rose-magenta hue for clearer distinction from the orange-red diamond gem.
- Seekable music-room slider, adjusted playback gain, triangular jewel cursor, and improved desktop menu and return-button spacing.
- Unified pause and game-over controls, localized new UI in all ten languages, and signed ABI-specific Android release packages for ARM64 and x86_64.

### Download and play

Once published, platform-specific builds will be available under [Releases](https://github.com/clolushine/magic-jewelry-remake/releases).

| Platform | Instructions |
| --- | --- |
| Windows x64 | Extract the Windows ZIP and launch `Magic Jewelry.exe`. Godot and an original-game emulator are not required. |
| Android | Install and launch the APK for your architecture: ARM64 for most Android phones, x86_64 mainly for Android emulators. Android 15 emulator testing has been performed; compatibility with all physical devices has not been verified. |
| Godot source | Open the root `project.godot` in Godot 4.5.1, let assets import, then press F5. |

### Controls

| Key | Action |
| --- | --- |
| Left / Right | Move |
| Down | Accelerate falling |
| Up / Z / X | Cycle the gem order; hold Shift to reverse |
| Space | Drop immediately |
| P | Pause / resume |
| R | Restart |
| Esc | Pause, then press again to return to the title |
| M | Toggle audio |
| F11 / Alt + Enter | Toggle windowed/fullscreen mode |

Controllers support D-pad and analog movement, cycling, dropping, pausing and restarting. Android supports virtual touchscreen controls. Physical controller button labels may vary; follow the in-game prompts.

### Source development and exporting

1. Install Godot 4.5.1 (the standard edition is sufficient; Mono/.NET is not required).
2. Open the repository's root `project.godot`.
3. Wait for assets to import and press F5 to run.
4. Install the corresponding Godot export templates before exporting for Windows or Android. Android also requires an Android SDK and JDK. Use the Android Test (universal), Android ARM64 or Android x86_64 presets for debug APKs and your own signing key for release signing. Create the destination build directory before exporting.

Optional automated Windows packaging with Python 3:

```powershell
python tools/build_magic_jewelry.py --godot "PATH_TO_GODOT_CONSOLE_EXE"
```

Regression scripts are in `tests/`. Standalone tests extending `SceneTree` can run from the Godot command line; visual tests require a graphical environment. For example:

```powershell
godot --headless --path . --script res://tests/hidden_continue_runtime.gd --audio-driver Dummy -- --qa-profile
```

The repository does not include original ROMs, emulators, historical builds, development caches or private test material.

### Open-source license

Original program source code authored by Shine Zhong, and original artwork and image assets created or remade by Shine Zhong that the author has the right to license (including original gems, interfaces, animated sprites, backgrounds and icons), are made available under the terms of the [MIT License](LICENSE), including the corresponding original materials in v1.2.0. This license grants only rights actually held by the author. Music, sound effects, third-party fonts, the original game, third-party materials, trademarks and other rights not owned by the author are excluded. Third-party content remains subject to separate permissions as applicable.

### Original game and rights notice

- Original game: Magic Jewelry (FC/NES, 1990), developed by Hwang Shinwei and published by RCM.
- Music: existing selections from the original game are retained. See [track list and credits](CREDITS.md). Rights to original compositions, arrangements and recordings belong to their respective holders.

This is an unofficial, non-commercial, free fan remake. It is not officially affiliated with or endorsed by the original developer, publisher or music rights holders. All original-game and third-party material rights remain with their respective holders. A public repository does not constitute permission to redistribute third-party material.
