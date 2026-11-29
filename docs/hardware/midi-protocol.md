# X-TOUCH ONE MIDI 报文与控件地址

适用于 `Midi`、`MidiRel`、`CChg` 和 `CChgRel`。切换步骤与模式对照见[设备手册](manual/README.md#3-工作模式和-daw-配置)。

## 按键地址

以下地址为十进制。Note 模式下按键使用对应的音符编号，CC 模式下使用同一编号作为控制器地址。物理发光按钮 34 个，编码器按压是第 35 个可寻址按键动作。

| 地址 | 控件 | 地址 | 控件 | 地址 | 控件 |
| --- | --- | --- | --- | --- | --- |
| 0 | 编码器按压 | 12 | F6 | 24 | 走带 RECORD |
| 1 | BPM/TIME | 13 | MARKER | 25 | FADER BANK 左 |
| 2 | MASTER | 14 | NUDGE | 26 | FADER BANK 右 |
| 3 | SELECT | 15 | CYCLE | 27 | CHANNEL 左 |
| 4 | MUTE | 16 | DROP | 28 | CHANNEL 右 |
| 5 | 通道 SOLO | 17 | REPLACE | 29 | SCRUB |
| 6 | 通道 REC | 18 | CLICK | 30 | 方向键上 |
| 7 | F1 | 19 | 走带 SOLO | 31 | 方向键左 |
| 8 | F2 | 20 | REW | 32 | 中央键 ZOOM |
| 9 | F3 | 21 | FWD | 33 | 方向键右 |
| 10 | F4 | 22 | STOP | 34 | 方向键下 |
| 11 | F5 | 23 | PLAY | | |

## MIDI 报文

表中的地址和值是十进制。SysEx 和字节示例用十六进制。

### 设备发给主机

| 动作 | 报文 | 值 |
| --- | --- | --- |
| 按键或编码器按压，Note 模式 | Note On 0–34 | 按下 `127`，释放 `0`（仍是 Note On） |
| 按键或编码器按压，CC 模式 | CC 0–34 | 按下 `127`，释放 `0` |
| 推子移动 | CC 70 | `0`–`127` |
| 推子触摸 | Note On 110 | 触摸 `127`，松手 `0`，四种模式一致 |
| 编码器转动，绝对模式 | CC 80 | `0`–`127` |
| 编码器转动，相对模式 | CC 80 | 增 `65`，减 `1` |
| Jog 转轮 | CC 88 | 顺时针 `65`，逆时针 `1` |
| 脚踏开关 | CC 64 | 按下 `127`，释放 `0` |

通道 1 示例。Note 模式按下 PLAY 为 `90 17 7F`，释放为 `90 17 00`。CC 模式按下 PLAY 为 `B0 17 7F`。相对编码器增一步为 `B0 50 41`，减一步为 `B0 50 01`。状态字节的低四位是 MIDI 通道号减一。

### 主机发给设备

| 目标 | 报文 | 值或作用 |
| --- | --- | --- |
| 按钮灯（Note 模式） | Note On 0–34 | `0`–`63` 熄灭，`64` 闪烁，`65`–`127` 点亮 |
| 按钮灯（CC 模式） | CC 0–34 | `0`–`63` 熄灭，`64` 闪烁，`65`–`127` 点亮 |
| 编码器灯环 | CC 80 | `0`–`127`，从左向右指示 |
| 通道电平表 | CC 90 | `0`–`127`，从底部 SIG 向顶部 CLIP 指示 |
| 推子目标位置 | CC 70 | `0`–`127`，设备收到后会驱动电动推子 |
| LCD | SysEx `4C` | 背光色、两行各 7 个字符、逐行反相 |
| 数码管 | SysEx `37` | 12 位段码与两个小数点掩码 |

#### LCD SysEx

```text
F0 00 20 32 41 4C 00 cc c1 ... c14 F7
```

- 整条消息 23 字节。`41` 为原厂资料给出的设备 ID，`4C` 后跟固定字节 `00`。
- `cc` 的 bit 0–2 选择背光，依次为 `0` 黑、`1` 红、`2` 绿、`3` 黄、`4` 蓝、`5` 品红、`6` 青、`7` 白。
- `cc` 的 bit 4（`0x10`）反相上行，bit 5（`0x20`）反相下行。
- `c1`–`c7` 是上行 ASCII 字符，`c8`–`c14` 是下行 ASCII 字符。仓库适配器接受每行最多 7 个可打印 ASCII 字符，并用空格补足。

#### 数码管 SysEx

```text
F0 00 20 32 41 37 s1 ... s12 d1 d2 F7
```

- 整条消息 21 字节。每个 `s` 字节的 bit 0–6 分别控制段 `a`–`g`。
- `d1` 的 bit 0–6 控制第 1–7 位的小数点。`d2` 的 bit 0–4 控制第 8–12 位的小数点。
- 本仓库面板和适配器按前 2 位分配栏、后 10 位计数栏排布。段码 `3F` 显示 `0`，`06` 显示 `1`，`00` 为空位。

## XTouchOneDev 接入

- 设备上先选择上述四种通用 MIDI 模式之一，应用中的模式和 MIDI 通道要与设备发送的报文一致。应用的配置用于解码和编码，设备模式在实体面板上切换。
- 按键地址对应 [`XTouchOnePanelLayout`](../../Sources/XTouchOnePanel/PanelLayout.swift)，模式和 MIDI 控件地址见 [`MIDIProfile.swift`](../../Sources/XTouchOneAdapter/MIDIProfile.swift)，显示编码见 [`DisplayMIDI.swift`](../../Sources/XTouchOneAdapter/DisplayMIDI.swift)。
- 实体连接默认仅监听。服务端实体显示反馈支持按钮灯、灯环和电平表。实体电机召回由 GUI 的本地确认流程管理。[项目 README](../../README.md) 记载了输出权限和实机覆盖情况。

## 依据

- 按键编号对应 MIDI/REL 和 CC/REL 贴纸。[贴纸 PDF 第 11 页](https://cdn-media.empowertribe.com/43ba2f9e64d846e8b8ec02391b229fa3/X-TOUCH%20ONE%20OVERLAY%20TEMPLATE%20SHEETS.pdf#page=11) · [第 12 页](https://cdn-media.empowertribe.com/43ba2f9e64d846e8b8ec02391b229fa3/X-TOUCH%20ONE%20OVERLAY%20TEMPLATE%20SHEETS.pdf#page=12)
- 报文字段与取值来自原厂 MIDI 实现和快速入门指南的模式说明。[MIDI Mode Implementation](https://cdn-media.empowertribe.com/efc4402433c646579eea4d4811077c5c/Document_BE_X-TOUCH-ONE-MIDI-Mode-Implementation.pdf) · [Quick Start Guide 第 32 页](https://cdn-media.empowertribe.com/3df8446fdc7e4fe6a4d225f44fc6d9b1/QSG_BE_0808-AAG_X-TOUCH%20ONE_WW.pdf#page=32)
- [文档目录](../README.md)
