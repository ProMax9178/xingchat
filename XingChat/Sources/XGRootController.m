#import "XGRootController.h"
#import "XGChatViewController.h"
#import "XGBotsViewController.h"
#import "XGSettingsViewController.h"

@implementation XGRootController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemGroupedBackgroundColor];

    XGChatViewController *chat = [[XGChatViewController alloc] init];
    UINavigationController *n1 = [[UINavigationController alloc] initWithRootViewController:chat];
    n1.navigationBar.prefersLargeTitles = NO;
    n1.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"对话" image:[UIImage systemImageNamed:@"bubble.left.and.bubble.right"] tag:0];

    XGBotsViewController *bots = [[XGBotsViewController alloc] init];
    UINavigationController *n2 = [[UINavigationController alloc] initWithRootViewController:bots];
    n2.navigationBar.prefersLargeTitles = YES;
    n2.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"机器人" image:[UIImage systemImageNamed:@"person.crop.circle"] tag:1];

    XGSettingsViewController *settings = [[XGSettingsViewController alloc] init];
    UINavigationController *n3 = [[UINavigationController alloc] initWithRootViewController:settings];
    n3.navigationBar.prefersLargeTitles = YES;
    n3.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"设置" image:[UIImage systemImageNamed:@"gearshape"] tag:2];

    self.viewControllers = @[n1, n2, n3];

    UITabBarAppearance *ap = [[UITabBarAppearance alloc] init];
    [ap configureWithDefaultBackground];
    self.tabBar.standardAppearance = ap;
    if (@available(iOS 15.0, *)) {
        self.tabBar.scrollEdgeAppearance = ap;
    }
}

@end
