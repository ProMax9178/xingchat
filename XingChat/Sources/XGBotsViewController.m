#import "XGBotsViewController.h"
#import "XGStore.h"
#import "XGModels.h"
#import "XGBotEditViewController.h"

@interface XGBotsViewController ()
@property (nonatomic, strong) NSArray<XGBot *> *bots;
@end

@implementation XGBotsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"机器人";
    self.view.backgroundColor = [UIColor systemGroupedBackgroundColor];
    self.tableView.backgroundColor = [UIColor systemGroupedBackgroundColor];
    self.tableView.rowHeight = 68;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(addBot)];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(refresh) name:XGStoreDidChangeNotification object:nil];
    [self refresh];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refresh];
}

- (void)refresh {
    dispatch_async(dispatch_get_main_queue(), ^{
        self.bots = [[XGStore shared] bots];
        [self.tableView reloadData];
    });
}

- (void)addBot {
    XGBot *b = [XGBot defaultBot];
    b.name = @"新机器人";
    b.colorIndex = self.bots.count % 6;
    XGBotEditViewController *vc = [[XGBotEditViewController alloc] initWithBot:b isNew:YES];
    [self.navigationController pushViewController:vc animated:YES];
}

#pragma mark - Table

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.bots.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cid = @"bot";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cid];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cid];
    }
    XGBot *b = self.bots[indexPath.row];
    XGBot *active = [[XGStore shared] activeBot];
    BOOL isActive = active && [active.botId isEqualToString:b.botId];

    cell.textLabel.text = b.name.length ? b.name : @"助理";
    cell.textLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];

    XGStore *st = [XGStore shared];
    NSString *model = b.model.length ? b.model : [st resolvedChatModel];
    NSString *desc = b.instructions.length ? [b.instructions stringByReplacingOccurrencesOfString:@"\n" withString:@" "] : @"还没写工作说明";
    if (desc.length > 26) desc = [[desc substringToIndex:26] stringByAppendingString:@"…"];
    NSString *sub = model.length ? [NSString stringWithFormat:@"%@ · %@", model, desc] : desc;
    cell.detailTextLabel.text = sub;
    cell.detailTextLabel.font = [UIFont systemFontOfSize:12];
    cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];

    UILabel *avatar = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 34, 34)];
    avatar.text = b.name.length ? [b.name substringToIndex:1] : @"A";
    avatar.textAlignment = NSTextAlignmentCenter;
    avatar.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    avatar.textColor = [UIColor whiteColor];
    avatar.backgroundColor = [b tintColor];
    avatar.layer.cornerRadius = 17;
    avatar.layer.cornerCurve = kCACornerCurveContinuous;
    avatar.clipsToBounds = YES;
    UIGraphicsImageRenderer *r = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(34, 34)];
    UIImage *avatarImg = [r imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        [avatar.layer renderInContext:ctx.CGContext];
    }];
    cell.imageView.image = avatarImg;

    if (isActive) {
        UILabel *dot = [[UILabel alloc] init];
        dot.text = @"当前";
        dot.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
        dot.textColor = [UIColor systemBlueColor];
        [dot sizeToFit];
        cell.accessoryView = dot;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    } else {
        cell.accessoryView = nil;
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.row >= (NSInteger)self.bots.count) return;
    XGBot *b = self.bots[indexPath.row];
    XGBotEditViewController *vc = [[XGBotEditViewController alloc] initWithBot:b isNew:NO];
    [self.navigationController pushViewController:vc animated:YES];
}

- (UISwipeActionsConfiguration *)tableView:(UITableView *)tableView trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)indexPath {
    __weak typeof(self) weakSelf = self;
    UIContextualAction *del = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive title:@"删除" handler:^(UIContextualAction *action, UIView *view, void (^completion)(BOOL)) {
        if (indexPath.row >= (NSInteger)weakSelf.bots.count) { completion(NO); return; }
        XGBot *b = weakSelf.bots[indexPath.row];
        UIAlertController *a = [UIAlertController alertControllerWithTitle:@"删除机器人" message:[NSString stringWithFormat:@"「%@」和它的聊天记录都会删掉。", b.name] preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:^(UIAlertAction *x) { completion(NO); }]];
        [a addAction:[UIAlertAction actionWithTitle:@"删除" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x) {
            [[XGStore shared] deleteBot:b];
            completion(YES);
        }]];
        [weakSelf presentViewController:a animated:YES completion:nil];
    }];
    UISwipeActionsConfiguration *cfg = [UISwipeActionsConfiguration configurationWithActions:@[del]];
    cfg.performsFirstActionWithFullSwipe = NO;
    return cfg;
}

- (UISwipeActionsConfiguration *)tableView:(UITableView *)tableView leadingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.row >= (NSInteger)self.bots.count) return nil;
    XGBot *b = self.bots[indexPath.row];
    XGBot *active = [[XGStore shared] activeBot];
    if (active && [active.botId isEqualToString:b.botId]) return nil;
    UIContextualAction *act = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleNormal title:@"切换" handler:^(UIContextualAction *action, UIView *view, void (^completion)(BOOL)) {
        [[XGStore shared] setActiveBotId:b.botId];
        completion(YES);
    }];
    act.backgroundColor = [UIColor systemBlueColor];
    return [UISwipeActionsConfiguration configurationWithActions:@[act]];
}

@end
