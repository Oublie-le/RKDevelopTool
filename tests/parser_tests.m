#import <Foundation/Foundation.h>
#import "../src/RKToolCore.h"

static void Check(BOOL condition, NSString *message) {
    if (!condition) {
        fprintf(stderr, "FAIL: %s\n", message.UTF8String);
        exit(1);
    }
}

static NSDictionary<NSString *, id> *PartitionNamed(NSArray<NSDictionary<NSString *, id> *> *partitions,
                                                      NSString *name) {
    for (NSDictionary<NSString *, id> *partition in partitions) {
        if ([partition[@"name"] isEqualToString:name]) return partition;
    }
    return nil;
}

static void AppendLE16(NSMutableData *data, uint16_t value) {
    unsigned char bytes[] = {(unsigned char)value, (unsigned char)(value >> 8)};
    [data appendBytes:bytes length:sizeof(bytes)];
}

static void AppendLE32(NSMutableData *data, uint32_t value) {
    unsigned char bytes[] = {
        (unsigned char)value,
        (unsigned char)(value >> 8),
        (unsigned char)(value >> 16),
        (unsigned char)(value >> 24)
    };
    [data appendBytes:bytes length:sizeof(bytes)];
}

static void ReplaceLE16(NSMutableData *data, NSUInteger offset, uint16_t value) {
    unsigned char bytes[] = {(unsigned char)value, (unsigned char)(value >> 8)};
    [data replaceBytesInRange:NSMakeRange(offset, sizeof(bytes)) withBytes:bytes];
}

static void ReplaceLE32(NSMutableData *data, NSUInteger offset, uint32_t value) {
    unsigned char bytes[] = {
        (unsigned char)value,
        (unsigned char)(value >> 8),
        (unsigned char)(value >> 16),
        (unsigned char)(value >> 24)
    };
    [data replaceBytesInRange:NSMakeRange(offset, sizeof(bytes)) withBytes:bytes];
}

static void AppendSparseChunkHeader(NSMutableData *data, uint16_t type, uint32_t blocks, uint32_t totalSize) {
    AppendLE16(data, type);
    AppendLE16(data, 0);
    AppendLE32(data, blocks);
    AppendLE32(data, totalSize);
}

static NSMutableData *ValidSparseImage(void) {
    const uint32_t blockSize = 4096;
    NSMutableData *data = [NSMutableData data];
    AppendLE32(data, 0xed26ff3aU);
    AppendLE16(data, 1);
    AppendLE16(data, 0);
    AppendLE16(data, 28);
    AppendLE16(data, 12);
    AppendLE32(data, blockSize);
    AppendLE32(data, 9); // 2 RAW + 3 FILL + 4 DONT_CARE
    AppendLE32(data, 4);
    AppendLE32(data, 0);

    AppendSparseChunkHeader(data, 0xcac1, 2, 12 + 2 * blockSize);
    [data increaseLengthBy:2 * blockSize];
    AppendSparseChunkHeader(data, 0xcac2, 3, 16);
    AppendLE32(data, 0xa5a5a5a5U);
    AppendSparseChunkHeader(data, 0xcac3, 4, 12);
    AppendSparseChunkHeader(data, 0xcac4, 0, 16);
    AppendLE32(data, 0x12345678U);
    return data;
}

static NSURL *WriteTemporaryImage(NSData *data) {
    NSString *name = [NSString stringWithFormat:@"rkdeveloptool-%@.img", NSUUID.UUID.UUIDString];
    NSURL *url = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:name]];
    NSError *writeError = nil;
    Check([data writeToURL:url options:NSDataWritingAtomic error:&writeError],
          [NSString stringWithFormat:@"写入临时镜像：%@", writeError.localizedDescription ?: @""]);
    return url;
}

static void RemoveTemporaryImage(NSURL *url) {
    NSError *removeError = nil;
    Check([[NSFileManager defaultManager] removeItemAtURL:url error:&removeError],
          [NSString stringWithFormat:@"清理临时镜像：%@", removeError.localizedDescription ?: @""]);
}

