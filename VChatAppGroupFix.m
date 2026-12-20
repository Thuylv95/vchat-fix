#import <Foundation/Foundation.h>
#import <objc/runtime.h>

static NSURL *vchat_fallbackGroupURL(NSFileManager *fm, NSString *groupIdentifier) {
    NSArray<NSURL *> *urls = [fm URLsForDirectory:NSApplicationSupportDirectory inDomains:NSUserDomainMask];
    NSURL *baseURL = urls.firstObject ?: [NSURL fileURLWithPath:NSTemporaryDirectory() isDirectory:YES];
    NSString *safeGroup = (groupIdentifier.length > 0) ? groupIdentifier : @"default";
    NSURL *fallbackURL = [[baseURL URLByAppendingPathComponent:@"AppGroupFallback" isDirectory:YES]
                          URLByAppendingPathComponent:safeGroup isDirectory:YES];
    [fm createDirectoryAtURL:fallbackURL withIntermediateDirectories:YES attributes:nil error:nil];
    return fallbackURL;
}

@implementation NSFileManager (VChatAppGroupFix)

- (nullable NSURL *)vchat_containerURLForSecurityApplicationGroupIdentifier:(NSString *)groupIdentifier {
    NSURL *origURL = [self vchat_containerURLForSecurityApplicationGroupIdentifier:groupIdentifier];
    if (origURL != nil) {
        return origURL;
    }
    return vchat_fallbackGroupURL(self, groupIdentifier);
}

@end

@implementation NSUserDefaults (VChatAppGroupFix)

- (nullable instancetype)initWithVChatSafeSuiteName:(nullable NSString *)suitename {
    if (suitename.length > 0 && [suitename hasPrefix:@"group."]) {
        NSFileManager *fm = [NSFileManager defaultManager];
        NSURL *origURL = [fm vchat_containerURLForSecurityApplicationGroupIdentifier:suitename];
        if (origURL == nil) {
            NSString *localSuite = [@"local." stringByAppendingString:suitename];
            return [self initWithVChatSafeSuiteName:localSuite];
        }
    }
    return [self initWithVChatSafeSuiteName:suitename];
}

@end

__attribute__((constructor))
static void VChatAppGroupFixInit(void) {
    @autoreleasepool {
        Method origContainer = class_getInstanceMethod([NSFileManager class], @selector(containerURLForSecurityApplicationGroupIdentifier:));
        Method swizContainer = class_getInstanceMethod([NSFileManager class], @selector(vchat_containerURLForSecurityApplicationGroupIdentifier:));
        if (origContainer && swizContainer) {
            method_exchangeImplementations(origContainer, swizContainer);
        }

        Method origSuite = class_getInstanceMethod([NSUserDefaults class], @selector(initWithSuiteName:));
        Method swizSuite = class_getInstanceMethod([NSUserDefaults class], @selector(initWithVChatSafeSuiteName:));
        if (origSuite && swizSuite) {
            method_exchangeImplementations(origSuite, swizSuite);
        }
    }
}
