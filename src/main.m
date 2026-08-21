#import <Cocoa/Cocoa.h>
#import "RKToolCore.h"
#import <signal.h>

static NSColor *RKCanvas(void) { return [NSColor colorWithCalibratedWhite:0.94 alpha:1]; }
static NSColor *RKPanelColor(void) { return [NSColor colorWithCalibratedWhite:0.975 alpha:1]; }
static NSColor *RKLineColor(void) { return [NSColor colorWithCalibratedWhite:0.68 alpha:1]; }
static NSColor *RKSuccess(void) { return [NSColor colorWithCalibratedRed:0.12 green:0.52 blue:0.23 alpha:1]; }
static NSColor *RKDanger(void) { return [NSColor colorWithCalibratedRed:0.78 green:0.18 blue:0.16 alpha:1]; }

static NSColor *RKWindowsFace(void) { return [NSColor colorWithCalibratedWhite:0.882 alpha:1]; }
static NSColor *RKWindowsBorder(void) { return [NSColor colorWithCalibratedWhite:0.64 alpha:1]; }
static NSColor *RKWindowsText(void) { return [NSColor colorWithCalibratedWhite:0.12 alpha:1]; }

static NSString *RKApplicationVersion(void) {
    id value = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
    if (![value isKindOfClass:NSString.class]) return @"未知";
    NSString *version = [(NSString *)value stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    return version.length ? version : @"未知";
}

static NSString *RKSafeDisplayFilename(NSURL *url) {
    NSString *name = [url.lastPathComponent isKindOfClass:NSString.class] ? url.lastPathComponent : @"";
    name = [[name componentsSeparatedByCharactersInSet:NSCharacterSet.controlCharacterSet] componentsJoinedByString:@"_"];
    if (!name.length) name = @"parameter.txt";
    if (name.length > 120) {
        NSRange range = [name rangeOfComposedCharacterSequencesForRange:NSMakeRange(0, 120)];
        name = [[name substringWithRange:range] stringByAppendingString:@"…"];
    }
    return name;
}

static NSString *RKSafeDisplayPath(NSURL *url) {
    NSString *path = [url.path isKindOfClass:NSString.class] ? url.path : @"";
    path = [[path componentsSeparatedByCharactersInSet:NSCharacterSet.controlCharacterSet] componentsJoinedByString:@"_"];
    return path.length ? path : @"未知";
}

static NSFont *RKWindowsFont(CGFloat size, BOOL bold) {
    NSString *name = bold ? @"STSongti-SC-Bold" : @"STSongti-SC-Regular";
    return [NSFont fontWithName:name size:size] ?: (bold ? [NSFont boldSystemFontOfSize:size] : [NSFont systemFontOfSize:size]);
}

@interface RKWindowsWorkspaceView : NSView @end
@implementation RKWindowsWorkspaceView
- (void)drawRect:(NSRect)dirtyRect {
    [RKCanvas() setFill];
    NSRectFill(NSIntersectionRect(dirtyRect, self.bounds));
    [RKWindowsBorder() setStroke];
    NSBezierPath *outline = [NSBezierPath bezierPathWithRect:NSInsetRect(self.bounds, 0.5, 0.5)];
    outline.lineWidth = 1;
    [outline stroke];
    [[NSColor colorWithCalibratedWhite:0.99 alpha:1] setStroke];
    [NSBezierPath strokeLineFromPoint:NSMakePoint(1.5, NSMaxY(self.bounds) - 1.5)
                              toPoint:NSMakePoint(NSMaxX(self.bounds) - 1.5, NSMaxY(self.bounds) - 1.5)];
}
@end

@interface RKWindowsButton : NSButton
@property(nonatomic) BOOL tabStyle;
@end


@implementation RKWindowsButton
- (instancetype)initWithFrame:(NSRect)frameRect {
    if ((self = [super initWithFrame:frameRect])) {
        self.bordered = NO;
        self.focusRingType = NSFocusRingTypeNone;
        self.font = RKWindowsFont(14, NO);
        [self setButtonType:NSButtonTypeMomentaryPushIn];
    }
    return self;
}

- (void)drawRect:(NSRect)dirtyRect {
    (void)dirtyRect;
    BOOL pressed = self.cell.isHighlighted;
    BOOL selected = self.tabStyle && self.state == NSControlStateValueOn;
    NSColor *face = selected ? RKCanvas() : (pressed ? [NSColor colorWithCalibratedWhite:0.82 alpha:1] : RKWindowsFace());
    [face setFill];
    NSRectFill(self.bounds);

    [RKWindowsBorder() setStroke];
    NSBezierPath *outline = [NSBezierPath bezierPathWithRect:NSInsetRect(self.bounds, 0.5, 0.5)];
    outline.lineWidth = 1;
    [outline stroke];

    if (selected) {
        [RKCanvas() setStroke];
        [NSBezierPath strokeLineFromPoint:NSMakePoint(1, 0.5) toPoint:NSMakePoint(NSMaxX(self.bounds) - 1, 0.5)];
    } else if (!pressed) {
        [[NSColor colorWithCalibratedWhite:0.97 alpha:1] setStroke];
        [NSBezierPath strokeLineFromPoint:NSMakePoint(1.5, NSMaxY(self.bounds) - 1.5)
                                  toPoint:NSMakePoint(NSMaxX(self.bounds) - 1.5, NSMaxY(self.bounds) - 1.5)];
        [NSBezierPath strokeLineFromPoint:NSMakePoint(1.5, 1.5)
                                  toPoint:NSMakePoint(1.5, NSMaxY(self.bounds) - 1.5)];
        [[NSColor colorWithCalibratedWhite:0.78 alpha:1] setStroke];
        [NSBezierPath strokeLineFromPoint:NSMakePoint(1.5, 1.5)
                                  toPoint:NSMakePoint(NSMaxX(self.bounds) - 1.5, 1.5)];
        [NSBezierPath strokeLineFromPoint:NSMakePoint(NSMaxX(self.bounds) - 1.5, 1.5)
                                  toPoint:NSMakePoint(NSMaxX(self.bounds) - 1.5, NSMaxY(self.bounds) - 1.5)];
    }

    NSFont *font = self.font ?: RKWindowsFont(14, NO);
    NSColor *textColor = self.enabled ? RKWindowsText() : NSColor.disabledControlTextColor;
    NSMutableParagraphStyle *paragraph = [[NSMutableParagraphStyle alloc] init];
    paragraph.alignment = NSTextAlignmentCenter;
    NSDictionary *attributes = @{NSFontAttributeName: font, NSForegroundColorAttributeName: textColor, NSParagraphStyleAttributeName: paragraph};
    NSSize textSize = [self.title sizeWithAttributes:attributes];
    NSRect textRect = NSMakeRect(4, floor((NSHeight(self.bounds) - textSize.height) / 2.0) - (pressed ? 1 : 0), NSWidth(self.bounds) - 8, ceil(textSize.height));
    [self.title drawInRect:textRect withAttributes:attributes];
}
@end

static RKWindowsButton *RKWindowsButtonMake(NSString *title, id target, SEL action) {
    RKWindowsButton *button = [[RKWindowsButton alloc] initWithFrame:NSZeroRect];
    button.title = title;
    button.target = target;
    button.action = action;
    return button;
}

@interface RKPanelView : NSView @end
@implementation RKPanelView
- (void)drawRect:(NSRect)dirtyRect {
    [NSGraphicsContext saveGraphicsState];
    [NSBezierPath clipRect:self.bounds];
    [RKPanelColor() setFill];
    NSRectFill(NSIntersectionRect(dirtyRect, self.bounds));
    [RKLineColor() setStroke];
    NSBezierPath *path = [NSBezierPath bezierPathWithRect:NSInsetRect(self.bounds, 0.5, 0.5)];
    path.lineWidth = 1;
    [path stroke];
    [NSGraphicsContext restoreGraphicsState];
}
@end

static NSButton *RKButton(NSString *title, id target, SEL action) {
    NSButton *button = [[NSButton alloc] initWithFrame:NSZeroRect];
    button.title = title;
    button.target = target;
    button.action = action;
    button.bezelStyle = NSBezelStyleRegularSquare;
    button.font = [NSFont systemFontOfSize:14];
    return button;
}

static NSTextField *RKLabel(NSString *text, CGFloat size) {
    NSTextField *field = [NSTextField labelWithString:text];
    field.font = [NSFont systemFontOfSize:size];
    field.lineBreakMode = NSLineBreakByTruncatingTail;
    return field;
}

static NSTextField *RKInput(NSString *placeholder) {
    NSTextField *field = [[NSTextField alloc] initWithFrame:NSZeroRect];
    field.editable = NO;
    field.selectable = YES;
    field.bezeled = YES;
    field.bezelStyle = NSTextFieldSquareBezel;
    field.drawsBackground = YES;
    field.backgroundColor = RKCanvas();
    field.font = [NSFont monospacedSystemFontOfSize:12 weight:NSFontWeightRegular];
    field.focusRingType = NSFocusRingTypeNone;
    field.lineBreakMode = NSLineBreakByClipping;
    field.placeholderString = placeholder;
    return field;
}

typedef void (^RKLineBlock)(NSString *line);
typedef void (^RKFinishBlock)(int status, NSString *allOutput);
typedef void (^RKVendorLineBlock)(NSString *line, BOOL trustedForResult);

@interface RKToolRunner : NSObject
@property(nonatomic, readonly) BOOL running;
- (BOOL)run:(NSURL *)executable arguments:(NSArray<NSString *> *)arguments line:(RKLineBlock)line completion:(RKFinishBlock)completion;
- (void)cancel;
@end

@interface RKToolRunner ()
@property(nonatomic) NSTask *task;
@end

@interface RKVendorLogFollower : NSObject
@property(nonatomic, readonly) BOOL trustworthyForResult;
- (instancetype)initWithExecutable:(NSURL *)executable arguments:(NSArray<NSString *> *)arguments line:(RKVendorLineBlock)line;
- (instancetype)initWithLogDirectory:(NSURL *)directory executable:(NSURL *)executable arguments:(NSArray<NSString *> *)arguments line:(RKVendorLineBlock)line;
- (void)start;
- (void)stopWithCompletion:(dispatch_block_t)completion;
@end

@interface RKVendorLogFollower ()
@property(nonatomic) NSURL *fileURL;
@property(nonatomic) NSURL *logDirectoryURL;
@property(nonatomic) unsigned long long offset;
@property(nonatomic) NSNumber *fileNumber;
@property(nonatomic) NSData *prefixFingerprint;
@property(nonatomic) dispatch_queue_t queue;
@property(nonatomic) dispatch_source_t timer;
@property(nonatomic) RKOutputFramer *framer;
@property(nonatomic, copy) RKVendorLineBlock line;
@property(nonatomic, copy) NSString *expectedCommandLine;
@property(nonatomic) BOOL sessionMatched;
@property(nonatomic) BOOL sessionConflicted;
@property(nonatomic) BOOL foreignMarkerObserved;
@end

@implementation RKVendorLogFollower

- (BOOL)trustworthyForResult {
    return self.sessionMatched && !self.sessionConflicted && !self.foreignMarkerObserved;
}

- (NSURL *)todayLogURL {
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    formatter.dateFormat = @"yyyy-MM-dd";
    NSString *name = [NSString stringWithFormat:@"Log%@.txt", [formatter stringFromDate:NSDate.date]];
    NSURL *directory = self.logDirectoryURL ?: [NSURL fileURLWithPath:[NSHomeDirectory() stringByAppendingPathComponent:@"upgrade_tool/log"] isDirectory:YES];
    return [directory URLByAppendingPathComponent:name isDirectory:NO];
}

- (NSData *)prefixForURL:(NSURL *)url size:(unsigned long long)size {
    if (!url || size == 0) return nil;
    NSError *error = nil;
    NSFileHandle *handle = [NSFileHandle fileHandleForReadingFromURL:url error:&error];
    if (!handle || error) return nil;
    NSData *prefix = [handle readDataUpToLength:(NSUInteger)MIN(size, 256) error:&error];
    [handle closeAndReturnError:nil];
    return error ? nil : prefix;
}

- (instancetype)initWithExecutable:(NSURL *)executable arguments:(NSArray<NSString *> *)arguments line:(RKVendorLineBlock)line {
    NSURL *directory = [NSURL fileURLWithPath:[NSHomeDirectory() stringByAppendingPathComponent:@"upgrade_tool/log"] isDirectory:YES];
    return [self initWithLogDirectory:directory executable:executable arguments:arguments line:line];
}

- (instancetype)initWithLogDirectory:(NSURL *)directory executable:(NSURL *)executable arguments:(NSArray<NSString *> *)arguments line:(RKVendorLineBlock)line {
    if ((self = [super init])) {
        _logDirectoryURL = directory;
        _fileURL = [self todayLogURL];
        NSDictionary *attributes = [[NSFileManager defaultManager] attributesOfItemAtPath:_fileURL.path error:nil];
        _offset = [attributes[NSFileSize] unsignedLongLongValue];
        _fileNumber = attributes[NSFileSystemFileNumber];
        _prefixFingerprint = [self prefixForURL:_fileURL size:_offset];
        _queue = dispatch_queue_create("com.ifeng.rkdeveloptool.vendor-log", DISPATCH_QUEUE_SERIAL);
        _framer = [[RKOutputFramer alloc] init];
        _line = [line copy];
        NSMutableArray<NSString *> *expected = [NSMutableArray arrayWithObject:executable.path ?: @""];
        [expected addObjectsFromArray:arguments];
        _expectedCommandLine = [expected componentsJoinedByString:@" "];
    }
    return self;
}

- (NSString *)timestampStrippedLine:(NSString *)raw {
    NSString *clean = [RKStripANSI(raw ?: @"") stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    NSRange tab = [clean rangeOfString:@"\t"];
    if (tab.location != NSNotFound && tab.location <= 12) clean = [clean substringFromIndex:tab.location + 1];
    return [clean stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
}

- (NSString *)normalizedVendorLine:(NSString *)raw trusted:(BOOL *)trusted {
    NSString *clean = [self timestampStrippedLine:raw];
    if ([clean hasPrefix:@"Command Line:"]) {
        NSString *commandLine = [[clean substringFromIndex:@"Command Line:".length] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
        BOOL matches = [commandLine isEqualToString:self.expectedCommandLine];
        if (matches) {
            if (self.sessionMatched || self.foreignMarkerObserved) self.sessionConflicted = YES;
            self.sessionMatched = YES;
        } else if (self.sessionMatched) {
            self.sessionConflicted = YES;
        } else {
            self.foreignMarkerObserved = YES;
        }
        return @"";
    }
    if ([clean hasPrefix:@"Upgrade Tool v"] || [clean hasPrefix:@"Current process in "] ||
        [clean hasPrefix:@"Using "] || !self.sessionMatched) return @"";
    if (trusted) *trusted = !self.sessionConflicted;
    return clean;
}

- (void)emitRawLines:(NSArray<NSString *> *)rawLines {
    for (NSString *raw in rawLines) {
        BOOL trusted = NO;
        NSString *clean = [self normalizedVendorLine:raw trusted:&trusted];
        if (!clean.length) continue;
        RKVendorLineBlock callback = self.line;
        dispatch_async(dispatch_get_main_queue(), ^{ if (callback) callback(clean, trusted); });
    }
}

- (void)resetForURL:(NSURL *)url attributes:(NSDictionary *)attributes startAtEnd:(BOOL)startAtEnd {
    self.fileURL = url;
    self.offset = startAtEnd ? [attributes[NSFileSize] unsignedLongLongValue] : 0;
    self.fileNumber = attributes[NSFileSystemFileNumber];
    self.prefixFingerprint = [self prefixForURL:url size:[attributes[NSFileSize] unsignedLongLongValue]];
    self.framer = [[RKOutputFramer alloc] init];
    if (!startAtEnd) {
        self.sessionMatched = NO;
        self.sessionConflicted = NO;
        self.foreignMarkerObserved = NO;
    }
}

- (BOOL)readAvailableWithLimit:(NSUInteger)limit {
    NSURL *today = [self todayLogURL];
    NSError *attributeError = nil;
    NSDictionary *attributes = [NSFileManager.defaultManager attributesOfItemAtPath:today.path error:&attributeError];
    if (!attributes || attributeError) return NO;
    if (![today.path isEqualToString:self.fileURL.path]) {
        [self resetForURL:today attributes:attributes startAtEnd:NO];
    }
    unsigned long long size = [attributes[NSFileSize] unsignedLongLongValue];
    NSNumber *number = attributes[NSFileSystemFileNumber];
    NSData *currentPrefix = [self prefixForURL:today size:size];
    BOOL identityChanged = self.fileNumber && number && ![self.fileNumber isEqual:number];
    BOOL prefixChanged = self.prefixFingerprint.length && currentPrefix.length >= self.prefixFingerprint.length &&
                         ![[currentPrefix subdataWithRange:NSMakeRange(0, self.prefixFingerprint.length)] isEqual:self.prefixFingerprint];
    if (identityChanged || prefixChanged || size < self.offset) {
        self.offset = 0;
        self.framer = [[RKOutputFramer alloc] init];
        self.sessionMatched = NO;
        self.sessionConflicted = NO;
        self.foreignMarkerObserved = NO;
    }
    self.fileNumber = number;
    if (!self.prefixFingerprint.length || identityChanged || prefixChanged || size < self.offset || currentPrefix.length > self.prefixFingerprint.length) {
        self.prefixFingerprint = currentPrefix;
    }
    if (size <= self.offset || limit == 0) return NO;
    NSError *error = nil;
    NSFileHandle *handle = [NSFileHandle fileHandleForReadingFromURL:self.fileURL error:&error];
    if (!handle || error || ![handle seekToOffset:self.offset error:&error]) return NO;
    NSUInteger wanted = (NSUInteger)MIN((unsigned long long)limit, size - self.offset);
    NSData *data = [handle readDataUpToLength:wanted error:&error];
    [handle closeAndReturnError:nil];
    if (error) return NO;
    self.offset += data.length;
    if (data.length) [self emitRawLines:[self.framer appendData:data]];
    return data.length > 0 && self.offset < size;
}

- (void)readAvailable {
    [self readAvailableWithLimit:512 * 1024];
}

- (void)start {
    if (self.timer) return;
    self.timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, self.queue);
    dispatch_source_set_timer(self.timer, DISPATCH_TIME_NOW, 200 * NSEC_PER_MSEC, 40 * NSEC_PER_MSEC);
    __weak typeof(self) weakSelf = self;
    dispatch_source_set_event_handler(self.timer, ^{ [weakSelf readAvailable]; });
    dispatch_resume(self.timer);
}

- (void)stopWithCompletion:(dispatch_block_t)completion {
    dispatch_async(self.queue, ^{
        if (self.timer) {
            dispatch_source_cancel(self.timer);
            self.timer = nil;
        }
        [self drainUntilStable:0 deadline:[NSDate dateWithTimeIntervalSinceNow:1.0] completion:completion];
    });
}

- (void)drainUntilStable:(NSUInteger)stableCount deadline:(NSDate *)deadline completion:(dispatch_block_t)completion {
    unsigned long long before = self.offset;
    while ([self readAvailableWithLimit:512 * 1024]) {}
    NSUInteger nextStable = (self.offset == before) ? stableCount + 1 : 0;
    if (nextStable >= 2 || [deadline timeIntervalSinceNow] <= 0) {
        [self emitRawLines:[self.framer finish]];
        dispatch_async(dispatch_get_main_queue(), ^{ if (completion) completion(); });
        return;
    }
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 150 * NSEC_PER_MSEC), self.queue, ^{
        [weakSelf drainUntilStable:nextStable deadline:deadline completion:completion];
    });
}

@end


@implementation RKToolRunner
- (BOOL)running { return self.task.running; }

- (BOOL)run:(NSURL *)executable arguments:(NSArray<NSString *> *)arguments line:(RKLineBlock)line completion:(RKFinishBlock)completion {
    if (self.running) return NO;
    NSTask *task = [[NSTask alloc] init];
    NSPipe *pipe = [NSPipe pipe];
    RKOutputFramer *framer = [[RKOutputFramer alloc] init];
    task.executableURL = executable;
    task.arguments = arguments;
    task.currentDirectoryURL = executable.URLByDeletingLastPathComponent;
    task.standardOutput = pipe;
    task.standardError = pipe;
    NSError *error = nil;
    if (![task launchAndReturnError:&error]) {
        NSString *message = [NSString stringWithFormat:@"启动 upgrade_tool 失败：%@", error.localizedDescription];
        if (line) line(message);
        if (completion) completion(-1, message);
        return NO;
    }
    self.task = task;
    __weak typeof(self) weakSelf = self;
    dispatch_queue_t outputQueue = dispatch_queue_create("com.ifeng.rkdeveloptool.output", DISPATCH_QUEUE_SERIAL);
    dispatch_async(outputQueue, ^{
        @autoreleasepool {
            NSMutableString *allOutput = [NSMutableString string];
            NSFileHandle *handle = pipe.fileHandleForReading;
            while (YES) {
                NSData *data = handle.availableData;
                if (!data.length) break;
                for (NSString *raw in [framer appendData:data]) {
                    NSString *clean = RKStripANSI(raw);
                    [allOutput appendFormat:@"%@\n", clean];
                    dispatch_async(dispatch_get_main_queue(), ^{ if (line) line(clean); });
                }
            }
            for (NSString *raw in [framer finish]) {
                NSString *clean = RKStripANSI(raw);
                [allOutput appendFormat:@"%@\n", clean];
                dispatch_async(dispatch_get_main_queue(), ^{ if (line) line(clean); });
            }
            [task waitUntilExit];
            int status = task.terminationStatus;
            NSString *output = allOutput.copy;
            dispatch_async(dispatch_get_main_queue(), ^{
                typeof(self) selfRef = weakSelf;
                if (!selfRef) return;
                selfRef.task = nil;
                if (completion) completion(status, output);
            });
        }
    });
    return YES;
}

- (void)cancel {
    NSTask *task = self.task;
    if (!task.running) return;
    [task interrupt];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1 * NSEC_PER_SEC)), dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        if (task.running) [task terminate];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2 * NSEC_PER_SEC)), dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
            if (task.running && task.processIdentifier > 0) kill(task.processIdentifier, SIGKILL);
        });
    });
}
@end

