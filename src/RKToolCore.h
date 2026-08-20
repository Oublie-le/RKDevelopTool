#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString *RKStripANSI(NSString *text);
FOUNDATION_EXPORT NSNumber * _Nullable RKProgressFromText(NSString *text);
FOUNDATION_EXPORT NSArray<NSDictionary<NSString *, NSString *> *> *RKParseDevices(NSString *output);
FOUNDATION_EXPORT NSDictionary<NSString *, NSString *> *RKParseFirmwareFields(NSString *output);
FOUNDATION_EXPORT BOOL RKOutputContainsSuccess(NSString *output);
FOUNDATION_EXPORT BOOL RKOutputContainsFailure(NSString *output);
FOUNDATION_EXPORT BOOL RKOutputIndicatesCommandSuccess(NSString *command, NSString *output);
FOUNDATION_EXPORT BOOL RKOperationSucceeded(NSString *command, int status, NSString *output, BOOL cancelRequested);

@interface RKOutputFramer : NSObject
- (NSArray<NSString *> *)appendData:(NSData *)data;
- (NSArray<NSString *> *)finish;
@end

NS_ASSUME_NONNULL_END
