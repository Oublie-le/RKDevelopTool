#import <Foundation/Foundation.h>
#import "../src/RKToolCore.h"

static void Check(BOOL condition, NSString *message) {
    if (!condition) {
        fprintf(stderr, "FAIL: %s\n", message.UTF8String);
        exit(1);
    }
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
        Check(RKOutputIndicatesCommandSuccess(@"UF", @"Download Firmware Success\nUpgrade firmware ok."), @"UF 最终成功标记");
        Check(!RKOutputIndicatesCommandSuccess(@"UF", @"Download Boot Success\nDownload Firmware Success"), @"UF 中间成功不能代替终态");
        Check(RKOutputIndicatesCommandSuccess(@"DI -p", @"Download parameter ok."), @"DI -p Parameter 终态");
        Check(!RKOutputIndicatesCommandSuccess(@"DI", @"Download parameter ok."), @"普通 DI 不接受 Parameter 成功词");
        Check(RKOutputIndicatesCommandSuccess(@"DI", @"Download image ok."), @"普通 DI Image 终态");
        Check(!RKOutputIndicatesCommandSuccess(@"DI", @"Download Boot Success"), @"DI 不接受 DB 成功词");
        Check(!RKOutputContainsFailure(@"Upgrade firmware ok."), @"成功词不误判");
        Check(!RKOutputContainsFailure(@"ftruncate: Invalid argument\nUpgrade firmware ok."), @"最终成功覆盖非致命警告");
        Check(RKOutputContainsFailure(@"Download Firmware Success\nCheck Chip Fail"), @"后续失败不被早期成功覆盖");
        puts("PASS: 解析与安全回归测试全部通过");
    }
    return 0;
}
