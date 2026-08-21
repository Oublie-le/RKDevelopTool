#import <Cocoa/Cocoa.h>

/* Reuse the production-private RKToolRunner without changing the app source. */
#define main RKEmbeddedApplicationMain
#import "../src/main.m"
#undef main

static void Check(BOOL condition, NSString *message) {
    if (!condition) {
        fprintf(stderr, "FAIL: %s\n", message.UTF8String);
        exit(1);
    }
}

static BOOL PumpMainRunLoopUntil(BOOL (^predicate)(void), NSTimeInterval timeout) {
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:timeout];
    while (!predicate() && deadline.timeIntervalSinceNow > 0) {
        @autoreleasepool {
            NSDate *slice = [NSDate dateWithTimeIntervalSinceNow:0.01];
            [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:slice];
        }
    }
    return predicate();
}

static void PumpMainRunLoopFor(NSTimeInterval duration) {
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:duration];
    while (deadline.timeIntervalSinceNow > 0) {
        @autoreleasepool {
            NSDate *slice = [NSDate dateWithTimeIntervalSinceNow:MIN(0.01, deadline.timeIntervalSinceNow)];
            [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:slice];
        }
    }
}

static NSURL *CreateTemporaryLogDirectory(void) {
    NSString *name = [NSString stringWithFormat:@"RKDevelopToolFollowerTests-%@", NSUUID.UUID.UUIDString];
    NSURL *directory = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:name] isDirectory:YES];
    NSError *error = nil;
    BOOL created = [NSFileManager.defaultManager createDirectoryAtURL:directory
                                          withIntermediateDirectories:YES
                                                           attributes:nil
                                                                error:&error];
    Check(created && !error, [NSString stringWithFormat:@"创建临时日志目录：%@", error.localizedDescription ?: @"未知错误"]);
    return directory;
}

static NSURL *TodayLogURL(NSURL *directory) {
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    formatter.dateFormat = @"yyyy-MM-dd";
    NSString *name = [NSString stringWithFormat:@"Log%@.txt", [formatter stringFromDate:NSDate.date]];
    return [directory URLByAppendingPathComponent:name isDirectory:NO];
}

static void ReplaceLog(NSURL *url, NSString *text) {
    NSError *error = nil;
    BOOL written = [[text dataUsingEncoding:NSUTF8StringEncoding] writeToURL:url options:NSDataWritingAtomic error:&error];
    Check(written && !error, [NSString stringWithFormat:@"写入临时日志：%@", error.localizedDescription ?: @"未知错误"]);
}

static void AppendLog(NSURL *url, NSString *text) {
    NSError *error = nil;
    NSFileHandle *handle = [NSFileHandle fileHandleForWritingToURL:url error:&error];
    Check(handle != nil && !error, [NSString stringWithFormat:@"打开临时日志：%@", error.localizedDescription ?: @"未知错误"]);
    unsigned long long endOffset = 0;
    BOOL sought = [handle seekToEndReturningOffset:&endOffset error:&error];
    Check(sought && !error, [NSString stringWithFormat:@"定位临时日志末尾：%@", error.localizedDescription ?: @"未知错误"]);
    BOOL written = [handle writeData:[text dataUsingEncoding:NSUTF8StringEncoding] error:&error];
    Check(written && !error, [NSString stringWithFormat:@"追加临时日志：%@", error.localizedDescription ?: @"未知错误"]);
    BOOL closed = [handle closeAndReturnError:&error];
    Check(closed && !error, [NSString stringWithFormat:@"关闭临时日志：%@", error.localizedDescription ?: @"未知错误"]);
}

static NSString *ExpectedCommandLine(NSURL *tool, NSArray<NSString *> *arguments) {
    NSArray<NSString *> *parts = [@[tool.path ?: @""] arrayByAddingObjectsFromArray:arguments];
    return [parts componentsJoinedByString:@" "];
}

static void RemoveTemporaryLogDirectory(NSURL *directory) {
    NSError *error = nil;
    BOOL removed = [NSFileManager.defaultManager removeItemAtURL:directory error:&error];
    Check(removed && !error, [NSString stringWithFormat:@"删除临时日志目录：%@", error.localizedDescription ?: @"未知错误"]);
}