static NSDictionary *RKCapture(NSURL *executable, NSArray<NSString *> *arguments) {
    NSTask *task = [[NSTask alloc] init];
    NSPipe *pipe = [NSPipe pipe];
    dispatch_semaphore_t exited = dispatch_semaphore_create(0);
    task.executableURL = executable;
    task.arguments = arguments;
    task.currentDirectoryURL = executable.URLByDeletingLastPathComponent;
    task.standardOutput = pipe;
    task.standardError = pipe;
    task.terminationHandler = ^(NSTask *finishedTask) {
        (void)finishedTask;
        dispatch_semaphore_signal(exited);
    };
    NSError *error = nil;
    if (![task launchAndReturnError:&error]) return @{@"status": @(-1), @"output": error.localizedDescription ?: @"启动失败"};

    NSMutableData *result = [NSMutableData data];
    dispatch_group_t reader = dispatch_group_create();
    dispatch_group_async(reader, dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        while (YES) {
            NSData *chunk = pipe.fileHandleForReading.availableData;
            if (!chunk.length) break;
            [result appendData:chunk];
        }
    });

    BOOL timedOut = dispatch_semaphore_wait(exited, dispatch_time(DISPATCH_TIME_NOW, 10 * NSEC_PER_SEC)) != 0;
    if (timedOut && task.running) {
        [task terminate];
        if (dispatch_semaphore_wait(exited, dispatch_time(DISPATCH_TIME_NOW, 1 * NSEC_PER_SEC)) != 0 && task.running && task.processIdentifier > 0) {
            kill(task.processIdentifier, SIGKILL);
            dispatch_semaphore_wait(exited, dispatch_time(DISPATCH_TIME_NOW, 1 * NSEC_PER_SEC));
        }
    }
    if (dispatch_group_wait(reader, dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC)) != 0) {
        [pipe.fileHandleForReading closeFile];
        dispatch_group_wait(reader, dispatch_time(DISPATCH_TIME_NOW, 1 * NSEC_PER_SEC));
    }

    NSString *output = [[NSString alloc] initWithData:result encoding:NSUTF8StringEncoding] ?: @"";
    if (timedOut) output = [output stringByAppendingString:@"\n设备检测超时，upgrade_tool 已停止。"];
    int status = task.running ? -2 : task.terminationStatus;
    return @{@"status": @(timedOut ? -2 : status), @"output": RKStripANSI(output)};
}

static BOOL RKCaptureSucceeded(NSDictionary *capture) {
    return [capture[@"status"] intValue] == 0 && !RKOutputContainsFailure(capture[@"output"] ?: @"");
}

static BOOL RKDeviceHasUsableLocation(NSDictionary *device) {
    NSString *location = device[@"location"];
    return RKIsValidLocationID(location ?: @"");
}

static BOOL RKIsSameEraseTarget(NSDictionary *expected, NSDictionary *actual) {
    if (!RKDeviceHasUsableLocation(expected) || !RKDeviceHasUsableLocation(actual)) return NO;
    if (![[expected[@"location"] lowercaseString] isEqualToString:[actual[@"location"] lowercaseString]]) return NO;
    if (![[expected[@"vid"] lowercaseString] isEqualToString:[actual[@"vid"] lowercaseString]]) return NO;
    if (![[expected[@"pid"] lowercaseString] isEqualToString:[actual[@"pid"] lowercaseString]]) return NO;
    NSString *expectedSerial = expected[@"serial"] ?: @"";
    NSString *actualSerial = actual[@"serial"] ?: @"";
    if ((expectedSerial.length || actualSerial.length) && ![expectedSerial isEqualToString:actualSerial]) return NO;
    return YES;
}

static NSString *RKFormattedInteger(unsigned long long value) {
    NSNumberFormatter *formatter = [[NSNumberFormatter alloc] init];
    formatter.numberStyle = NSNumberFormatterDecimalStyle;
    formatter.usesGroupingSeparator = YES;
    formatter.maximumFractionDigits = 0;
    return [formatter stringFromNumber:@(value)] ?: [NSString stringWithFormat:@"%llu", value];
}

static NSString *RKIECSizeForBytes(unsigned long long bytes) {
    static NSArray<NSString *> *units;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ units = @[@"B", @"KiB", @"MiB", @"GiB", @"TiB"]; });
    double value = (double)bytes;
    NSUInteger unit = 0;
    while (value >= 1024.0 && unit + 1 < units.count) {
        value /= 1024.0;
        unit++;
    }
    if (unit == 0) return [NSString stringWithFormat:@"%llu B", bytes];
    return [NSString stringWithFormat:@"%.2f %@", value, units[unit]];
}

@interface RKMainWindowController : NSWindowController <NSWindowDelegate, NSTableViewDataSource, NSTableViewDelegate>
- (BOOL)hasActiveWork;
- (void)prepareToTerminateWithCompletion:(dispatch_block_t)completion;
- (void)stopMonitoring;
@end

@interface RKMainWindowController ()
- (void)finishTerminationIfPossible;
@property(nonatomic) NSView *root;
@property(nonatomic) NSView *pageHost;
@property(nonatomic) NSArray<NSView *> *pages;
@property(nonatomic) NSArray<NSButton *> *tabButtons;
@property(nonatomic) NSInteger selectedTab;
@property(nonatomic) RKPanelView *logPanel;
@property(nonatomic) NSScrollView *logScroll;
@property(nonatomic) NSTextView *logText;
@property(nonatomic) NSTextField *logTitle;
@property(nonatomic) NSButton *clearLogButton;
@property(nonatomic) RKPanelView *footer;
@property(nonatomic) NSTextField *deviceStatus;
@property(nonatomic) NSPopUpButton *devicePopup;
@property(nonatomic) NSTextField *operationLabel;
@property(nonatomic) NSProgressIndicator *progress;
@property(nonatomic) NSButton *cancelButton;
@property(nonatomic) RKToolRunner *runner;
@property(nonatomic) RKVendorLogFollower *vendorLogFollower;
@property(nonatomic) NSMutableDictionary<NSString *, NSDictionary *> *recentOperationLines;
@property(nonatomic) NSMutableString *vendorOperationOutput;
@property(nonatomic) BOOL vendorSessionWarningShown;
@property(nonatomic) NSInteger lastLoggedProgress;
@property(nonatomic) BOOL operationActive;
@property(nonatomic) BOOL cancelRequested;
@property(nonatomic) BOOL terminating;
@property(nonatomic) NSUInteger operationGeneration;
@property(nonatomic, copy) dispatch_block_t terminationCompletion;
@property(nonatomic) NSTimer *deviceTimer;
@property(nonatomic) BOOL pollInFlight;
@property(nonatomic) NSArray<NSDictionary *> *devices;
@property(nonatomic) NSURL *firmwareURL;
@property(nonatomic) BOOL firmwareValidated;

@property(nonatomic) NSArray<NSButton *> *upgradeActionButtons;
@property(nonatomic) NSArray<NSTextField *> *infoLabels;
@property(nonatomic) NSArray<NSTextField *> *infoFields;
@property(nonatomic) NSTextField *firmwareLabel;
@property(nonatomic) NSTextField *firmwarePath;
@property(nonatomic) NSButton *firmwareBrowse;
@property(nonatomic) NSButton *noReset;
@property(nonatomic) NSTextField *noResetHelp;
@property(nonatomic) NSTextField *upgradeTip;

@property(nonatomic) NSTextField *downloadSectionTitle;
@property(nonatomic) NSTextField *partitionSchemeLabel;
@property(nonatomic) NSPopUpButton *partitionSchemePopup;
@property(nonatomic) NSButton *partitionImportButton;
@property(nonatomic) NSButton *partitionRenameButton;
@property(nonatomic) NSButton *partitionDeleteButton;
@property(nonatomic) NSTextField *partitionSourceLabel;
@property(nonatomic) NSButton *downloadExecute;
@property(nonatomic) NSButton *devicePartitionButton;
@property(nonatomic) NSButton *partitionClearButton;
@property(nonatomic) NSTableView *partitionTable;
@property(nonatomic) NSScrollView *partitionScroll;
@property(nonatomic) NSTextField *downloadWarning;
@property(nonatomic) NSMutableArray<NSMutableDictionary<NSString *, id> *> *partitionRows;
@property(nonatomic) NSMutableArray<NSMutableDictionary<NSString *, id> *> *partitionSchemes;
@property(nonatomic, copy) NSString *activePartitionSchemeID;
@property(nonatomic) NSURL *activeParameterURL;
@property(nonatomic) NSArray<NSDictionary<NSString *, id> *> *devicePartitionLayout;

@property(nonatomic) NSTextField *advancedTitle;
@property(nonatomic) NSArray<NSButton *> *advancedButtons;
@property(nonatomic) NSTextField *advancedWarning;
@end

@implementation RKMainWindowController

- (instancetype)init {
    NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 1240, 720)
                                                  styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable
                                                    backing:NSBackingStoreBuffered
                                                      defer:NO];
    if ((self = [super initWithWindow:window])) {
        NSString *version = RKApplicationVersion();
        window.title = [version isEqualToString:@"未知"]
            ? @"RKDevelopTool"
            : [NSString stringWithFormat:@"RKDevelopTool v%@", version];
        window.minSize = NSMakeSize(1020, 620);
        window.appearance = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
        window.delegate = self;
        [window center];
        _runner = [[RKToolRunner alloc] init];
        _devices = @[];
        _partitionRows = [NSMutableArray array];
        NSDictionary *library = [NSUserDefaults.standardUserDefaults dictionaryForKey:@"PartitionTableSchemeLibrary"];
        id schemaVersion = library[@"schemaVersion"];
        BOOL supportedSchema = [schemaVersion isKindOfClass:NSNumber.class] &&
            CFGetTypeID((__bridge CFTypeRef)schemaVersion) != CFBooleanGetTypeID() &&
            [schemaVersion isEqualToNumber:@1];
        NSArray *savedSchemes = supportedSchema && [library[@"schemes"] isKindOfClass:NSArray.class]
            ? library[@"schemes"] : nil;
        _partitionSchemes = [NSMutableArray array];
        for (id value in savedSchemes ?: @[]) {
            if (_partitionSchemes.count >= 64) break;
            if ([value isKindOfClass:NSDictionary.class]) [_partitionSchemes addObject:[value mutableCopy]];
        }
        _activePartitionSchemeID = [library[@"activeSchemeID"] isKindOfClass:NSString.class] ? library[@"activeSchemeID"] : nil;
        [self buildInterface];
        [self startMonitoring];
    }
    return self;
}

- (NSURL *)toolURL {
    NSURL *bundled = [NSBundle.mainBundle URLForResource:@"upgrade_tool" withExtension:nil];
    if (bundled && [NSFileManager.defaultManager isExecutableFileAtPath:bundled.path]) return bundled;
#if DEBUG
    NSString *override = NSProcessInfo.processInfo.environment[@"RK_UPGRADE_TOOL"];
    if (override.length && [NSFileManager.defaultManager isExecutableFileAtPath:override]) return [NSURL fileURLWithPath:override];
#endif
    return nil;
}

- (void)buildInterface {
    self.window.backgroundColor = RKCanvas();
    self.root = self.window.contentView;
    self.root.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;

    NSMutableArray *tabs = [NSMutableArray array];
    NSArray *titles = @[@"下载镜像", @"升级固件", @"高级功能"];
    for (NSUInteger i = 0; i < titles.count; i++) {
        RKWindowsButton *button = RKWindowsButtonMake(titles[i], self, @selector(selectTab:));
        button.tabStyle = YES;
        [button setButtonType:NSButtonTypePushOnPushOff];
        button.tag = i;
        [self.root addSubview:button];
        [tabs addObject:button];
    }
    self.tabButtons = tabs;

    self.pageHost = [[RKWindowsWorkspaceView alloc] initWithFrame:NSZeroRect];
    [self.root addSubview:self.pageHost];
    NSView *download = [self buildDownloadPage];
    NSView *upgrade = [self buildUpgradePage];
    NSView *advanced = [self buildAdvancedPage];
    self.pages = @[download, upgrade, advanced];
    for (NSView *page in self.pages) [self.pageHost addSubview:page];

    [self buildLogPanel];
    [self buildFooter];
    [self selectTabIndex:1];
    if (self.activePartitionSchemeID.length) [self restoreActivePartitionScheme];
    [self layoutFrames];

    NSURL *tool = self.toolURL;
    if (tool) {
        [self appendLog:@"已加载由本地构建注入的烧录引擎：upgrade_tool"];
    } else {
        [self appendLog:@"错误：App 内未找到 upgrade_tool。"];
    }
}

- (NSView *)buildUpgradePage {
    NSView *page = [[NSView alloc] initWithFrame:NSZeroRect];
    NSMutableArray *actions = [NSMutableArray array];
    NSArray *actionTitles = @[@"固件", @"升级", @"切换"];
    NSArray *selectors = @[[NSValue valueWithPointer:@selector(chooseFirmware:)], [NSValue valueWithPointer:@selector(startFirmwareUpgrade:)], [NSValue valueWithPointer:@selector(switchDevice:)]];
    for (NSUInteger i = 0; i < actionTitles.count; i++) {
        NSButton *button = RKWindowsButtonMake(actionTitles[i], self, [selectors[i] pointerValue]);
        [page addSubview:button];
        [actions addObject:button];
    }
    self.upgradeActionButtons = actions;
    self.upgradeActionButtons[1].enabled = NO;
    NSMutableArray *labels = [NSMutableArray array];
    NSMutableArray *fields = [NSMutableArray array];
    for (NSString *text in @[@"固件版本:", @"Loader版本:", @"芯片信息:"]) {
        NSTextField *label = RKLabel(text, 14);
        label.font = RKWindowsFont(14, NO);
        label.textColor = RKWindowsText();
        NSTextField *field = RKInput(@"");
        field.stringValue = @"—";
        field.alignment = NSTextAlignmentCenter;
        [page addSubview:label];
        [page addSubview:field];
        [labels addObject:label];
        [fields addObject:field];
    }
    self.infoLabels = labels;
    self.infoFields = fields;
    self.firmwareLabel = RKLabel(@"固件:", 14);
    self.firmwareLabel.font = RKWindowsFont(14, NO);
    self.firmwareLabel.textColor = RKWindowsText();
    self.firmwarePath = RKInput(@"请选择 Rockchip update.img 固件");
    self.firmwareBrowse = RKWindowsButtonMake(@"浏览…", self, @selector(chooseFirmware:));
    self.noReset = [NSButton checkboxWithTitle:@"烧录完成后保持 Loader（不自动重启）" target:nil action:nil];
    self.noReset.font = RKWindowsFont(13, NO);
    self.noReset.state = NSControlStateValueOff;
    self.noReset.toolTip = @"关闭（默认）：烧录完成后设备自动重启。开启：向 upgrade_tool 传递 -noreset，设备保持 Loader 状态。";
    self.noResetHelp = RKLabel(@"默认关闭；开启后传递 -noreset，便于连续调试或后续操作。", 11);
    self.noResetHelp.font = RKWindowsFont(11, NO);
    self.noResetHelp.textColor = [NSColor colorWithCalibratedWhite:0.38 alpha:1];
    self.upgradeTip = [NSTextField wrappingLabelWithString:@"请确认开发板已进入 Loader 或 MaskRom 模式，且电脑只连接一台设备。烧录过程中请勿断电或拔线。"];
    self.upgradeTip.font = RKWindowsFont(12, NO);
    self.upgradeTip.textColor = [NSColor colorWithCalibratedWhite:0.30 alpha:1];
    for (NSView *view in @[self.firmwareLabel, self.firmwarePath, self.firmwareBrowse, self.noReset, self.noResetHelp, self.upgradeTip]) [page addSubview:view];
    return page;
}

