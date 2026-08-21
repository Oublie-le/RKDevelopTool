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

BOOL RKIsValidLocationID(NSString *location) {
    if (location.length == 0 || location.length > 8) return NO;
    NSCharacterSet *hex = [NSCharacterSet characterSetWithCharactersInString:@"0123456789abcdefABCDEF"];
    if ([location rangeOfCharacterFromSet:hex.invertedSet].location != NSNotFound) return NO;
    unsigned long long value = 0;
    NSScanner *scanner = [NSScanner scannerWithString:location];
    return [scanner scanHexLongLong:&value] && scanner.isAtEnd && value <= UINT32_MAX;
}

NSString *RKCommandNameFromArguments(NSArray<NSString *> *arguments) {
    if (arguments.count == 0) return @"";
    NSUInteger index = 0;
    if ([arguments.firstObject caseInsensitiveCompare:@"-s"] == NSOrderedSame) {
        if (arguments.count < 3 || !RKIsValidLocationID(arguments[1])) return @"";
        index = 2;
    }
    NSString *command = [arguments[index] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (command.length == 0 || [command hasPrefix:@"-"]) return @"";
    return command.uppercaseString;
}

NSDictionary<NSString *, id> *RKParseFlashInfo(NSString *output) {
    NSString *clean = RKStripANSI(output);
    // The human-readable MB value is rounded by upgrade_tool.  The hexadecimal
    // value is the exact number of 512-byte sectors and is what EL must use.
    NSRegularExpression *sizeRegex = [NSRegularExpression regularExpressionWithPattern:
        @"(?im)^\\s*Flash\\s+Size\\s*:\\s*([0-9]+)\\s*MB\\s*,\\s*value\\s*=\\s*0x([0-9a-f]+)\\s*$"
        options:NSRegularExpressionCaseInsensitive error:nil];
    NSTextCheckingResult *match = [sizeRegex firstMatchInString:clean options:0 range:NSMakeRange(0, clean.length)];
    if (!match || match.numberOfRanges < 3) return nil;

    NSString *sizeText = [clean substringWithRange:[match rangeAtIndex:1]];
    NSString *sectorText = [clean substringWithRange:[match rangeAtIndex:2]];
    if (sectorText.length == 0 || sectorText.length > 8) return nil;

    unsigned long long sectors = 0;
    NSScanner *hexScanner = [NSScanner scannerWithString:sectorText];
    if (![hexScanner scanHexLongLong:&sectors] || !hexScanner.isAtEnd || sectors == 0 || sectors >= UINT32_MAX) return nil;

    // A uint32 sector count cannot legitimately produce an excessively large
    // MB field, so cap its textual length before converting as an extra guard.
    if (sizeText.length == 0 || sizeText.length > 10) return nil;
    unsigned long long sizeMB = 0;
    NSScanner *decimalScanner = [NSScanner scannerWithString:sizeText];
    if (![decimalScanner scanUnsignedLongLong:&sizeMB] || !decimalScanner.isAtEnd) return nil;
    // upgrade_tool derives the displayed MB value from the raw 512-byte
    // sector count.  Requiring the two fields to agree prevents a damaged or
    // interleaved RFI line from authorizing a destructive operation.
    if (sizeMB != sectors / 2048ULL) return nil;

    NSMutableDictionary<NSString *, id> *result = [@{
        @"sectors": @(sectors),
        @"bytes": @(sectors * 512ULL),
        @"sizeMB": @(sizeMB)
    } mutableCopy];

    NSRegularExpression *manufacturerRegex = [NSRegularExpression regularExpressionWithPattern:
        @"(?im)^\\s*(?:Flash\\s+)?Manufacturer\\s*:\\s*([^,\\r\\n]+)"
        options:NSRegularExpressionCaseInsensitive error:nil];
    NSTextCheckingResult *manufacturerMatch = [manufacturerRegex firstMatchInString:clean options:0 range:NSMakeRange(0, clean.length)];
    if (manufacturerMatch.numberOfRanges > 1) {
        NSString *manufacturer = [[clean substringWithRange:[manufacturerMatch rangeAtIndex:1]]
            stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (manufacturer.length) result[@"manufacturer"] = manufacturer;
    }
    return result;
}

BOOL RKOutputIndicatesEMMC(NSString *output) {
    NSString *clean = RKStripANSI(output);
    NSRegularExpression *nameRegex = [NSRegularExpression regularExpressionWithPattern:@"(?i)\\be\\s*-?\\s*mmc\\b" options:0 error:nil];
    if ([nameRegex firstMatchInString:clean options:0 range:NSMakeRange(0, clean.length)]) return YES;

    // 45 4D 4D 43 is the ASCII signature "EMMC" returned by RID.  Accept
    // optional 0x prefixes and normal byte separators, but not arbitrary text.
    NSRegularExpression *idRegex = [NSRegularExpression regularExpressionWithPattern:
        @"(?i)(?<![0-9a-f])(?:0x)?45(?:[\\s,:-]+)(?:0x)?4d(?:[\\s,:-]+)(?:0x)?4d(?:[\\s,:-]+)(?:0x)?43(?![0-9a-f])"
        options:0 error:nil];
    if ([idRegex firstMatchInString:clean options:0 range:NSMakeRange(0, clean.length)]) return YES;

    NSRegularExpression *compactIDRegex = [NSRegularExpression regularExpressionWithPattern:
        @"(?i)(?<![0-9a-f])454d4d43(?![0-9a-f])" options:0 error:nil];
    return [compactIDRegex firstMatchInString:clean options:0 range:NSMakeRange(0, clean.length)] != nil;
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
                                    @"erase flash ok.", @"erase flash success", @"erase lba ok.", @"upgrade loader ok."];
    return RKLastTokenLocation(lower, tokens) != NSNotFound;
}

BOOL RKOutputContainsFailure(NSString *output) {
    NSString *lower = RKStripANSI(output).lowercaseString;
    NSArray<NSString *> *successTokens = @[@"upgrade firmware ok.", @"upgrade firmware success", @"download firmware success",
                                           @"download image ok.", @"download parameter ok.", @"download boot ok.", @"download boot success",
                                           @"erase flash ok.", @"erase flash success", @"erase lba ok.", @"upgrade loader ok."];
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
    if ([upper isEqualToString:@"EL"]) return [lower containsString:@"erase lba ok."];
    if ([upper isEqualToString:@"UL"]) return [lower containsString:@"upgrade loader ok."];
    return !RKOutputContainsFailure(output);
}

BOOL RKOperationSucceeded(NSString *command, int status, NSString *output, BOOL cancelRequested) {
    if (cancelRequested || status != 0 || RKOutputContainsFailure(output)) return NO;
    NSString *upper = [[command uppercaseString] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    BOOL requiresExplicitSuccess = [@[@"UF", @"DI", @"DI -P", @"DB", @"EF", @"EL", @"UL"] containsObject:upper];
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
