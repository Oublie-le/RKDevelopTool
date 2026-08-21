#import "RKToolCore.h"
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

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

static NSNumber *RKParsePartitionNumber(NSString *token) {
    if (![token isKindOfClass:NSString.class] || token.length == 0) return nil;
    BOOL hexadecimal = [token hasPrefix:@"0x"] || [token hasPrefix:@"0X"];
    NSString *digits = hexadecimal ? [token substringFromIndex:2] : token;
    if (digits.length == 0) return nil;

    NSCharacterSet *allowed = hexadecimal
        ? [NSCharacterSet characterSetWithCharactersInString:@"0123456789abcdefABCDEF"]
        : NSCharacterSet.decimalDigitCharacterSet;
    if ([digits rangeOfCharacterFromSet:allowed.invertedSet].location != NSNotFound) return nil;
    // A Rockchip parameter/PL LBA is a uint32. Limit the textual length before
    // conversion so NSScanner can never silently saturate a huge input.
    if ((hexadecimal && digits.length > 8) || (!hexadecimal && digits.length > 10)) return nil;

    unsigned long long value = 0;
    NSScanner *scanner = [NSScanner scannerWithString:digits];
    BOOL scanned = hexadecimal ? [scanner scanHexLongLong:&value] : [scanner scanUnsignedLongLong:&value];
    if (!scanned || !scanner.isAtEnd || value > UINT32_MAX) return nil;
    return @(value);
}

static BOOL RKPartitionNameIsSafe(NSString *name) {
    if (![name isKindOfClass:NSString.class] || name.length == 0 || name.length > 64) return NO;
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:
        @"^[A-Za-z0-9][A-Za-z0-9._-]*$" options:0 error:nil];
    return [regex firstMatchInString:name options:0 range:NSMakeRange(0, name.length)] != nil;
}

static BOOL RKPartitionRangeIsValid(unsigned long long start, unsigned long long size, BOOL grow) {
    if (start > UINT32_MAX || (!grow && size == 0)) return NO;
    if (grow) return YES;
    return size <= UINT32_MAX && start + size <= (unsigned long long)UINT32_MAX + 1ULL;
}

static BOOL RKPartitionRangesOverlap(NSDictionary<NSString *, id> *left,
                                     NSDictionary<NSString *, id> *right) {
    unsigned long long leftStart = [left[@"start"] unsignedLongLongValue];
    unsigned long long rightStart = [right[@"start"] unsignedLongLongValue];
    BOOL leftGrow = [left[@"grow"] boolValue];
    BOOL rightGrow = [right[@"grow"] boolValue];
    unsigned long long leftSize = [left[@"size"] unsignedLongLongValue];
    unsigned long long rightSize = [right[@"size"] unsignedLongLongValue];
    unsigned long long addressLimit = (unsigned long long)UINT32_MAX + 1ULL;
    unsigned long long leftEnd = leftGrow ? addressLimit : leftStart + leftSize;
    unsigned long long rightEnd = rightGrow ? addressLimit : rightStart + rightSize;
    return !(leftEnd <= rightStart || rightEnd <= leftStart);
}

static void RKSetParameterError(NSString * _Nullable * _Nullable errorMessage, NSString *message) {
    if (errorMessage) *errorMessage = message;
}

