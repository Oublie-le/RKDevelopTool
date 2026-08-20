# 参与开发

## 环境

- macOS 13 或更高版本
- Xcode Command Line Tools

项目使用系统 Cocoa 框架，源码编译和自动化测试无第三方构建依赖。公开仓库不包含 Rockchip SDK 的闭源 `upgrade_tool`。

## 源码检查

提交代码前请运行：

```bash
make test
make source-build
lipo build/RKDevelopTool -verify_arch arm64 x86_64
```

`make test` 使用仓库内的假工具运行解析器、子进程、取消、大输出和日志跟随器回归测试。它不需要厂商工具，也不会执行 `UF`、`DI`、`DB` 或 `EF` 等真机写入命令。

## 构建本地 App

如果你已从有权使用的 SDK 来源取得 macOS `upgrade_tool`，通过绝对路径显式注入：

```bash
make app UPGRADE_TOOL_PATH=/absolute/path/to/upgrade_tool
./scripts/verify.sh
```

`make app` 不会从 `PATH`、Downloads 或 `Vendor/` 自动发现工具；没有传入 `UPGRADE_TOOL_PATH` 时会立即报错。如需检查私有工具的版本与设备枚举，可显式运行非破坏性目标：

```bash
make test-vendor UPGRADE_TOOL_PATH=/absolute/path/to/upgrade_tool
```

本地内部分发可以继续执行：

```bash
./scripts/package.sh
```

输出位于 `dist/`，包含 DMG 及 SHA-256 校验文件。这些都是已忽略的本地产物，不得提交到公开仓库或由公开 CI 发布。

## 修改原则

- 调用 `upgrade_tool` 时传递独立 argv，不要通过 shell 拼接命令。
- 新增写入操作必须经过设备数量、VID、设备模式和路径预检。
- 命令成功判定应使用该命令的明确终态标记，不得用通用的 `Success` 文本代替。
- 厂商日志只有在 `Command Line:` 与本次可执行文件及 argv 精确匹配后，才能参与成败判定。
- 新功能需要配套非破坏性自动化测试；CI 不允许对真机写入。
- 不得提交 `upgrade_tool`、它的哈希清单、Rockchip SDK 包、固件、Loader 或签名密钥。

## Pull Request

PR 中请说明：

1. 修改的用户场景与风险。
2. 已执行的测试，以及是否涉及真机。
3. GUI 修改的前后对比截图。

## CI 边界

GitHub Actions 只运行源码测试并编译 arm64 + x86_64 Universal 可执行文件。公开流水线不注入厂商工具、不构建可烧录 App、不生成或上传 DMG，也不创建 Release。
