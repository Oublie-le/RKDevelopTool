#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString *RKStripANSI(NSString *text);
FOUNDATION_EXPORT NSNumber * _Nullable RKProgressFromText(NSString *text);
FOUNDATION_EXPORT NSArray<NSDictionary<NSString *, NSString *> *> *RKParseDevices(NSString *output);
FOUNDATION_EXPORT NSDictionary<NSString *, NSString *> *RKParseFirmwareFields(NSString *output);
/// Validates the raw hexadecimal LocationID token printed by `LD` for use
/// with upgrade_tool's global `-s <LocationID>` selector.
FOUNDATION_EXPORT BOOL RKIsValidLocationID(NSString *location);
/// Returns the uppercased command after supported global options, or an empty
/// string when the argument vector is malformed.
FOUNDATION_EXPORT NSString *RKCommandNameFromArguments(NSArray<NSString *> *arguments);
/// Parses the RFI `Flash Size: <MB>MB,value=0x<sectors>` record.
/// `sectors` is the authoritative 512-byte LBA count reported by the device.
/// Returns nil when the raw count is absent, zero, malformed, or would use the
/// upgrade_tool v2.25 UINT32_MAX sentinel instead of an explicit sector count.
FOUNDATION_EXPORT NSDictionary<NSString *, id> * _Nullable RKParseFlashInfo(NSString *output);
/// Returns YES when RID/RFI output identifies the selected storage as eMMC.
FOUNDATION_EXPORT BOOL RKOutputIndicatesEMMC(NSString *output);
/// Parses the `CMDLINE: mtdparts=...` layout from a Rockchip parameter file.
/// Each ordered item contains `name` (NSString), `start`/`size` (NSNumber,
/// 512-byte LBA units), and `grow` (NSNumber/BOOL). A grow-to-end partition has
/// size zero and is only accepted as the final item. Returns nil for an absent,
/// ambiguous, overlapping, duplicate, or numerically invalid layout.
FOUNDATION_EXPORT NSArray<NSDictionary<NSString *, id> *> * _Nullable RKParseParameterPartitions(NSString *text);
/// Detailed variant of `RKParseParameterPartitions`. On failure, `errorMessage`
/// receives a sanitized reason that identifies the parsing stage or partition
/// index without echoing source text, partition names, or file paths. A valid
/// `mtdparts` value may have other whitespace-delimited kernel arguments before
/// or after it, but the CMDLINE must contain exactly one `mtdparts=` key.
FOUNDATION_EXPORT NSArray<NSDictionary<NSString *, id> *> * _Nullable RKParseParameterPartitionsWithError(
    NSString *text, NSString * _Nullable * _Nullable errorMessage);
/// Parses the exact table emitted by upgrade_tool `PL`. Each ordered item
/// contains `scheme` (`parameter`, `env`, or `gpt`), `name`, `start`, and
/// `size`. The hexadecimal values are 512-byte LBA units. Returns nil when the
/// table framing or any row is malformed or unsafe.
FOUNDATION_EXPORT NSArray<NSDictionary<NSString *, id> *> * _Nullable RKParsePartitionList(NSString *output);
/// Formats an LBA value the same way as upgrade_tool's table (for example,
/// `0x00004000`). Invalid values produce an empty string.
FOUNDATION_EXPORT NSString *RKFormatPartitionLBA(NSNumber * _Nullable value);
/// Formats a partition size, using `-` for an imported grow-to-end partition.
FOUNDATION_EXPORT NSString *RKFormatPartitionSize(NSDictionary<NSString *, id> *partition);
/// Compares two ordered layouts by partition name and start/size (and by scheme
/// when both layouts came from `PL`). An explicitly grow-to-end item acts as a
/// size wildcard so an imported parameter layout can be compared with the
/// device-resolved final size returned by `PL`.
FOUNDATION_EXPORT BOOL RKPartitionLayoutsEqual(NSArray<NSDictionary<NSString *, id> *> *left,
                                               NSArray<NSDictionary<NSString *, id> *> *right);
/// Returns YES only when every requested target has an exact same-name entry
/// in `layout` with the same start and size. A requested grow-to-end target
/// accepts the positive device-resolved size (including PL's UINT32_MAX
/// sentinel). Differences in unrequested partitions are intentionally ignored.
FOUNDATION_EXPORT BOOL RKPartitionTargetsMatchLayout(NSArray<NSDictionary<NSString *, id> *> *targets,
                                                     NSArray<NSDictionary<NSString *, id> *> *layout);
/// Returns the logical byte size that a partition image expands to. Ordinary
/// images return their physical file length. Android sparse v1 images are
/// structurally validated (including every chunk) and return
/// `total_blks * blk_sz`; malformed sparse images return nil. `isSparse` and
/// `error` are optional outputs.
FOUNDATION_EXPORT NSNumber * _Nullable RKPartitionImageLogicalBytes(NSURL *url,
                                                                    BOOL * _Nullable isSparse,
                                                                    NSString * _Nullable * _Nullable error);
FOUNDATION_EXPORT BOOL RKOutputContainsSuccess(NSString *output);
FOUNDATION_EXPORT BOOL RKOutputContainsFailure(NSString *output);
FOUNDATION_EXPORT BOOL RKOutputIndicatesCommandSuccess(NSString *command, NSString *output);
FOUNDATION_EXPORT BOOL RKOperationSucceeded(NSString *command, int status, NSString *output, BOOL cancelRequested);

@interface RKOutputFramer : NSObject
- (NSArray<NSString *> *)appendData:(NSData *)data;
- (NSArray<NSString *> *)finish;
@end

NS_ASSUME_NONNULL_END