NSArray<NSDictionary<NSString *, id> *> *RKParseParameterPartitionsWithError(
    NSString *text, NSString * _Nullable * _Nullable errorMessage) {
    if (errorMessage) *errorMessage = nil;
    if (![text isKindOfClass:NSString.class] || text.length == 0) {
        RKSetParameterError(errorMessage, @"parameter 文本为空。");
        return nil;
    }
    NSString *clean = RKStripANSI(text);
    NSArray<NSString *> *lines = [clean componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet];
    NSRegularExpression *cmdlineRegex = [NSRegularExpression regularExpressionWithPattern:
        @"^\\s*CMDLINE\\s*:\\s*(.*?)\\s*$" options:NSRegularExpressionCaseInsensitive error:nil];

    NSString *cmdline = nil;
    for (NSString *line in lines) {
        NSTextCheckingResult *match = [cmdlineRegex firstMatchInString:line options:0 range:NSMakeRange(0, line.length)];
        if (!match) continue;
        if (cmdline != nil) {
            RKSetParameterError(errorMessage, @"检测到多个 CMDLINE 字段，无法确定分区表。");
            return nil;
        }
        if (match.numberOfRanges < 2) {
            RKSetParameterError(errorMessage, @"CMDLINE 字段格式不正确。");
            return nil;
        }
        cmdline = [line substringWithRange:[match rangeAtIndex:1]];
    }
    if (cmdline == nil) {
        RKSetParameterError(errorMessage, @"未找到 CMDLINE 字段。");
        return nil;
    }
    if (cmdline.length == 0) {
        RKSetParameterError(errorMessage, @"CMDLINE 字段为空。");
        return nil;
    }

    // Locate the key independently from its value so a malformed key cannot
    // be hidden inside a permissive trailing-argument match. The whitespace
    // boundary intentionally excludes names such as `vendor.mtdparts=`.
    NSRegularExpression *mtdKeyRegex = [NSRegularExpression regularExpressionWithPattern:
        @"(?:^|\\s)mtdparts\\s*=" options:NSRegularExpressionCaseInsensitive error:nil];
    NSArray<NSTextCheckingResult *> *mtdKeys = [mtdKeyRegex matchesInString:cmdline options:0
        range:NSMakeRange(0, cmdline.length)];
    if (mtdKeys.count == 0) {
        RKSetParameterError(errorMessage, @"CMDLINE 中未找到 mtdparts。");
        return nil;
    }
    if (mtdKeys.count != 1) {
        RKSetParameterError(errorMessage, @"CMDLINE 中存在多个 mtdparts，无法安全解析。");
        return nil;
    }

    NSRegularExpression *mtdHeaderRegex = [NSRegularExpression regularExpressionWithPattern:
        @"(?:^|\\s)mtdparts\\s*=\\s*([A-Za-z0-9][A-Za-z0-9._-]*)\\s*:\\s*"
        options:NSRegularExpressionCaseInsensitive error:nil];
    NSTextCheckingResult *mtdHeader = [mtdHeaderRegex firstMatchInString:cmdline options:0
        range:NSMakeRange(0, cmdline.length)];
    if (!mtdHeader || mtdHeader.numberOfRanges < 2 ||
        mtdHeader.range.location != mtdKeys.firstObject.range.location) {
        RKSetParameterError(errorMessage, @"mtdparts 设备名或分隔符格式不正确。");
        return nil;
    }

    // Parse one anchored partition entry at a time. This makes the closing ')'
    // an unambiguous boundary: a comma continues the partition list, while
    // whitespace may introduce ordinary kernel arguments after mtdparts.
    NSRegularExpression *entryRegex = [NSRegularExpression regularExpressionWithPattern:
        @"\\s*(-|(?:0[xX][0-9A-Fa-f]+|[0-9]+))\\s*@\\s*(0[xX][0-9A-Fa-f]+|[0-9]+)\\s*\\(\\s*([A-Za-z0-9][A-Za-z0-9._-]{0,63})(?::([A-Za-z][A-Za-z0-9_-]*(?::[A-Za-z][A-Za-z0-9_-]*)*))?\\s*\\)"
        options:0 error:nil];
    NSRegularExpression *kernelSuffixRegex = [NSRegularExpression regularExpressionWithPattern:
        @"^[A-Za-z0-9_.-]+(?:=[^\\s\\x00-\\x1F\\x7F]+)?(?:\\s+[A-Za-z0-9_.-]+(?:=[^\\s\\x00-\\x1F\\x7F]+)?)*$"
        options:0 error:nil];
    NSMutableArray<NSDictionary<NSString *, id> *> *result = [NSMutableArray array];
    NSMutableSet<NSString *> *names = [NSMutableSet set];
    NSUInteger cursor = NSMaxRange(mtdHeader.range);
    BOOL listComplete = NO;

    while (!listComplete) {
        NSUInteger index = result.count;
        if (cursor >= cmdline.length) {
            RKSetParameterError(errorMessage, [NSString stringWithFormat:@"第 %lu 个分区条目缺失。",
                                                        (unsigned long)(index + 1)]);
            return nil;
        }
        NSTextCheckingResult *match = [entryRegex firstMatchInString:cmdline options:NSMatchingAnchored
            range:NSMakeRange(cursor, cmdline.length - cursor)];
        if (!match || match.numberOfRanges < 4) {
            RKSetParameterError(errorMessage, [NSString stringWithFormat:@"第 %lu 个分区条目格式不正确。",
                                                        (unsigned long)(index + 1)]);
            return nil;
        }
        NSString *sizeToken = [cmdline substringWithRange:[match rangeAtIndex:1]];
        NSString *startToken = [cmdline substringWithRange:[match rangeAtIndex:2]];
        NSString *name = [cmdline substringWithRange:[match rangeAtIndex:3]];
        BOOL grow = [sizeToken isEqualToString:@"-"];
        NSNumber *start = RKParsePartitionNumber(startToken);
        NSNumber *size = grow ? @0 : RKParsePartitionNumber(sizeToken);
        NSString *canonicalName = name.lowercaseString;

        if (!start || !size || !RKPartitionNameIsSafe(name)) {
            RKSetParameterError(errorMessage, [NSString stringWithFormat:@"第 %lu 个分区的数值或名称不合法。",
                                                        (unsigned long)(index + 1)]);
            return nil;
        }
        if ([names containsObject:canonicalName]) {
            RKSetParameterError(errorMessage, [NSString stringWithFormat:@"第 %lu 个分区名与前面的条目重复。",
                                                        (unsigned long)(index + 1)]);
            return nil;
        }
        if (!RKPartitionRangeIsValid(start.unsignedLongLongValue, size.unsignedLongLongValue, grow)) {
            RKSetParameterError(errorMessage, [NSString stringWithFormat:@"第 %lu 个分区范围无效或超出 32 位 LBA 空间。",
                                                        (unsigned long)(index + 1)]);
            return nil;
        }

        NSDictionary<NSString *, id> *partition = @{
            @"name": name,
            @"start": start,
            @"size": size,
            @"grow": @(grow)
        };
        for (NSUInteger previousIndex = 0; previousIndex < result.count; previousIndex++) {
            NSDictionary<NSString *, id> *previous = result[previousIndex];
            if (RKPartitionRangesOverlap(previous, partition)) {
                RKSetParameterError(errorMessage, [NSString stringWithFormat:
                    @"第 %lu 个分区与第 %lu 个分区的 LBA 范围重叠。",
                    (unsigned long)(index + 1), (unsigned long)(previousIndex + 1)]);
                return nil;
            }
        }
        [names addObject:canonicalName];
        [result addObject:partition];

        cursor = NSMaxRange(match.range);
        NSUInteger whitespaceStart = cursor;
        while (cursor < cmdline.length &&
               [[NSCharacterSet whitespaceCharacterSet] characterIsMember:[cmdline characterAtIndex:cursor]]) cursor++;
        BOOL hadWhitespace = cursor > whitespaceStart;
        if (cursor == cmdline.length) {
            listComplete = YES;
        } else if ([cmdline characterAtIndex:cursor] == ',') {
            if (grow) {
                RKSetParameterError(errorMessage, @"伸展到末尾的分区必须是分区表最后一项。");
                return nil;
            }
            cursor++;
        } else if (!hadWhitespace) {
            RKSetParameterError(errorMessage, @"mtdparts 分区表末尾包含未分隔的内容。");
            return nil;
        } else {
            NSString *suffix = [cmdline substringFromIndex:cursor];
            NSTextCheckingResult *suffixMatch = [kernelSuffixRegex firstMatchInString:suffix options:0
                range:NSMakeRange(0, suffix.length)];
            if (!suffixMatch || !NSEqualRanges(suffixMatch.range, NSMakeRange(0, suffix.length))) {
                RKSetParameterError(errorMessage, @"mtdparts 之后的内核参数格式不正确。");
                return nil;
            }
            listComplete = YES;
        }
    }

    return result.count > 0 ? [result copy] : nil;
}

