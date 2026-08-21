<p align="center">
  <img src="docs/assets/app-icon.png" width="152" alt="RKDevelopTool 图标">
</p>

<h1 align="center">RKDevelopTool for macOS</h1>

<p align="center">
  原生 AppKit Rockchip 烧录界面 · Apple Silicon + Intel Universal App
</p>

> [!IMPORTANT]
> 本项目不是 Rockchip 官方产品，也不代表 Rockchip 的认可或背书。固件写入和 Flash 擦除可能造成不可恢复的数据丢失。

## 功能

- GUI 源码可编译为 arm64 + x86_64 Universal 程序；烧录功能需在本地构建时显式注入有权使用的 macOS `upgrade_tool`；
- 自动检测 Loader、MaskRom、MSC 设备；
- Rockchip `update.img` 整包升级（`UF`）及可选 `-noreset`；
- 导入 `parameter.txt` 动态生成分区地址表，按分区单独或批量写入镜像；
- 分区表方案可自定义名称并本地保存，不同芯片/板卡方案可直接切换；
- 下载 Loader、当前 eMMC 用户区全部擦除、解包固件；
- 读取分区、芯片、Flash、序列号和安全模式信息；
- 实时合并进程输出与厂商文件日志，展示阶段和百分比进度；
- 写入前重新扫描设备；没有设备或检测到多台设备时阻止危险操作；
- 参数以独立 argv 传给 `NSTask`，不经过 shell。

## 快速使用

1. 让开发板进入 Loader 或 MaskRom 模式，连接正确的 USB OTG 接口。
2. 打开 App，确认底部显示“发现一个 LOADER/MASKROM 设备”。
3. 进入“升级固件”，选择 Rockchip 整包 `update.img`。
4. 等待只读 `SFI` 预检完成，核对固件芯片与目标板一致。
5. 点击“升级”，保持供电和 USB 连接，直到界面明确显示成功。

完整步骤和故障排查请阅读[中文使用指南](docs/user-guide.md)。命令格式和解析细节见 [`upgrade_tool` 技术说明](docs/upgrade_tool.md)。

路径中含空格时无需手工加双引号。界面通过 `NSTask.arguments` 直接传递绝对路径；日志中的双引号只是可读性展示，不属于路径内容。

高级功能页的“全部擦除”仅适用于已运行 Loader、且当前存储已确认为 eMMC 的设备，操作时不需选择镜像或 Loader 文件。MaskRom 设备须先下载匹配的 Loader。该操作只擦除当前 eMMC 的用户 LBA 区，不包含 boot0、boot1 和 RPMB，不是安全擦除，也不会自动写入固件。

## 源码构建

需要 macOS 13 或更高版本及 Xcode Command Line Tools：

```bash
make test
make source-build
lipo build/RKDevelopTool -archs
```

上述测试和编译不需要厂商二进制。公开仓库不包含、不下载也不分发 Rockchip SDK 的闭源 `upgrade_tool`。

## 构建本地可用 App

从你有权使用的 SDK 来源取得 macOS `upgrade_tool` 后，通过绝对路径显式注入：

```bash
make app UPGRADE_TOOL_PATH=/absolute/path/to/upgrade_tool
./scripts/verify.sh
open build/RKDevelopTool.app
```

`make app` 不会从仓库、`PATH` 或 Downloads 自动发现工具，缺少 `UPGRADE_TOOL_PATH` 时会给出明确错误。生成的 App 仅在本地包含注入的工具：

```text
RKDevelopTool.app/Contents/
├── MacOS/RKDevelopTool
├── Resources/AppIcon.icns
├── Resources/config.ini
├── Resources/upgrade_tool
└── Info.plist
```

如你已获得必要的使用与内部分发授权，可在本地生成 DMG 和校验文件：

```bash
./scripts/package.sh
```

默认使用 ad-hoc 签名，适合本地验证。`dist/` 是已忽略目录；公开仓库和公开 CI 不分发该 App 或 DMG。

## 测试与流水线

`make test` 覆盖命令解析、设备列表、固件信息、流式输出、进度、取消、厂商日志会话归属和大输出回归。假工具只接受安全测试场景，自动化不会执行 `UF`、`EF`、`EL`、`DI` 或 `DB`。

GitHub Actions 在 push、pull request 和手动触发时自动：

1. 运行非破坏性测试；
2. 编译不含厂商工具的 arm64 + x86_64 Universal 可执行文件；
3. 确认公开 checkout 中没有厂商二进制或哈希清单。

公开流水线不构建可烧录 App、不生成或上传 DMG，也不创建 GitHub Release。

## 仓库结构

```text
Resources/   App 配置和图标
Vendor/      本地厂商工具注入说明（二进制已忽略）
docs/        使用指南、技术说明和图标源文件
scripts/     Bundle 验证与 DMG 打包
src/         AppKit GUI、命令封装和解析器
tests/       非破坏性回归测试与假工具
```

## 授权与第三方组件

本仓库只公开 GUI 源码和假工具测试。Rockchip SDK `upgrade_tool` 必须由构建者单独取得，不受本项目 GUI 源码许可证约束，也不得与其哈希清单一起提交到该公开仓库。详见 [Vendor/README.md](Vendor/README.md) 和 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

本仓库当前未指定 GUI 源码许可证；在仓库所有者选择并加入 `LICENSE` 前，请勿推定获得复制、修改或再分发源码的许可。
