#import "RKToolCore.h"

NSString *RKStripANSI(NSString *text) {
    if (!text.length) return @"";
    NSError *error = nil;
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"\\x1B\\[[0-?]*[ -/]*[@-~]" options:0 error:&error];
    if (!regex || error) return text;
    NSString *clean = [regex stringByReplacingMatchesInString:text options:0 range:NSMakeRange(0, text.length) withTemplate:@""];
    NSRegularExpression *osc = [NSRegularExpression regularExpressionWithPattern:@"\\x1B\\][^\\x07]*(?:\\x07|\\x1B\\\\)" options:0 error:nil];
    return [osc stringByReplacingMatchesInString:clean options:0 range:NSMakeRange(0, clean.length) withTemplate:@""];
}

NSNumber *RKProgressFromText(NSString *text) {
    NSString *clean = RKStripANSI(text);
    NSArray<NSString *> *patterns = @[@"\\(([0-9]{1,3}(?:\\.[0-9]+)?)%\\)", @"([0-9]{1,3}(?:\\.[0-9]+)?)%"];
    for (NSString *pattern in patterns) {
        NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:pattern options:0 error:nil];
        NSTextCheckingResult *match = [regex firstMatchInString:clean options:0 range:NSMakeRange(0, clean.length)];
        if (!match || match.numberOfRanges < 2) continue;
        double value = [[clean substringWithRange:[match rangeAtIndex:1]] doubleValue];
        return @(MIN(100.0, MAX(0.0, value)));
    }
    return nil;
}

static NSString *RKValue(NSString *line, NSArray<NSString *> *keys) {
    for (NSString *key in keys) {
        NSString *escaped = [NSRegularExpression escapedPatternForString:key];
        NSString *pattern = [NSString stringWithFormat:@"(?i)\\b%@\\s*[=:]\\s*([^,\\s]+)", escaped];
        NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:pattern options:0 error:nil];
        NSTextCheckingResult *match = [regex firstMatchInString:line options:0 range:NSMakeRange(0, line.length)];
        if (match.numberOfRanges > 1) return [line substringWithRange:[match rangeAtIndex:1]];
    }
    return nil;
}

NSArray<NSDictionary<NSString *, NSString *> *> *RKParseDevices(NSString *output) {
    NSString *clean = RKStripANSI(output);
    NSMutableArray *result = [NSMutableArray array];
    [clean enumerateLinesUsingBlock:^(NSString *line, BOOL *stop) {
        (void)stop;
        if ([line rangeOfString:@"DevNo" options:NSCaseInsensitiveSearch].location == NSNotFound) return;
        NSString *number = RKValue(line, @[@"DevNo"]);
        if (!number.length) return;
        [result addObject:@{
            @"number": number,
            @"vid": RKValue(line, @[@"Vid"]) ?: @"----",
            @"pid": RKValue(line, @[@"Pid"]) ?: @"----",
            @"location": RKValue(line, @[@"LocationID", @"Location"]) ?: @"-",
            @"mode": RKValue(line, @[@"Mode"]) ?: @"Unknown",
            @"serial": RKValue(line, @[@"SerialNo", @"Serial"]) ?: @""
        }];
    }];
    return result;
}

static NSString *RKFirstCapture(NSString *text, NSArray<NSString *> *patterns) {
    for (NSString *pattern in patterns) {
        NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:pattern options:NSRegularExpressionCaseInsensitive error:nil];
        NSTextCheckingResult *match = [regex firstMatchInString:text options:0 range:NSMakeRange(0, text.length)];
        if (match.numberOfRanges > 1) {
            return [[text substringWithRange:[match rangeAtIndex:1]] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        }
    }
    return nil;
}

NSDictionary<NSString *, NSString *> *RKParseFirmwareFields(NSString *output) {
    NSString *clean = RKStripANSI(output);
    NSString *firmware = RKFirstCapture(clean, @[
        @"FW\\s*Ver\\s*[:=]\\s*([^\\t\\r\\n,]+)",
        @"Firmware\\s*(?:Version|Ver)\\s*[:=]\\s*([^\\t\\r\\n,]+)",
        @"(?<!Loader\\s)\\bVersion\\s*[:=]\\s*([^\\t\\r\\n,]+)",
        @"固件版本\\s*[:=]\\s*([^\\r\\n,]+)"
    ]);
    NSString *loader = RKFirstCapture(clean, @[
        @"Loader\\s*(?:Version|Ver)\\s*[:=]\\s*([^\\t\\r\\n,]+)"
    ]);
    NSString *chip = RKFirstCapture(clean, @[
        @"Chip\\s*Info\\s*[:=]\\s*([^\\t\\r\\n,]+)",
        @"Chip\\s*Tag\\s*[:=]\\s*([^\\t\\r\\n,]+)",
        @"Support\\s*Type\\s*[:=]\\s*([^\\t\\r\\n,]+)",
        @"(?:Chip|Support Chip)\\s*[:=]\\s*([^\\r\\n,]+)",
        @"芯片(?:信息)?\\s*[:=]\\s*([^\\r\\n,]+)"
    ]);
    NSMutableDictionary *result = [NSMutableDictionary dictionary];
    if (firmware.length) result[@"firmware"] = firmware;
    if (loader.length) result[@"loader"] = loader;
    if (chip.length) result[@"chip"] = chip;
    return result;
}