NSArray<NSDictionary<NSString *, id> *> *RKParseParameterPartitions(NSString *text) {
    return RKParseParameterPartitionsWithError(text, nil);
}

NSArray<NSDictionary<NSString *, id> *> *RKParsePartitionList(NSString *output) {
    if (![output isKindOfClass:NSString.class] || output.length == 0) return nil;
    NSString *clean = RKStripANSI(output);
    NSArray<NSString *> *lines = [clean componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet];
    NSRegularExpression *schemeRegex = [NSRegularExpression regularExpressionWithPattern:
        @"^\\s*Partition\\s+Info\\((parameter|env|gpt)\\):\\s*$"
        options:NSRegularExpressionCaseInsensitive error:nil];

    NSInteger schemeLine = -1;
    NSString *scheme = nil;
    for (NSUInteger index = 0; index < lines.count; index++) {
        NSString *line = lines[index];
        NSTextCheckingResult *match = [schemeRegex firstMatchInString:line options:0 range:NSMakeRange(0, line.length)];
        if (!match) continue;
        if (schemeLine >= 0 || match.numberOfRanges < 2) return nil;
        schemeLine = (NSInteger)index;
        scheme = [[line substringWithRange:[match rangeAtIndex:1]] lowercaseString];
    }
    if (schemeLine < 0 || scheme.length == 0) return nil;

    NSUInteger cursor = (NSUInteger)schemeLine + 1;
    NSCharacterSet *whitespace = NSCharacterSet.whitespaceAndNewlineCharacterSet;
    while (cursor < lines.count && [[lines[cursor] stringByTrimmingCharactersInSet:whitespace] length] == 0) cursor++;
    if (cursor >= lines.count) return nil;
    NSRegularExpression *columnRegex = [NSRegularExpression regularExpressionWithPattern:
        @"^\\s*NO\\s+LBA\\s+Size\\s+Name\\s*$" options:NSRegularExpressionCaseInsensitive error:nil];
    if (![columnRegex firstMatchInString:lines[cursor] options:0 range:NSMakeRange(0, [lines[cursor] length])]) return nil;
    cursor++;

    NSRegularExpression *rowRegex = [NSRegularExpression regularExpressionWithPattern:
        @"^\\s*([0-9]{2,})\\s+(0x[0-9A-Fa-f]{8})\\s+(0x[0-9A-Fa-f]{8})\\s+([A-Za-z0-9][A-Za-z0-9._-]{0,63})\\s*$"
        options:0 error:nil];
    NSMutableArray<NSDictionary<NSString *, id> *> *result = [NSMutableArray array];
    NSMutableSet<NSString *> *names = [NSMutableSet set];
    unsigned long long expectedNumber = ULLONG_MAX;

    for (; cursor < lines.count; cursor++) {
        NSString *line = lines[cursor];
        if ([[line stringByTrimmingCharactersInSet:whitespace] length] == 0) continue;
        NSTextCheckingResult *match = [rowRegex firstMatchInString:line options:0 range:NSMakeRange(0, line.length)];
        if (!match || match.numberOfRanges < 5) return nil;

        NSString *numberToken = [line substringWithRange:[match rangeAtIndex:1]];
        unsigned long long number = 0;
        NSScanner *numberScanner = [NSScanner scannerWithString:numberToken];
        if (![numberScanner scanUnsignedLongLong:&number] || !numberScanner.isAtEnd || number > UINT32_MAX) return nil;
        if (expectedNumber == ULLONG_MAX) {
            if (number != 0 && number != 1) return nil;
        } else if (number != expectedNumber) {
            return nil;
        }
        expectedNumber = number + 1;

        NSNumber *start = RKParsePartitionNumber([line substringWithRange:[match rangeAtIndex:2]]);
        NSNumber *size = RKParsePartitionNumber([line substringWithRange:[match rangeAtIndex:3]]);
        NSString *name = [line substringWithRange:[match rangeAtIndex:4]];
        NSString *canonicalName = name.lowercaseString;
        if (!start || !size || size.unsignedLongLongValue == 0 || !RKPartitionNameIsSafe(name) ||
            [names containsObject:canonicalName]) return nil;

        NSDictionary<NSString *, id> *partition = @{
            @"scheme": scheme,
            @"name": name,
            @"start": start,
            @"size": size
        };
        [names addObject:canonicalName];
        [result addObject:partition];
    }
    if (result.count == 0) return nil;

    unsigned long long addressLimit = (unsigned long long)UINT32_MAX + 1ULL;
    for (NSUInteger index = 0; index < result.count; index++) {
        NSDictionary<NSString *, id> *partition = result[index];
        unsigned long long start = [partition[@"start"] unsignedLongLongValue];
        unsigned long long size = [partition[@"size"] unsignedLongLongValue];
        BOOL sentinelGrow = size == UINT32_MAX;
        if ((sentinelGrow && index + 1 != result.count) ||
            (!sentinelGrow && start + size > addressLimit)) return nil;
        unsigned long long end = sentinelGrow ? addressLimit : start + size;
        for (NSUInteger previousIndex = 0; previousIndex < index; previousIndex++) {
            NSDictionary<NSString *, id> *previous = result[previousIndex];
            unsigned long long previousStart = [previous[@"start"] unsignedLongLongValue];
            unsigned long long previousSize = [previous[@"size"] unsignedLongLongValue];
            unsigned long long previousEnd = previousSize == UINT32_MAX ? addressLimit : previousStart + previousSize;
            if (!(previousEnd <= start || end <= previousStart)) return nil;
        }
    }
    return [result copy];
}

