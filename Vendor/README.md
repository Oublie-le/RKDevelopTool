# Local vendor tool

This public source repository does not contain or distribute Rockchip's proprietary `upgrade_tool` executable or a checksum for it.

Obtain a macOS build from an SDK source that you are authorized to use, keep it outside version control, and inject it explicitly when building the application:

```bash
chmod +x /absolute/path/to/upgrade_tool
make app UPGRADE_TOOL_PATH=/absolute/path/to/upgrade_tool
```

You may keep a private local copy at `Vendor/upgrade_tool`, because that path is ignored, but the build still requires an explicit argument:

```bash
make app UPGRADE_TOOL_PATH="$PWD/Vendor/upgrade_tool"
```

For a Universal application, the supplied executable should contain both `arm64` and `x86_64` slices. Check it before packaging:

```bash
lipo /absolute/path/to/upgrade_tool -archs
```

The provider's license and redistribution terms apply independently from this GUI source code. Do not add the executable, its checksum, SDK packages, firmware, loaders, signing credentials, or generated application/DMG files to the repository.
