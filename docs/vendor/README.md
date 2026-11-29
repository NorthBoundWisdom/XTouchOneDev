# Behringer 原厂资料

原厂 PDF 和[设备手册配图](../hardware/manual/Assets/)的版权归 Behringer（Music Tribe）所有，适用原厂版权条款。仓库的 MIT 许可适用于自有内容。中文正文见[设备手册](../hardware/manual/README.md)和 [MIDI 报文与控件地址](../hardware/midi-protocol.md)。

| 资料 | Markdown 与官方来源 | 官方 PDF 的 SHA-256 |
| --- | --- | --- |
| Quick Start Guide（38 页） | [官网下载](https://cdn-media.empowertribe.com/3df8446fdc7e4fe6a4d225f44fc6d9b1/QSG_BE_0808-AAG_X-TOUCH%20ONE_WW.pdf) · [接线，第 8 页](https://cdn-media.empowertribe.com/3df8446fdc7e4fe6a4d225f44fc6d9b1/QSG_BE_0808-AAG_X-TOUCH%20ONE_WW.pdf#page=8) · [中文设置，第 31 页](https://cdn-media.empowertribe.com/3df8446fdc7e4fe6a4d225f44fc6d9b1/QSG_BE_0808-AAG_X-TOUCH%20ONE_WW.pdf#page=31) · [模式和协议，第 32 页](https://cdn-media.empowertribe.com/3df8446fdc7e4fe6a4d225f44fc6d9b1/QSG_BE_0808-AAG_X-TOUCH%20ONE_WW.pdf#page=32) · [规格，第 34 页](https://cdn-media.empowertribe.com/3df8446fdc7e4fe6a4d225f44fc6d9b1/QSG_BE_0808-AAG_X-TOUCH%20ONE_WW.pdf#page=34) | `d49a0b7dfa4d854a7c99b5b41342014230fb537f55f775b0f5cca537c33ccbf8` |
| MIDI Mode Implementation（1 页） | [MIDI 报文与控件地址](../hardware/midi-protocol.md) · [官网下载](https://cdn-media.empowertribe.com/efc4402433c646579eea4d4811077c5c/Document_BE_X-TOUCH-ONE-MIDI-Mode-Implementation.pdf) | `f7d7bbac992f686454e42058bcc25e1568d7ccb539825dfe1a0fce34674bdf0b` |
| Overlay Template Sheets（12 页） | [模板页码与 MIDI 贴纸配图](../hardware/manual/README.md#4-面板贴纸) · [下载打印版](https://cdn-media.empowertribe.com/43ba2f9e64d846e8b8ec02391b229fa3/X-TOUCH%20ONE%20OVERLAY%20TEMPLATE%20SHEETS.pdf) | `84d6e7a166b5103932ea7298a034e8b3cfac9e52ee9bf590d37c125b8527b887` |

## 固件

开机时可查看设备当前固件版本。[Behringer X-TOUCH ONE 产品页](https://behringer.com/en/products/0808-AAG)的下载区提供固件 v1.11.0 和历史版本 v1.10.0。

| 官方固件文件 | SHA-256 |
| --- | --- |
| `X-TOUCH-ONE_sysex_update_1.11-0-ga7df6fe1.syx` | `95c215aa570c4bb6b9e494ba06f97f136ce5ef490cb4e60a343cf3feebdd7674` |

本地保存的固件文件放在 `docs/vendor/firmware/`，该目录由 [`.gitignore`](../../.gitignore) 忽略。工作区规则禁止刷写固件。实机采样只记录设备开机显示的固件版本。

[返回文档目录](../README.md)