NSString *RKFormatPartitionLBA(NSNumber *value) {
    if (![value isKindOfClass:NSNumber.class]) return @"";
    unsigned long long raw = value.unsignedLongLongValue;
    if (raw > UINT32_MAX || ![value isEqualToNumber:@(raw)]) return @"";
    return [NSString stringWithFormat:@"0x%08llx", raw];
}

NSString *RKFormatPartitionSize(NSDictionary<NSString *, id> *partition) {
    if (![partition isKindOfClass:NSDictionary.class]) return @"";
    NSNumber *grow = partition[@"grow"];
    if ([grow isKindOfClass:NSNumber.class] && grow.boolValue) return @"-";
    return RKFormatPartitionLBA(partition[@"size"]);
}

static BOOL RKComparablePartitionIsValid(NSDictionary<NSString *, id> *partition, BOOL *growOut) {
    if (![partition isKindOfClass:NSDictionary.class]) return NO;
    NSString *name = partition[@"name"];
    NSNumber *start = partition[@"start"];
    NSNumber *size = partition[@"size"];
    NSNumber *growValue = partition[@"grow"];
    NSString *scheme = partition[@"scheme"];
    if (!RKPartitionNameIsSafe(name) || ![start isKindOfClass:NSNumber.class] || ![size isKindOfClass:NSNumber.class] ||
        (growValue && ![growValue isKindOfClass:NSNumber.class]) ||
        (scheme && (![scheme isKindOfClass:NSString.class] ||
                    ![@[@"parameter", @"env", @"gpt"] containsObject:scheme.lowercaseString]))) return NO;
    BOOL grow = growValue.boolValue;
    if (RKFormatPartitionLBA(start).length == 0 || (!grow && (size.unsignedLongLongValue == 0 || RKFormatPartitionLBA(size).length == 0)) ||
        (grow && size.unsignedLongLongValue != 0)) return NO;
    if (growOut) *growOut = grow;
    return YES;
}

