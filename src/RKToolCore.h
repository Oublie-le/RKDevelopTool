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
FOUNDATION_EXPORT BOOL RKOutputContainsSuccess(NSString *output);
FOUNDATION_EXPORT BOOL RKOutputContainsFailure(NSString *output);
FOUNDATION_EXPORT BOOL RKOutputIndicatesCommandSuccess(NSString *command, NSString *output);
FOUNDATION_EXPORT BOOL RKOperationSucceeded(NSString *command, int status, NSString *output, BOOL cancelRequested);

@interface RKOutputFramer : NSObject
- (NSArray<NSString *> *)appendData:(NSData *)data;
- (NSArray<NSString *> *)finish;
@end

NS_ASSUME_NONNULL_END
