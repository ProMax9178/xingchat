#import "AppDelegate.h"
#import "XGRootController.h"
#import "XGStore.h"

static void XGHandleException(NSException *ex);

static void XGLog(NSString *fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    NSString *s = [[NSString alloc] initWithFormat:fmt arguments:ap];
    va_end(ap);
    NSDateFormatter *df = [[NSDateFormatter alloc] init];
    df.dateFormat = @"HH:mm:ss";
    NSString *line = [NSString stringWithFormat:@"[%@] %@\n", [df stringFromDate:[NSDate date]], s];
    NSString *path = [XGDocumentsPath() stringByAppendingPathComponent:@"launch.log"];
    NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:path];
    if (!fh) {
        [line writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:NULL];
    } else {
        @try {
            [fh seekToEndOfFile];
            [fh writeData:[line dataUsingEncoding:NSUTF8StringEncoding]];
            [fh closeFile];
        } @catch (__unused NSException *e) {}
    }
}

void XGInstallExceptionLogger(void) {
    NSSetUncaughtExceptionHandler(&XGHandleException);
}

static void XGHandleException(NSException *ex) {
    XGLog(@"CRASH %@ : %@\n%@", ex.name, ex.reason, [ex.callStackSymbols componentsJoinedByString:@"\n"]);
}

@implementation AppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    XGInstallExceptionLogger();
    XGLog(@"didFinishLaunching");
    [[XGStore shared] bootstrap];
    return YES;
}

- (UISceneConfiguration *)application:(UIApplication *)application configurationForConnectingSceneSession:(UISceneSession *)connectingSceneSession options:(UISceneConnectionOptions *)options {
    return [[UISceneConfiguration alloc] initWithName:@"Default Configuration" sessionRole:connectingSceneSession.role];
}

@end