static NSDictionary<NSString *, id> *RunScenario(NSURL *fakeTool, NSString *scenario, BOOL cancelAfterFirstLine) {
    RKToolRunner *runner = [[RKToolRunner alloc] init];
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    NSMutableArray<NSString *> *events = [NSMutableArray array];
    __block BOOL completed = NO;
    __block BOOL callbacksOnMain = YES;
    __block int exitStatus = INT_MIN;
    __block NSString *allOutput = nil;

    BOOL started = [runner run:fakeTool arguments:@[scenario] line:^(NSString *line) {
        callbacksOnMain = callbacksOnMain && NSThread.isMainThread;
        [lines addObject:line];
        [events addObject:[NSString stringWithFormat:@"line:%@", line]];
    } completion:^(int status, NSString *output) {
        callbacksOnMain = callbacksOnMain && NSThread.isMainThread;
        exitStatus = status;
        allOutput = output;
        [events addObject:@"completion"];
        completed = YES;
    }];
    Check(started, [NSString stringWithFormat:@"%@ 假工具应成功启动", scenario]);

    if (cancelAfterFirstLine) {
        Check(PumpMainRunLoopUntil(^BOOL{ return lines.count > 0; }, 2), @"取消场景应先收到一行输出");
        [runner cancel];
    }

    if (!PumpMainRunLoopUntil(^BOOL{ return completed; }, 10)) {
        [runner cancel];
        PumpMainRunLoopUntil(^BOOL{ return completed; }, 2);
        Check(NO, [NSString stringWithFormat:@"%@ 假工具超时", scenario]);
    }

    return @{
        @"status": @(exitStatus),
        @"output": allOutput ?: @"",
        @"lines": lines.copy,
        @"events": events.copy,
        @"main": @(callbacksOnMain)
    };
}

static void TestTailOrdering(NSURL *fakeTool) {
    NSDictionary *result = RunScenario(fakeTool, @"tail-order", NO);
    NSArray<NSString *> *lines = result[@"lines"];
    NSArray<NSString *> *events = result[@"events"];
    Check([result[@"status"] intValue] == 0, @"尾行场景退出码");
    Check([result[@"main"] boolValue], @"行回调和 completion 必须在主线程");
    Check(lines.count == 2, @"无换行尾行必须被收集");
    Check([lines[0] isEqualToString:@"first line"], @"首行内容");
    Check([lines[1] isEqualToString:@"last line without newline"], @"尾行内容");
    Check([events.lastObject isEqualToString:@"completion"], @"completion 必须晚于所有行回调");
    Check([result[@"output"] isEqualToString:@"first line\nlast line without newline\n"], @"聚合输出必须包含尾行");
}

static void TestLargeOutput(NSURL *fakeTool) {
    NSDictionary *result = RunScenario(fakeTool, @"large-output", NO);
    NSArray<NSString *> *lines = result[@"lines"];
    NSString *output = result[@"output"];
    Check([result[@"status"] intValue] == 0, @"大输出场景退出码");
    Check(lines.count == 3, @"大输出的三个逻辑行均应保留");
    Check(output.length > 4 * 1024 * 1024, @"大于 pipe buffer 的输出不得截断");
    Check([lines.firstObject isEqualToString:@"large begin"], @"大输出首行");
    Check([lines.lastObject isEqualToString:@"large tail without newline"], @"大输出尾行");
    Check([[result[@"events"] lastObject] isEqualToString:@"completion"], @"大输出 completion 顺序");
}

static void TestCommandSpecificSuccess(NSURL *fakeTool) {
    NSDictionary *intermediate = RunScenario(fakeTool, @"intermediate-success", NO);
    NSString *intermediateOutput = intermediate[@"output"];
    Check(RKOutputContainsSuccess(intermediateOutput), @"夹具应包含中间成功词");
    Check(!RKOutputIndicatesCommandSuccess(@"UF", intermediateOutput), @"UF 不得把 Download Firmware Success 当整包终态");
    Check(!RKOperationSucceeded(@"UF", 0, intermediateOutput, NO), @"UF 缺少 Upgrade firmware ok 时不得成功");

    NSDictionary *terminal = RunScenario(fakeTool, @"terminal-success", NO);
    NSString *terminalOutput = terminal[@"output"];
    Check(RKOperationSucceeded(@"UF", 0, terminalOutput, NO), @"UF 明确终态成功");
    Check(!RKOperationSucceeded(@"UF", 7, terminalOutput, NO), @"非零退出码优先于成功词");

    Check(RKOperationSucceeded(@"DI", 0, @"Download image ok.", NO), @"普通 DI 只认 image 成功");
    Check(!RKOperationSucceeded(@"DI", 0, @"Download parameter ok.", NO), @"普通 DI 不认 parameter 成功");
    Check(RKOperationSucceeded(@"DI -p", 0, @"Download parameter ok.", NO), @"DI -p 只认 parameter 成功");
    Check(!RKOperationSucceeded(@"DI -p", 0, @"Download image ok.", NO), @"DI -p 不认 image 成功");
    Check(RKOperationSucceeded(@"EL", 0, @"Erase LBA ok.", NO), @"EL 只认明确的 LBA 擦除终态");
    Check(!RKOperationSucceeded(@"EL", 0, @"Erase Flash Success", NO), @"EL 不得把 EF 成功词当作自己的终态");
    Check(!RKOperationSucceeded(@"UF", 0, @"Upgrade firmware ok.\nReset Device Fail", NO), @"终态后出现失败不得成功");
}