- (NSView *)buildDownloadPage {
    NSView *page = [[NSView alloc] initWithFrame:NSZeroRect];
    self.downloadSectionTitle = RKLabel(@"分区表与单分区烧录", 14);
    self.downloadSectionTitle.font = RKWindowsFont(14, YES);
    self.downloadSectionTitle.textColor = RKWindowsText();
    self.partitionSchemeLabel = RKLabel(@"分区表方案:", 13);
    self.partitionSchemeLabel.font = RKWindowsFont(13, NO);
    self.partitionSchemePopup = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:NO];
    self.partitionSchemePopup.bezelStyle = NSBezelStyleRegularSquare;
    self.partitionSchemePopup.font = RKWindowsFont(13, NO);
    self.partitionSchemePopup.focusRingType = NSFocusRingTypeNone;
    self.partitionSchemePopup.target = self;
    self.partitionSchemePopup.action = @selector(partitionSchemeChanged:);
    self.partitionImportButton = RKWindowsButtonMake(@"导入 parameter.txt…", self, @selector(importPartitionTable:));
    self.partitionRenameButton = RKWindowsButtonMake(@"重命名…", self, @selector(renamePartitionScheme:));
    self.partitionDeleteButton = RKWindowsButtonMake(@"删除…", self, @selector(deletePartitionScheme:));
    self.partitionSourceLabel = RKInput(@"尚未导入分区表");
    self.downloadExecute = RKWindowsButtonMake(@"执行选中项", self, @selector(executeSelectedPartitionRows:));
    self.devicePartitionButton = RKWindowsButtonMake(@"设备分区表", self, @selector(loadDevicePartitionTable:));
    self.partitionClearButton = RKWindowsButtonMake(@"清空", self, @selector(clearPartitionRows:));
    for (NSView *view in @[self.downloadSectionTitle, self.partitionSchemeLabel, self.partitionSchemePopup,
                           self.partitionImportButton, self.partitionRenameButton, self.partitionDeleteButton,
                           self.partitionSourceLabel, self.downloadExecute, self.devicePartitionButton,
                           self.partitionClearButton]) [page addSubview:view];

    self.partitionTable = [[NSTableView alloc] initWithFrame:NSZeroRect];
    self.partitionTable.dataSource = self;
    self.partitionTable.delegate = self;
    self.partitionTable.rowHeight = 27;
    self.partitionTable.intercellSpacing = NSMakeSize(0, 0);
    self.partitionTable.gridStyleMask = NSTableViewSolidHorizontalGridLineMask | NSTableViewSolidVerticalGridLineMask;
    self.partitionTable.gridColor = [NSColor colorWithCalibratedWhite:0.80 alpha:1];
    self.partitionTable.backgroundColor = NSColor.whiteColor;
    self.partitionTable.usesAlternatingRowBackgroundColors = NO;
    self.partitionTable.columnAutoresizingStyle = NSTableViewLastColumnOnlyAutoresizingStyle;
    self.partitionTable.target = self;
    self.partitionTable.doubleAction = @selector(partitionRowDoubleClicked:);
    NSArray *columns = @[@[@"number", @"#", @38], @[@"selected", @"✓", @38],
                         @[@"address", @"地址 (LBA)", @112], @[@"size", @"大小 (扇区)", @112],
                         @[@"name", @"名字", @130], @[@"path", @"路径", @300], @[@"browse", @"…", @38]];
    for (NSArray *spec in columns) {
        NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:spec[0]];
        column.title = spec[1];
        column.width = [spec[2] doubleValue];
        column.headerCell.font = RKWindowsFont(12, NO);
        [self.partitionTable addTableColumn:column];
    }
    self.partitionScroll = [[NSScrollView alloc] initWithFrame:NSZeroRect];
    self.partitionScroll.borderType = NSBezelBorder;
    self.partitionScroll.hasVerticalScroller = YES;
    self.partitionScroll.hasHorizontalScroller = YES;
    self.partitionScroll.autohidesScrollers = NO;
    self.partitionScroll.documentView = self.partitionTable;
    [page addSubview:self.partitionScroll];
    self.downloadWarning = [NSTextField wrappingLabelWithString:@"写入前会绑定唯一 Loader 设备，并重新读取 PL 核对分区名、起始 LBA 和大小。Loader 与 Parameter 必须分别单独执行。"];
    self.downloadWarning.textColor = RKDanger();
    self.downloadWarning.font = RKWindowsFont(12, NO);
    [page addSubview:self.downloadWarning];
    [self rebuildPartitionSchemePopup];
    return page;
}

- (NSView *)buildAdvancedPage {
    NSView *page = [[NSView alloc] initWithFrame:NSZeroRect];
    self.advancedTitle = RKLabel(@"设备与 Flash 高级功能", 15);
    self.advancedTitle.font = RKWindowsFont(15, YES);
    [page addSubview:self.advancedTitle];
    NSArray *specs = @[
        @[@"检测设备", @"LD"], @[@"测试设备", @"TD"], @[@"分区列表", @"PL"],
        @[@"读取芯片信息", @"RCI"], @[@"读取 Flash ID", @"RID"], @[@"读取 Flash 信息", @"RFI"],
        @[@"读取序列号", @"RSN"], @[@"读取安全模式", @"RSM"], @[@"读取能力", @"RCB"],
        @[@"复位设备", @"RD"], @[@"切换存储", @"SSD"], @[@"切换 USB3", @"SU3"],
        @[@"下载 Loader…", @"DB_FILE"], @[@"全部擦除 eMMC…", @"ERASE_EMMC"], @[@"解包固件…", @"EXF_FILE"]
    ];
    NSMutableArray *buttons = [NSMutableArray array];
    for (NSArray *spec in specs) {
        NSButton *button = RKWindowsButtonMake(spec[0], self, @selector(runAdvanced:));
        button.identifier = spec[1];
        [page addSubview:button];
        [buttons addObject:button];
    }
    self.advancedButtons = buttons;
    self.advancedWarning = [NSTextField wrappingLabelWithString:@"警告：“全部擦除 eMMC”会永久删除当前 eMMC 用户区的所有 LBA 数据，不会自动写入固件。"];
    self.advancedWarning.textColor = RKDanger();
    self.advancedWarning.font = RKWindowsFont(13, YES);
    [page addSubview:self.advancedWarning];
    return page;
}

- (void)buildLogPanel {
    self.logPanel = [[RKPanelView alloc] initWithFrame:NSZeroRect];
    [self.root addSubview:self.logPanel];
    self.logTitle = RKLabel(@"运行日志", 13);
    self.logTitle.font = [NSFont boldSystemFontOfSize:13];
    [self.logPanel addSubview:self.logTitle];
    self.clearLogButton = RKButton(@"清空", self, @selector(clearLog:));
    self.clearLogButton.bezelStyle = NSBezelStyleInline;
    self.clearLogButton.font = [NSFont systemFontOfSize:12];
    [self.logPanel addSubview:self.clearLogButton];
    self.logText = [[NSTextView alloc] initWithFrame:NSZeroRect];
    self.logText.editable = NO;
    self.logText.selectable = YES;
    self.logText.font = [NSFont monospacedSystemFontOfSize:12 weight:NSFontWeightRegular];
    self.logText.backgroundColor = NSColor.whiteColor;
    self.logText.textColor = NSColor.textColor;
    self.logText.textContainerInset = NSMakeSize(6, 6);
    self.logScroll = [[NSScrollView alloc] initWithFrame:NSZeroRect];
    self.logScroll.borderType = NSBezelBorder;
    self.logScroll.hasVerticalScroller = YES;
    self.logScroll.autohidesScrollers = NO;
    self.logScroll.documentView = self.logText;
    [self.logPanel addSubview:self.logScroll];
}

- (void)buildFooter {
    self.footer = [[RKPanelView alloc] initWithFrame:NSZeroRect];
    [self.root addSubview:self.footer];
    self.deviceStatus = RKLabel(@"没有发现设备", 16);
    self.deviceStatus.font = [NSFont boldSystemFontOfSize:16];
    self.deviceStatus.textColor = RKDanger();
    self.deviceStatus.alignment = NSTextAlignmentCenter;
    [self.footer addSubview:self.deviceStatus];
    self.devicePopup = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:NO];
    [self.devicePopup addItemWithTitle:@"请连接 Rockchip USB 设备"];
    self.devicePopup.enabled = NO;
    [self.footer addSubview:self.devicePopup];
    self.operationLabel = RKLabel(@"准备就绪", 12);
    [self.footer addSubview:self.operationLabel];
    self.cancelButton = RKButton(@"取消", self, @selector(cancelOperation:));
    self.cancelButton.enabled = NO;
    [self.footer addSubview:self.cancelButton];
    self.progress = [[NSProgressIndicator alloc] initWithFrame:NSZeroRect];
    self.progress.style = NSProgressIndicatorStyleBar;
    self.progress.minValue = 0;
    self.progress.maxValue = 100;
    [self.footer addSubview:self.progress];
}

- (void)windowDidResize:(NSNotification *)notification { [self layoutFrames]; }

- (void)layoutFrames {
    CGFloat width = self.root.bounds.size.width;
    CGFloat height = self.root.bounds.size.height;
    CGFloat margin = 14, gap = 10, footerHeight = 58, workY = 76, topMargin = 12;
    CGFloat workHeight = MAX(450, height - workY - topMargin);
    CGFloat logWidth = MAX(355, floor(width * 0.37));
    CGFloat leftWidth = width - margin * 2 - gap - logWidth;
    CGFloat tabHeight = 31;
    NSArray<NSNumber *> *tabWidths = @[@86, @94, @86];
    CGFloat tabX = margin;
    for (NSUInteger i = 0; i < self.tabButtons.count; i++) {
        CGFloat tabWidth = tabWidths[i].doubleValue;
        self.tabButtons[i].frame = NSMakeRect(tabX, workY + workHeight - tabHeight, tabWidth, tabHeight);
        tabX += tabWidth - 1;
    }
    self.pageHost.frame = NSMakeRect(margin, workY, leftWidth, workHeight - tabHeight + 1);
    for (NSView *page in self.pages) page.frame = NSInsetRect(self.pageHost.bounds, 1, 1);
    self.logPanel.frame = NSMakeRect(margin + leftWidth + gap, workY, logWidth, workHeight);
    self.logTitle.frame = NSMakeRect(9, workHeight - 29, 160, 20);
    self.clearLogButton.frame = NSMakeRect(logWidth - 58, workHeight - 31, 48, 22);
    self.logScroll.frame = NSMakeRect(8, 8, logWidth - 16, workHeight - 42);
    self.footer.frame = NSMakeRect(margin, 9, width - margin * 2, footerHeight);
    CGFloat fw = self.footer.bounds.size.width;
    self.deviceStatus.frame = NSMakeRect(10, 29, 310, 24);
    self.devicePopup.frame = NSMakeRect(330, 29, 245, 25);
    self.cancelButton.frame = NSMakeRect(fw - 76, 27, 66, 28);
    self.operationLabel.frame = NSMakeRect(588, 31, MAX(100, fw - 680), 20);
    self.progress.frame = NSMakeRect(10, 8, fw - 20, 13);
    [self layoutUpgradePage:self.pages[1]];
    [self layoutDownloadPage:self.pages[0]];
    [self layoutAdvancedPage:self.pages[2]];
}

- (void)layoutUpgradePage:(NSView *)page {
    CGFloat width = page.bounds.size.width, height = page.bounds.size.height;
    CGFloat actionWidth = MIN(108, MAX(86, floor(width * 0.124)));
    for (NSUInteger i = 0; i < self.upgradeActionButtons.count; i++) self.upgradeActionButtons[i].frame = NSMakeRect(20 + i * actionWidth, height - 56, actionWidth, 40);
    CGFloat columnWidth = (width - 56) / 3.0;
    CGFloat x = 28, y = height - 130;
    NSArray *labelWidths = @[@92, @104, @88];
    NSArray *fieldWidths = @[@78, @76, @88];
    for (NSInteger i = 0; i < 3; i++) {
        CGFloat lw = [labelWidths[i] doubleValue], fw = [fieldWidths[i] doubleValue];
        self.infoLabels[i].frame = NSMakeRect(x, y + 3, lw, 22);
        self.infoFields[i].frame = NSMakeRect(x + lw, y, fw, 27);
        x += columnWidth;
    }
    self.firmwareLabel.frame = NSMakeRect(28, height - 188, 62, 24);
    self.firmwarePath.frame = NSMakeRect(92, height - 190, MAX(240, width - 202), 30);
    self.firmwareBrowse.frame = NSMakeRect(width - 100, height - 190, 80, 30);
    self.noReset.frame = NSMakeRect(90, height - 225, MIN(360, width - 110), 23);
    self.noResetHelp.frame = NSMakeRect(108, height - 246, width - 128, 18);
    self.upgradeTip.frame = NSMakeRect(28, height - 286, width - 56, 32);
}

- (void)layoutDownloadPage:(NSView *)page {
    CGFloat width = page.bounds.size.width, height = page.bounds.size.height;
    CGFloat left = 18;
    self.downloadSectionTitle.frame = NSMakeRect(left, height - 34, width - 36, 20);
    self.partitionSchemeLabel.frame = NSMakeRect(left, height - 68, 90, 22);
    CGFloat deleteWidth = 70, renameWidth = 78, importWidth = 142;
    CGFloat popupRight = width - left - importWidth - renameWidth - deleteWidth - 24;
    self.partitionSchemePopup.frame = NSMakeRect(left + 92, height - 72, MAX(170, popupRight - left - 92), 28);
    self.partitionImportButton.frame = NSMakeRect(width - left - importWidth - renameWidth - deleteWidth - 16, height - 72, importWidth, 29);
    self.partitionRenameButton.frame = NSMakeRect(width - left - renameWidth - deleteWidth - 8, height - 72, renameWidth, 29);
    self.partitionDeleteButton.frame = NSMakeRect(width - left - deleteWidth, height - 72, deleteWidth, 29);
    self.partitionSourceLabel.frame = NSMakeRect(left, height - 108, width - 36, 27);
    CGFloat tableTop = height - 116;
    CGFloat tableBottom = 92;
    self.partitionScroll.frame = NSMakeRect(left, tableBottom, width - 36, tableTop - tableBottom);
    self.downloadExecute.frame = NSMakeRect(left, 54, 116, 29);
    self.devicePartitionButton.frame = NSMakeRect(left + 126, 54, 116, 29);
    self.partitionClearButton.frame = NSMakeRect(left + 252, 54, 78, 29);
    self.downloadWarning.frame = NSMakeRect(left + 2, 10, width - 40, 36);
    NSTableColumn *pathColumn = [self.partitionTable tableColumnWithIdentifier:@"path"];
    CGFloat fixed = 38 + 38 + 112 + 112 + 130 + 38;
    pathColumn.width = MAX(220, width - 36 - fixed - 12);
}

- (void)layoutAdvancedPage:(NSView *)page {
    CGFloat width = page.bounds.size.width, height = page.bounds.size.height;
    self.advancedTitle.frame = NSMakeRect(20, height - 44, width - 40, 24);
    CGFloat buttonWidth = MIN(150, (width - 52) / 3.0);
    for (NSUInteger i = 0; i < self.advancedButtons.count; i++) {
        NSUInteger row = i / 3, col = i % 3;
        self.advancedButtons[i].frame = NSMakeRect(18 + col * (buttonWidth + 8), height - 76 - row * 38, buttonWidth, 30);
    }
    self.advancedWarning.frame = NSMakeRect(18, MAX(16, height - 275), width - 36, 34);
}

- (void)selectTab:(NSButton *)sender { [self selectTabIndex:sender.tag]; }
- (void)selectTabIndex:(NSInteger)index {
    self.selectedTab = index;
    NSUInteger selectedIndex = (NSUInteger)index;
    for (NSUInteger i = 0; i < self.tabButtons.count; i++) {
        NSButton *button = self.tabButtons[i];
        button.state = i == selectedIndex ? NSControlStateValueOn : NSControlStateValueOff;
        button.font = RKWindowsFont(14, i == selectedIndex);
        button.contentTintColor = nil;
        [button setNeedsDisplay:YES];
    }
    for (NSUInteger i = 0; i < self.pages.count; i++) self.pages[i].hidden = i != selectedIndex;
}

- (NSURL *)openFileWithTitle:(NSString *)title types:(NSArray<NSString *> *)types {
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.title = title;
    panel.canChooseFiles = YES;
    panel.canChooseDirectories = NO;
    panel.allowsMultipleSelection = NO;
    panel.allowedFileTypes = types;
    return [panel runModal] == NSModalResponseOK ? panel.URL : nil;
}

- (BOOL)confirmTitle:(NSString *)title message:(NSString *)message action:(NSString *)action critical:(BOOL)critical {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.alertStyle = critical ? NSAlertStyleCritical : NSAlertStyleWarning;
    alert.messageText = title;
    alert.informativeText = message;
    [alert addButtonWithTitle:action];
    [alert addButtonWithTitle:@"取消"];
    return [alert runModal] == NSAlertFirstButtonReturn;
}

- (BOOL)validateReadableFile:(NSURL *)url error:(NSString **)message {
    if (!url.isFileURL || !url.path.length) {
        if (message) *message = @"未选择有效的本地文件。";
        return NO;
    }
    NSError *error = nil;
    NSDictionary *attributes = [NSFileManager.defaultManager attributesOfItemAtPath:url.path error:&error];
    BOOL regular = [attributes[NSFileType] isEqualToString:NSFileTypeRegular];
    BOOL readable = [NSFileManager.defaultManager isReadableFileAtPath:url.path];
    unsigned long long size = [attributes[NSFileSize] unsignedLongLongValue];
    if (!regular || !readable || size == 0) {
        if (message) *message = [NSString stringWithFormat:@"文件不存在、不可读或内容为空：\n%@", url.path];
        return NO;
    }
    return YES;
}

- (void)chooseFirmware:(id)sender {
    NSURL *url = [self openFileWithTitle:@"选择 Rockchip 整包固件" types:@[@"img"]];
    if (!url) return;
    NSString *fileError = nil;
    if (![self validateReadableFile:url error:&fileError]) { [self showError:fileError]; return; }
    self.firmwareURL = url;
    self.firmwareValidated = NO;
    self.upgradeActionButtons[1].enabled = NO;
    self.firmwarePath.stringValue = url.path;
    for (NSTextField *field in self.infoFields) field.stringValue = @"校验中";
    [self appendLog:[NSString stringWithFormat:@"已选择固件：%@", url.path]];
    __weak typeof(self) weakSelf = self;
    [self runOperation:@"读取固件信息" arguments:@[@"SFI", url.path] completion:^(NSString *output, BOOL success) {
        typeof(self) selfRef = weakSelf;
        if (!selfRef) return;
        NSDictionary *fields = RKParseFirmwareFields(output);
        BOOL updateFirmware = [output rangeOfString:@"Type:Update Firmware" options:NSCaseInsensitiveSearch].location != NSNotFound;
        selfRef.firmwareValidated = success && updateFirmware;
        selfRef.upgradeActionButtons[1].enabled = selfRef.firmwareValidated;
        selfRef.infoFields[0].stringValue = fields[@"firmware"] ?: (selfRef.firmwareValidated ? @"已识别" : @"—");
        selfRef.infoFields[1].stringValue = fields[@"loader"] ?: @"—";
        selfRef.infoFields[2].stringValue = fields[@"chip"] ?: @"—";
        if (selfRef.firmwareValidated) {
            [selfRef appendLog:@"✓ 固件格式校验通过：Update Firmware"];
        } else {
            [selfRef appendLog:@"✗ 固件校验未通过，已禁止执行 UF"];
            [selfRef showError:@"所选 .img 不是有效的 Rockchip Update Firmware，或 SFI 读取失败。为防止 upgrade_tool 崩溃或误写，已禁止升级。"];
        }
    }];
}

- (void)startFirmwareUpgrade:(id)sender {
    if (!self.firmwareURL) { [self chooseFirmware:nil]; return; }
    if (!self.firmwareValidated) { [self showError:@"固件尚未通过 SFI 格式校验，不能开始升级。请重新选择正确的 update.img。"]; return; }
    NSString *fileError = nil;
    if (![self validateReadableFile:self.firmwareURL error:&fileError]) { self.firmwareValidated = NO; self.upgradeActionButtons[1].enabled = NO; [self showError:fileError]; return; }
    BOOL keepLoader = self.noReset.state == NSControlStateValueOn;
    NSString *resetNote = keepLoader ? @"\n\n已选择“保持 Loader”：写入成功后设备不会自动重启。" : @"\n\n写入成功后设备将自动重启。";
    NSString *message = [NSString stringWithFormat:@"即将把 %@ 写入 Rockchip 设备。烧录期间断电或拔线可能导致设备无法启动。%@", self.firmwareURL.lastPathComponent, resetNote];
    if (![self confirmTitle:@"确认升级整包固件？" message:message action:@"开始升级" critical:NO]) return;
    NSMutableArray *args = [NSMutableArray arrayWithObjects:@"UF", self.firmwareURL.path, nil];
    if (keepLoader) [args addObject:@"-noreset"];
    [self preflightAndRun:@"升级固件" arguments:args];
}

- (void)switchDevice:(id)sender {
    (void)sender;
    if (![self confirmTitle:@"确认切换设备模式？" message:@"将执行 upgrade_tool SD。设备的 USB 模式可能立即变化，请确保开发板支持该操作。" action:@"切换" critical:NO]) return;
    [self preflightAndRun:@"切换设备" arguments:@[@"SD"]];
}

static const NSUInteger RKMaximumParameterTextBytes = 1024 * 1024;

- (void)persistPartitionSchemes {
    NSDictionary *library = @{ @"schemaVersion": @1,
                               @"activeSchemeID": self.activePartitionSchemeID ?: @"",
                               @"schemes": self.partitionSchemes ?: @[] };
    [NSUserDefaults.standardUserDefaults setObject:library forKey:@"PartitionTableSchemeLibrary"];
}

