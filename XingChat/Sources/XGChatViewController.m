#import "XGChatPrivate.h"
#import "XGBotEditViewController.h"
#import "XGSettingsViewController.h"

@implementation XGChatViewController

- (instancetype)init {
    if ((self = [super init])) {
        _messages = [NSMutableArray array];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemGroupedBackgroundColor];
    [self setupNav];
    [self setupTable];
    [self setupInput];
    [self refreshForActiveBot];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(storeChanged) name:XGStoreDidChangeNotification object:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self observeKeyboard:YES];
    [self refreshNavTitle];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self observeKeyboard:NO];
    [self saveHistory];
}

#pragma mark - 外观

- (void)setupNav {
    self.navigationItem.titleView = [self titleStackView];
    UIBarButtonItem *more = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"ellipsis.circle"]
                                                            style:UIBarButtonItemStylePlain
                                                           target:self
                                                           action:@selector(showMore)];
    self.navigationItem.rightBarButtonItem = more;
}

- (UIView *)titleStackView {
    UILabel *name = [[UILabel alloc] init];
    name.tag = 901;
    name.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    name.textAlignment = NSTextAlignmentCenter;
    name.textColor = [UIColor labelColor];

    UILabel *sub = [[UILabel alloc] init];
    sub.tag = 902;
    sub.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    sub.textAlignment = NSTextAlignmentCenter;
    sub.textColor = [UIColor secondaryLabelColor];

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[name, sub]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.alignment = UIStackViewAlignmentCenter;
    stack.spacing = 1;
    return stack;
}

- (void)refreshNavTitle {
    UIView *tv = self.navigationItem.titleView;
    UILabel *name = [tv viewWithTag:901];
    UILabel *sub = [tv viewWithTag:902];
    name.text = self.bot.name.length ? self.bot.name : @"助理";
    XGStore *st = [XGStore shared];
    NSString *model = self.bot.model.length ? self.bot.model : [st resolvedChatModel];
    sub.text = model.length ? model : @"未配置模型";
}