int main(void) {
    @autoreleasepool {
        Check([RKStripANSI(@"\x1b[30;41mNo device\x1b[37;40m") isEqualToString:@"No device"], @"ANSI 清理");
        Check(fabs(RKProgressFromText(@"Download Image... (73%)").doubleValue - 73) < 0.01, @"括号进度");
        Check(fabs(RKProgressFromText(@"Write file... 12.5%").doubleValue - 12.5) < 0.01, @"小数进度");
        Check(RKProgressFromText(@"No progress") == nil, @"无进度");

        NSString *ld = @"List of rockusb connected(2)\nDevNo=1\tVid=0x2207,Pid=0x330c,LocationID=101\tMode=Maskrom\tSerialNo=ABC\nDevNo=2 Vid=0x2207,Pid=0x350a,LocationID=202 Mode=Loader";
        NSArray *devices = RKParseDevices(ld);
        Check(devices.count == 2, @"两台设备解析");
        Check([devices[0][@"mode"] isEqualToString:@"Maskrom"], @"Maskrom 模式");
        Check([devices[1][@"location"] isEqualToString:@"202"], @"LocationID 解析");
        Check(RKParseDevices(@"List of rockusb connected(0)").count == 0, @"无设备解析");

        NSDictionary *fields = RKParseFirmwareFields(@"Support Type:RK3588\nFW Ver:12.0.00\nLoader ver:1.0b\nChip Info:RK3588");
        Check([fields[@"firmware"] isEqualToString:@"12.0.00"], @"FW Ver 解析");
        Check([fields[@"loader"] isEqualToString:@"1.0b"], @"Loader ver 解析");
        Check([fields[@"chip"] isEqualToString:@"RK3588"], @"Chip Info 解析");
        NSDictionary *sfi = RKParseFirmwareFields(@"Chip Tag:3576\tVersion:e.0.00\tBuild Time:2026-08-20\nLoader ver:1.100\tLoader Time:2026-08-20");
        Check([sfi[@"firmware"] isEqualToString:@"e.0.00"], @"SFI Version 解析");
        Check([sfi[@"loader"] isEqualToString:@"1.100"], @"SFI Loader 解析");
        Check([sfi[@"chip"] isEqualToString:@"3576"], @"SFI Chip Tag 解析");

        Check(RKIsValidLocationID(@"1433"), @"LocationID 保留无 0x 的十六进制文本");
        Check(RKIsValidLocationID(@"00aB12"), @"LocationID 允许大小写十六进制");
        Check(!RKIsValidLocationID(@"0x1433"), @"LocationID 拒绝 0x 前缀");
        Check(!RKIsValidLocationID(@"123456789"), @"LocationID 拒绝超过 uint32");
        Check(!RKIsValidLocationID(@"14-33"), @"LocationID 拒绝分隔符");
        Check([RKCommandNameFromArguments(@[@"EL", @"0", @"0x2000"]) isEqualToString:@"EL"], @"普通参数提取命令");
        Check([RKCommandNameFromArguments(@[@"-s", @"14aF", @"EL", @"0", @"0x2000"]) isEqualToString:@"EL"], @"跳过 -s LocationID 提取命令");
        Check(RKCommandNameFromArguments(@[@"-s", @"bad-location", @"EL"]).length == 0, @"拒绝非法 -s LocationID");
        Check(RKCommandNameFromArguments(@[@"-s", @"1433"]).length == 0, @"拒绝缺失命令的 -s");

        NSDictionary *smallFlash = RKParseFlashInfo(@"Flash Size: 4MB,value=0x2000");
        Check([smallFlash[@"sectors"] unsignedLongLongValue] == 0x2000ULL, @"RFI 0x2000 扇区数");
        Check([smallFlash[@"bytes"] unsignedLongLongValue] == 4ULL * 1024ULL * 1024ULL, @"0x2000 扇区等于 4 MiB");
        NSDictionary *largeFlash = RKParseFlashInfo(@"Manufacturer: SAMSUNG, value=0x15\nFlash Size: 119448MB,value=0x0E94C000");
        Check([largeFlash[@"sectors"] unsignedLongLongValue] == 0x0E94C000ULL, @"RFI 精确 raw 扇区数");
        Check([largeFlash[@"sizeMB"] unsignedLongLongValue] == 119448ULL, @"RFI MB 显示值");
        Check([largeFlash[@"manufacturer"] isEqualToString:@"SAMSUNG"], @"RFI Manufacturer");
        Check(RKParseFlashInfo(@"Flash Size: 119448MB") == nil, @"RFI 拒绝缺失 raw value");
        Check(RKParseFlashInfo(@"Flash Size: 0MB,value=0x0") == nil, @"RFI 拒绝零扇区");
        Check(RKParseFlashInfo(@"Flash Size: 2097152MB,value=0x100000000") == nil, @"RFI 拒绝 uint32 溢出");
        Check(RKParseFlashInfo(@"Flash Size: 2097151MB,value=0xffffffff") == nil, @"RFI 拒绝厂商未公开的全容量哨兵值");
        Check(RKParseFlashInfo(@"Flash Size: 5MB,value=0x2000") == nil, @"RFI 拒绝 MB 与 raw 扇区数不一致");
        Check(RKParseFlashInfo(@"Flash Size: brokenMB,value=0x2000") == nil, @"RFI 拒绝错误文本");
        Check(RKOutputIndicatesEMMC(@"Flash ID: 45 4D 4D 43"), @"RID EMMC ASCII ID");
        Check(RKOutputIndicatesEMMC(@"Flash Type: eMMC"), @"RFI EMMC 文本");
        Check(!RKOutputIndicatesEMMC(@"Flash ID: EF 40 18 00\nFlash Type: SPI NOR"), @"SPI NOR 不误判为 eMMC");

        NSMutableArray<NSString *> *syntheticEntries = [NSMutableArray array];
        for (NSUInteger index = 0; index < 28; index++) {
            [syntheticEntries addObject:[NSString stringWithFormat:@"0x00000020@0x%08lx(part_%02lu)",
                                         (unsigned long)(0x100 + index * 0x20), (unsigned long)index]];
        }
        [syntheticEntries addObject:@"-@0x00000480(userdata:grow)"];
        NSString *synthetic29Parameter = [NSString stringWithFormat:
            @"FIRMWARE_VER: test\r\nTYPE: GPT\r\nCMDLINE:mtdparts=rk29xxnand:%@\r\n",
            [syntheticEntries componentsJoinedByString:@","]];
        NSString *parameterError = @"stale";
        NSArray<NSDictionary<NSString *, id> *> *synthetic29Partitions =
            RKParseParameterPartitionsWithError(synthetic29Parameter, &parameterError);
        Check(synthetic29Partitions.count == 29 && parameterError == nil,
              @"29 分区 parameter 与 CRLF 完整解析");
        Check([synthetic29Partitions.lastObject[@"grow"] boolValue], @"29 分区表末尾 grow");

        // Synthetic RK3588-style A/B layout. The names and grow syntax mirror
        // normal Rockchip parameters, while the compact addresses are test-only.
        NSString *abParameter =
            @"FIRMWARE_VER: 14.0\nTYPE: GPT\n"
             "CMDLINE:mtdparts=rk29xxnand:"
             "0x00000020@0x00000020(security),"
             "0x000000a0@0x00000040(uboot_a),"
             "0x000000a0@0x000000e0(uboot_b),"
             "0x000001e0@0x00000180(vendor_boot_a),"
             "0x000001e0@0x00000360(vendor_boot_b),"
             "0x00000200@0x00000540(boot_a),"
             "0x00000200@0x00000740(boot_b),"
             "0x00001000@0x00000940(super),"
             "-@0x00001940(userdata:grow)";
        NSArray<NSDictionary<NSString *, id> *> *abPartitions = RKParseParameterPartitions(abParameter);
        Check(abPartitions.count == 9, @"A/B parameter 代表表完整解析");
        NSDictionary *vendorBootA = PartitionNamed(abPartitions, @"vendor_boot_a");
        Check([vendorBootA[@"start"] unsignedLongLongValue] == 0x00000180ULL &&
              [vendorBootA[@"size"] unsignedLongLongValue] == 0x000001e0ULL, @"vendor_boot_a 地址与大小");
        Check([PartitionNamed(abPartitions, @"boot_a")[@"start"] unsignedLongLongValue] == 0x00000540ULL,
              @"boot_a 地址");
        Check([PartitionNamed(abPartitions, @"boot_b")[@"start"] unsignedLongLongValue] == 0x00000740ULL,
              @"boot_b 地址");
        NSDictionary *superPartition = PartitionNamed(abPartitions, @"super");
        Check([superPartition[@"start"] unsignedLongLongValue] == 0x00000940ULL &&
              [superPartition[@"size"] unsignedLongLongValue] == 0x00001000ULL, @"super 地址与大小");
        NSDictionary *userdata = abPartitions.lastObject;
        Check([userdata[@"name"] isEqualToString:@"userdata"] && [userdata[@"grow"] boolValue] &&
              [userdata[@"size"] unsignedLongLongValue] == 0 &&
              [userdata[@"start"] unsignedLongLongValue] == 0x00001940ULL, @"userdata grow 分区");
        Check([RKFormatPartitionLBA(superPartition[@"start"]) isEqualToString:@"0x00000940"], @"LBA 显示格式");
        Check([RKFormatPartitionSize(userdata) isEqualToString:@"-"], @"grow 大小显示");

        NSString *decimalParameter = @"CMDLINE: quiet mtdparts=rk29xxnand:16@0(boot:bootable),32@16(vendor),-@48(userdata:grow)";
        NSArray<NSDictionary<NSString *, id> *> *decimalPartitions = RKParseParameterPartitions(decimalParameter);
        Check(decimalPartitions.count == 3, @"parameter 十进制与 flags 解析");
        Check([decimalPartitions[1][@"start"] unsignedLongLongValue] == 16 &&
              [decimalPartitions[1][@"size"] unsignedLongLongValue] == 32, @"parameter 十进制数值");
        Check([decimalPartitions[0][@"name"] isEqualToString:@"boot"], @"parameter 去除 bootable flag");

        NSString *parameterWithKernelArguments =
            @"CMDLINE: console=ttyFIQ0,1500000n8 rootwait "
             "mtdparts=rk29xxnand:16@0(boot:bootable),32@16(vendor),-@48(userdata:grow) "
             "androidboot.slot_suffix=_a storagemedia=emmc rw";
        parameterError = @"stale";
        NSArray *partitionsWithKernelArguments =
            RKParseParameterPartitionsWithError(parameterWithKernelArguments, &parameterError);
        Check(partitionsWithKernelArguments.count == 3 && parameterError == nil,
              @"mtdparts 前后允许其他内核参数");
        Check(RKPartitionLayoutsEqual(decimalPartitions, partitionsWithKernelArguments),
              @"尾随内核参数不改变分区布局");

        parameterError = nil;
        NSString *duplicateMtdparts =
            @"CMDLINE:mtdparts=rk29xxnand:16@0(private_marker) "
             "mtdparts=rk29xxnand:16@0(other)";
        Check(RKParseParameterPartitionsWithError(duplicateMtdparts, &parameterError) == nil &&
              [parameterError rangeOfString:@"多个 mtdparts"].location != NSNotFound &&
              [parameterError rangeOfString:@"private_marker"].location == NSNotFound,
              @"parameter 拒绝重复 mtdparts 且错误原因不回显内容");

        parameterError = nil;
        Check(RKParseParameterPartitionsWithError(
                  @"CMDLINE:mtdparts=rk29xxnand:16@0(private_marker)not-separated", &parameterError) == nil &&
              parameterError.length > 0 &&
              [parameterError rangeOfString:@"private_marker"].location == NSNotFound,
              @"parameter 拒绝未分隔的坏尾部且错误原因脱敏");
        Check(RKParseParameterPartitions(
                  @"CMDLINE:mtdparts=rk29xxnand:16@0(boot),") == nil,
              @"parameter 拒绝尾随逗号和缺失条目");
        parameterError = nil;
        Check(RKParseParameterPartitionsWithError(
                  @"CMDLINE:mtdparts=rk29xxnand:16@0(boot) =broken", &parameterError) == nil &&
              parameterError.length > 0,
              @"parameter 拒绝非法内核参数尾部");

        Check(RKParseParameterPartitions(@"TYPE: GPT") == nil, @"parameter 拒绝缺失 mtdparts");
        Check(RKParseParameterPartitions(@"CMDLINE:mtdparts=rk29xxnand:xyz@0(boot)") == nil, @"parameter 拒绝非法数值");
        Check(RKParseParameterPartitions(@"CMDLINE:mtdparts=rk29xxnand:0@0(boot)") == nil, @"parameter 拒绝零大小");
        Check(RKParseParameterPartitions(@"CMDLINE:mtdparts=rk29xxnand:16@0(boot),16@16(BOOT)") == nil,
              @"parameter 拒绝重复分区名");
        Check(RKParseParameterPartitions(@"CMDLINE:mtdparts=rk29xxnand:16@0(a),16@8(b)") == nil,
              @"parameter 拒绝重叠分区");
        Check(RKParseParameterPartitions(@"CMDLINE:mtdparts=rk29xxnand:-@0(a:grow),16@16(b)") == nil,
              @"parameter grow 只能是最后一项");
        Check(RKParseParameterPartitions(@"CMDLINE:mtdparts=rk29xxnand:32@4294967280(last)") == nil,
              @"parameter 拒绝越过 uint32 LBA 空间");
        Check(RKParseParameterPartitions(@"CMDLINE:mtdparts=rk29xxnand:0x100000000@0(huge)") == nil,
              @"parameter 拒绝数值溢出");
        Check(RKParseParameterPartitions(@"CMDLINE:mtdparts=rk29xxnand:16@0(a)\nCMDLINE:mtdparts=rk29xxnand:16@0(b)") == nil,
              @"parameter 拒绝歧义 CMDLINE");

        NSString *pl = @"Using config.ini\n"
                       "Partition Info(gpt):\n"
                       "NO  LBA        Size       Name\n"
                       "01  0x00000000 0x00000010 boot\n"
                       "02  0x00000010 0x00000020 vendor\n"
                       "03  0x00000030 0xffffffff userdata\n";
        NSArray<NSDictionary<NSString *, id> *> *plPartitions = RKParsePartitionList(pl);
        Check(plPartitions.count == 3, @"PL GPT 分区数");
        Check([plPartitions[0][@"scheme"] isEqualToString:@"gpt"], @"PL scheme 解析");
        Check([plPartitions[1][@"name"] isEqualToString:@"vendor"] &&
              [plPartitions[1][@"start"] unsignedLongLongValue] == 0x10ULL &&
              [plPartitions[1][@"size"] unsignedLongLongValue] == 0x20ULL, @"PL 行字段解析");
        Check(RKPartitionLayoutsEqual(decimalPartitions, plPartitions), @"parameter grow 与 PL 实际尾分区比较");

        NSString *abPL = @"Partition Info(parameter):\n"
                             "NO  LBA        Size       Name\n"
                             "01  0x00000180 0x000001e0 vendor_boot_a\n"
                             "02  0x00000540 0x00000200 boot_a\n"
                             "03  0x00000740 0x00000200 boot_b\n"
                             "04  0x00000940 0x00001000 super\n"
                             "05  0x00001940 0xffffffff userdata\n";
        NSArray<NSDictionary<NSString *, id> *> *abPLPartitions = RKParsePartitionList(abPL);
        Check(abPLPartitions.count == 5 &&
              [abPLPartitions[0][@"scheme"] isEqualToString:@"parameter"], @"PL A/B 关键分区");
        NSArray *envPartitions = RKParsePartitionList([pl stringByReplacingOccurrencesOfString:@"Partition Info(gpt)" withString:@"Partition Info(env)"]);
        Check([envPartitions[0][@"scheme"] isEqualToString:@"env"], @"PL env scheme");
        Check(RKParsePartitionList(@"Partition Info(gpt):\nNO LBA Size Name\n01  00000000 0x00000010 boot") == nil,
              @"PL 拒绝缺失 0x");
        Check(RKParsePartitionList(@"Partition Info(gpt):\nNO LBA Size Name\n01  0x00000000 0x00000010 a\n03  0x00000010 0x00000010 b") == nil,
              @"PL 拒绝断号");
        Check(RKParsePartitionList(@"Partition Info(gpt):\nNO LBA Size Name\n01  0x00000000 0x00000020 a\n02  0x00000010 0x00000020 b") == nil,
              @"PL 拒绝重叠");
        Check(RKParsePartitionList(@"Partition Info(gpt):\nNO LBA Size Name\n01  0x00000000 0xffffffff user\n02  0x00001000 0x00000010 next") == nil,
              @"PL grow sentinel 只能在最后");
        Check(RKParsePartitionList(@"Partition Info(gpt):\nNO LBA Size Name\n01  0xfffffff0 0x00000020 overflow") == nil,
              @"PL 拒绝边界溢出");
        Check(RKParsePartitionList(@"Partition Info(gpt):\nNO LBA Size Name\n01  0x00000000 0x00000010 a\nPartition Info(env):") == nil,
              @"PL 拒绝多个 scheme");
        NSMutableArray *changedPL = [plPartitions mutableCopy];
        changedPL[1] = @{@"scheme": @"gpt", @"name": @"vendor", @"start": @17, @"size": @32};
        Check(!RKPartitionLayoutsEqual(decimalPartitions, changedPL), @"分区地址不同时比较失败");
        NSMutableArray *changedScheme = [plPartitions mutableCopy];
        for (NSUInteger index = 0; index < changedScheme.count; index++) {
            NSMutableDictionary *partition = [changedScheme[index] mutableCopy];
            partition[@"scheme"] = @"env";
            changedScheme[index] = partition;
        }
        Check(!RKPartitionLayoutsEqual(plPartitions, changedScheme), @"PL scheme 变化时比较失败");
        NSString *partialSchemeParameter =
            @"CMDLINE:mtdparts=rk29xxnand:0x10@0(metadata),0x20@0x10(vendor_boot_a),0x40@0x30(super)";
        NSArray *partialScheme = RKParseParameterPartitions(partialSchemeParameter);
        NSString *partialDevicePL = @"Partition Info(parameter):\n"
                                     "NO  LBA        Size       Name\n"
                                     "01  0x00000000 0x00000008 metadata\n"
                                     "02  0x00000010 0x00000020 vendor_boot_a\n"
                                     "03  0x00000031 0x00000040 super\n";
        NSArray *partialDevice = RKParsePartitionList(partialDevicePL);
        Check(partialScheme.count == 3 && partialDevice.count == 3 &&
              !RKPartitionLayoutsEqual(partialScheme, partialDevice), @"合成布局的未选分区存在差异");
        Check(RKPartitionTargetsMatchLayout(@[PartitionNamed(partialScheme, @"vendor_boot_a")], partialDevice),
              @"非目标 metadata 差异时，vendor_boot_a 严格匹配可写");
        Check(!RKPartitionTargetsMatchLayout(@[PartitionNamed(partialScheme, @"super")], partialDevice),
              @"super 目标偏移不同必须拒绝");
        Check([RKFormatPartitionLBA(@1.5) isEqualToString:@""], @"LBA 显示拒绝小数");

        NSData *rawImage = [@"ordinary-image" dataUsingEncoding:NSUTF8StringEncoding];
        NSURL *rawURL = WriteTemporaryImage(rawImage);
        BOOL rawIsSparse = YES;
        NSString *imageError = @"stale";
        NSNumber *rawLogicalBytes = RKPartitionImageLogicalBytes(rawURL, &rawIsSparse, &imageError);
        Check(rawLogicalBytes.unsignedLongLongValue == rawImage.length && !rawIsSparse && imageError == nil,
              @"普通镜像使用物理文件大小");
        RemoveTemporaryImage(rawURL);

        NSMutableData *validSparse = ValidSparseImage();
        NSURL *sparseURL = WriteTemporaryImage(validSparse);
        BOOL sparse = NO;
        imageError = nil;
        NSNumber *logicalBytes = RKPartitionImageLogicalBytes(sparseURL, &sparse, &imageError);
        Check(sparse && logicalBytes.unsignedLongLongValue == 9ULL * 4096ULL && imageError == nil,
              @"Android sparse 返回展开后逻辑大小");
        Check(logicalBytes.unsignedLongLongValue > validSparse.length,
              @"sparse 容量校验不能仅看物理文件大小");
        RemoveTemporaryImage(sparseURL);

        NSMutableData *badHeaderSize = [validSparse mutableCopy];
        ReplaceLE16(badHeaderSize, 8, 27);
        NSURL *badHeaderURL = WriteTemporaryImage(badHeaderSize);
        imageError = nil;
        Check(RKPartitionImageLogicalBytes(badHeaderURL, NULL, &imageError) == nil && imageError.length > 0,
              @"sparse 拒绝过短 file_hdr_sz");
        RemoveTemporaryImage(badHeaderURL);

        NSMutableData *badMinorVersion = [validSparse mutableCopy];
        ReplaceLE16(badMinorVersion, 6, 1);
        NSURL *badVersionURL = WriteTemporaryImage(badMinorVersion);
        Check(RKPartitionImageLogicalBytes(badVersionURL, NULL, NULL) == nil, @"sparse 拒绝未支持的版本");
        RemoveTemporaryImage(badVersionURL);

        NSMutableData *badChunkSize = [validSparse mutableCopy];
        ReplaceLE32(badChunkSize, 28 + 8, 13);
        NSURL *badChunkSizeURL = WriteTemporaryImage(badChunkSize);
        Check(RKPartitionImageLogicalBytes(badChunkSizeURL, NULL, NULL) == nil,
              @"sparse 拒绝与 RAW payload 不匹配的 total_sz");
        RemoveTemporaryImage(badChunkSizeURL);

        NSMutableData *badBlockCount = [validSparse mutableCopy];
        ReplaceLE32(badBlockCount, 16, 10);
        NSURL *badBlockCountURL = WriteTemporaryImage(badBlockCount);
        Check(RKPartitionImageLogicalBytes(badBlockCountURL, NULL, NULL) == nil,
              @"sparse 拒绝 chunk 块数与 total_blks 不一致");
        RemoveTemporaryImage(badBlockCountURL);

        NSData *truncatedSparse = [validSparse subdataWithRange:NSMakeRange(0, validSparse.length - 1)];
        NSURL *truncatedURL = WriteTemporaryImage(truncatedSparse);
        Check(RKPartitionImageLogicalBytes(truncatedURL, NULL, NULL) == nil, @"sparse 拒绝被截断的 chunk payload");
        RemoveTemporaryImage(truncatedURL);

        NSMutableData *trailingSparse = [validSparse mutableCopy];
        unsigned char trailingByte = 0;
        [trailingSparse appendBytes:&trailingByte length:1];
        NSURL *trailingURL = WriteTemporaryImage(trailingSparse);
        Check(RKPartitionImageLogicalBytes(trailingURL, NULL, NULL) == nil, @"sparse 拒绝末尾多余数据");
        RemoveTemporaryImage(trailingURL);

        NSMutableData *unknownChunk = [validSparse mutableCopy];
        ReplaceLE16(unknownChunk, 28, 0xcaff);
        NSURL *unknownChunkURL = WriteTemporaryImage(unknownChunk);
        Check(RKPartitionImageLogicalBytes(unknownChunkURL, NULL, NULL) == nil, @"sparse 拒绝未知 chunk 类型");
        RemoveTemporaryImage(unknownChunkURL);

        NSMutableData *overflowSparse = [NSMutableData data];
        AppendLE32(overflowSparse, 0xed26ff3aU);
        AppendLE16(overflowSparse, 1);
        AppendLE16(overflowSparse, 0);
        AppendLE16(overflowSparse, 28);
        AppendLE16(overflowSparse, 12);
        AppendLE32(overflowSparse, 4096);
        AppendLE32(overflowSparse, UINT32_MAX);
        AppendLE32(overflowSparse, 2);
        AppendLE32(overflowSparse, 0);
        AppendSparseChunkHeader(overflowSparse, 0xcac3, UINT32_MAX, 12);
        AppendSparseChunkHeader(overflowSparse, 0xcac3, UINT32_MAX, 12);
        NSURL *overflowURL = WriteTemporaryImage(overflowSparse);
        Check(RKPartitionImageLogicalBytes(overflowURL, NULL, NULL) == nil, @"sparse 拒绝展开块数溢出");
        RemoveTemporaryImage(overflowURL);

        RKOutputFramer *framer = [[RKOutputFramer alloc] init];
        Check([framer appendData:[@"line 1\rDown" dataUsingEncoding:NSUTF8StringEncoding]].count == 1, @"分片第一行");
        NSArray *framed = [framer appendData:[@"load (5%)\r\nlast" dataUsingEncoding:NSUTF8StringEncoding]];
        Check(framed.count == 1 && [framed[0] isEqualToString:@"Download (5%)"], @"跨块拼接");
        Check([[framer finish].firstObject isEqualToString:@"last"], @"剩余内容");

        Check(RKOutputContainsFailure(@"Upgrade firmware failed!"), @"失败词识别");
        Check(RKOutputContainsFailure(@"Prepare IDB Fail"), @"阶段 Fail 识别");
        Check(RKOutputContainsFailure(@"File is not valid format!"), @"无效固件识别");
        Check(RKOutputContainsSuccess(@"Download Firmware Success"), @"厂商成功标记识别");
        Check(RKOutputContainsSuccess(@"Download parameter ok."), @"Parameter 成功标记识别");
        Check(RKOutputContainsSuccess(@"Erase Flash Success"), @"擦除成功标记识别");
        Check(RKOutputContainsSuccess(@"Erase LBA ok."), @"EL 成功标记识别");
        Check(RKOutputIndicatesCommandSuccess(@"UF", @"Download Firmware Success\nUpgrade firmware ok."), @"UF 最终成功标记");
        Check(!RKOutputIndicatesCommandSuccess(@"UF", @"Download Boot Success\nDownload Firmware Success"), @"UF 中间成功不能代替终态");
        Check(RKOutputIndicatesCommandSuccess(@"DI -p", @"Download parameter ok."), @"DI -p Parameter 终态");
        Check(!RKOutputIndicatesCommandSuccess(@"DI", @"Download parameter ok."), @"普通 DI 不接受 Parameter 成功词");
        Check(RKOutputIndicatesCommandSuccess(@"DI", @"Download image ok."), @"普通 DI Image 终态");
        Check(!RKOutputIndicatesCommandSuccess(@"DI", @"Download Boot Success"), @"DI 不接受 DB 成功词");
        Check(!RKOutputContainsFailure(@"Upgrade firmware ok."), @"成功词不误判");
        Check(!RKOutputContainsFailure(@"ftruncate: Invalid argument\nUpgrade firmware ok."), @"最终成功覆盖非致命警告");
        Check(RKOutputContainsFailure(@"Download Firmware Success\nCheck Chip Fail"), @"后续失败不被早期成功覆盖");
        Check(!RKOperationSucceeded(@"DI", 0, @"Write Fail\nDownload image ok.", NO), @"DI 早期失败不被后续成功覆盖");
        Check(!RKOperationSucceeded(@"UF", 0, @"Check Chip Fail\nUpgrade firmware ok.", NO), @"UF 早期失败不被后续成功覆盖");
        Check(!RKOperationSucceeded(@"EL", 0, @"Erase LBA Fail\nErase LBA ok.", NO), @"EL 早期失败不被后续成功覆盖");
        Check(RKOperationSucceeded(@"EL", 0, @"Erase LBA ok.", NO), @"EL 明确终态成功");
        Check(!RKOperationSucceeded(@"EL", 0, @"Erase blocks completed", NO), @"EL 缺少明确成功词");
        Check(!RKOperationSucceeded(@"EL", 9, @"Erase LBA ok.", NO), @"EL 非零退出码优先");
        Check(!RKOperationSucceeded(@"EL", 0, @"Erase LBA ok.\nErase LBA Fail", NO), @"EL 后续失败优先");
        Check(!RKOperationSucceeded(@"EL", 0, @"Erase LBA ok.", YES), @"EL 取消请求优先");
        puts("PASS: 解析与安全回归测试全部通过");
    }
    return 0;
}