- (NSMutableDictionary<NSString *, id> *)activePartitionScheme {
    if (!self.activePartitionSchemeID.length) return nil;
    for (NSMutableDictionary *scheme in self.partitionSchemes) {
        if ([scheme[@"id"] isEqualToString:self.activePartitionSchemeID]) return scheme;
    }
    return nil;
}

- (BOOL)isValidPartitionScheme:(NSDictionary *)scheme {
    if (![scheme isKindOfClass:NSDictionary.class]) return NO;
    NSString *identifier = scheme[@"id"], *name = scheme[@"displayName"], *text = scheme[@"parameterText"];
    if (![identifier isKindOfClass:NSString.class] || ![[NSUUID alloc] initWithUUIDString:identifier]) return NO;
    if (![name isKindOfClass:NSString.class] || !name.length || name.length > 80 ||
        [name rangeOfCharacterFromSet:NSCharacterSet.controlCharacterSet].location != NSNotFound ||
        ![name isEqualToString:[name stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet]]) return NO;
    if (![text isKindOfClass:NSString.class] || !text.length || [text lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > RKMaximumParameterTextBytes) return NO;
    NSString *sourceFilename = scheme[@"sourceFilename"];
    if (sourceFilename && (![sourceFilename isKindOfClass:NSString.class] || sourceFilename.length > 255 ||
                           [sourceFilename rangeOfCharacterFromSet:NSCharacterSet.controlCharacterSet].location != NSNotFound)) return NO;
    if (scheme[@"createdAt"] && ![scheme[@"createdAt"] isKindOfClass:NSNumber.class]) return NO;
    if (scheme[@"updatedAt"] && ![scheme[@"updatedAt"] isKindOfClass:NSNumber.class]) return NO;
    return RKParseParameterPartitions(text).count > 0;
}

- (NSString *)canonicalPartitionSchemeName:(NSString *)name {
    NSString *trimmed = [name stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    return trimmed.precomposedStringWithCanonicalMapping.lowercaseString;
}

- (void)rebuildPartitionSchemePopup {
    if (!self.partitionSchemePopup) return;
    NSMutableSet<NSString *> *identifiers = [NSMutableSet set], *names = [NSMutableSet set];
    NSMutableArray<NSMutableDictionary<NSString *, id> *> *valid = [NSMutableArray array];
    for (NSDictionary *scheme in self.partitionSchemes) {
        if (valid.count >= 64) break;
        NSString *identifier = scheme[@"id"];
        NSString *canonicalName = [self canonicalPartitionSchemeName:scheme[@"displayName"] ?: @""];
        if (![self isValidPartitionScheme:scheme] || [identifiers containsObject:identifier] || [names containsObject:canonicalName]) continue;
        [identifiers addObject:identifier];
        [names addObject:canonicalName];
        [valid addObject:[scheme mutableCopy]];
    }
    self.partitionSchemes = valid;
    if (self.activePartitionSchemeID.length && ![identifiers containsObject:self.activePartitionSchemeID]) self.activePartitionSchemeID = nil;
    [self.partitionSchemePopup removeAllItems];
    [self.partitionSchemePopup addItemWithTitle:@"选择已保存的分区表方案…"];
    self.partitionSchemePopup.itemArray.firstObject.representedObject = @"";
    NSInteger selected = 0;
    for (NSMutableDictionary *scheme in self.partitionSchemes) {
        [self.partitionSchemePopup addItemWithTitle:scheme[@"displayName"]];
        NSMenuItem *item = self.partitionSchemePopup.itemArray.lastObject;
        item.representedObject = scheme[@"id"];
        if ([scheme[@"id"] isEqualToString:self.activePartitionSchemeID]) selected = self.partitionSchemePopup.numberOfItems - 1;
    }
    [self.partitionSchemePopup selectItemAtIndex:selected];
    BOOL hasActive = selected > 0;
    self.partitionRenameButton.enabled = hasActive;
    self.partitionDeleteButton.enabled = hasActive;
    [self persistPartitionSchemes];
}

- (NSString *)parameterTextAtURL:(NSURL *)url
                        encoding:(NSString **)encodingName
                           bytes:(NSUInteger *)byteCount
                           error:(NSString **)message {
    if (encodingName) *encodingName = nil;
    if (byteCount) *byteCount = 0;
    if (message) *message = nil;

    NSError *error = nil;
    NSDictionary *attributes = [NSFileManager.defaultManager attributesOfItemAtPath:url.path error:&error];
    unsigned long long size = [attributes[NSFileSize] unsignedLongLongValue];
    if (byteCount && !error && size <= NSUIntegerMax) *byteCount = (NSUInteger)size;
    if (error || size == 0 || size > RKMaximumParameterTextBytes) {
        if (message) *message = size > RKMaximumParameterTextBytes ? @"parameter.txt 超过 1 MiB 安全上限。" : @"parameter.txt 不存在、不可读或为空。";
        return nil;
    }
    if ([url.lastPathComponent hasPrefix:@"._"]) {
        if (encodingName) *encodingName = @"AppleDouble 元数据（非文本）";
        if (message) *message = @"选到了 macOS 元数据伴随文件，请选择不带 “._” 的 parameter.txt。";
        return nil;
    }
    NSData *data = [NSData dataWithContentsOfURL:url options:0 error:&error];
    if (!data || error) {
        if (message) *message = error
            ? [NSString stringWithFormat:@"无法读取 parameter.txt（系统错误代码 %ld）。", (long)error.code]
            : @"无法读取 parameter.txt。";
        return nil;
    }
    if (byteCount) *byteCount = data.length;
    if (data.length == 0 || data.length > RKMaximumParameterTextBytes) {
        if (message) *message = data.length > RKMaximumParameterTextBytes
            ? @"读取后发现 parameter.txt 超过 1 MiB 安全上限，已拒绝导入。"
            : @"parameter.txt 为空。";
        return nil;
    }

    const unsigned char *bytes = data.bytes;
    if (data.length >= 4) {
        uint32_t magic = ((uint32_t)bytes[0] << 24) | ((uint32_t)bytes[1] << 16) |
                         ((uint32_t)bytes[2] << 8) | (uint32_t)bytes[3];
        if (magic == 0x00051607U || magic == 0x00051600U) {
            if (encodingName) *encodingName = magic == 0x00051607U
                ? @"AppleDouble 元数据（非文本）"
                : @"AppleSingle 元数据（非文本）";
            if (message) *message = @"选到了 macOS 元数据伴随文件，请选择不带 “._” 的 parameter.txt。";
            return nil;
        }
    }
    NSUInteger offset = 0;
    NSStringEncoding encoding = NSUTF8StringEncoding;
    NSString *detectedEncoding = nil;
    if (data.length >= 3 && bytes[0] == 0xef && bytes[1] == 0xbb && bytes[2] == 0xbf) {
        offset = 3;
        detectedEncoding = @"UTF-8 (BOM)";
    } else if (data.length >= 2 && bytes[0] == 0xff && bytes[1] == 0xfe) {
        offset = 2;
        encoding = NSUTF16LittleEndianStringEncoding;
        detectedEncoding = @"UTF-16 LE (BOM)";
    } else if (data.length >= 2 && bytes[0] == 0xfe && bytes[1] == 0xff) {
        offset = 2;
        encoding = NSUTF16BigEndianStringEncoding;
        detectedEncoding = @"UTF-16 BE (BOM)";
    }

    NSData *payload = offset ? [data subdataWithRange:NSMakeRange(offset, data.length - offset)] : data;
    NSString *text = nil;
    if (detectedEncoding) {
        text = [[NSString alloc] initWithData:payload encoding:encoding];
    } else {
        text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
        if (text) {
            BOOL isASCII = YES;
            for (NSUInteger index = 0; index < data.length; index++) {
                if (bytes[index] >= 0x80) { isASCII = NO; break; }
            }
            detectedEncoding = isASCII ? @"UTF-8 / ASCII" : @"UTF-8";
        }
    }
    if (!text && !detectedEncoding) {
        NSStringEncoding gb18030 = CFStringConvertEncodingToNSStringEncoding(kCFStringEncodingGB_18030_2000);
        text = [[NSString alloc] initWithData:data encoding:gb18030];
        if (text) detectedEncoding = @"GB18030";
    }
    if (encodingName) *encodingName = detectedEncoding;
    if (!text.length) {
        if (message) *message = detectedEncoding
            ? [NSString stringWithFormat:@"parameter.txt 使用了 %@ 标记，但文本内容无法解码或为空。", detectedEncoding]
            : @"parameter.txt 文本编码无法识别（已尝试 UTF-8 和 GB18030）。";
        return nil;
    }
    unichar nulCharacter = 0;
    NSString *nulString = [NSString stringWithCharacters:&nulCharacter length:1];
    if ([text rangeOfString:nulString].location != NSNotFound) {
        if (message) *message = @"parameter.txt 解码后包含 NUL 字符，可能不是有效文本文件，已拒绝导入。";
        return nil;
    }
    return text;
}

- (NSString *)defaultSchemeNameForText:(NSString *)text sourceURL:(NSURL *)url {
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"(?im)^\\s*MACHINE_MODEL\\s*:\\s*([^\\r\\n]+)" options:0 error:nil];
    NSTextCheckingResult *match = [regex firstMatchInString:text options:0 range:NSMakeRange(0, text.length)];
    if (match.numberOfRanges > 1) {
        NSString *model = [[text substringWithRange:[match rangeAtIndex:1]] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
        if (model.length) return [model substringToIndex:MIN((NSUInteger)80, model.length)];
    }
    NSString *base = url.URLByDeletingPathExtension.lastPathComponent;
    return ([base caseInsensitiveCompare:@"parameter"] == NSOrderedSame || !base.length) ? @"新分区表方案" : base;
}

- (BOOL)partitionSchemeNameExists:(NSString *)name excludingID:(NSString *)excludedID {
    NSString *wanted = [self canonicalPartitionSchemeName:name];
    for (NSDictionary *scheme in self.partitionSchemes) {
        if (excludedID.length && [scheme[@"id"] isEqualToString:excludedID]) continue;
        if ([[self canonicalPartitionSchemeName:scheme[@"displayName"]] isEqualToString:wanted]) return YES;
    }
    return NO;
}

- (NSString *)promptForSchemeName:(NSString *)suggested excludingID:(NSString *)excludedID title:(NSString *)title {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = title;
    alert.informativeText = @"方案名称用于下次直接恢复这份 parameter 内容，不依赖原文件路径。";
    NSTextField *input = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 360, 24)];
    input.stringValue = suggested ?: @"";
    alert.accessoryView = input;
    [alert addButtonWithTitle:@"保存"];
    [alert addButtonWithTitle:@"取消"];
    if ([alert runModal] != NSAlertFirstButtonReturn) return nil;
    NSString *name = [input.stringValue stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (!name.length || name.length > 80 || [name rangeOfCharacterFromSet:NSCharacterSet.controlCharacterSet].location != NSNotFound) {
        [self showError:@"方案名称必须为 1–80 个字符，且不能包含控制字符。"]; return nil;
    }
    if ([self partitionSchemeNameExists:name excludingID:excludedID]) { [self showError:@"已存在同名方案（名称不区分大小写）。"]; return nil; }
    return name;
}

- (NSURL *)parameterDirectoryURLForSchemeID:(NSString *)identifier {
    if (![[NSUUID alloc] initWithUUIDString:identifier ?: @""]) return nil;
    NSURL *support = [NSFileManager.defaultManager URLsForDirectory:NSApplicationSupportDirectory inDomains:NSUserDomainMask].firstObject;
    return [[[support URLByAppendingPathComponent:@"RKDevelopTool" isDirectory:YES]
             URLByAppendingPathComponent:@"PartitionSchemes" isDirectory:YES]
            URLByAppendingPathComponent:identifier isDirectory:YES];
}

- (NSURL *)materializedParameterURLForScheme:(NSDictionary *)scheme {
    if (![self isValidPartitionScheme:scheme]) return nil;
    NSURL *directory = [self parameterDirectoryURLForSchemeID:scheme[@"id"]];
    if (!directory) return nil;
    NSError *error = nil;
    if (![NSFileManager.defaultManager createDirectoryAtURL:directory withIntermediateDirectories:YES attributes:nil error:&error]) return nil;
    NSURL *url = [directory URLByAppendingPathComponent:@"parameter.txt" isDirectory:NO];
    NSData *data = [scheme[@"parameterText"] dataUsingEncoding:NSUTF8StringEncoding];
    if (![data writeToURL:url options:NSDataWritingAtomic error:&error]) return nil;
    return url;
}

- (NSURL *)autoImageForName:(NSString *)name kind:(NSString *)kind directory:(NSURL *)directory {
    if (!directory) return nil;
    NSArray<NSURL *> *files = [NSFileManager.defaultManager contentsOfDirectoryAtURL:directory includingPropertiesForKeys:nil options:NSDirectoryEnumerationSkipsHiddenFiles error:nil];
    NSMutableDictionary<NSString *, NSURL *> *byName = [NSMutableDictionary dictionary];
    for (NSURL *file in files) if (file.lastPathComponent.length) byName[file.lastPathComponent.lowercaseString] = file;
    if ([kind isEqualToString:@"loader"]) {
        NSMutableArray<NSURL *> *exactMatches = [NSMutableArray array];
        for (NSURL *file in files) if ([file.lastPathComponent caseInsensitiveCompare:@"MiniLoaderAll.bin"] == NSOrderedSame) [exactMatches addObject:file];
        return exactMatches.count == 1 ? exactMatches.firstObject : nil;
    }
    NSMutableArray<NSString *> *bases = [NSMutableArray arrayWithObject:name.lowercaseString];
    if ([name.lowercaseString hasSuffix:@"_a"] || [name.lowercaseString hasSuffix:@"_b"]) [bases addObject:[name substringToIndex:name.length - 2].lowercaseString];
    for (NSString *base in bases) {
        for (NSString *extension in @[@"img", @"bin"]) {
            NSURL *candidate = byName[[NSString stringWithFormat:@"%@.%@", base, extension]];
            if (candidate) return candidate;
        }
    }
    return nil;
}

- (void)installPartitionRowsFromLayout:(NSArray<NSDictionary<NSString *, id> *> *)layout
                           parameterURL:(NSURL *)parameterURL
                       sourceDirectory:(NSURL *)sourceDirectory
                            sourceText:(NSString *)sourceText {
    [self.partitionRows removeAllObjects];
    NSURL *loader = [self autoImageForName:@"Loader" kind:@"loader" directory:sourceDirectory];
    [self.partitionRows addObject:[@{ @"kind": @"loader", @"selected": @NO, @"name": @"Loader",
                                      @"path": loader.path ?: @"" } mutableCopy]];
    if (parameterURL) {
        [self.partitionRows addObject:[@{ @"kind": @"parameter", @"selected": @NO, @"name": @"Parameter",
                                          @"path": parameterURL.path ?: @"" } mutableCopy]];
    }
    for (NSDictionary *partition in layout) {
        NSString *name = partition[@"name"];
        NSNumber *partitionSize = partition[@"size"] ?: @0;
        BOOL grow = [partition[@"grow"] boolValue] || partitionSize.unsignedLongLongValue == UINT32_MAX;
        NSURL *image = [self autoImageForName:name kind:@"partition" directory:sourceDirectory];
        [self.partitionRows addObject:[@{ @"kind": @"partition", @"selected": @NO,
                                          @"name": name ?: @"", @"start": partition[@"start"] ?: @0,
                                          @"size": partitionSize, @"grow": @(grow),
                                          @"path": image.path ?: @"", @"layout": partition } mutableCopy]];
    }
    self.partitionSourceLabel.stringValue = sourceText ?: @"";
    [self.partitionTable reloadData];
}

- (void)invalidatePartitionWorkspace {
    [self.partitionRows removeAllObjects];
    self.activeParameterURL = nil;
    self.devicePartitionLayout = nil;
    self.partitionSourceLabel.stringValue = @"";
    [self.partitionTable reloadData];
}

- (BOOL)partitionWorkspaceIsBusy {
    return self.terminating || self.pollInFlight || self.operationActive || self.runner.running;
}

- (BOOL)rejectBusyPartitionWorkspaceChange {
    if (![self partitionWorkspaceIsBusy]) return NO;
    [self showError:@"当前正在检测设备、校验分区表或执行烧录，不能切换方案、修改勾选或替换文件。"];
    return YES;
}

- (void)restoreActivePartitionScheme {
    NSMutableDictionary *scheme = [self activePartitionScheme];
    if (!scheme || ![self isValidPartitionScheme:scheme]) {
        [self invalidatePartitionWorkspace];
        self.activePartitionSchemeID = nil;
        [self rebuildPartitionSchemePopup];
        return;
    }
    NSArray *layout = RKParseParameterPartitions(scheme[@"parameterText"]);
    NSURL *parameterURL = layout.count ? [self materializedParameterURLForScheme:scheme] : nil;
    if (!layout.count || !parameterURL) {
        [self invalidatePartitionWorkspace];
        [self showError:@"已保存方案的 parameter 内容无法解析或复制，已拒绝加载。"];
        self.activePartitionSchemeID = nil;
        [self rebuildPartitionSchemePopup];
        return;
    }
    self.activeParameterURL = parameterURL;
    self.devicePartitionLayout = nil;
    NSString *source = [NSString stringWithFormat:@"方案：%@    原文件：%@    已从内置副本恢复",
                        scheme[@"displayName"], scheme[@"sourceFilename"] ?: @"parameter.txt"];
    [self installPartitionRowsFromLayout:layout parameterURL:parameterURL sourceDirectory:nil sourceText:source];
    [self appendLog:[NSString stringWithFormat:@"已加载分区表方案“%@”，共 %ld 个分区。", scheme[@"displayName"], (long)layout.count]];
}

- (void)partitionSchemeChanged:(id)sender {
    (void)sender;
    if ([self rejectBusyPartitionWorkspaceChange]) { [self rebuildPartitionSchemePopup]; return; }
    NSString *identifier = self.partitionSchemePopup.selectedItem.representedObject;
    [self invalidatePartitionWorkspace];
    self.activePartitionSchemeID = identifier.length ? identifier : nil;
    [self persistPartitionSchemes];
    [self rebuildPartitionSchemePopup];
    if (self.activePartitionSchemeID) [self restoreActivePartitionScheme];
    else [self clearPartitionRows:nil];
}

- (void)importPartitionTable:(id)sender {
    (void)sender;
    if ([self rejectBusyPartitionWorkspaceChange]) return;
    if (self.partitionSchemes.count >= 64) { [self showError:@"分区表方案库最多保存 64 个方案，请先删除不再使用的方案。"]; return; }
    NSURL *url = [self openFileWithTitle:@"导入 Rockchip parameter.txt" types:@[@"txt"]];
    if (!url) return;
    NSString *filename = RKSafeDisplayFilename(url);
    NSString *displayPath = RKSafeDisplayPath(url);
    NSString *errorMessage = nil;
    NSString *encodingName = nil;
    NSUInteger byteCount = 0;
    NSString *text = [self parameterTextAtURL:url encoding:&encodingName bytes:&byteCount error:&errorMessage];
    NSString *byteDescription = [NSString stringWithFormat:@"%lu 字节", (unsigned long)byteCount];
    NSString *displayEncoding = encodingName ?: @"未识别";
    if (!text) {
        NSString *reason = errorMessage ?: @"无法读取或解码 parameter.txt。";
        [self appendLog:[NSString stringWithFormat:@"分区表文件读取失败：%@（%@，编码：%@）。", filename, byteDescription, displayEncoding]];
        [self showError:[NSString stringWithFormat:@"路径：%@\nApp 版本：%@\n大小：%@\n编码：%@\n\n原因：%@",
                         displayPath, RKApplicationVersion(), byteDescription, displayEncoding, reason]];
        return;
    }
    [self appendLog:[NSString stringWithFormat:@"已读取分区表文件：%@（%@，编码：%@）。", filename, byteDescription, displayEncoding]];
    NSString *parseError = nil;
    NSArray *layout = RKParseParameterPartitionsWithError(text, &parseError);
    if (!layout.count) {
        NSString *reason = parseError ?: @"parameter.txt 中未解析到合法的 CMDLINE 分区表。";
        [self appendLog:[NSString stringWithFormat:@"分区表解析失败：%@", reason]];
        [self showError:[NSString stringWithFormat:@"路径：%@\nApp 版本：%@\n大小：%@\n编码：%@\n\n解析原因：%@",
                         displayPath, RKApplicationVersion(), byteDescription, displayEncoding, reason]];
        return;
    }
    NSString *name = [self promptForSchemeName:[self defaultSchemeNameForText:text sourceURL:url] excludingID:nil title:@"保存分区表方案"];
    if (!name) return;
    if ([self rejectBusyPartitionWorkspaceChange]) return;
    [self invalidatePartitionWorkspace];
    NSTimeInterval now = NSDate.date.timeIntervalSince1970;
    NSMutableDictionary *scheme = [@{ @"id": NSUUID.UUID.UUIDString,
                                       @"displayName": name,
                                       @"sourceFilename": url.lastPathComponent ?: @"parameter.txt",
                                       @"parameterText": text,
                                       @"createdAt": @(now), @"updatedAt": @(now) } mutableCopy];
    [self.partitionSchemes addObject:scheme];
    self.activePartitionSchemeID = scheme[@"id"];
    [self persistPartitionSchemes];
    [self rebuildPartitionSchemePopup];
    NSURL *copiedParameterURL = [self materializedParameterURLForScheme:scheme];
    if (!copiedParameterURL) {
        [self.partitionSchemes removeObject:scheme];
        self.activePartitionSchemeID = nil;
        [self persistPartitionSchemes];
        [self rebuildPartitionSchemePopup];
        [self invalidatePartitionWorkspace];
        [self showError:@"无法在 Application Support 中保存 parameter 副本，已取消导入。"];
        return;
    }
    self.activeParameterURL = copiedParameterURL;
    self.devicePartitionLayout = nil;
    [self installPartitionRowsFromLayout:layout parameterURL:copiedParameterURL sourceDirectory:url.URLByDeletingLastPathComponent
                              sourceText:[NSString stringWithFormat:@"方案：%@    来源：%@", name, url.lastPathComponent]];
    [self appendLog:[NSString stringWithFormat:@"已导入并保存分区表方案“%@”：%ld 个分区。", name, (long)layout.count]];
}

- (void)renamePartitionScheme:(id)sender {
    (void)sender;
    if ([self rejectBusyPartitionWorkspaceChange]) return;
    NSMutableDictionary *scheme = [self activePartitionScheme];
    if (!scheme) return;
    NSString *name = [self promptForSchemeName:scheme[@"displayName"] excludingID:scheme[@"id"] title:@"重命名分区表方案"];
    if (!name) return;
    if ([self rejectBusyPartitionWorkspaceChange]) return;
    [self invalidatePartitionWorkspace];
    scheme[@"displayName"] = name;
    scheme[@"updatedAt"] = @(NSDate.date.timeIntervalSince1970);
    [self persistPartitionSchemes];
    [self rebuildPartitionSchemePopup];
    [self restoreActivePartitionScheme];
}

- (void)deletePartitionScheme:(id)sender {
    (void)sender;
    if ([self rejectBusyPartitionWorkspaceChange]) return;
    NSMutableDictionary *scheme = [self activePartitionScheme];
    if (!scheme) return;
    NSAlert *alert = [[NSAlert alloc] init];
    alert.alertStyle = NSAlertStyleWarning;
    alert.messageText = [NSString stringWithFormat:@"删除分区表方案“%@”？", scheme[@"displayName"]];
    alert.informativeText = @"保存的 parameter 副本和当前选择将从方案库移除，不会删除原始文件。";
    NSButton *cancel = [alert addButtonWithTitle:@"取消（默认）"];
    [alert addButtonWithTitle:@"删除"];
    cancel.keyEquivalent = @"\r";
    if ([alert runModal] != NSAlertSecondButtonReturn) return;
    if ([self rejectBusyPartitionWorkspaceChange]) return;
    NSURL *derivedDirectory = [self parameterDirectoryURLForSchemeID:scheme[@"id"]];
    NSError *cleanupError = nil;
    if (derivedDirectory && [NSFileManager.defaultManager fileExistsAtPath:derivedDirectory.path] &&
        ![NSFileManager.defaultManager removeItemAtURL:derivedDirectory error:&cleanupError]) {
        [self appendLog:[NSString stringWithFormat:@"警告：方案记录已删除，但 Application Support 中的派生副本清理失败：%@", cleanupError.localizedDescription]];
    }
    [self.partitionSchemes removeObject:scheme];
    self.activePartitionSchemeID = nil;
    [self persistPartitionSchemes];
    [self rebuildPartitionSchemePopup];
    [self clearPartitionRows:nil];
    [self appendLog:@"已从方案库删除分区表方案（原始 parameter.txt 未删除）。"];
}

- (void)clearPartitionRows:(id)sender {
    (void)sender;
    if ([self rejectBusyPartitionWorkspaceChange]) return;
    [self invalidatePartitionWorkspace];
    self.activePartitionSchemeID = nil;
    [self persistPartitionSchemes];
    [self rebuildPartitionSchemePopup];
}

- (void)partitionSelectionChanged:(NSButton *)sender {
    NSInteger row = sender.tag;
    if (row < 0 || row >= (NSInteger)self.partitionRows.count) return;
    if ([self rejectBusyPartitionWorkspaceChange]) {
        sender.state = [self.partitionRows[(NSUInteger)row][@"selected"] boolValue] ? NSControlStateValueOn : NSControlStateValueOff;
        return;
    }
    self.partitionRows[(NSUInteger)row][@"selected"] = @(sender.state == NSControlStateValueOn);
}

- (void)chooseImageForPartitionRow:(NSInteger)row {
    if (row < 0 || row >= (NSInteger)self.partitionRows.count) return;
    if ([self rejectBusyPartitionWorkspaceChange]) return;
    NSMutableDictionary *entry = self.partitionRows[(NSUInteger)row];
    NSString *kind = entry[@"kind"];
    if ([kind isEqualToString:@"parameter"]) { [self importPartitionTable:nil]; return; }
    BOOL loader = [kind isEqualToString:@"loader"];
    NSURL *url = [self openFileWithTitle:(loader ? @"选择 MiniLoaderAll.bin" : [NSString stringWithFormat:@"选择 %@ 分区镜像", entry[@"name"]])
                                      types:(loader ? @[@"bin", @"img"] : @[@"img", @"bin"] )];
    if (!url) return;
    if ([self rejectBusyPartitionWorkspaceChange]) return;
    NSString *fileError = nil;
    if (![self validateReadableFile:url error:&fileError]) { [self showError:fileError]; return; }
    entry[@"path"] = url.path;
    [self.partitionTable reloadDataForRowIndexes:[NSIndexSet indexSetWithIndex:(NSUInteger)row]
                                   columnIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, self.partitionTable.numberOfColumns)]];
}