- (void)setupTable {
    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.translatesAutoresizingMaskIntoConstraints = NO;
    self.tableView.backgroundColor = [UIColor clearColor];
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.estimatedRowHeight = 64;
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    self.tableView.contentInset = UIEdgeInsetsMake(8, 0, 12, 0);
    [self.tableView registerClass:[XGMessageCell class] forCellReuseIdentifier:@"msg"];
    [self.view addSubview:self.tableView];

    self.emptyLabel = [[UILabel alloc] init];
    self.emptyLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.emptyLabel.text = @"有什么可以帮你的？";
    self.emptyLabel.font = [UIFont systemFontOfSize:15];
    self.emptyLabel.textColor = [UIColor tertiaryLabelColor];
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    self.emptyLabel.hidden = YES;
    [self.view addSubview:self.emptyLabel];

    [NSLayoutConstraint activateConstraints:@[
        [self.tableView.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [self.tableView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.tableView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.emptyLabel.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.emptyLabel.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor constant:-60]
    ]];
}

#pragma mark - 数据

- (void)storeChanged {
    dispatch_async(dispatch_get_main_queue(), ^{
        XGBot *active = [[XGStore shared] activeBot];
        if (self.bot && active && ![active.botId isEqualToString:self.bot.botId]) {
            [self saveHistory];
            [self refreshForActiveBot];
        } else if (self.bot) {
            NSString *model = self.bot.model.length ? self.bot.model : [[XGStore shared] resolvedChatModel];
            if (model.length) [self refreshNavTitle];
        }
    });
}

- (void)refreshForActiveBot {
    XGBot *b = [[XGStore shared] activeBot];
    if (!b) return;
    self.bot = b;
    [self.messages removeAllObjects];
    NSArray *saved = [[XGStore shared] messagesForBot:b.botId];
    for (id m in saved) {
        if ([m isKindOfClass:[XGMessage class]]) {
            XGMessage *msg = m;
            msg.streaming = NO;
            [self.messages addObject:msg];
        }
    }
    [self refreshNavTitle];
    [self.tableView reloadData];
    [self updateEmptyState];
    [self scrollToBottomAnimated:NO];
}

- (void)saveHistory {
    if (!self.bot.botId) return;
    for (XGMessage *m in self.messages) m.streaming = NO;
    [[XGStore shared] saveMessages:self.messages forBot:self.bot.botId];
}

- (void)updateEmptyState {
    self.emptyLabel.hidden = self.messages.count > 0;
}

#pragma mark - 发送

- (void)sendTapped {
    if (self.generating) {
        [self stopGenerating];
        return;
    }
    NSString *text = [self.textView.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!text.length && !self.pendingImagePath.length) return;

    XGStore *st = [XGStore shared];
    if (![st isChatConfigured]) {
        [self showAlert:@"还没配置接口" message:@"先去「设置」里填接口地址和模型，App 才能连上你的模型服务。"];
        return;
    }

    NSString *attach = self.pendingImagePath;
    BOOL draw = self.imageMode;

    XGMessage *userMsg = [XGMessage userMessage:text];
    userMsg.localImagePath = attach;
    [self.messages addObject:userMsg];

    XGMessage *aiMsg = [XGMessage assistantMessage];
    aiMsg.streaming = YES;
    if (draw) aiMsg.note = @"正在画图…";
    else aiMsg.note = @"正在思考…";
    [self.messages addObject:aiMsg];

    self.textView.text = @"";
    self.pendingImagePath = nil;
    self.attachThumb.image = nil;
    self.imageMode = NO;
    [self updateInputLayoutAnimated:YES];

    self.generating = YES;
    [self updateSendButton];
    [self.tableView reloadData];
    [self scrollToBottomAnimated:YES];
    [self saveHistory];

    if (draw) {
        [self runImageGeneration:text];
    } else {
        NSArray *history = [self.messages subarrayWithRange:NSMakeRange(0, self.messages.count - 1)];
        [self runChat:history];
    }
}

- (void)runChat:(NSArray *)history {
    __weak typeof(self) weakSelf = self;
    XGMessage *target = self.messages.lastObject;
    [[XGAPI shared] sendChatForBot:self.bot history:history onChunk:^(NSString *delta) {
        dispatch_async(dispatch_get_main_queue(), ^{
            target.note = nil;
            target.text = [target.text stringByAppendingString:delta ?: @""];
            [weakSelf refreshLastCell];
        });
    } onDone:^(NSString *full, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf finishWithMessage:target error:error];
        });
    }];
}

- (void)runImageGeneration:(NSString *)prompt {
    __weak typeof(self) weakSelf = self;
    XGMessage *target = self.messages.lastObject;
    [[XGAPI shared] generateImage:prompt onDone:^(NSString *localPath, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (localPath) {
                target.localImagePath = localPath;
                target.isGeneratedImage = YES;
                target.note = nil;
                target.streaming = NO;
                [weakSelf finishWithMessage:target error:nil];
            } else {
                [weakSelf finishWithMessage:target error:error];
            }
        });
    }];
}

- (void)finishWithMessage:(XGMessage *)msg error:(NSError *)error {
    msg.streaming = NO;
    msg.note = nil;
    if (error && !msg.text.length && !msg.localImagePath.length) {
        msg.errorText = error.localizedDescription ?: @"请求失败";
    }
    self.generating = NO;
    [self updateSendButton];
    [self.tableView reloadData];
    [self saveHistory];
    [self scrollToBottomAnimated:YES];
}

- (void)stopGenerating {
    [[XGAPI shared] cancelAll];
    XGMessage *last = self.messages.lastObject;
    if (last && [last.role isEqualToString:@"assistant"] && last.streaming) {
        last.streaming = NO;
        last.note = nil;
        if (!last.text.length && !last.localImagePath.length) {
            last.errorText = @"已停止";
        }
    }
    self.generating = NO;
    [self updateSendButton];
    [self.tableView reloadData];
    [self saveHistory];
}