BOOL RKPartitionLayoutsEqual(NSArray<NSDictionary<NSString *, id> *> *left,
                             NSArray<NSDictionary<NSString *, id> *> *right) {
    if (![left isKindOfClass:NSArray.class] || ![right isKindOfClass:NSArray.class] || left.count == 0 || left.count != right.count) return NO;
    for (NSUInteger index = 0; index < left.count; index++) {
        NSDictionary<NSString *, id> *leftPartition = left[index];
        NSDictionary<NSString *, id> *rightPartition = right[index];
        BOOL leftGrow = NO;
        BOOL rightGrow = NO;
        if (!RKComparablePartitionIsValid(leftPartition, &leftGrow) ||
            !RKComparablePartitionIsValid(rightPartition, &rightGrow) ||
            (leftGrow && index + 1 != left.count) || (rightGrow && index + 1 != right.count)) return NO;
        if (![leftPartition[@"name"] isEqual:rightPartition[@"name"]] ||
            ![leftPartition[@"start"] isEqualToNumber:rightPartition[@"start"]]) return NO;
        NSString *leftScheme = leftPartition[@"scheme"];
        NSString *rightScheme = rightPartition[@"scheme"];
        if (leftScheme && rightScheme && [leftScheme caseInsensitiveCompare:rightScheme] != NSOrderedSame) return NO;
        if (!leftGrow && !rightGrow && ![leftPartition[@"size"] isEqualToNumber:rightPartition[@"size"]]) return NO;
    }
    return YES;
}

