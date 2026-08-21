# upgrade_tool 命令映射（v2.25 兼容）

GUI 只调用本地构建时注入的 `Contents/Resources/upgrade_tool`。公开仓库不包含该二进制或哈希清单；构建者必须显式传入 `UPGRADE_TOOL_PATH`，不会从当前目录、`PATH` 或 Downloads 自动发现工具。下列映射按已测试的 v2.25 行为编写，其他版本需由构建者验证兼容性。

| GUI 操作 | 命令 |
|---|---|
| 检测设备 | `LD` |
| 切换设备 | `SD` |
| 读取固件信息 | `SFI <Firmware>` |
| 升级整包固件 | `UF <Firmware> [-noreset]` |
| 写入分区镜像 | `DI <-p|-b|-k|-s|-r|-m|-u|-t|-re> <Image>` |
| 下载 Boot | `DB <Loader>` |
| 全部擦除当前 eMMC 用户区 | 两次 `RFI`，随后 `EL 0 <raw sectors>` |
| 解包固件 | `EXF <Input> <OutputDir>` |
| 分区列表 | `PL` |
| 测试设备 | `TD` |
| 读取芯片 / Flash | `RCI` / `RID` / `RFI` |
| 读取序列号 | `RSN` |
| 读取能力 / 安全模式 | `RCB` / `RSM` |
| 复位 / 切换存储 / USB3 | `RD` / `SSD` / `SU3` |

`DI -b` 表示写入 **boot 分区**，不表示 Loader。Loader 文件应使用 `DB <Loader>` 或 `UL <Loader>`。`DI` 只在设备处于 Loader 模式时开放；MaskRom 设备需先下载匹配的 Loader。

## eMMC 用户区全部擦除

高级功能页的“全部擦除”不选择 `update.img` 或 Loader 文件。操作前必须只连接一台设备，设备已运行 Loader（Loader/USBPlug 状态），且当前存储能够明确识别为 eMMC。裸 MaskRom 设备须先使用“下载 Loader”将匹配的 Loader 运行到 RAM，等待设备重新枚举后再擦除。

GUI 连续执行两次 `RFI`，从 `Flash Size: <MB>MB,value=0x<sectors>` 取得设备报告的精确 raw 扇区数。`RID`、`RFI` 和最终的 `EL` 都使用 `LD` 原样返回的十六进制 `LocationID` 通过全局 `-s <LocationID>` 选择器绑定。只有两次读取的 raw 值一致、容量字段相符，且擦除目标仍是同一台设备时，才执行：

```text
upgrade_tool -s <LocationID> EL 0 <raw sectors>
```

raw 数值表示 512 字节 LBA 的数量。该命令擦除的是当前 eMMC 用户区，不包含 eMMC boot0、boot1 和 RPMB 硬件区域；它不是针对数据恢复的安全擦除。擦除完成后 GUI 不会自动执行 `UF`，如需重新烧录，应回到“升级固件”页手动选择并写入 `update.img`。

## 输出解析

- `LD` 即使没有设备也可能返回退出码 0，因此以 `List of rockusb connected(N)` 和设备行内容为准。
- 设备行按 `DevNo / Vid / Pid / LocationID / Mode / SerialNo` 的键值解析，不依赖固定空格。
- v2.25 常见固件信息字段包括 `Chip Tag`、`Version`、`Loader ver`、`Support Type`、`FW Ver`、`Chip Info`。
- 进度常用 `ESC[1A`、`ESC[2K` 重绘 `Phase... (N%)`，GUI 会去除 ANSI 控制序列并更新进度条。
- v2.25 在非 TTY pipe 中可能块缓冲 stdout。GUI 设置 `stdout_buffer_off=1`，同时按字节流读取 pipe，并实时跟随 `~/upgrade_tool/log/LogYYYY-MM-DD.txt`。
- 只有当厂商日志中的 `Command Line:` 与本次可执行文件及 argv 精确一致时，后续行才参与结果判定。期间出现另一个会话标记时会立即降级为仅显示，避免多开 App 或终端命令污染结果。
- 最终结果同时检查退出码、取消状态和明确失败文本。成功标记按命令隔离：`UF` 只接受 `Upgrade firmware ok.`，普通 `DI` 只接受 `Download image ok.`，`DI -p` 只接受 `Download parameter ok.`。
- `EL` 必须返回明确的 `Erase LBA ok.` 才判定全部擦除成功。

## 资料

- Rockchip 开源工具：<https://github.com/rockchip-linux/rkdeveloptool>
- Rockchip upgrade_tool 说明：<https://opensource.rock-chips.com/wiki_Upgradetool>