- (void)partitionBrowseClicked:(NSButton *)sender { [self chooseImageForPartitionRow:sender.tag]; }
- (void)partitionRowDoubleClicked:(NSTableView *)table {
    if (table.clickedRow >= 0) [self chooseImageForPartitionRow:table.clickedRow];
}

- (NSString *)uniqueLoaderDeviceErrorForCapture:(NSDictionary *)capture devices:(NSArray<NSDictionary *> *)devices allowMaskRom:(BOOL)allowMaskRom {
    if (!RKCaptureSucceeded(capture)) return [NSString stringWithFormat:@"upgrade_tool LD 执行失败（代码 %d）。\n%@", [capture[@"status"] intValue], capture[@"output"] ?: @""];
    if (devices.count == 0) return @"没有发现 Rockchip USB 设备。";
    if (devices.count > 1) return @"检测到多台设备。为防止误烧，请只保留一台设备连接。";
    NSDictionary *device = devices.firstObject;
    if (![[device[@"vid"] lowercaseString] isEqualToString:@"0x2207"]) return @"当前设备 VID 不是 Rockchip 0x2207。";
    NSString *mode = [device[@"mode"] lowercaseString];
    if (allowMaskRom ? ![mode isEqualToString:@"maskrom"] : ![mode isEqualToString:@"loader"])
        return allowMaskRom ? @"下载 Loader（DB）只允许在 MaskRom 模式单独执行。"
                            : @"分区表读取、Parameter 与单分区烧录都需要 Loader 模式。";
    if (!RKDeviceHasUsableLocation(device)) return @"未获取到可用 LocationID，无法绑定目标设备。";
    return nil;
}

- (void)loadDevicePartitionTable:(id)sender {
    (void)sender;
    if (self.terminating || self.runner.running || self.operationActive || self.pollInFlight) {
        [self showError:@"当前有设备检测或烧录操作正在运行，请稍后重试。"];
        return;
    }
    NSURL *tool = self.toolURL;
    if (!tool) { [self showError:@"App 内置 upgrade_tool 缺失，请重新构建应用。"]; return; }
    self.pollInFlight = YES;
    self.operationLabel.stringValue = @"正在读取设备分区表…";
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        NSDictionary *ld = RKCapture(tool, @[@"LD"]);
        NSArray *devices = RKParseDevices(ld[@"output"] ?: @"");
        NSDictionary *pl = nil;
        if (RKCaptureSucceeded(ld) && devices.count == 1) {
            NSDictionary *device = devices.firstObject;
            if ([[device[@"mode"] lowercaseString] isEqualToString:@"loader"] && RKDeviceHasUsableLocation(device))
                pl = RKCapture(tool, @[@"-s", device[@"location"], @"PL"]);
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) selfRef = weakSelf;
            if (!selfRef) return;
            selfRef.pollInFlight = NO;
            if (selfRef.terminating) { [selfRef finishTerminationIfPossible]; return; }
            [selfRef updateDevices:devices];
            NSString *deviceError = [selfRef uniqueLoaderDeviceErrorForCapture:ld devices:devices allowMaskRom:NO];
            NSArray *layout = RKCaptureSucceeded(pl) ? RKParsePartitionList(pl[@"output"] ?: @"") : nil;
            if (deviceError || !layout.count) {
                selfRef.operationLabel.stringValue = @"读取设备分区表失败";
                [selfRef showError:deviceError ?: [NSString stringWithFormat:@"设备 PL 未返回可解析的分区表。\n%@", pl[@"output"] ?: @""]];
                return;
            }
            NSDictionary *device = devices.firstObject;
            selfRef.activePartitionSchemeID = nil;
            [selfRef persistPartitionSchemes];
            [selfRef rebuildPartitionSchemePopup];
            selfRef.activeParameterURL = nil;
            selfRef.devicePartitionLayout = layout;
            [selfRef installPartitionRowsFromLayout:layout parameterURL:nil sourceDirectory:nil
                                         sourceText:[NSString stringWithFormat:@"来自设备 PL：%@    LocationID=%@", [selfRef displayName:device], device[@"location"]]];
            selfRef.operationLabel.stringValue = @"已读取设备分区表";
            [selfRef appendLog:[NSString stringWithFormat:@"已绑定 LocationID=%@ 读取 PL，共 %ld 个分区。", device[@"location"], (long)layout.count]];
        });
    });
}

- (NSDictionary *)devicePartitionMatchingRow:(NSDictionary *)row inLayout:(NSArray<NSDictionary *> *)layout {
    NSString *name = row[@"name"];
    for (NSDictionary *partition in layout) if ([partition[@"name"] isEqualToString:name]) return partition;
    return nil;
}

- (BOOL)partitionRow:(NSDictionary *)row matchesDeviceLayout:(NSArray<NSDictionary *> *)layout {
    NSDictionary *actual = [self devicePartitionMatchingRow:row inLayout:layout];
    if (!actual) return NO;
    if ([row[@"start"] unsignedLongLongValue] != [actual[@"start"] unsignedLongLongValue]) return NO;
    if (![row[@"grow"] boolValue] && [row[@"size"] unsignedLongLongValue] != [actual[@"size"] unsignedLongLongValue]) return NO;
    return [actual[@"size"] unsignedLongLongValue] > 0;
}

- (BOOL)confirmPartitionRows:(NSArray<NSDictionary *> *)rows
                      device:(NSDictionary *)device
                deviceLayout:(NSArray<NSDictionary *> *)layout
          schemeFullMismatch:(BOOL)schemeFullMismatch {
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    for (NSDictionary *row in rows) {
        NSString *kind = row[@"kind"], *detail = nil;
        if ([kind isEqualToString:@"loader"]) detail = @"Loader（DB）";
        else if ([kind isEqualToString:@"parameter"]) detail = @"Parameter（DI -p，会更改分区表）";
        else {
            NSDictionary *actual = [self devicePartitionMatchingRow:row inLayout:layout];
            unsigned long long start = row[@"verifiedDeviceStart"] ? [row[@"verifiedDeviceStart"] unsignedLongLongValue] : [actual[@"start"] unsignedLongLongValue];
            unsigned long long size = row[@"verifiedDeviceSize"] ? [row[@"verifiedDeviceSize"] unsignedLongLongValue] : [actual[@"size"] unsignedLongLongValue];
            detail = [NSString stringWithFormat:@"%@  LBA %@..%@  共 %@ 扇区",
                      row[@"name"], RKFormatPartitionLBA(@(start)), RKFormatPartitionLBA(@(start + size - 1)), RKFormatPartitionLBA(@(size))];
        }
        [lines addObject:[NSString stringWithFormat:@"%@\n    镜像：%@", detail, row[@"path"]]];
    }
    NSString *mismatchNotice = schemeFullMismatch
        ? @"\n\n⚠ 已加载方案与设备完整 PL 存在未选分区差异。本次只写入上面列出且已与设备 PL 严格匹配的目标；不会修改未选分区，不会自动写入 Parameter。"
        : @"";
    NSString *message = [NSString stringWithFormat:@"设备：%@\nLocationID：%@\n模式：%@\n\n%@%@\n\n确认后将再次执行 LD%@。每一项写入前，设备完整 PL 都必须与本次确认时的快照一致；任何变化都会立即停止。",
                         [self displayName:device], device[@"location"], [device[@"mode"] uppercaseString],
                         [lines componentsJoinedByString:@"\n"], mismatchNotice, layout.count ? @" + PL" : @""];
    NSAlert *alert = [[NSAlert alloc] init];
    alert.alertStyle = NSAlertStyleCritical;
    alert.messageText = rows.count > 1 ? @"写入选中的多个分区？" : @"写入选中项？";
    alert.informativeText = message;
    NSButton *cancel = [alert addButtonWithTitle:@"取消（默认）"];
    [alert addButtonWithTitle:@"开始写入"];
    cancel.keyEquivalent = @"\r";
    return [alert runModal] == NSAlertSecondButtonReturn;
}

- (BOOL)partitionFileMatchesSnapshot:(NSDictionary *)row error:(NSString **)message {
    NSString *path = row[@"path"], *fileError = nil;
    NSURL *url = [NSURL fileURLWithPath:path ?: @""];
    if (![self validateReadableFile:url error:&fileError]) { if (message) *message = fileError; return NO; }
    NSDictionary *attributes = [NSFileManager.defaultManager attributesOfItemAtPath:path error:nil];
    NSString *logicalError = nil;
    BOOL sparse = NO;
    NSNumber *logicalSize = RKPartitionImageLogicalBytes(url, &sparse, &logicalError);
    BOOL unchanged = [attributes[NSFileSize] isEqual:row[@"verifiedFileSize"]] &&
                     [(attributes[NSFileSystemFileNumber] ?: @0) isEqual:row[@"verifiedFileNumber"]] &&
                     [(attributes[NSFileSystemNumber] ?: @0) isEqual:row[@"verifiedFileSystemNumber"]] &&
                     fabs([attributes[NSFileModificationDate] timeIntervalSince1970] - [row[@"verifiedModificationTime"] doubleValue]) < 0.001 &&
                     [logicalSize isEqualToNumber:row[@"verifiedLogicalFileSize"]] &&
                     sparse == [row[@"verifiedSparseImage"] boolValue];
    if (!unchanged && message) *message = logicalError ?: [NSString stringWithFormat:@"镜像文件在确认后被替换或修改：\n%@", path];
    return unchanged;
}

- (void)stopPartitionQueue:(NSArray<NSDictionary *> *)rows
                 completed:(NSUInteger)completed
                    reason:(NSString *)reason
          currentMayBePartial:(BOOL)currentMayBePartial
                 showAlert:(BOOL)showAlert {
    self.pollInFlight = NO;
    self.operationLabel.stringValue = [NSString stringWithFormat:@"队列已停止（%ld/%ld 已明确成功%@）", (long)completed, (long)rows.count,
                                       currentMayBePartial ? @"，当前项状态不确定" : @""];
    NSMutableArray<NSString *> *successfulNames = [NSMutableArray array], *notRunNames = [NSMutableArray array];
    for (NSUInteger index = 0; index < rows.count; index++) {
        NSString *name = rows[index][@"name"] ?: @"?";
        if (index < completed) [successfulNames addObject:name];
        else if (!currentMayBePartial || index > completed) [notRunNames addObject:name];
    }
    NSString *partialLine = currentMayBePartial && completed < rows.count
        ? [NSString stringWithFormat:@"\n当前项：%@ 已启动写入，可能已部分写入，不能视为未修改。", rows[completed][@"name"] ?: @"?"] : @"";
    NSString *notRunTitle = currentMayBePartial ? @"后续未执行" : @"当前及后续未执行";
    NSString *message = [NSString stringWithFormat:@"%@\n\n队列已停止。\n已明确成功：%ld/%ld（%@），这些写入不会自动回滚。%@\n%@：%ld/%ld（%@）。",
                         reason ?: @"本项校验或写入未成功。", (long)completed, (long)rows.count,
                         successfulNames.count ? [successfulNames componentsJoinedByString:@", "] : @"无", partialLine,
                         notRunTitle, (long)notRunNames.count, (long)rows.count,
                         notRunNames.count ? [notRunNames componentsJoinedByString:@", "] : @"无"];
    [self appendLog:[NSString stringWithFormat:@"✗ %@", message]];
    if (showAlert && !self.terminating) [self showError:message];
}