BOOL RKPartitionTargetsMatchLayout(NSArray<NSDictionary<NSString *, id> *> *targets,
                                   NSArray<NSDictionary<NSString *, id> *> *layout) {
    if (![targets isKindOfClass:NSArray.class] || ![layout isKindOfClass:NSArray.class] ||
        targets.count == 0 || layout.count == 0) return NO;
    NSMutableSet<NSString *> *requestedNames = [NSMutableSet set];
    for (NSDictionary<NSString *, id> *target in targets) {
        BOOL targetGrow = NO;
        if (!RKComparablePartitionIsValid(target, &targetGrow)) return NO;
        NSString *name = target[@"name"];
        if ([requestedNames containsObject:name]) return NO;
        [requestedNames addObject:name];

        NSDictionary<NSString *, id> *actual = nil;
        for (NSDictionary<NSString *, id> *candidate in layout) {
            BOOL candidateGrow = NO;
            if (!RKComparablePartitionIsValid(candidate, &candidateGrow)) return NO;
            if ([candidate[@"name"] isEqualToString:name]) {
                if (actual) return NO;
                actual = candidate;
            }
        }
        if (!actual || ![target[@"start"] isEqualToNumber:actual[@"start"]]) return NO;
        unsigned long long actualSize = [actual[@"size"] unsignedLongLongValue];
        if (actualSize == 0 || (!targetGrow && ![target[@"size"] isEqualToNumber:actual[@"size"]])) return NO;
    }
    return YES;
}

static uint16_t RKReadLE16(const unsigned char *bytes) {
    return (uint16_t)bytes[0] | ((uint16_t)bytes[1] << 8);
}

static uint32_t RKReadLE32(const unsigned char *bytes) {
    return (uint32_t)bytes[0] |
           ((uint32_t)bytes[1] << 8) |
           ((uint32_t)bytes[2] << 16) |
           ((uint32_t)bytes[3] << 24);
}

static BOOL RKReadImageBytes(int descriptor, unsigned long long offset, void *buffer, size_t length) {
    if (offset > (unsigned long long)LLONG_MAX) return NO;
    size_t completed = 0;
    while (completed < length) {
        off_t readOffset = (off_t)(offset + completed);
        ssize_t count = pread(descriptor, (unsigned char *)buffer + completed, length - completed, readOffset);
        if (count < 0 && errno == EINTR) continue;
        if (count <= 0) return NO;
        completed += (size_t)count;
    }
    return YES;
}

static NSNumber *RKPartitionImageFailure(int descriptor,
                                         NSString * _Nullable * _Nullable error,
                                         NSString *message) {
    if (descriptor >= 0) close(descriptor);
    if (error) *error = message;
    return nil;
}