static void TestCancellationWins(NSURL *fakeTool) {
    NSDictionary *result = RunScenario(fakeTool, @"cancel-exits-zero", YES);
    NSString *output = result[@"output"];
    Check([result[@"status"] intValue] == 0, @"夹具故意在 SIGINT 后以 0 退出");
    Check(RKOutputIndicatesCommandSuccess(@"UF", output), @"夹具故意输出误导性 UF 终态");
    Check(RKOperationSucceeded(@"UF", 0, output, NO), @"未标记取消时夹具应看似成功");
    Check(!RKOperationSucceeded(@"UF", 0, output, YES), @"取消请求必须优先于退出码和成功词");
}

static void TestFollowerSkipsOldContentAndRequiresExactMarker(void) {
    NSURL *directory = CreateTemporaryLogDirectory();
    NSURL *logURL = TodayLogURL(directory);
    NSURL *tool = [directory URLByAppendingPathComponent:@"fake_upgrade_tool"];
    NSArray<NSString *> *arguments = @[@"UF", @"firmware.img"];
    NSString *expected = ExpectedCommandLine(tool, arguments);
    ReplaceLog(logURL, [NSString stringWithFormat:@"Command Line: %@\nold content must be skipped\n", expected]);

    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    NSMutableArray<NSNumber *> *trust = [NSMutableArray array];
    RKVendorLogFollower *follower = [[RKVendorLogFollower alloc] initWithLogDirectory:directory
                                                                          executable:tool
                                                                           arguments:arguments
                                                                                line:^(NSString *line, BOOL trustedForResult) {
        [lines addObject:line];
        [trust addObject:@(trustedForResult)];
    }];
    [follower start];
    AppendLog(logURL, [NSString stringWithFormat:@"Command Line: %@ --extra\nnear-match content must be skipped\n", expected]);
    PumpMainRunLoopFor(0.30);
    Check(lines.count == 0 && trust.count == 0, @"启动前旧内容和非精确 Command Line 均不得外泄");

    __block BOOL stopped = NO;
    [follower stopWithCompletion:^{ stopped = YES; }];
    Check(PumpMainRunLoopUntil(^BOOL{ return stopped; }, 2), @"日志跟随器停止超时");
    Check(lines.count == 0, @"stop 不得补发旧内容或近似会话内容");
    RemoveTemporaryLogDirectory(directory);
}