- (void)runNextVerifiedPartitionRow:(NSArray<NSDictionary *> *)rows
                             device:(NSDictionary *)expectedDevice
                     expectedLayout:(NSArray<NSDictionary *> *)expectedLayout
                              index:(NSUInteger)index {
    if (index >= rows.count) {
        self.pollInFlight = NO;
        self.operationLabel.stringValue = @"选中项全部写入完成";
        [self appendLog:[NSString stringWithFormat:@"✓ %ld/%ld 项均已逐一获得明确成功终态，整个队列成功。", (long)rows.count, (long)rows.count]];
        return;
    }
    if (self.terminating) return;
    NSURL *tool = self.toolURL;
    if (!tool) { [self stopPartitionQueue:rows completed:index reason:@"App 内置 upgrade_tool 缺失。" currentMayBePartial:NO showAlert:YES]; return; }
    NSDictionary *row = rows[index];
    NSString *kind = row[@"kind"];
    BOOL partition = [kind isEqualToString:@"partition"];
    self.pollInFlight = YES;
    self.operationLabel.stringValue = [NSString stringWithFormat:@"第 %ld/%ld 项：重新绑定设备并校验%@…",
                                       (long)index + 1, (long)rows.count, partition ? @" PL" : @""];
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        NSDictionary *ld = RKCapture(tool, @[@"LD"]);
        NSArray *devices = RKParseDevices(ld[@"output"] ?: @"");
        NSDictionary *pl = nil, *rfi = nil;
        NSArray *layout = nil;
        NSDictionary *actual = nil;
        if (RKCaptureSucceeded(ld) && devices.count == 1 && RKIsSameEraseTarget(expectedDevice, devices.firstObject) && partition) {
            NSString *location = devices.firstObject[@"location"];
            pl = RKCapture(tool, @[@"-s", location, @"PL"]);
            layout = RKCaptureSucceeded(pl) ? RKParsePartitionList(pl[@"output"] ?: @"") : nil;
            for (NSDictionary *candidate in layout) if ([candidate[@"name"] isEqualToString:row[@"name"]]) { actual = candidate; break; }
            if ([row[@"grow"] boolValue] && [actual[@"size"] unsignedLongLongValue] == UINT32_MAX)
                rfi = RKCapture(tool, @[@"-s", location, @"RFI"]);
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) selfRef = weakSelf;
            if (!selfRef) return;
            selfRef.pollInFlight = NO;
            if (selfRef.terminating) { [selfRef finishTerminationIfPossible]; return; }
            [selfRef updateDevices:devices];
            NSString *mode = [devices.firstObject[@"mode"] lowercaseString];
            BOOL expectedMode = [kind isEqualToString:@"loader"] ? [mode isEqualToString:@"maskrom"] : [mode isEqualToString:@"loader"];
            BOOL sameTarget = RKCaptureSucceeded(ld) && devices.count == 1 && RKIsSameEraseTarget(expectedDevice, devices.firstObject) && expectedMode;
            if (!sameTarget) {
                [selfRef stopPartitionQueue:rows completed:index reason:@"执行前设备、LocationID 或模式发生变化。" currentMayBePartial:NO showAlert:YES];
                return;
            }
            unsigned long long resolvedSize = 0;
            if (partition) {
                if (!layout.count || !RKPartitionLayoutsEqual(expectedLayout, layout) || ![selfRef partitionRow:row matchesDeviceLayout:layout]) {
                    [selfRef stopPartitionQueue:rows completed:index reason:[NSString stringWithFormat:@"执行 %@ 前的完整 PL 或目标分区与确认时不一致。", row[@"name"]] currentMayBePartial:NO showAlert:YES];
                    return;
                }
                unsigned long long start = [actual[@"start"] unsignedLongLongValue];
                resolvedSize = [actual[@"size"] unsignedLongLongValue];
                if ([row[@"grow"] boolValue] && resolvedSize == UINT32_MAX) {
                    NSDictionary *flash = RKCaptureSucceeded(rfi) ? RKParseFlashInfo(rfi[@"output"] ?: @"") : nil;
                    unsigned long long total = [flash[@"sectors"] unsignedLongLongValue];
                    if (!flash || total <= start) {
                        [selfRef stopPartitionQueue:rows completed:index reason:@"grow 分区执行前无法通过 RFI 重新确认精确容量。" currentMayBePartial:NO showAlert:YES];
                        return;
                    }
                    resolvedSize = total - start;
                }
                if (start != [row[@"verifiedDeviceStart"] unsignedLongLongValue] ||
                    resolvedSize != [row[@"verifiedDeviceSize"] unsignedLongLongValue]) {
                    [selfRef stopPartitionQueue:rows completed:index reason:[NSString stringWithFormat:@"%@ 的最终起始 LBA 或解析容量已变化。", row[@"name"]] currentMayBePartial:NO showAlert:YES];
                    return;
                }
            }
            NSString *fileError = nil;
            if (![selfRef partitionFileMatchesSnapshot:row error:&fileError]) {
                [selfRef stopPartitionQueue:rows completed:index reason:fileError currentMayBePartial:NO showAlert:YES];
                return;
            }
            if (partition && [row[@"verifiedLogicalFileSize"] unsignedLongLongValue] > resolvedSize * 512ULL) {
                [selfRef stopPartitionQueue:rows completed:index reason:[NSString stringWithFormat:@"%@ 镜像的逻辑大小超过最终分区容量。", row[@"name"]] currentMayBePartial:NO showAlert:YES];
                return;
            }
            NSString *location = expectedDevice[@"location"], *path = row[@"path"];
            NSArray *arguments = nil;
            NSString *label = nil;
            if ([kind isEqualToString:@"loader"]) {
                arguments = @[@"-s", location, @"DB", path];
                label = @"下载 Loader";
            } else if ([kind isEqualToString:@"parameter"]) {
                arguments = @[@"-s", location, @"DI", @"-p", path];
                label = @"写入 Parameter";
            } else {
                arguments = @[@"-s", location, @"DI", [@"-" stringByAppendingString:row[@"name"]], path];
                label = [NSString stringWithFormat:@"写入分区 %@（%ld/%ld）", row[@"name"], (long)index + 1, (long)rows.count];
            }
            [selfRef appendLog:[NSString stringWithFormat:@"队列第 %ld/%ld 项最终校验通过，即将单独执行。", (long)index + 1, (long)rows.count]];
            [selfRef runOperation:label arguments:arguments completion:^(NSString *output, BOOL success) {
                (void)output;
                if (!success) {
                    [selfRef stopPartitionQueue:rows completed:index reason:[NSString stringWithFormat:@"%@ 未获得明确成功终态或已取消。", row[@"name"]] currentMayBePartial:YES showAlert:YES];
                    return;
                }
                if ([kind isEqualToString:@"parameter"]) {
                    selfRef.devicePartitionLayout = nil;
                    [selfRef appendLog:@"Parameter 写入完成。请重新读取设备分区表后再写其他分区。"];
                }
                [selfRef runNextVerifiedPartitionRow:rows device:expectedDevice expectedLayout:expectedLayout index:index + 1];
            }];
        });
    });
}

- (void)executeSelectedPartitionRows:(id)sender {
    (void)sender;
    if (self.terminating || self.runner.running || self.operationActive || self.pollInFlight) {
        [self showError:@"当前有设备检测或烧录操作正在运行。"]; return;
    }
    NSMutableArray<NSDictionary *> *selected = [NSMutableArray array];
    for (NSDictionary *row in self.partitionRows) if ([row[@"selected"] boolValue]) [selected addObject:[row mutableCopy]];
    if (!selected.count) { [self showError:@"请先勾选要执行的行。"]; return; }
    BOOL hasLoader = [selected filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"kind == 'loader'"]].count > 0;
    BOOL hasParameter = [selected filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"kind == 'parameter'"]].count > 0;
    BOOL requiresPL = !hasLoader && !hasParameter;
    if ((hasLoader || hasParameter) && selected.count != 1) {
        [self showError:@"Loader 和 Parameter 都是独立高风险操作，必须各自单独勾选、单独执行。"];
        return;
    }
    NSArray<NSDictionary<NSString *, id> *> *expectedSchemeLayout = nil;
    NSArray<NSDictionary<NSString *, id> *> *expectedLoadedDeviceLayout = requiresPL ? self.devicePartitionLayout.copy : nil;
    if (requiresPL && self.activePartitionSchemeID.length) {
        NSDictionary *scheme = [self activePartitionScheme];
        expectedSchemeLayout = [self isValidPartitionScheme:scheme] ? RKParseParameterPartitions(scheme[@"parameterText"]) : nil;
        if (!expectedSchemeLayout.count) {
            [self showError:@"当前保存的分区表方案已损坏，已阻止写入。请重新导入 parameter.txt。"];
            return;
        }
    }
    if (hasParameter) {
        NSDictionary *scheme = [self activePartitionScheme];
        NSDictionary *parameterRow = selected.firstObject;
        NSString *parameterError = nil;
        NSString *materializedText = [self parameterTextAtURL:[NSURL fileURLWithPath:parameterRow[@"path"] ?: @""]
                                                       encoding:nil bytes:nil error:&parameterError];
        if (![self isValidPartitionScheme:scheme] || ![materializedText isEqualToString:scheme[@"parameterText"]]) {
            [self showError:parameterError ?: @"当前 Parameter 副本与已保存方案不一致，已阻止写入。请重新加载该方案。"];
            return;
        }
    }
    NSRegularExpression *safeName = [NSRegularExpression regularExpressionWithPattern:@"^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$" options:0 error:nil];
    NSSet<NSString *> *ambiguousDIFlags = [NSSet setWithArray:@[@"p", @"b", @"k", @"s", @"r", @"m", @"u", @"t", @"re"]];
    for (NSDictionary *row in selected) {
        NSString *path = row[@"path"], *fileError = nil;
        if (![self validateReadableFile:[NSURL fileURLWithPath:path ?: @""] error:&fileError]) { [self showError:fileError]; return; }
        NSDictionary *attributes = [NSFileManager.defaultManager attributesOfItemAtPath:path error:nil];
        NSMutableDictionary *snapshot = (NSMutableDictionary *)row;
        snapshot[@"verifiedFileSize"] = attributes[NSFileSize] ?: @0;
        snapshot[@"verifiedFileNumber"] = attributes[NSFileSystemFileNumber] ?: @0;
        snapshot[@"verifiedFileSystemNumber"] = attributes[NSFileSystemNumber] ?: @0;
        snapshot[@"verifiedModificationTime"] = @([attributes[NSFileModificationDate] timeIntervalSince1970]);
        NSString *imageFormatError = nil;
        BOOL sparseImage = NO;
        NSNumber *logicalSize = RKPartitionImageLogicalBytes([NSURL fileURLWithPath:path], &sparseImage, &imageFormatError);
        if (!logicalSize) { [self showError:imageFormatError ?: @"无法读取镜像头。"]; return; }
        snapshot[@"verifiedLogicalFileSize"] = logicalSize;
        snapshot[@"verifiedSparseImage"] = @(sparseImage);
        if ([row[@"kind"] isEqualToString:@"partition"]) {
            NSString *partitionName = row[@"name"];
            BOOL safe = [safeName numberOfMatchesInString:partitionName options:0 range:NSMakeRange(0, partitionName.length)] == 1;
            if (!safe || [ambiguousDIFlags containsObject:partitionName.lowercaseString]) {
                [self showError:[NSString stringWithFormat:@"分区名“%@”会与 upgrade_tool 的缩写参数冲突，不能安全转换为 DI 参数。", partitionName]];
                return;
            }
        }
    }
    NSURL *tool = self.toolURL;
    if (!tool) { [self showError:@"App 内置 upgrade_tool 缺失，请重新构建应用。"]; return; }
    self.pollInFlight = YES;
    self.operationLabel.stringValue = @"写入前只读预检…";
    [self appendLog:@"单分区写入只读预检：LD → 绑定 LocationID → PL。"];
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        NSDictionary *ld = RKCapture(tool, @[@"LD"]);
        NSArray *devices = RKParseDevices(ld[@"output"] ?: @"");
        NSDictionary *pl = nil;
        NSDictionary *rfi = nil;
        BOOL initialNeedsRFI = NO;
        if (RKCaptureSucceeded(ld) && devices.count == 1) {
            NSDictionary *device = devices.firstObject;
            if ([[device[@"mode"] lowercaseString] isEqualToString:@"loader"] && RKDeviceHasUsableLocation(device) && requiresPL) {
                pl = RKCapture(tool, @[@"-s", device[@"location"], @"PL"]);
                NSArray *capturedLayout = RKCaptureSucceeded(pl) ? RKParsePartitionList(pl[@"output"] ?: @"") : nil;
                for (NSDictionary *row in selected) {
                    if (![row[@"kind"] isEqualToString:@"partition"] || ![row[@"grow"] boolValue]) continue;
                    for (NSDictionary *partition in capturedLayout) {
                        if ([partition[@"name"] isEqualToString:row[@"name"]] && [partition[@"size"] unsignedLongLongValue] == UINT32_MAX) {
                            initialNeedsRFI = YES;
                            break;
                        }
                    }
                    if (initialNeedsRFI) break;
                }
                if (initialNeedsRFI) rfi = RKCapture(tool, @[@"-s", device[@"location"], @"RFI"]);
            }
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) selfRef = weakSelf;
            if (!selfRef) return;
            if (selfRef.terminating) { selfRef.pollInFlight = NO; [selfRef finishTerminationIfPossible]; return; }
            [selfRef updateDevices:devices];
            NSString *deviceError = [selfRef uniqueLoaderDeviceErrorForCapture:ld devices:devices allowMaskRom:hasLoader];
            NSArray *initialLayout = requiresPL ? (RKCaptureSucceeded(pl) ? RKParsePartitionList(pl[@"output"] ?: @"") : nil) : @[];
            NSDictionary *flashInfo = initialNeedsRFI && RKCaptureSucceeded(rfi) ? RKParseFlashInfo(rfi[@"output"] ?: @"") : nil;
            if (deviceError || (requiresPL && !initialLayout.count) || (initialNeedsRFI && !flashInfo)) {
                selfRef.pollInFlight = NO;
                selfRef.operationLabel.stringValue = @"写入预检失败";
                NSString *layoutError = initialNeedsRFI && !flashInfo
                    ? @"选中了 grow 尾分区，但 RFI 未返回可验证的精确总扇区数，已阻止写入。"
                    : [NSString stringWithFormat:@"无法解析当前设备 PL，已阻止写入。\n%@", pl[@"output"] ?: @""];
                [selfRef showError:deviceError ?: layoutError];
                return;
            }
            unsigned long long flashSectors = [flashInfo[@"sectors"] unsignedLongLongValue];
            BOOL schemeFullMismatch = expectedSchemeLayout.count &&
                !RKPartitionLayoutsEqual(expectedSchemeLayout, initialLayout);
            if (expectedLoadedDeviceLayout.count && !RKPartitionLayoutsEqual(expectedLoadedDeviceLayout, initialLayout)) {
                selfRef.pollInFlight = NO;
                selfRef.operationLabel.stringValue = @"设备分区表已变化";
                [selfRef showError:@"当前 PL 与点击“设备分区表”时载入的完整布局不一致，已阻止写入。请重新读取设备分区表。"];
                return;
            }
            NSMutableArray<NSDictionary *> *selectedTargets = [NSMutableArray array];
            for (NSDictionary *row in selected) {
                if ([row[@"kind"] isEqualToString:@"partition"]) [selectedTargets addObject:row];
            }
            if (requiresPL && !RKPartitionTargetsMatchLayout(selectedTargets, initialLayout)) {
                for (NSDictionary *row in selectedTargets) {
                    if ([selfRef partitionRow:row matchesDeviceLayout:initialLayout]) continue;
                    selfRef.pollInFlight = NO;
                    selfRef.operationLabel.stringValue = @"分区表不匹配";
                    [selfRef showError:[NSString stringWithFormat:@"分区 %@ 的名称/起始 LBA/大小与当前设备 PL 不一致。\n\n请先单独写入匹配的 Parameter，然后重新执行目标分区写入。", row[@"name"]]];
                    return;
                }
                selfRef.pollInFlight = NO;
                selfRef.operationLabel.stringValue = @"分区表不匹配";
                [selfRef showError:@"所选目标无法与当前设备 PL 严格匹配，已阻止写入。"];
                return;
            }
            if (schemeFullMismatch) {
                [selfRef appendLog:@"⚠ 已加载方案与设备完整 PL 存在未选分区差异；所有选中目标的名称/起始 LBA/大小均已严格匹配。本次仅写选中项，不写 Parameter。"];
            }
            for (NSDictionary *row in selected) {
                if ([row[@"kind"] isEqualToString:@"partition"]) {
                    NSDictionary *actual = [selfRef devicePartitionMatchingRow:row inLayout:initialLayout];
                    unsigned long long start = [actual[@"start"] unsignedLongLongValue];
                    unsigned long long size = [actual[@"size"] unsignedLongLongValue];
                    if ([row[@"grow"] boolValue] && size == UINT32_MAX) {
                        if (flashSectors <= start) {
                            selfRef.pollInFlight = NO;
                            selfRef.operationLabel.stringValue = @"grow 分区越界";
                            [selfRef showError:[NSString stringWithFormat:@"RFI 总扇区数不大于 %@ 的起始 LBA，已阻止写入。", row[@"name"]]];
                            return;
                        }
                        size = flashSectors - start;
                    }
                    NSMutableDictionary *verifiedRow = (NSMutableDictionary *)row;
                    verifiedRow[@"verifiedDeviceStart"] = @(start);
                    verifiedRow[@"verifiedDeviceSize"] = @(size);
                    unsigned long long capacityBytes = size * 512ULL;
                    if ([row[@"verifiedLogicalFileSize"] unsignedLongLongValue] > capacityBytes) {
                        selfRef.pollInFlight = NO;
                        selfRef.operationLabel.stringValue = @"镜像超过分区容量";
                        [selfRef showError:[NSString stringWithFormat:@"%@ 镜像逻辑大小为 %@，超过设备分区容量 %@，已阻止写入。",
                                            row[@"name"], RKIECSizeForBytes([row[@"verifiedLogicalFileSize"] unsignedLongLongValue]), RKIECSizeForBytes(capacityBytes)]];
                        return;
                    }
                }
            }
            NSDictionary *device = devices.firstObject;
            [selfRef appendLog:[NSString stringWithFormat:@"✓ 只读预检通过：%@，LocationID=%@，PL=%ld 个分区。", [selfRef displayName:device], device[@"location"], (long)initialLayout.count]];
            if (![selfRef confirmPartitionRows:selected device:device deviceLayout:initialLayout schemeFullMismatch:schemeFullMismatch]) {
                selfRef.pollInFlight = NO;
                selfRef.operationLabel.stringValue = @"已取消写入";
                [selfRef appendLog:@"■ 用户取消，未执行 DB/DI。"];
                return;
            }
            [selfRef appendLog:@"已确认。队列中每一项都会在自己的 DI/DB 紧前重新执行 LD/PL（grow 另执行 RFI）及文件校验。"];
            [selfRef runNextVerifiedPartitionRow:selected device:device expectedLayout:initialLayout index:0];
        });
    });
}

- (void)runAdvanced:(NSButton *)sender {
    NSString *command = sender.identifier;
    if ([command isEqualToString:@"LD"]) { [self refreshDevices:nil]; return; }
    if ([command isEqualToString:@"DB_FILE"]) { [self downloadBoot]; return; }
    if ([command isEqualToString:@"ERASE_EMMC"]) { [self eraseEMMCUserArea]; return; }
    if ([command isEqualToString:@"EXF_FILE"]) { [self extractFirmware]; return; }
    NSSet *allowed = [NSSet setWithArray:@[@"TD", @"PL", @"RCI", @"RID", @"RFI", @"RSN", @"RSM", @"RCB", @"RD", @"SSD", @"SU3"]];
    if (![allowed containsObject:command]) return;
    BOOL dangerous = [@[@"RD", @"SSD", @"SU3"] containsObject:command];
    if (dangerous && ![self confirmTitle:[NSString stringWithFormat:@"确认执行%@？", sender.title] message:@"设备状态将立即改变，请确保当前操作符合开发板说明。" action:@"执行" critical:NO]) return;
    if (dangerous) [self preflightAndRun:sender.title arguments:@[command]];
    else [self runOperation:sender.title arguments:@[command] completion:nil];
}

- (void)downloadBoot {
    NSURL *url = [self openFileWithTitle:@"选择 Loader 文件" types:@[@"bin", @"img"]];
    if (!url) return;
    NSString *fileError = nil;
    if (![self validateReadableFile:url error:&fileError]) { [self showError:fileError]; return; }
    if (![self confirmTitle:@"确认下载 Loader？" message:[NSString stringWithFormat:@"将使用 DB 命令向唯一 MaskRom 设备发送 %@。", url.lastPathComponent] action:@"下载" critical:NO]) return;
    [self preflightAndRun:@"下载 Loader" arguments:@[@"DB", url.path]];
}