static NSUInteger RKLastTokenLocation(NSString *text, NSArray<NSString *> *tokens) {
    NSUInteger latest = NSNotFound;
    for (NSString *token in tokens) {
        NSRange range = [text rangeOfString:token options:NSBackwardsSearch];
        if (range.location != NSNotFound && (latest == NSNotFound || range.location > latest)) latest = range.location;
    }
    return latest;
}

BOOL RKOutputContainsSuccess(NSString *output) {
    NSString *lower = RKStripANSI(output).lowercaseString;
    NSArray<NSString *> *tokens = @[@"upgrade firmware ok.", @"upgrade firmware success", @"download firmware success",
                                    @"download image ok.", @"download parameter ok.", @"download boot ok.", @"download boot success",
                                    @"erase flash ok.", @"erase flash success", @"upgrade loader ok."];
    return RKLastTokenLocation(lower, tokens) != NSNotFound;
}

BOOL RKOutputContainsFailure(NSString *output) {
    NSString *lower = RKStripANSI(output).lowercaseString;
    NSArray<NSString *> *successTokens = @[@"upgrade firmware ok.", @"upgrade firmware success", @"download firmware success",
                                           @"download image ok.", @"download parameter ok.", @"download boot ok.", @"download boot success",
                                           @"erase flash ok.", @"erase flash success", @"upgrade loader ok."];
    NSUInteger success = RKLastTokenLocation(lower, successTokens);

    NSUInteger failure = NSNotFound;
    NSRegularExpression *failWord = [NSRegularExpression regularExpressionWithPattern:@"(?i)\\b(?:fail|failed|failure)\\b" options:0 error:nil];
    NSTextCheckingResult *lastFail = [failWord matchesInString:lower options:0 range:NSMakeRange(0, lower.length)].lastObject;
    if (lastFail) failure = lastFail.range.location;
    NSArray<NSString *> *failureTokens = @[@"error:", @"no found any rockusb", @"creating comm object failed",
                                           @"file is not valid format", @"partition too small", @"can't open file"];
    NSUInteger tokenFailure = RKLastTokenLocation(lower, failureTokens);
    if (tokenFailure != NSNotFound && (failure == NSNotFound || tokenFailure > failure)) failure = tokenFailure;

    return failure != NSNotFound && (success == NSNotFound || failure > success);
}

BOOL RKOutputIndicatesCommandSuccess(NSString *command, NSString *output) {
    NSString *upper = [[command uppercaseString] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    NSString *lower = RKStripANSI(output).lowercaseString;
    if ([upper isEqualToString:@"UF"]) return [lower containsString:@"upgrade firmware ok."];
    if ([upper isEqualToString:@"DI -P"]) return [lower containsString:@"download parameter ok."];
    if ([upper isEqualToString:@"DI"]) return [lower containsString:@"download image ok."];
    if ([upper isEqualToString:@"DB"]) {
        return [lower containsString:@"download boot ok."] || [lower containsString:@"download boot success"];
    }
    if ([upper isEqualToString:@"EF"]) {
        return [lower containsString:@"erase flash ok."] || [lower containsString:@"erase flash success"];
    }
    if ([upper isEqualToString:@"UL"]) return [lower containsString:@"upgrade loader ok."];
    return !RKOutputContainsFailure(output);
}

BOOL RKOperationSucceeded(NSString *command, int status, NSString *output, BOOL cancelRequested) {
    if (cancelRequested || status != 0 || RKOutputContainsFailure(output)) return NO;
    NSString *upper = [[command uppercaseString] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    BOOL requiresExplicitSuccess = [@[@"UF", @"DI", @"DI -P", @"DB", @"EF", @"UL"] containsObject:upper];
    return !requiresExplicitSuccess || RKOutputIndicatesCommandSuccess(upper, output);
}

@interface RKOutputFramer ()
@property(nonatomic) NSMutableData *buffer;
@property(nonatomic) NSLock *lock;
@end

@implementation RKOutputFramer

- (instancetype)init {
    if ((self = [super init])) {
        _buffer = [NSMutableData data];
        _lock = [[NSLock alloc] init];
    }
    return self;
}

- (NSArray<NSString *> *)appendData:(NSData *)data {
    [self.lock lock];
    [self.buffer appendData:data];
    NSArray *lines = [self drain:NO];
    [self.lock unlock];
    return lines;
}

- (NSArray<NSString *> *)finish {
    [self.lock lock];
    NSArray *lines = [self drain:YES];
    [self.lock unlock];
    return lines;
}

- (NSArray<NSString *> *)drain:(BOOL)remainder {
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    const unsigned char *bytes = self.buffer.bytes;
    NSUInteger length = self.buffer.length;
    NSUInteger start = 0;
    NSUInteger index = 0;
    while (index < length) {
        if (bytes[index] == '\n' || bytes[index] == '\r') {
            if (index > start) {
                NSData *lineData = [self.buffer subdataWithRange:NSMakeRange(start, index - start)];
                [lines addObject:[[NSString alloc] initWithData:lineData encoding:NSUTF8StringEncoding] ?: @""];
            }
            index++;
            while (index < length && (bytes[index] == '\n' || bytes[index] == '\r')) index++;
            start = index;
        } else {
            index++;
        }
    }
    if (start > 0) [self.buffer replaceBytesInRange:NSMakeRange(0, start) withBytes:NULL length:0];
    if (remainder && self.buffer.length) {
        [lines addObject:[[NSString alloc] initWithData:self.buffer encoding:NSUTF8StringEncoding] ?: @""];
        [self.buffer setLength:0];
    }
    return lines;
}

@end