#pragma mark - 列表

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.messages.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    XGMessageCell *cell = [tableView dequeueReusableCellWithIdentifier:@"msg" forIndexPath:indexPath];
    if (indexPath.row < (NSInteger)self.messages.count) {
        XGMessage *m = self.messages[indexPath.row];
        cell.delegate = self;
        [cell configureWithMessage:m];
    }
    return cell;
}

- (void)refreshLastCell {
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    if (now - self.lastHeightReload < 0.07) {
        NSIndexPath *ip = [NSIndexPath indexPathForRow:self.messages.count - 1 inSection:0];
        XGMessageCell *cell = (XGMessageCell *)[self.tableView cellForRowAtIndexPath:ip];
        if (cell) {
            XGMessage *m = self.messages.lastObject;
            cell.msgLabel.text = m.text;
        }
        [self maybeScrollDuringStream];
        return;
    }
    self.lastHeightReload = now;
    [UIView performWithoutAnimation:^{
        [self.tableView beginUpdates];
        [self.tableView endUpdates];
    }];
    [self maybeScrollDuringStream];
}

- (void)maybeScrollDuringStream {
    CGPoint off = self.tableView.contentOffset;
    CGFloat h = self.tableView.bounds.size.height;
    CGFloat contentH = self.tableView.contentSize.height;
    if (off.y + h > contentH - 160) {
        [self.tableView setContentOffset:CGPointMake(0, MAX(-self.tableView.contentInset.top, contentH - h)) animated:NO];
    }
}

- (void)scrollToBottomAnimated:(BOOL)animated {
    if (self.messages.count == 0) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        NSInteger last = (NSInteger)self.messages.count - 1;
        if (last < 0) return;
        [self.tableView layoutIfNeeded];
        NSIndexPath *ip = [NSIndexPath indexPathForRow:last inSection:0];
        [self.tableView scrollToRowAtIndexPath:ip atScrollPosition:UITableViewScrollPositionBottom animated:animated];
    });
}

#pragma mark - 图片点击

- (void)messageCell:(XGMessageCell *)cell didTapImage:(UIImage *)image {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:nil message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:@"保存到相册" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [self saveImageToAlbum:image];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = cell.contentImage;
    sheet.popoverPresentationController.sourceRect = cell.contentImage.bounds;
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)saveImageToAlbum:(UIImage *)image {
    [PHPhotoLibrary requestAuthorizationForAccessLevel:PHAccessLevelAddOnly handler:^(PHAuthorizationStatus status) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (status != PHAuthorizationStatusAuthorized && status != PHAuthorizationStatusLimited) {
                [self showAlert:@"没有相册权限" message:@"去「设置 → 隐私与安全性 → 照片」里给 Xing AI 打开权限。"];
                return;
            }
            [[PHPhotoLibrary sharedPhotoLibrary] performChanges:^{
                [PHAssetChangeRequest creationRequestForAssetFromImage:image];
            } completionHandler:^(BOOL success, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    if (!success) {
                        [self showAlert:@"保存失败" message:error.localizedDescription ?: @"未知错误"];
                    }
                });
            }];
        });
    }];
}

#pragma mark - 菜单

- (void)showMore {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:self.bot.name message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:@"编辑这个机器人" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        XGBotEditViewController *vc = [[XGBotEditViewController alloc] initWithBot:self.bot isNew:NO];
        [self.navigationController pushViewController:vc animated:YES];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"清空当前对话" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        UIAlertController *c = [UIAlertController alertControllerWithTitle:@"清空对话" message:@"这个机器人的聊天记录会全部删掉，不可恢复。" preferredStyle:UIAlertControllerStyleAlert];
        [c addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
        [c addAction:[UIAlertAction actionWithTitle:@"清空" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x) {
            [self.messages removeAllObjects];
            [[XGStore shared] clearMessagesForBot:self.bot.botId];
            [self.tableView reloadData];
            [self updateEmptyState];
        }]];
        [self presentViewController:c animated:YES completion:nil];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"设置" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        self.tabBarController.selectedIndex = 2;
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = self.view;
    sheet.popoverPresentationController.sourceRect = CGRectMake(self.view.bounds.size.width - 40, 20, 40, 40);
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)showAlert:(NSString *)title message:(NSString *)message {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

@end