- (BOOL)confirmEMMCUserAreaEraseForDevice:(NSDictionary *)device
                                flashInfo:(NSDictionary *)flashInfo {
    unsigned long long sectors = [flashInfo[@"sectors"] unsignedLongLongValue];
    unsigned long long bytes = [flashInfo[@"bytes"] unsignedLongLongValue];
    NSString *manufacturer = flashInfo[@"manufacturer"] ?: @"未识别（RFI 未返回厂商）";
    NSString *message = [NSString stringWithFormat:
        @"设备：%@\n"
         "LocationID：%@\n"
         "当前模式：%@\n"
         "存储类型：eMMC\n"
         "厂商：%@\n"
         "精确扇区数：%@（0x%llx）\n"
         "IEC 容量：%@（%@ 字节）\n"
         "擦除范围：用户区 LBA 0 至 %@\n\n"
         "不包含 eMMC boot0、boot1 和 RPMB 独立硬件区域。\n"
         "确认后软件会再次校验同一设备和相同容量，然后固定执行 EL 0 0x%llx。\n"
         "擦除完成后不会自动执行 UF 或写入任何固件。",
        [self displayName:device], device[@"location"], [device[@"mode"] uppercaseString], manufacturer,
        RKFormattedInteger(sectors), sectors, RKIECSizeForBytes(bytes), RKFormattedInteger(bytes),
        RKFormattedInteger(sectors - 1), sectors];

    NSAlert *alert = [[NSAlert alloc] init];
    alert.alertStyle = NSAlertStyleCritical;
    alert.messageText = @"永久删除当前 eMMC 用户区的全部数据？";
    alert.informativeText = message;
    NSButton *cancel = [alert addButtonWithTitle:@"取消（默认）"];
    NSButton *erase = [alert addButtonWithTitle:@"全部擦除"];
    cancel.keyEquivalent = @"\r";
    erase.keyEquivalent = @"";
    return [alert runModal] == NSAlertSecondButtonReturn;
}

- (void)eraseEMMCUserArea {
    if (self.terminating) return;
    if (self.runner.running || self.operationActive) {
        [self showError:@"已有操作正在运行，请等待完成或先取消。"];
        return;
    }
    if (self.pollInFlight) {
        [self showError:@"正在检测设备，请稍后再点击“全部擦除 eMMC”。"];
        return;
    }
    NSURL *tool = self.toolURL;
    if (!tool) {
        [self showError:@"App 内置 upgrade_tool 缺失，请重新构建应用。"];
        return;
    }

    self.pollInFlight = YES;
    self.operationLabel.stringValue = @"全部擦除：正在执行只读预检…";
    [self appendLog:@"全部擦除 eMMC 只读预检：LD → RID → RFI → RFI。此阶段不会写入设备。"];
    [self appendLog:@"» upgrade_tool LD（只读预检）"];

    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        NSDictionary *ldCapture = RKCapture(tool, @[@"LD"]);
        NSArray *devices = RKParseDevices(ldCapture[@"output"] ?: @"");
        NSDictionary *ridCapture = nil;
        NSDictionary *rfiCapture1 = nil;
        NSDictionary *rfiCapture2 = nil;
        if (RKCaptureSucceeded(ldCapture) && devices.count == 1) {
            NSDictionary *device = devices.firstObject;
            NSString *vid = [device[@"vid"] lowercaseString];
            NSString *mode = [device[@"mode"] lowercaseString];
            NSString *location = device[@"location"];
            if ([vid isEqualToString:@"0x2207"] && [@[@"loader", @"maskrom"] containsObject:mode] && RKIsValidLocationID(location)) {
                ridCapture = RKCapture(tool, @[@"-s", location, @"RID"]);
                rfiCapture1 = RKCapture(tool, @[@"-s", location, @"RFI"]);
                rfiCapture2 = RKCapture(tool, @[@"-s", location, @"RFI"]);
            }
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) selfRef = weakSelf;
            if (!selfRef) return;
            if (selfRef.terminating) {
                selfRef.pollInFlight = NO;
                [selfRef finishTerminationIfPossible];
                return;
            }

            void (^fail)(NSString *, NSString *) = ^(NSString *state, NSString *message) {
                selfRef.pollInFlight = NO;
                selfRef.operationLabel.stringValue = state;
                [selfRef appendLog:[NSString stringWithFormat:@"✗ %@", message]];
                [selfRef showError:message];
            };
            if (!RKCaptureSucceeded(ldCapture)) {
                fail(@"全部擦除预检失败：LD 异常",
                     [NSString stringWithFormat:@"upgrade_tool LD 执行失败（代码 %d）。\n%@",
                      [ldCapture[@"status"] intValue], ldCapture[@"output"] ?: @""]);
                return;
            }
            [selfRef updateDevices:devices];
            if (devices.count == 0) {
                fail(@"全部擦除预检失败：没有设备", @"没有发现 Rockchip USB 设备。");
                return;
            }
            if (devices.count > 1) {
                fail(@"全部擦除预检失败：多台设备", @"检测到多台 Rockchip 设备。为防止误擦，请只保留一台设备连接。");
                return;
            }

            NSDictionary *device = devices.firstObject;
            NSString *vid = [device[@"vid"] lowercaseString];
            NSString *mode = [device[@"mode"] lowercaseString];
            if (![vid isEqualToString:@"0x2207"]) {
                fail(@"全部擦除预检失败：VID 不匹配",
                     [NSString stringWithFormat:@"当前设备 VID 为 %@，不是 Rockchip 0x2207，已阻止擦除。", device[@"vid"]]);
                return;
            }
            if (![@[@"loader", @"maskrom"] containsObject:mode]) {
                fail(@"全部擦除预检失败：设备模式不支持",
                     [NSString stringWithFormat:@"全部擦除 eMMC 只接受 Loader 或能成功读取 Flash 的 MaskRom 设备。当前模式为 %@。", device[@"mode"]]);
                return;
            }
            if (!RKDeviceHasUsableLocation(device)) {
                fail(@"全部擦除预检失败：无 LocationID", @"未能获取可用的 LocationID，无法在确认后绑定同一台设备，已阻止擦除。");
                return;
            }

            [selfRef appendLog:[NSString stringWithFormat:@"» upgrade_tool -s %@ RID（只读预检，已执行）", device[@"location"]]];
            [selfRef appendLog:[NSString stringWithFormat:@"» upgrade_tool -s %@ RFI（只读预检 #1，已执行）", device[@"location"]]];
            [selfRef appendLog:[NSString stringWithFormat:@"» upgrade_tool -s %@ RFI（只读预检 #2，已执行）", device[@"location"]]];

            BOOL ridOK = ridCapture && RKCaptureSucceeded(ridCapture);
            BOOL rfi1OK = rfiCapture1 && RKCaptureSucceeded(rfiCapture1);
            BOOL rfi2OK = rfiCapture2 && RKCaptureSucceeded(rfiCapture2);
            NSDictionary *flashInfo1 = rfi1OK ? RKParseFlashInfo(rfiCapture1[@"output"] ?: @"") : nil;
            NSDictionary *flashInfo2 = rfi2OK ? RKParseFlashInfo(rfiCapture2[@"output"] ?: @"") : nil;
            if (!ridOK || !flashInfo1 || !flashInfo2) {
                NSString *message = [mode isEqualToString:@"maskrom"]
                    ? @"当前 MaskRom 设备无法稳定读取 RID/RFI，可能是裸 MaskRom。请先点击“下载 Loader…”并选择与芯片、DDR 和 eMMC 匹配的 Loader，然后重试。"
                    : @"无法连续两次读取有效的 Flash 精确扇区数，已阻止擦除。请检查 USB 连接和 Loader 是否匹配。";
                fail(@"全部擦除预检失败：RID/RFI 不可用", message);
                return;
            }

            NSString *storageEvidence = [NSString stringWithFormat:@"%@\n%@\n%@",
                ridCapture[@"output"] ?: @"", rfiCapture1[@"output"] ?: @"", rfiCapture2[@"output"] ?: @""];
            if (!RKOutputIndicatesEMMC(storageEvidence)) {
                fail(@"全部擦除预检失败：不是 eMMC", @"RID/RFI 未能确认当前选中的存储为 eMMC。EL 全容量擦除只对 eMMC 用户区开放。");
                return;
            }

            unsigned long long sectors1 = [flashInfo1[@"sectors"] unsignedLongLongValue];
            unsigned long long sectors2 = [flashInfo2[@"sectors"] unsignedLongLongValue];
            if (sectors1 == 0 || sectors1 != sectors2) {
                fail(@"全部擦除预检失败：容量不一致",
                     [NSString stringWithFormat:@"两次 RFI 返回的精确扇区数不一致（%@ / %@），可能存在连接或存储切换异常，已阻止擦除。",
                      RKFormattedInteger(sectors1), RKFormattedInteger(sectors2)]);
                return;
            }
            NSString *manufacturer1 = flashInfo1[@"manufacturer"];
            NSString *manufacturer2 = flashInfo2[@"manufacturer"];
            if (manufacturer1.length && manufacturer2.length && [manufacturer1 caseInsensitiveCompare:manufacturer2] != NSOrderedSame) {
                fail(@"全部擦除预检失败：厂商信息不一致", @"两次 RFI 返回的 Flash 厂商信息不一致，已阻止擦除。");
                return;
            }
            NSMutableDictionary *confirmedFlashInfo = [flashInfo2 mutableCopy];
            if (!confirmedFlashInfo[@"manufacturer"] && manufacturer1.length) confirmedFlashInfo[@"manufacturer"] = manufacturer1;
            [selfRef appendLog:[NSString stringWithFormat:@"✓ 只读预检通过：%@，LocationID=%@，eMMC，厂商=%@，精确扇区=%@（0x%llx），容量=%@。",
                [selfRef displayName:device], device[@"location"], confirmedFlashInfo[@"manufacturer"] ?: @"未识别",
                RKFormattedInteger(sectors1), sectors1, RKIECSizeForBytes([confirmedFlashInfo[@"bytes"] unsignedLongLongValue])]];

            if (![selfRef confirmEMMCUserAreaEraseForDevice:device flashInfo:confirmedFlashInfo]) {
                selfRef.pollInFlight = NO;
                selfRef.operationLabel.stringValue = @"已取消全部擦除";
                [selfRef appendLog:@"■ 用户取消全部擦除；未执行 EL。"];
                return;
            }

            selfRef.operationLabel.stringValue = @"全部擦除：正在二次绑定设备与容量…";
            [selfRef appendLog:@"用户已确认。执行最终只读校验：再次 LD，绑定同一 LocationID 后再执行 RID + RFI，存储必须仍为 eMMC 且精确扇区数不变。"];
            [selfRef appendLog:@"» upgrade_tool LD（最终只读校验）"];

            dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
                NSDictionary *finalLD = RKCapture(tool, @[@"LD"]);
                NSArray *finalDevices = RKParseDevices(finalLD[@"output"] ?: @"");
                NSDictionary *finalRID = nil;
                NSDictionary *finalRFI = nil;
                if (RKCaptureSucceeded(finalLD) && finalDevices.count == 1) {
                    NSDictionary *finalDevice = finalDevices.firstObject;
                    NSString *finalMode = [finalDevice[@"mode"] lowercaseString];
                    BOOL supportedMode = [@[@"loader", @"maskrom"] containsObject:finalMode];
                    BOOL unchangedMode = [finalMode isEqualToString:mode];
                    if (supportedMode && unchangedMode && RKIsSameEraseTarget(device, finalDevice)) {
                        NSString *finalLocation = finalDevice[@"location"];
                        finalRID = RKCapture(tool, @[@"-s", finalLocation, @"RID"]);
                        finalRFI = RKCapture(tool, @[@"-s", finalLocation, @"RFI"]);
                    }
                }

                dispatch_async(dispatch_get_main_queue(), ^{
                    typeof(self) finalSelf = weakSelf;
                    if (!finalSelf) return;
                    finalSelf.pollInFlight = NO;
                    if (finalSelf.terminating) {
                        [finalSelf finishTerminationIfPossible];
                        return;
                    }
                    [finalSelf updateDevices:finalDevices];
                    if (finalRID) [finalSelf appendLog:[NSString stringWithFormat:@"» upgrade_tool -s %@ RID（最终只读校验，已执行）", device[@"location"]]];
                    if (finalRFI) [finalSelf appendLog:[NSString stringWithFormat:@"» upgrade_tool -s %@ RFI（最终只读校验，已执行）", device[@"location"]]];
                    if (!RKCaptureSucceeded(finalLD) || finalDevices.count != 1 ||
                        !RKIsSameEraseTarget(device, finalDevices.firstObject) ||
                        ![[finalDevices.firstObject[@"mode"] lowercaseString] isEqualToString:mode]) {
                        finalSelf.operationLabel.stringValue = @"全部擦除已阻止：设备发生变化";
                        NSString *message = @"确认后设备、LocationID 或设备模式发生变化，无法确认仍是同一块板，未执行 EL。请重新开始预检。";
                        [finalSelf appendLog:[NSString stringWithFormat:@"✗ %@", message]];
                        [finalSelf showError:message];
                        return;
                    }
                    NSDictionary *finalInfo = RKCaptureSucceeded(finalRFI) ? RKParseFlashInfo(finalRFI[@"output"] ?: @"") : nil;
                    unsigned long long finalSectors = [finalInfo[@"sectors"] unsignedLongLongValue];
                    NSString *finalEvidence = [NSString stringWithFormat:@"%@\n%@", finalRID[@"output"] ?: @"", finalRFI[@"output"] ?: @""];
                    if (!RKCaptureSucceeded(finalRID) || !finalInfo || finalSectors != sectors1 || !RKOutputIndicatesEMMC(finalEvidence)) {
                        finalSelf.operationLabel.stringValue = @"全部擦除已阻止：存储信息变化";
                        NSString *message = [mode isEqualToString:@"maskrom"] && !finalInfo
                            ? @"最终 RFI 无法读取当前 MaskRom 设备。请先下载匹配的 Loader，未执行 EL。"
                            : @"最终 RFI 返回的存储类型或精确扇区数与确认前不一致，未执行 EL。";
                        [finalSelf appendLog:[NSString stringWithFormat:@"✗ %@", message]];
                        [finalSelf showError:message];
                        return;
                    }

                    NSString *eraseCount = [NSString stringWithFormat:@"0x%llx", sectors1];
                    [finalSelf appendLog:[NSString stringWithFormat:@"✓ 最终校验通过：LocationID=%@，精确扇区=%@，即将擦除用户区 LBA 0..%@。",
                        device[@"location"], RKFormattedInteger(sectors1), RKFormattedInteger(sectors1 - 1)]];
                    [finalSelf appendLog:@"提示：EL 不包含 eMMC boot0、boot1 和 RPMB；完成后不会自动执行 UF。"];
                    [finalSelf runOperation:@"全部擦除 eMMC 用户区"
                                 arguments:@[@"-s", device[@"location"], @"EL", @"0", eraseCount]
                                completion:^(NSString *output, BOOL success) {
                        (void)output;
                        [finalSelf appendLog:success
                            ? @"全部擦除已完成；未自动执行 UF，请按需手动升级固件。"
                            : @"全部擦除未成功；未执行 UF。"];
                    }];
                });
            });
        });
    });
}

- (void)extractFirmware {
    NSURL *input = [self openFileWithTitle:@"选择要解包的固件" types:@[@"img", @"bin"]];
    if (!input) return;
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.title = @"选择解包输出目录";
    panel.canChooseDirectories = YES;
    panel.canChooseFiles = NO;
    panel.canCreateDirectories = YES;
    if ([panel runModal] != NSModalResponseOK) return;
    [self runOperation:@"解包固件" arguments:@[@"EXF", input.path, panel.URL.path] completion:nil];
}

- (void)preflightAndRun:(NSString *)label arguments:(NSArray<NSString *> *)arguments {
    if (self.terminating) return;
    if (self.runner.running || self.operationActive) { [self showError:@"已有操作正在运行，请等待完成或先取消。"]; return; }
    if (self.pollInFlight) {
        self.operationLabel.stringValue = @"等待设备检测完成…";
        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [weakSelf preflightAndRun:label arguments:arguments];
        });
        return;
    }
    NSURL *tool = self.toolURL;
    if (!tool) { [self showError:@"App 内置 upgrade_tool 缺失，请重新构建应用。"]; return; }
    self.operationLabel.stringValue = @"正在进行设备安全预检…";
    self.pollInFlight = YES;
    NSArray *previous = self.devices.copy;
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        NSDictionary *capture = RKCapture(tool, @[@"LD"]);
        NSString *output = capture[@"output"];
        int captureStatus = [capture[@"status"] intValue];
        NSArray *fresh = RKParseDevices(output);
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) selfRef = weakSelf;
            if (!selfRef) return;
            selfRef.pollInFlight = NO;
            if (selfRef.terminating) {
                [selfRef finishTerminationIfPossible];
                return;
            }
            [selfRef updateDevices:fresh];
            if (captureStatus != 0) {
                selfRef.operationLabel.stringValue = @"安全预检失败：设备检测异常";
                [selfRef showError:[NSString stringWithFormat:@"upgrade_tool LD 执行失败（代码 %d）。\n%@", captureStatus, output ?: @""]]; return;
            }
            if (fresh.count == 0) {
                selfRef.operationLabel.stringValue = @"安全预检失败：没有设备";
                [selfRef showError:@"没有发现 Rockchip USB 设备。请让开发板进入 Loader 或 MaskRom 模式后重试。"]; return;
            }
            if (fresh.count > 1) {
                selfRef.operationLabel.stringValue = @"安全预检失败：连接了多台设备";
                [selfRef showError:@"检测到多台 Rockchip 设备。upgrade_tool 单次命令无法可靠指定目标；为防止误烧，请只保留一台设备连接后重试。"]; return;
            }
            NSDictionary *device = fresh.firstObject;
            NSString *vid = [device[@"vid"] lowercaseString];
            NSString *mode = [device[@"mode"] lowercaseString];
            NSString *command = RKCommandNameFromArguments(arguments);
            if (![vid isEqualToString:@"0x2207"]) {
                selfRef.operationLabel.stringValue = @"安全预检失败：VID 不匹配";
                [selfRef showError:[NSString stringWithFormat:@"检测到的设备 VID 为 %@，不是 Rockchip 0x2207，已阻止操作。", device[@"vid"]]]; return;
            }
            if ([command isEqualToString:@"UF"] && ![@[@"loader", @"maskrom"] containsObject:mode]) {
                selfRef.operationLabel.stringValue = @"安全预检失败：设备模式不支持 UF";
                [selfRef showError:@"整包升级只支持 Loader 或 MaskRom 模式。请先让开发板进入正确模式。"]; return;
            }
            if ([command isEqualToString:@"DI"] && ![mode isEqualToString:@"loader"]) {
                selfRef.operationLabel.stringValue = @"安全预检失败：DI 需要 Loader";
                [selfRef showError:@"单分区 DI 只能在 Loader 模式下执行。当前是 MaskRom/MSC 时，请先在“高级功能”中使用匹配芯片的 Loader 执行 DB，等设备重枚为 Loader 后再写入。"]; return;
            }
            if ([command isEqualToString:@"DB"] && ![mode isEqualToString:@"maskrom"]) {
                selfRef.operationLabel.stringValue = @"安全预检失败：DB 需要 MaskRom";
                [selfRef showError:@"下载 Loader（DB）只能在 MaskRom 模式下执行。"]; return;
            }
            if ([command isEqualToString:@"DB"] && !RKDeviceHasUsableLocation(device)) {
                selfRef.operationLabel.stringValue = @"安全预检失败：无 LocationID";
                [selfRef showError:@"未能获取可用 LocationID，无法绑定 MaskRom 设备，已阻止 DB。"]; return;
            }
            if (previous.count == 1) {
                NSDictionary *old = previous.firstObject, *now = fresh.firstObject;
                BOOL changed = ![old[@"location"] isEqualToString:now[@"location"]] || ([(NSString *)old[@"serial"] length] && ![old[@"serial"] isEqualToString:now[@"serial"]]);
                if (changed) {
                    selfRef.operationLabel.stringValue = @"安全预检失败：设备已变化";
                    [selfRef showError:@"设备在确认后发生了变化。请核对当前连接，再重新点击操作按钮。"]; return;
                }
            }
            [selfRef appendLog:[NSString stringWithFormat:@"安全预检通过：%@", [selfRef displayName:fresh.firstObject]]];
            NSArray<NSString *> *boundArguments = arguments;
            if ([command isEqualToString:@"DB"] && [arguments.firstObject caseInsensitiveCompare:@"-s"] != NSOrderedSame) {
                NSMutableArray<NSString *> *bound = [NSMutableArray arrayWithObjects:@"-s", device[@"location"], nil];
                [bound addObjectsFromArray:arguments];
                boundArguments = bound;
            }
            [selfRef runOperation:label arguments:boundArguments completion:nil];
        });
    });
}

