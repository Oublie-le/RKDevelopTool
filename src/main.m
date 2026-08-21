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
@property(nonatomic) NSURL *downloadImageURL;

@property(nonatomic) NSArray<NSButton *> *upgradeActionButtons;
@property(nonatomic) NSArray<NSTextField *> *infoLabels;
@property(nonatomic) NSArray<NSTextField *> *infoFields;
@property(nonatomic) NSTextField *firmwareLabel;
@property(nonatomic) NSTextField *firmwarePath;
@property(nonatomic) NSButton *firmwareBrowse;
@property(nonatomic) NSButton *noReset;
@property(nonatomic) NSTextField *noResetHelp;
@property(nonatomic) NSTextField *upgradeTip;

@property(nonatomic) NSPopUpButton *partitionPopup;
@property(nonatomic) NSTextField *downloadSectionTitle;
@property(nonatomic) NSTextField *downloadPartitionLabel;
@property(nonatomic) NSTextField *downloadImageLabel;
@property(nonatomic) NSTextField *downloadTableTitle;
@property(nonatomic) NSTextField *downloadPath;
@property(nonatomic) NSButton *downloadBrowse;
@property(nonatomic) NSButton *downloadExecute;
@property(nonatomic) NSTableView *partitionTable;
@property(nonatomic) NSScrollView *partitionScroll;
@property(nonatomic) NSTextField *downloadWarning;
@property(nonatomic) NSArray<NSArray<NSString *> *> *partitionRows;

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
        window.title = @"RKDevelopTool v0.1.0";
        window.minSize = NSMakeSize(1020, 620);
        window.appearance = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
        window.delegate = self;
        [window center];
        _runner = [[RKToolRunner alloc] init];
        _devices = @[];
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
    self.downloadSectionTitle = RKLabel(@"写入单个分区镜像", 14);
    self.downloadSectionTitle.font = RKWindowsFont(14, YES);
    self.downloadSectionTitle.textColor = RKWindowsText();
    self.downloadPartitionLabel = RKLabel(@"目标分区:", 13);
    self.downloadImageLabel = RKLabel(@"镜像文件:", 13);
    self.downloadTableTitle = RKLabel(@"分区与命令参数对照", 13);
    for (NSTextField *label in @[self.downloadPartitionLabel, self.downloadImageLabel, self.downloadTableTitle]) {
        label.font = RKWindowsFont(13, NO);
        label.textColor = RKWindowsText();
    }
    self.partitionPopup = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:NO];
    [self.partitionPopup addItemsWithTitles:@[@"Parameter (-p)", @"Boot (-b)", @"Kernel (-k)", @"System (-s)", @"Recovery (-r)", @"Misc (-m)", @"U-Boot (-u)", @"Trust (-t)", @"Resource (-re)"]];
    self.partitionPopup.bezelStyle = NSBezelStyleRegularSquare;
    self.partitionPopup.font = RKWindowsFont(13, NO);
    self.partitionPopup.focusRingType = NSFocusRingTypeNone;
    self.partitionPopup.target = self;
    self.partitionPopup.action = @selector(partitionChanged:);
    self.downloadPath = RKInput(@"选择单分区镜像");
    self.downloadBrowse = RKWindowsButtonMake(@"浏览…", self, @selector(chooseDownloadImage:));
    self.downloadExecute = RKWindowsButtonMake(@"执行", self, @selector(startDownloadImage:));
    for (NSView *view in @[self.downloadSectionTitle, self.downloadPartitionLabel, self.downloadImageLabel, self.downloadTableTitle, self.partitionPopup, self.downloadPath, self.downloadBrowse, self.downloadExecute]) [page addSubview:view];

    self.partitionRows = @[
        @[@"Parameter", @"分区参数（支持 .txt）", @"-p"], @[@"Boot", @"启动镜像", @"-b"],
        @[@"Kernel", @"内核镜像", @"-k"], @[@"System", @"系统镜像", @"-s"],
        @[@"Recovery", @"恢复镜像", @"-r"], @[@"Misc", @"杂项分区", @"-m"],
        @[@"U-Boot", @"U-Boot 镜像", @"-u"], @[@"Trust", @"Trust 镜像", @"-t"],
        @[@"Resource", @"资源镜像", @"-re"]
    ];
    self.partitionTable = [[NSTableView alloc] initWithFrame:NSZeroRect];
    self.partitionTable.dataSource = self;
    self.partitionTable.delegate = self;
    self.partitionTable.rowHeight = 28;
    self.partitionTable.intercellSpacing = NSMakeSize(0, 0);
    self.partitionTable.gridStyleMask = NSTableViewSolidHorizontalGridLineMask | NSTableViewSolidVerticalGridLineMask;
    self.partitionTable.gridColor = [NSColor colorWithCalibratedWhite:0.80 alpha:1];
    self.partitionTable.backgroundColor = NSColor.whiteColor;
    self.partitionTable.usesAlternatingRowBackgroundColors = NO;
    self.partitionTable.columnAutoresizingStyle = NSTableViewLastColumnOnlyAutoresizingStyle;
    self.partitionTable.target = self;
    self.partitionTable.action = @selector(partitionRowSelected:);
    NSArray *columns = @[@[@"check", @"序号", @48], @[@"name", @"名称", @130], @[@"desc", @"说明", @210], @[@"flag", @"参数", @72]];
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
    self.partitionScroll.documentView = self.partitionTable;
    [page addSubview:self.partitionScroll];
    self.downloadWarning = [NSTextField wrappingLabelWithString:@"注意：单分区写入会直接覆盖目标分区。Loader 文件应在“高级功能 → 下载 Loader”中使用 DB 命令发送。整包 update.img 请使用“升级固件”。"];
    self.downloadWarning.textColor = RKDanger();
    self.downloadWarning.font = RKWindowsFont(12, NO);
    [page addSubview:self.downloadWarning];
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
    CGFloat left = 18, labelWidth = 76;
    self.downloadSectionTitle.frame = NSMakeRect(left, height - 34, width - 36, 20);
    self.downloadPartitionLabel.frame = NSMakeRect(left, height - 69, labelWidth, 22);
    self.partitionPopup.frame = NSMakeRect(left + labelWidth, height - 72, 205, 27);
    self.downloadExecute.frame = NSMakeRect(width - 96, height - 73, 78, 29);
    self.downloadImageLabel.frame = NSMakeRect(left, height - 105, labelWidth, 22);
    self.downloadPath.frame = NSMakeRect(left + labelWidth, height - 108, MAX(190, width - left - labelWidth - 106), 28);
    self.downloadBrowse.frame = NSMakeRect(width - 96, height - 109, 78, 29);
    self.downloadTableTitle.frame = NSMakeRect(left, height - 140, width - 36, 20);
    CGFloat tableTop = height - 146;
    CGFloat desiredTableHeight = MIN(340, MAX(230, height - 190));
    CGFloat tableBottom = MAX(78, tableTop - desiredTableHeight);
    self.partitionScroll.frame = NSMakeRect(left, tableBottom, width - 36, tableTop - tableBottom);
    self.downloadWarning.frame = NSMakeRect(left + 2, MAX(12, tableBottom - 58), width - 40, 48);
    NSTableColumn *descriptionColumn = [self.partitionTable tableColumnWithIdentifier:@"desc"];
    descriptionColumn.width = MAX(150, width - 48 - 130 - 72 - 58);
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

