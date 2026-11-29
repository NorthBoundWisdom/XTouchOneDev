# Behringer X-TOUCH ONE 设备手册

X-TOUCH ONE（型号 0808-AAG）是面向 DAW 的 USB 控制面板。它配有一根 100 mm 触摸感应电动推子、一个可按压编码器、彩色通道 LCD、走带键和 jog/shuttle 转轮，支持 Mackie Control、HUI 和四种通用 MIDI 模式。

- [1. 连接与供电](#1-连接与供电)
- [2. 面板和接口](#2-面板和接口)
- [3. 工作模式和 DAW 配置](#3-工作模式和-daw-配置)
- [4. 面板贴纸](#4-面板贴纸)
- [5. 技术规格](#5-技术规格)

## 1. 连接与供电

1. 用 USB 线将设备背面的 **USB MIDI**（Type-B）直接接到电脑。
2. 将随附的电源适配器接入 **DC IN**，再接通交流电源。开机时会短暂显示当前固件版本。
3. 在主机软件中选择设备的 MIDI 输入和输出。设备采用 USB MIDI 类兼容接口，macOS 和 Windows 可使用系统驱动。
4. 如需脚踏开关，将标准延音踏板接到 **FOOT SWITCH**。鼠标或 MIDI 键盘可接到 **USB HUB**。集线器与电脑直接通信，需设备通电且 USB MIDI 口已连接电脑。

![X-TOUCH ONE 的电源适配器和电脑 USB 接线](Assets/usb-hookup.png)

![带 USB MIDI 键盘、脚踏开关及独立音频接口的录音室接线](Assets/studio-hookup.png)

按设备底部铭牌和[原厂安全说明](https://cdn-media.empowertribe.com/3df8446fdc7e4fe6a4d225f44fc6d9b1/QSG_BE_0808-AAG_X-TOUCH%20ONE_WW.pdf#page=2)安装。使用随附的电源，保持通风，远离水和热源，使用干布清洁。遇到电源线或设备损坏时断电，由合格人员检修。在原厂指南中可查阅[保修与维护](https://cdn-media.empowertribe.com/3df8446fdc7e4fe6a4d225f44fc6d9b1/QSG_BE_0808-AAG_X-TOUCH%20ONE_WW.pdf#page=35)以及 [FCC / EU 合规和电子废弃物处理](https://cdn-media.empowertribe.com/3df8446fdc7e4fe6a4d225f44fc6d9b1/QSG_BE_0808-AAG_X-TOUCH%20ONE_WW.pdf#page=37)。

## 2. 面板和接口

图中编号对应下表。面板出厂丝印对应标准 Mackie Control，其他模式下的功能由设备预设和主机映射决定。

![X-TOUCH ONE 正面控件编号 1 至 11](Assets/front-panel.png)

| 编号 | 控件 | 标准 Mackie Control 下的典型用途 |
| --- | --- | --- |
| 1 | 可按压编码器 | 无限旋转带段落感，配 13 段 LED 灯环。旋转通常调声像，按压用于对应的主机功能或设备设置。 |
| 2 | 通道 LCD | 显示主机发来的通道名称或参数。切换设备模式时显示所选模式。 |
| 3 | BPM/TIME | 在节拍相关显示与时间显示之间切换。 |
| 4 | 电动推子 | 调整选中通道的电平。开启 MASTER 时调整主输出电平。 |
| 5 | 通道电平表 | 显示主机报告的信号电平，含 SIG 与 CLIP 指示。 |
| 6 | 数码管 | 时间栏可显示 SMPTE 的时、分、秒、帧，或小节、拍、分拍/刻度。左侧 ASSIGNMENT 栏用于分配信息或模式缩写。 |
| 7 | CHANNEL 键组 | MASTER 选择主输出，SELECT 选中编辑通道，MUTE 静音，SOLO 独奏，REC 使通道进入录音待命。 |
| 8 | TRANSPORT 键组 | 下排为快退、快进、停止、播放、录音。上排包含标记、循环等操作，具体见 DAW 的控制面板映射。 |
| 9 | FADER BANK / CHANNEL | BANK 向前或向后切换一组通道，典型跨度为 8 路。CHANNEL 按单路切换。 |
| 10 | 转轮与 SCRUB | 转轮用于定位或编辑。SCRUB 在 jog 和 shuttle 用途间切换，具体响应由 DAW 决定。 |
| 11 | 方向键和中央键 | 控制导航与缩放。 |

![X-TOUCH ONE 背面接口编号 12 至 16](Assets/rear-panel.png)

| 编号 | 接口 | 用途 |
| --- | --- | --- |
| 12 | DC IN | 接随附的 9 V DC 电源适配器。 |
| 13 | USB HUB | 两个 USB Type-A 下游口，每口提供 5 V USB 电源。 |
| 14 | USB MIDI | USB Type-B 上游口，承载双向 MIDI 与集线器数据。 |
| 15 | FOOT SWITCH | ¼ 英寸（6.35 mm）TS 脚踏开关口。 |
| 16 | Kensington Lock | 防盗锁孔。 |

## 3. 工作模式和 DAW 配置

### 切换模式

1. 开机时按住编码器旋钮。设备已开机时，按住走带区的大 **STOP** 键，再按一下编码器旋钮。
2. 转动编码器，直到 LCD 显示目标模式。选择 `MC user` 时，可先分配按键。
3. 按一下编码器，再转动调节 LCD 对比度。
4. 再按一下编码器，再转动调节 LED 亮度。
5. 最后按一下编码器保存并退出设置，为当前模式选用对应的面板贴纸。

### 模式速查

LED 栏是设备数码管 ASSIGNMENT 区在切换时显示的缩写。正常运行时，该区域可由 DAW 更新。

| LCD 模式 | LED | DAW 或报文类型 | 贴纸 |
| --- | --- | --- | --- |
| `MC Std` | `MC` | 标准 Mackie Control，出厂默认 | 面板丝印 |
| `MC Live` | `Li` | Ableton Live | LIVE |
| `MC Cub` | `Cu` | Steinberg Cubase | CUBASE |
| `MC Logc` | `Lo` | Apple Logic | LOGIC |
| `MC S1` | `S1` | PreSonus Studio One | STUDIO ONE |
| `MC Reap` | `rE` | Cockos REAPER | REAPER |
| `MC TWfm` | `t` | Tracktion / Waveform | WAVEFORM |
| `MC user` | `U` | 自定义 Mackie Control 按键 | USER |
| `HUI Std` | `HU` | 标准 HUI | HUI |
| `HUI Pro` | `HP` | Avid Pro Tools | PRO TOOLS |
| `Midi` | `NI` | 按键 Note On，编码器绝对值 | MIDI/REL |
| `MidiRel` | `Nr` | 按键 Note On，编码器相对增减 | MIDI/REL |
| `CChg` | `CC` | 按键 CC，编码器绝对值 | CC/REL |
| `CChgRel` | `Cr` | 按键 CC，编码器相对增减 | CC/REL |

在 DAW 的控制面板设置中，MC 模式选 **Mackie Control** 或 **Mackie Control Universal**，HUI 模式选 **Mackie HUI**。在 Pro Tools 中使用设备的 `HUI Pro`。通用 MIDI 模式可用 DAW 或插件的 MIDI Learn 将控件映射到所需功能。

### MC User 按键分配

进入 `MC user` 后，在调节对比度和亮度之前，按住灰色区域内要分配的键，等 LCD 显示 `ASSIGN`。继续按住该键并转动编码器选择功能，松手完成该键的分配。依次设置其他键后，按编码器继续后面的亮度设置和保存。`MASTER`、`SELECT`、`MUTE`、`SOLO` 和通道 `REC` 保持固定功能。

![MC User 模式下可分配按键的灰色区域](Assets/mc-user-assignable-buttons.png)

| 功能组 | 设备可选项 |
| --- | --- |
| 编码器分配 | `Off`、`TRACK`、`SEND`、`PAN`、`PLUG-IN`、`EQ`、`INSTR` |
| 主控 | `BANK <`、`BANK >`、`CHAN <`、`CHAN >`、`FLIP`、`GLOBAL`、`NAM/VAL`、`SMPTE/B` |
| 功能键 | `F1`–`F8` |
| 视图 | `MIDITRK`、`INPUTS`、`AUDIOTR`、`AUDIOIN`、`AUX`、`BUSSES`、`OUTPUT`、`USER` |
| 修饰键 | `SHIFT`、`OPTION`、`CTRL`、`ALT` |
| 自动化 | `READOFF`、`WRITE`、`TRIM`、`TOUCH`、`LATCH`、`GROUP` |
| 常用操作 | `SAVE`、`UNDO`、`CANCEL`、`ENTER` |
| 走带选项 | `MARKER`、`NUDGE`、`CYCLE`、`DROP`、`REPLACE`、`CLICK`、`SOLO` |
| 走带控制 | `REWIND`、`FFWD`、`STOP`、`PLAY`、`RECORD` |
| 光标 | `UP`、`DOWN`、`LEFT`、`RIGHT`、`ZOOM` |
| 其他 | `SCRUB`、`FOOT 1`、`FOOT 2`、`[ FDR < ]`、`[ FDR > ]` |

## 4. 面板贴纸

[原厂贴纸 PDF](https://cdn-media.empowertribe.com/43ba2f9e64d846e8b8ec02391b229fa3/X-TOUCH%20ONE%20OVERLAY%20TEMPLATE%20SHEETS.pdf) 包含 11 张模板。打印时请从官网下载整份 PDF。下表是 PDF 页码索引。

| PDF 页码 | 模板 | PDF 页码 | 模板 |
| --- | --- | --- | --- |
| 2 | LIVE | 8 | USER |
| 3 | CUBASE | 9 | HUI |
| 4 | LOGIC | 10 | PRO TOOLS |
| 5 | STUDIO ONE | 11 | MIDI/REL |
| 6 | REAPER | 12 | CC/REL |
| 7 | WAVEFORM | | |

![MIDI/REL 贴纸，标出 Note 和 CC 编号](Assets/overlay-midi-rel.png)

![CC/REL 贴纸，标出 CC 编号与推子触摸音符](Assets/overlay-cc-rel.png)

贴纸上的 Note 和 CC 编号见[按键地址表](../midi-protocol.md#按键地址)。

## 5. 技术规格

| 项目 | 规格 |
| --- | --- |
| 推子 | 1 根，100 mm，触摸感应，电动 |
| 编码器与灯环 | 1 个可按压的无限旋转编码器，13 段 LED 灯环 |
| 发光按钮 | 34 个 |
| 转轮 | 1 个 jog/shuttle 转轮 |
| 通道电平表 | 8 段 LED，含 SIG 与 CLIP |
| 通道标识 | 1 块彩色 LCD |
| 数码管 | 10 位七段计数栏，2 位七段分配栏 |
| 电脑连接 | USB 2.0 Type-B |
| USB 集线器 | Multi-TT USB 2.0，2 个 Type-A 口，5 V |
| 脚踏开关 | ¼ 英寸 TS |
| 外接电源 | 9 V DC，功耗 15 W |
| 尺寸（高 × 宽 × 深） | 65 × 196 × 233 mm |
| 重量 | 1.5 kg |

## 相关文档

- [MIDI 报文与控件地址](../midi-protocol.md)
- [Behringer 原厂资料与固件](../../vendor/README.md)
- [文档目录](../../README.md)