- (void)appendOperationLine:(NSString *)line vendor:(BOOL)vendor {
    NSString *clean = [RKStripANSI(line ?: @"") stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (!clean.length) return;
    NSDate *now = NSDate.date;
    NSDictionary *previous = self.recentOperationLines[clean];
    BOOL previousVendor = [previous[@"vendor"] boolValue];
    NSDate *previousDate = previous[@"date"];
    if (previous && previousVendor != vendor && [now timeIntervalSinceDate:previousDate] < 2.0) return;
    self.recentOperationLines[clean] = @{@"vendor": @(vendor), @"date": now};
    [self appendLog:vendor ? [NSString stringWithFormat:@"厂商 | %@", clean] : clean];
}

- (void)runOperation:(NSString *)label arguments:(NSArray<NSString *> *)arguments completion:(void (^ _Nullable)(NSString *, BOOL))outputCompletion {
    if (self.terminating) return;
    if (self.pollInFlight) {
        self.operationLabel.stringValue = @"等待设备检测完成…";
        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.20 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [weakSelf runOperation:label arguments:arguments completion:outputCompletion];
        });
        return;
    }
    NSURL *tool = self.toolURL;
    if (!tool) { [self showError:@"App 内置 upgrade_tool 缺失，请重新构建应用。"]; return; }
    if (self.runner.running || self.operationActive) { [self showError:@"已有操作正在运行，请等待完成或先取消。"]; return; }
    NSString *operationCommand = RKCommandNameFromArguments(arguments);
    if (!operationCommand.length) { [self showError:@"命令参数结构无效，已阻止执行。"]; return; }
    NSCharacterSet *forbidden = [NSCharacterSet characterSetWithCharactersInString:@"\r\n\t"];
    for (NSString *argument in arguments) {
        if ([argument rangeOfCharacterFromSet:forbidden].location != NSNotFound) {
            [self showError:@"参数或文件路径中含有换行/Tab 控制字符，无法安全关联厂商日志。"];
            return;
        }
    }
    self.operationActive = YES;
    NSUInteger generation = ++self.operationGeneration;
    self.progress.doubleValue = 0;
    self.progress.indeterminate = YES;
    [self.progress startAnimation:nil];
    self.operationLabel.stringValue = label;
    self.cancelButton.enabled = YES;
    self.cancelRequested = NO;
    self.recentOperationLines = [NSMutableDictionary dictionary];
    self.vendorOperationOutput = [NSMutableString string];
    self.vendorSessionWarningShown = NO;
    self.lastLoggedProgress = -1;
    NSMutableArray *shown = [NSMutableArray array];
    for (NSString *arg in arguments) {
        BOOL quoteForDisplay = [arg hasPrefix:@"/"] || [arg rangeOfCharacterFromSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].location != NSNotFound;
        NSString *escaped = [[arg stringByReplacingOccurrencesOfString:@"\\" withString:@"\\\\"] stringByReplacingOccurrencesOfString:@"\"" withString:@"\\\""];
        [shown addObject:quoteForDisplay ? [NSString stringWithFormat:@"\"%@\"", escaped] : escaped];
    }
    [self appendLog:[NSString stringWithFormat:@"» upgrade_tool %@", [shown componentsJoinedByString:@" "]]];
    __weak typeof(self) weakSelf = self;
    self.vendorLogFollower = [[RKVendorLogFollower alloc] initWithExecutable:tool arguments:arguments line:^(NSString *vendorLine, BOOL trustedForResult) {
        typeof(self) selfRef = weakSelf;
        if (!selfRef || !selfRef.operationActive || selfRef.operationGeneration != generation) return;
        if (trustedForResult) [selfRef.vendorOperationOutput appendFormat:@"%@\n", vendorLine];
        if (!trustedForResult && !selfRef.vendorSessionWarningShown) {
            selfRef.vendorSessionWarningShown = YES;
            [selfRef appendLog:@"⚠ 检测到其他 upgrade_tool 日志会话；仍实时显示，但不用它判定本次结果。"];
        }
        [selfRef appendOperationLine:vendorLine vendor:YES];
        if (selfRef.cancelRequested) return;
        NSRange partition = [vendorLine rangeOfString:@"Start to download " options:NSCaseInsensitiveSearch];
        if (partition.location != NSNotFound) {
            NSString *name = [vendorLine substringFromIndex:NSMaxRange(partition)];
            NSRange comma = [name rangeOfString:@","];
            if (comma.location != NSNotFound) name = [name substringToIndex:comma.location];
            selfRef.operationLabel.stringValue = [NSString stringWithFormat:@"%@：正在写入 %@", label, name];
        } else if ([vendorLine hasSuffix:@" Start"]) {
            selfRef.operationLabel.stringValue = [NSString stringWithFormat:@"%@：%@", label, vendorLine];
        } else if (RKOutputContainsFailure(vendorLine)) {
            selfRef.operationLabel.stringValue = [NSString stringWithFormat:@"%@：厂商日志报告异常", label];
        }
    }];
    [self.vendorLogFollower start];
    BOOL started = [self.runner run:tool arguments:arguments line:^(NSString *line) {
        typeof(self) selfRef = weakSelf;
        if (!selfRef || !selfRef.operationActive || selfRef.operationGeneration != generation) return;
        if (selfRef.cancelRequested) {
            [selfRef appendOperationLine:line vendor:NO];
            return;
        }
        NSNumber *percent = RKProgressFromText(line);
        if (percent) {
            [selfRef.progress stopAnimation:nil];
            selfRef.progress.indeterminate = NO;
            selfRef.progress.doubleValue = percent.doubleValue;
            NSInteger current = percent.integerValue;
            if (selfRef.lastLoggedProgress >= 0 && current < selfRef.lastLoggedProgress) selfRef.lastLoggedProgress = -1;
            selfRef.operationLabel.stringValue = [NSString stringWithFormat:@"%@（%ld%%）", label, (long)current];
            if (current == 0 || current == 100 || selfRef.lastLoggedProgress < 0 || current / 5 > selfRef.lastLoggedProgress / 5) {
                [selfRef appendOperationLine:line vendor:NO];
                selfRef.lastLoggedProgress = current;
            }
        } else {
            [selfRef appendOperationLine:line vendor:NO];
        }
    } completion:^(int status, NSString *output) {
        typeof(self) selfRef = weakSelf;
        if (!selfRef || selfRef.operationGeneration != generation) return;
        void (^finalize)(void) = ^{
            if (!selfRef.operationActive || selfRef.operationGeneration != generation) return;
            [selfRef.progress stopAnimation:nil];
            selfRef.progress.indeterminate = NO;
            NSString *command = operationCommand;
            NSString *resultCommand = ([command isEqualToString:@"DI"] && [arguments containsObject:@"-p"]) ? @"DI -p" : command;
            BOOL requiresExplicitSuccess = [@[@"UF", @"DI", @"DB", @"EF", @"EL", @"UL"] containsObject:command];
            NSString *trustedVendorOutput = selfRef.vendorLogFollower.trustworthyForResult ? (selfRef.vendorOperationOutput ?: @"") : @"";
            NSString *combinedOutput = [NSString stringWithFormat:@"%@\n%@", output ?: @"", trustedVendorOutput];
            BOOL hasFailure = RKOutputContainsFailure(combinedOutput);
            BOOL hasSuccess = RKOutputIndicatesCommandSuccess(resultCommand, combinedOutput);
            BOOL canceled = selfRef.cancelRequested;
            BOOL uncertain = !canceled && status == 0 && !hasFailure && requiresExplicitSuccess && !hasSuccess;
            BOOL success = RKOperationSucceeded(resultCommand, status, combinedOutput, canceled);
            selfRef.cancelButton.enabled = NO;
            if (canceled) {
                selfRef.operationLabel.stringValue = [NSString stringWithFormat:@"%@已取消", label];
                [selfRef appendLog:[NSString stringWithFormat:@"■ %@已取消，未按成功处理", label]];
            } else if (success) {
                selfRef.progress.doubleValue = 100;
                if ([command isEqualToString:@"UF"] && [arguments containsObject:@"-noreset"]) {
                    selfRef.operationLabel.stringValue = @"烧录成功（保持 Loader，未自动重启）";
                    [selfRef appendLog:@"提示：已按 -noreset 保持 Loader；如需启动系统，请手动复位或重新上电。"];
                } else if ([command isEqualToString:@"UF"]) {
                    selfRef.operationLabel.stringValue = @"烧录成功，设备正在重启";
                } else {
                    selfRef.operationLabel.stringValue = [NSString stringWithFormat:@"%@完成", label];
                }
                [selfRef appendLog:[NSString stringWithFormat:@"✓ %@成功", label]];
            } else if (uncertain) {
                selfRef.operationLabel.stringValue = [NSString stringWithFormat:@"%@结果不确定", label];
                [selfRef appendLog:[NSString stringWithFormat:@"⚠ %@退出码为 0，但缺少厂商成功终态，请勿当作成功", label]];
            } else {
                selfRef.operationLabel.stringValue = [NSString stringWithFormat:@"%@失败（代码 %d）", label, status];
                [selfRef appendLog:[NSString stringWithFormat:@"✗ %@失败，退出代码：%d", label, status]];
            }
            selfRef.vendorLogFollower = nil;
            selfRef.recentOperationLines = nil;
            selfRef.vendorOperationOutput = nil;
            selfRef.vendorSessionWarningShown = NO;
            selfRef.cancelRequested = NO;
            selfRef.operationActive = NO;
            if (outputCompletion) outputCompletion(combinedOutput, success);
            if (selfRef.terminationCompletion) [selfRef finishTerminationIfPossible];
            else [selfRef pollDevices:NO];
        };
        RKVendorLogFollower *follower = selfRef.vendorLogFollower;
        if (follower) [follower stopWithCompletion:finalize]; else finalize();
    }];
    if (!started) {
        [self.progress stopAnimation:nil];
        self.progress.indeterminate = NO;
        self.cancelButton.enabled = NO;
    }
}

- (void)cancelOperation:(id)sender {
    if (!self.operationActive || self.cancelRequested) return;
    self.cancelRequested = YES;
    self.cancelButton.enabled = NO;
    [self appendLog:@"正在取消当前操作…"];
    self.operationLabel.stringValue = @"正在取消…";
    [self.runner cancel];
}

- (void)clearLog:(id)sender { self.logText.string = @""; }
- (void)refreshDevices:(id)sender { [self pollDevices:YES]; }

- (void)appendLog:(NSString *)line {
    NSString *clean = [RKStripANSI(line ?: @"") stringByTrimmingCharactersInSet:NSCharacterSet.newlineCharacterSet];
    if (!clean.length) return;
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.dateFormat = @"HH:mm:ss";
    NSString *text = [NSString stringWithFormat:@"[%@] %@\n", [formatter stringFromDate:NSDate.date], clean];
    NSDictionary *attributes = @{NSFontAttributeName: [NSFont monospacedSystemFontOfSize:12 weight:NSFontWeightRegular], NSForegroundColorAttributeName: NSColor.textColor};
    [self.logText.textStorage appendAttributedString:[[NSAttributedString alloc] initWithString:text attributes:attributes]];
    [self.logText scrollToEndOfDocument:nil];
}

- (void)startMonitoring {
    self.deviceTimer = [NSTimer scheduledTimerWithTimeInterval:1.5 target:self selector:@selector(deviceTimerFired:) userInfo:nil repeats:YES];
    [self pollDevices:YES];
}
- (void)deviceTimerFired:(NSTimer *)timer { [self pollDevices:NO]; }

- (void)pollDevices:(BOOL)force {
    if (self.terminating || self.runner.running || self.operationActive || self.pollInFlight) return;
    NSURL *tool = self.toolURL;
    if (!tool) return;
    self.pollInFlight = YES;
    if (force) self.operationLabel.stringValue = @"正在检测设备…";
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        NSDictionary *capture = RKCapture(tool, @[@"LD"]);
        NSString *output = capture[@"output"];
        NSArray *found = RKParseDevices(output);
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) selfRef = weakSelf;
            if (!selfRef) return;
            selfRef.pollInFlight = NO;
            if (selfRef.terminating) {
                [selfRef finishTerminationIfPossible];
                return;
            }
            if (selfRef.runner.running || selfRef.operationActive) return;
            [selfRef updateDevices:found];
            if (force) {
                NSString *trimmed = [output stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
                if (trimmed.length) [selfRef appendLog:trimmed];
                selfRef.operationLabel.stringValue = @"准备就绪";
            }
        });
    });
}

- (NSString *)displayName:(NSDictionary *)device {
    return [NSString stringWithFormat:@"%@-%@-%@ :%@", device[@"number"], device[@"vid"], device[@"pid"], [device[@"mode"] uppercaseString]];
}

- (void)updateDevices:(NSArray<NSDictionary *> *)found {
    if ([self.devices isEqualToArray:found]) return;
    self.devices = found;
    [self.devicePopup removeAllItems];
    if (!found.count) {
        self.deviceStatus.stringValue = @"没有发现设备";
        self.deviceStatus.textColor = RKDanger();
        [self.devicePopup addItemWithTitle:@"请连接 Rockchip USB 设备"];
        self.devicePopup.enabled = NO;
    } else if (found.count == 1) {
        NSDictionary *device = found.firstObject;
        self.deviceStatus.stringValue = [NSString stringWithFormat:@"发现一个 %@ 设备", [device[@"mode"] uppercaseString]];
        self.deviceStatus.textColor = RKSuccess();
        [self.devicePopup addItemWithTitle:[self displayName:device]];
        self.devicePopup.enabled = NO;
        [self appendLog:[NSString stringWithFormat:@"检测到设备：%@", [self displayName:device]]];
    } else {
        self.deviceStatus.stringValue = [NSString stringWithFormat:@"发现 %ld 个设备（禁止写入）", (long)found.count];
        self.deviceStatus.textColor = RKDanger();
        for (NSDictionary *device in found) [self.devicePopup addItemWithTitle:[self displayName:device]];
        self.devicePopup.enabled = NO;
        [self appendLog:@"检测到多台设备：为防止误烧，已禁用破坏性操作。"];
    }
}

- (void)showError:(NSString *)message {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.alertStyle = NSAlertStyleCritical;
    alert.messageText = @"RKDevelopTool";
    alert.informativeText = message;
    [alert runModal];
}

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tableView { return self.partitionRows.count; }
- (NSView *)tableView:(NSTableView *)tableView viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    if (row < 0 || row >= (NSInteger)self.partitionRows.count) return nil;
    NSDictionary *entry = self.partitionRows[(NSUInteger)row];
    NSString *identifier = tableColumn.identifier;
    if ([identifier isEqualToString:@"number"]) {
        NSTextField *number = [NSTextField labelWithString:[NSString stringWithFormat:@"%ld", (long)row + 1]];
        number.font = RKWindowsFont(12, NO);
        number.alignment = NSTextAlignmentCenter;
        return number;
    }
    if ([identifier isEqualToString:@"selected"]) {
        NSButton *checkbox = [NSButton checkboxWithTitle:@"" target:self action:@selector(partitionSelectionChanged:)];
        checkbox.state = [entry[@"selected"] boolValue] ? NSControlStateValueOn : NSControlStateValueOff;
        checkbox.tag = row;
        checkbox.alignment = NSTextAlignmentCenter;
        checkbox.focusRingType = NSFocusRingTypeNone;
        return checkbox;
    }
    if ([identifier isEqualToString:@"browse"]) {
        RKWindowsButton *button = RKWindowsButtonMake(@"…", self, @selector(partitionBrowseClicked:));
        button.tag = row;
        button.font = RKWindowsFont(13, YES);
        return button;
    }
    NSString *value = @"";
    if ([identifier isEqualToString:@"name"]) value = entry[@"name"] ?: @"";
    else if ([identifier isEqualToString:@"path"]) value = entry[@"path"] ?: @"";
    else if ([identifier isEqualToString:@"address"]) value = [entry[@"kind"] isEqualToString:@"partition"] ? RKFormatPartitionLBA(entry[@"start"]) : @"0x00000000";
    else if ([identifier isEqualToString:@"size"]) value = [entry[@"kind"] isEqualToString:@"partition"] ? RKFormatPartitionSize(entry) : @"—";
    NSTextField *field = [NSTextField labelWithString:value];
    field.font = RKWindowsFont(12, NO);
    field.lineBreakMode = NSLineBreakByTruncatingMiddle;
    field.toolTip = value;
    if ([identifier isEqualToString:@"address"] || [identifier isEqualToString:@"size"]) field.font = [NSFont monospacedSystemFontOfSize:11 weight:NSFontWeightRegular];
    return field;
}

- (BOOL)hasActiveWork { return self.operationActive || self.runner.running || self.pollInFlight; }

- (void)finishTerminationIfPossible {
    if (!self.terminationCompletion || [self hasActiveWork]) return;
    dispatch_block_t completion = self.terminationCompletion;
    self.terminationCompletion = nil;
    completion();
}

- (void)prepareToTerminateWithCompletion:(dispatch_block_t)completion {
    self.terminating = YES;
    [self.deviceTimer invalidate];
    self.deviceTimer = nil;
    if (![self hasActiveWork]) {
        if (completion) completion();
        return;
    }
    self.terminationCompletion = [completion copy];
    if (self.runner.running && !self.cancelRequested) {
        self.cancelRequested = YES;
        self.cancelButton.enabled = NO;
        self.operationLabel.stringValue = @"正在安全停止操作后退出…";
        [self appendLog:@"收到退出请求，正在停止 upgrade_tool 并等待子进程回收…"];
        [self.runner cancel];
    } else if (self.operationActive) {
        self.operationLabel.stringValue = @"正在收集最后的厂商日志后退出…";
    } else if (self.pollInFlight) {
        self.operationLabel.stringValue = @"正在等待设备检测结束后退出…";
    }
    [self finishTerminationIfPossible];
}

- (void)stopMonitoring {
    self.terminating = YES;
    [self.deviceTimer invalidate];
    self.deviceTimer = nil;
}
@end

@interface RKAppDelegate : NSObject <NSApplicationDelegate>
@property(nonatomic) RKMainWindowController *controller;
@property(nonatomic) BOOL terminationPending;
@end

@implementation RKAppDelegate
- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
    self.controller = [[RKMainWindowController alloc] init];
    [self.controller showWindow:nil];
    [NSApp activateIgnoringOtherApps:YES];
}
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender { return YES; }
- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)sender {
    if (![self.controller hasActiveWork]) {
        [self.controller stopMonitoring];
        return NSTerminateNow;
    }
    if (!self.terminationPending) {
        self.terminationPending = YES;
        __weak typeof(self) weakSelf = self;
        [self.controller prepareToTerminateWithCompletion:^{
            typeof(self) selfRef = weakSelf;
            selfRef.terminationPending = NO;
            [sender replyToApplicationShouldTerminate:YES];
        }];
    }
    return NSTerminateLater;
}
- (void)applicationWillTerminate:(NSNotification *)notification { [self.controller stopMonitoring]; }
@end

static void RKInstallMainMenu(void) {
    NSMenu *mainMenu = [[NSMenu alloc] initWithTitle:@""];
    NSMenuItem *appItem = [[NSMenuItem alloc] initWithTitle:@"" action:nil keyEquivalent:@""];
    [mainMenu addItem:appItem];
    NSMenu *appMenu = [[NSMenu alloc] initWithTitle:@"RKDevelopTool"];
    [appMenu addItemWithTitle:@"关于 RKDevelopTool" action:@selector(orderFrontStandardAboutPanel:) keyEquivalent:@""];
    [appMenu addItem:NSMenuItem.separatorItem];
    [appMenu addItemWithTitle:@"退出 RKDevelopTool" action:@selector(terminate:) keyEquivalent:@"q"];
    appItem.submenu = appMenu;
    NSApp.mainMenu = mainMenu;
}

int main(int argc, const char *argv[]) {
    (void)argc;
    (void)argv;
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        RKAppDelegate *delegate = [[RKAppDelegate alloc] init];
        app.delegate = delegate;
        RKInstallMainMenu();
        [app run];
    }
    return 0;
}
