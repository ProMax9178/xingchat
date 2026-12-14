#import "SceneDelegate.h"
#import "XGRootController.h"
#import "XGStore.h"

@implementation SceneDelegate

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    if (![scene isKindOfClass:[UIWindowScene class]]) return;
    UIWindowScene *ws = (UIWindowScene *)scene;
    self.window = [[UIWindow alloc] initWithWindowScene:ws];
    [[XGStore shared] bootstrap];
    self.window.rootViewController = [[XGRootController alloc] init];
    [self.window makeKeyAndVisible];
}

@end