- (void)chooseDownloadImage:(id)sender {
    BOOL parameter = self.partitionPopup.indexOfSelectedItem == 0;
    NSArray<NSString *> *types = parameter ? @[@"txt", @"img", @"bin"] : @[@"img", @"bin"];
    NSString *title = parameter ? @"选择 Parameter 文件（.txt / .img / .bin）" : @"选择分区镜像";
    NSURL *url = [self openFileWithTitle:title types:types];
    if (!url) return;
    NSString *fileError = nil;
    if (![self validateReadableFile:url error:&fileError]) { [self showError:fileError]; return; }
    self.downloadImageURL = url;
    self.downloadPath.stringValue = url.path;
}

- (void)startDownloadImage:(id)sender {
    if (!self.downloadImageURL) { [self chooseDownloadImage:nil]; return; }
    NSString *fileError = nil;
    if (![self validateReadableFile:self.downloadImageURL error:&fileError]) { [self showError:fileError]; return; }
    NSArray *flags = @[@"-p", @"-b", @"-k", @"-s", @"-r", @"-m", @"-u", @"-t", @"-re"];
    NSInteger selected = self.partitionPopup.indexOfSelectedItem;
    if (selected < 0 || selected >= (NSInteger)flags.count) { [self showError:@"目标分区参数无效。"]; return; }
    NSString *flag = flags[(NSUInteger)selected];
    if (![self confirmTitle:@"确认写入分区镜像？" message:[NSString stringWithFormat:@"即将执行 DI %@ %@。错误的分区镜像可能导致设备无法启动。", flag, self.downloadImageURL.lastPathComponent] action:@"开始写入" critical:NO]) return;
    [self preflightAndRun:@"写入分区镜像" arguments:@[@"DI", flag, self.downloadImageURL.path]];
}

- (void)partitionChanged:(id)sender {
    (void)sender;
    self.downloadImageURL = nil;
    self.downloadPath.stringValue = @"";
    [self.partitionTable selectRowIndexes:[NSIndexSet indexSetWithIndex:(NSUInteger)MAX(0, self.partitionPopup.indexOfSelectedItem)] byExtendingSelection:NO];
}

- (void)partitionRowSelected:(NSTableView *)table {
    NSInteger row = table.selectedRow;
    if (row < 0 || row >= self.partitionPopup.numberOfItems) return;
    [self.partitionPopup selectItemAtIndex:row];
    self.downloadImageURL = nil;
    self.downloadPath.stringValue = @"";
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
    if (!url || ![self confirmTitle:@"确认下载 Loader？" message:[NSString stringWithFormat:@"将使用 DB 命令向当前设备发送 %@。", url.lastPathComponent] action:@"下载" critical:NO]) return;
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
            if (previous.count == 1) {
                NSDictionary *old = previous.firstObject, *now = fresh.firstObject;
                BOOL changed = ![old[@"location"] isEqualToString:now[@"location"]] || ([(NSString *)old[@"serial"] length] && ![old[@"serial"] isEqualToString:now[@"serial"]]);
                if (changed) {
                    selfRef.operationLabel.stringValue = @"安全预检失败：设备已变化";
                    [selfRef showError:@"设备在确认后发生了变化。请核对当前连接，再重新点击操作按钮。"]; return;
                }
            }
            [selfRef appendLog:[NSString stringWithFormat:@"安全预检通过：%@", [selfRef displayName:fresh.firstObject]]];
            [selfRef runOperation:label arguments:arguments completion:nil];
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
    NSString *identifier = tableColumn.identifier;
    if ([identifier isEqualToString:@"check"]) {
        NSTextField *number = [NSTextField labelWithString:[NSString stringWithFormat:@"%ld", (long)row + 1]];
        number.font = RKWindowsFont(12, NO);
        number.alignment = NSTextAlignmentCenter;
        return number;
    }
    NSInteger index = [identifier isEqualToString:@"name"] ? 0 : ([identifier isEqualToString:@"desc"] ? 1 : 2);
    NSTextField *field = [NSTextField labelWithString:self.partitionRows[row][index]];
    field.font = RKWindowsFont(12, NO);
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