NSNumber *RKPartitionImageLogicalBytes(NSURL *url,
                                       BOOL *isSparse,
                                       NSString * _Nullable * _Nullable error) {
    if (isSparse) *isSparse = NO;
    if (error) *error = nil;
    if (![url isKindOfClass:NSURL.class] || !url.isFileURL) {
        if (error) *error = @"镜像路径不是本地文件";
        return nil;
    }

    const char *path = url.fileSystemRepresentation;
    if (!path) {
        if (error) *error = @"无法读取镜像路径";
        return nil;
    }
    int descriptor = open(path, O_RDONLY | O_CLOEXEC);
    if (descriptor < 0) {
        NSString *reason = [NSString stringWithUTF8String:strerror(errno)] ?: @"unknown error";
        if (error) *error = [NSString stringWithFormat:@"无法打开镜像：%@", reason];
        return nil;
    }

    struct stat info;
    if (fstat(descriptor, &info) != 0 || info.st_size < 0 || !S_ISREG(info.st_mode)) {
        return RKPartitionImageFailure(descriptor, error, @"镜像不是可读取的普通文件");
    }
    unsigned long long fileBytes = (unsigned long long)info.st_size;
    if (fileBytes < sizeof(uint32_t)) {
        close(descriptor);
        return @(fileBytes);
    }

    unsigned char magicBytes[4];
    if (!RKReadImageBytes(descriptor, 0, magicBytes, sizeof(magicBytes))) {
        return RKPartitionImageFailure(descriptor, error, @"读取镜像文件头失败");
    }
    static const uint32_t RKSparseMagic = 0xed26ff3aU;
    if (RKReadLE32(magicBytes) != RKSparseMagic) {
        close(descriptor);
        return @(fileBytes);
    }
    if (isSparse) *isSparse = YES;

    // Android sparse format v1.0 base header (sparse_header_t).
    enum { RKBaseFileHeaderSize = 28, RKBaseChunkHeaderSize = 12 };
    unsigned char header[RKBaseFileHeaderSize];
    if (fileBytes < sizeof(header) || !RKReadImageBytes(descriptor, 0, header, sizeof(header))) {
        return RKPartitionImageFailure(descriptor, error, @"Android sparse 文件头被截断");
    }

    uint16_t majorVersion = RKReadLE16(header + 4);
    uint16_t minorVersion = RKReadLE16(header + 6);
    uint16_t fileHeaderSize = RKReadLE16(header + 8);
    uint16_t chunkHeaderSize = RKReadLE16(header + 10);
    uint32_t blockSize = RKReadLE32(header + 12);
    uint32_t totalBlocks = RKReadLE32(header + 16);
    uint32_t totalChunks = RKReadLE32(header + 20);

    if (majorVersion != 1 || minorVersion != 0) {
        return RKPartitionImageFailure(descriptor, error, @"不支持的 Android sparse 版本（仅支持 v1.0）");
    }
    if (fileHeaderSize < RKBaseFileHeaderSize || chunkHeaderSize < RKBaseChunkHeaderSize) {
        return RKPartitionImageFailure(descriptor, error, @"Android sparse 文件头或 chunk 头长度无效");
    }
    if ((unsigned long long)fileHeaderSize > fileBytes) {
        return RKPartitionImageFailure(descriptor, error, @"Android sparse 扩展文件头被截断");
    }
    if (blockSize == 0 || blockSize % 4 != 0 || totalBlocks == 0 || totalChunks == 0) {
        return RKPartitionImageFailure(descriptor, error, @"Android sparse 块大小或计数无效");
    }

    unsigned long long minimumChunkBytes = (unsigned long long)totalChunks * chunkHeaderSize;
    if (minimumChunkBytes > fileBytes - fileHeaderSize) {
        return RKPartitionImageFailure(descriptor, error, @"Android sparse chunk 表被截断");
    }

    unsigned long long offset = fileHeaderSize;
    unsigned long long expandedBlocks = 0;
    for (uint32_t index = 0; index < totalChunks; index++) {
        unsigned char chunkHeader[RKBaseChunkHeaderSize];
        if (offset > fileBytes || fileBytes - offset < chunkHeaderSize ||
            !RKReadImageBytes(descriptor, offset, chunkHeader, sizeof(chunkHeader))) {
            return RKPartitionImageFailure(descriptor, error, @"Android sparse chunk 头被截断");
        }

        uint16_t chunkType = RKReadLE16(chunkHeader);
        uint16_t reserved = RKReadLE16(chunkHeader + 2);
        uint32_t chunkBlocks = RKReadLE32(chunkHeader + 4);
        uint32_t chunkTotalSize = RKReadLE32(chunkHeader + 8);
        if (reserved != 0 || chunkTotalSize < chunkHeaderSize) {
            return RKPartitionImageFailure(descriptor, error, @"Android sparse chunk 头字段无效");
        }

        unsigned long long expectedTotalSize = 0;
        unsigned long long outputBlocks = chunkBlocks;
        switch (chunkType) {
            case 0xcac1: { // RAW
                if (chunkBlocks == 0) {
                    return RKPartitionImageFailure(descriptor, error, @"Android sparse RAW chunk 不能为空");
                }
                unsigned long long payload = (unsigned long long)chunkBlocks * blockSize;
                expectedTotalSize = (unsigned long long)chunkHeaderSize + payload;
                break;
            }
            case 0xcac2: // FILL
                if (chunkBlocks == 0) {
                    return RKPartitionImageFailure(descriptor, error, @"Android sparse FILL chunk 不能为空");
                }
                expectedTotalSize = (unsigned long long)chunkHeaderSize + sizeof(uint32_t);
                break;
            case 0xcac3: // DONT_CARE
                if (chunkBlocks == 0) {
                    return RKPartitionImageFailure(descriptor, error, @"Android sparse DONT_CARE chunk 不能为空");
                }
                expectedTotalSize = chunkHeaderSize;
                break;
            case 0xcac4: // CRC32 (does not expand to output blocks)
                if (chunkBlocks != 0) {
                    return RKPartitionImageFailure(descriptor, error, @"Android sparse CRC32 chunk 的块数必须为 0");
                }
                outputBlocks = 0;
                expectedTotalSize = (unsigned long long)chunkHeaderSize + sizeof(uint32_t);
                break;
            default:
                return RKPartitionImageFailure(descriptor, error, @"Android sparse 包含未知 chunk 类型");
        }

        if (expectedTotalSize > UINT32_MAX || chunkTotalSize != expectedTotalSize) {
            return RKPartitionImageFailure(descriptor, error, @"Android sparse chunk total_sz 与类型不匹配");
        }
        if (expandedBlocks > UINT32_MAX - outputBlocks) {
            return RKPartitionImageFailure(descriptor, error, @"Android sparse 展开块数溢出");
        }
        expandedBlocks += outputBlocks;
        if ((unsigned long long)chunkTotalSize > fileBytes - offset) {
            return RKPartitionImageFailure(descriptor, error, @"Android sparse chunk 数据被截断");
        }
        offset += chunkTotalSize;
    }

    if (expandedBlocks != totalBlocks) {
        return RKPartitionImageFailure(descriptor, error, @"Android sparse chunk 块数与文件头不一致");
    }
    if (offset != fileBytes) {
        return RKPartitionImageFailure(descriptor, error, @"Android sparse 末尾含有多余数据");
    }

    close(descriptor);
    return @((unsigned long long)totalBlocks * blockSize);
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
    NSUInteger failure = NSNotFound;
    NSRegularExpression *failWord = [NSRegularExpression regularExpressionWithPattern:@"(?i)\\b(?:fail|failed|failure)\\b" options:0 error:nil];
    NSTextCheckingResult *lastFail = [failWord matchesInString:lower options:0 range:NSMakeRange(0, lower.length)].lastObject;
    if (lastFail) failure = lastFail.range.location;
    NSArray<NSString *> *failureTokens = @[@"error:", @"no found any rockusb", @"creating comm object failed",
                                           @"file is not valid format", @"partition too small", @"can't open file"];
    NSUInteger tokenFailure = RKLastTokenLocation(lower, failureTokens);
    if (tokenFailure != NSNotFound && (failure == NSNotFound || tokenFailure > failure)) failure = tokenFailure;

    // Output supplied here is already scoped to the current process and the
    // trusted vendor-log session.  An explicit failure is therefore sticky:
    // a later success marker must not hide an earlier failed stage (especially
    // when a command writes more than one image).  Known non-fatal diagnostics
    // such as "ftruncate: Invalid argument" do not match the tokens above.
    return failure != NSNotFound;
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
