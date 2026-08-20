# Third-party notices

## Rockchip `upgrade_tool`

Rockchip's prebuilt SDK `upgrade_tool` is supplied separately from this GUI source code. This public repository does not contain the executable or a checksum for it. A builder who is authorized to use a macOS copy may inject it explicitly with `UPGRADE_TOOL_PATH`; the resulting local application embeds that supplied copy so the GUI can perform device operations.

The executable is **not** covered by a license for the GUI source code in this repository. Its use and redistribution remain subject to the terms supplied by Rockchip, the SDK provider, or the organization that provided the binary. The public CI intentionally does not obtain, package, hash, upload, or release that executable. Anyone distributing a locally assembled application must independently confirm that they have the necessary rights.

The open-source [`rockchip-linux/rkdeveloptool`](https://github.com/rockchip-linux/rkdeveloptool) project is a different command-line tool, and its GPL-2.0 license does not grant redistribution rights for the prebuilt SDK `upgrade_tool` executable.

## Application artwork

`docs/assets/app-icon.png` and the generated `Resources/AppIcon.icns` use artwork provided by the repository owner. The artwork is not automatically covered by any future source-code license unless that license explicitly says so.