static void TestFollowerRealtimeFramingAndStopOrdering(void) {
    NSURL *directory = CreateTemporaryLogDirectory();
    NSURL *logURL = TodayLogURL(directory);
    ReplaceLog(logURL, @"");
    NSURL *tool = [directory URLByAppendingPathComponent:@"fake_upgrade_tool"];
    NSArray<NSString *> *arguments = @[@"UF", @"firmware.img"];
    NSString *expected = ExpectedCommandLine(tool, arguments);
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    NSMutableArray<NSNumber *> *trust = [NSMutableArray array];
    NSMutableArray<NSString *> *events = [NSMutableArray array];
    __block BOOL callbacksOnMain = YES;

    RKVendorLogFollower *follower = [[RKVendorLogFollower alloc] initWithLogDirectory:directory
                                                                          executable:tool
                                                                           arguments:arguments
                                                                                line:^(NSString *line, BOOL trustedForResult) {
        callbacksOnMain = callbacksOnMain && NSThread.isMainThread;
        [lines addObject:line];
        [trust addObject:@(trustedForResult)];
        [events addObject:[NSString stringWithFormat:@"line:%@", line]];
    }];
    [follower start];
    AppendLog(logURL, [NSString stringWithFormat:@"Command Line: %@\njoined ", expected]);
    PumpMainRunLoopFor(0.25);
    Check(lines.count == 0, @"未换行的半行必须留待拼接");
    unsigned long long partialSize = [[NSFileManager.defaultManager attributesOfItemAtPath:logURL.path error:nil][NSFileSize] unsignedLongLongValue];
    Check(follower.offset == partialSize, @"半行必须已在第一次读取中进入 framer，避免伪覆盖跨块拼接");

    CFAbsoluteTime appendedAt = CFAbsoluteTimeGetCurrent();
    AppendLog(logURL, @"line\n");
    Check(PumpMainRunLoopUntil(^BOOL{ return lines.count == 1; }, 0.25), @"日志追加应在 200ms 轮询周期内实时回调");
    Check(CFAbsoluteTimeGetCurrent() - appendedAt <= 0.25, @"日志实时回调不得超过 200ms 周期与调度余量");
    Check([lines.firstObject isEqualToString:@"joined line"], @"跨次追加的半行必须正确拼接");
    Check(trust.firstObject.boolValue, @"精确 Command Line 后的本会话行应可信");

    AppendLog(logURL, @"tail without newline");
    __block BOOL stopped = NO;
    [follower stopWithCompletion:^{
        callbacksOnMain = callbacksOnMain && NSThread.isMainThread;
        [events addObject:@"completion"];
        stopped = YES;
    }];
    Check(PumpMainRunLoopUntil(^BOOL{ return stopped; }, 2), @"stop 尾行排空超时");
    Check(callbacksOnMain, @"日志行和 stop completion 必须在主线程");
    Check(lines.count == 2 && [lines.lastObject isEqualToString:@"tail without newline"], @"stop 必须排空未换行尾行");
    Check(trust.lastObject.boolValue, @"stop 排空的本会话尾行仍应可信");
    Check([events.lastObject isEqualToString:@"completion"], @"stop completion 必须晚于所有尾行回调");
    RemoveTemporaryLogDirectory(directory);
}

static void TestFollowerForeignMarkerInvalidatesTrust(void) {
    NSURL *directory = CreateTemporaryLogDirectory();
    NSURL *logURL = TodayLogURL(directory);
    ReplaceLog(logURL, @"");
    NSURL *tool = [directory URLByAppendingPathComponent:@"fake_upgrade_tool"];
    NSArray<NSString *> *arguments = @[@"UF", @"firmware.img"];
    NSString *expected = ExpectedCommandLine(tool, arguments);
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    NSMutableArray<NSNumber *> *trust = [NSMutableArray array];

    RKVendorLogFollower *follower = [[RKVendorLogFollower alloc] initWithLogDirectory:directory
                                                                          executable:tool
                                                                           arguments:arguments
                                                                                line:^(NSString *line, BOOL trustedForResult) {
        [lines addObject:line];
        [trust addObject:@(trustedForResult)];
    }];
    [follower start];
    AppendLog(logURL, [NSString stringWithFormat:@"Command Line: %@\ntrusted result line\n", expected]);
    Check(PumpMainRunLoopUntil(^BOOL{ return lines.count == 1; }, 0.35), @"精确会话日志回调超时");
    Check(trust.firstObject.boolValue, @"冲突前的精确会话行应可信");

    AppendLog(logURL, @"Command Line: /private/tmp/foreign_upgrade_tool EF\nforeign result line\n");
    Check(PumpMainRunLoopUntil(^BOOL{ return lines.count == 2; }, 0.35), @"外来会话后的日志回调超时");
    Check([lines.lastObject isEqualToString:@"foreign result line"], @"外来 marker 本身不应当作普通行回调");
    Check(!trust.lastObject.boolValue, @"已命中会话后出现 foreign marker，后续 trustedForResult 必须为 NO");

    __block BOOL stopped = NO;
    [follower stopWithCompletion:^{ stopped = YES; }];
    Check(PumpMainRunLoopUntil(^BOOL{ return stopped; }, 2), @"外来会话用例停止超时");
    RemoveTemporaryLogDirectory(directory);
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        Check(argc == 2, @"需要传入假工具路径");
        NSURL *fakeTool = [NSURL fileURLWithPath:[NSString stringWithUTF8String:argv[1]]];
        Check([NSFileManager.defaultManager isExecutableFileAtPath:fakeTool.path], @"假工具必须可执行");
        TestTailOrdering(fakeTool);
        TestLargeOutput(fakeTool);
        TestCommandSpecificSuccess(fakeTool);
        TestCancellationWins(fakeTool);
        TestFollowerSkipsOldContentAndRequiresExactMarker();
        TestFollowerRealtimeFramingAndStopOrdering();
        TestFollowerForeignMarkerInvalidatesTrust();
        puts("PASS: 假工具进程与结果回归测试全部通过");
    }
    return 0;
}
