#import "XGChatPrivate.h"

// 输入区：底部输入框、键盘适配、附件与权限
@implementation XGChatViewController (Input)

#pragma mark - 构建

- (void)setupInput {
    self.inputContainer = [[UIView alloc] init];
    self.inputContainer.translatesAutoresizingMaskIntoConstraints = NO;
    self.inputContainer.backgroundColor = [UIColor systemBackgroundColor];
    [self.view addSubview:self.inputContainer];

    UIView *hairline = [[UIView alloc] init];
    hairline.translatesAutoresizingMaskIntoConstraints = NO;
    hairline.backgroundColor = [UIColor separatorColor];
    [self.inputContainer addSubview:hairline];

    self.accessoryBar = [[UIView alloc] init];
    self.accessoryBar.translatesAutoresizingMaskIntoConstraints = NO;
    self.accessoryBar.clipsToBounds = YES;
    [self.inputContainer addSubview:self.accessoryBar];

    self.imageModeChip = [UIButton buttonWithType:UIButtonTypeSystem];
    self.imageModeChip.translatesAutoresizingMaskIntoConstraints = NO;
    [self.imageModeChip setTitle:@"画图中" forState:UIControlStateNormal];
    self.imageModeChip.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    self.imageModeChip.layer.cornerRadius = 13;
    self.imageModeChip.layer.cornerCurve = kCACornerCurveContinuous;
    self.imageModeChip.backgroundColor = [UIColor systemBlueColor];
    [self.imageModeChip setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [self.imageModeChip addTarget:self action:@selector(toogleImageModeOff) forControlEvents:UIControlEventTouchUpInside];
    [self.accessoryBar addSubview:self.imageModeChip];

    self.attachThumb = [[UIImageView alloc] init];
    self.attachThumb.translatesAutoresizingMaskIntoConstraints = NO;
    self.attachThumb.contentMode = UIViewContentModeScaleAspectFill;
    self.attachThumb.clipsToBounds = YES;
    self.attachThumb.layer.cornerRadius = 10;
    self.attachThumb.layer.cornerCurve = kCACornerCurveContinuous;
    [self.accessoryBar addSubview:self.attachThumb];

    self.attachRemove = [UIButton buttonWithType:UIButtonTypeSystem];
    self.attachRemove.translatesAutoresizingMaskIntoConstraints = NO;
    [self.attachRemove setImage:[UIImage systemImageNamed:@"xmark.circle.fill"] forState:UIControlStateNormal];
    self.attachRemove.tintColor = [UIColor tertiaryLabelColor];
    [self.attachRemove addTarget:self action:@selector(clearPendingImage) forControlEvents:UIControlEventTouchUpInside];
    [self.accessoryBar addSubview:self.attachRemove];

    self.plusButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.plusButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.plusButton setImage:[UIImage systemImageNamed:@"plus.circle.fill"] forState:UIControlStateNormal];
    self.plusButton.tintColor = [UIColor secondaryLabelColor];
    [self.plusButton addTarget:self action:@selector(showAttachMenu) forControlEvents:UIControlEventTouchUpInside];
    [self.inputContainer addSubview:self.plusButton];

    self.textView = [[UITextView alloc] init];
    self.textView.translatesAutoresizingMaskIntoConstraints = NO;
    self.textView.font = [UIFont systemFontOfSize:16];
    self.textView.backgroundColor = [UIColor secondarySystemBackgroundColor];
    self.textView.layer.cornerRadius = 18;
    self.textView.layer.cornerCurve = kCACornerCurveContinuous;
    self.textView.textContainerInset = UIEdgeInsetsMake(8, 10, 8, 10);
    self.textView.delegate = self;
    self.textView.scrollEnabled = NO;
    self.textView.returnKeyType = UIReturnKeyDefault;
    [self.inputContainer addSubview:self.textView];

    self.placeholderLabel = [[UILabel alloc] init];
    self.placeholderLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.placeholderLabel.text = @"发消息…";
    self.placeholderLabel.font = [UIFont systemFontOfSize:16];
    self.placeholderLabel.textColor = [UIColor placeholderTextColor];
    [self.textView addSubview:self.placeholderLabel];

    self.sendButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.sendButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.sendButton setImage:[UIImage systemImageNamed:@"arrow.up.circle.fill"] forState:UIControlStateNormal];
    self.sendButton.tintColor = [UIColor systemBlueColor];
    [self.sendButton addTarget:self action:@selector(sendTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.inputContainer addSubview:self.sendButton];

    self.inputHeight = [self.inputContainer.heightAnchor constraintEqualToConstant:56];
    self.textHeight = [self.textView.heightAnchor constraintEqualToConstant:36];
    self.accessoryHeight = [self.accessoryBar.heightAnchor constraintEqualToConstant:0];
    self.bottomConstraint = [self.inputContainer.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor];

    [NSLayoutConstraint activateConstraints:@[
        [self.inputContainer.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.inputContainer.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        self.bottomConstraint,
        self.inputHeight,
        [self.tableView.bottomAnchor constraintEqualToAnchor:self.inputContainer.topAnchor],

        [hairline.topAnchor constraintEqualToAnchor:self.inputContainer.topAnchor],
        [hairline.leadingAnchor constraintEqualToAnchor:self.inputContainer.leadingAnchor],
        [hairline.trailingAnchor constraintEqualToAnchor:self.inputContainer.trailingAnchor],
        [hairline.heightAnchor constraintEqualToConstant:0.5],

        [self.accessoryBar.topAnchor constraintEqualToAnchor:self.inputContainer.topAnchor],
        [self.accessoryBar.leadingAnchor constraintEqualToAnchor:self.inputContainer.leadingAnchor],
        [self.accessoryBar.trailingAnchor constraintEqualToAnchor:self.inputContainer.trailingAnchor],
        self.accessoryHeight,

        [self.plusButton.leadingAnchor constraintEqualToAnchor:self.inputContainer.leadingAnchor constant:10],
        [self.plusButton.widthAnchor constraintEqualToConstant:30],
        [self.plusButton.heightAnchor constraintEqualToConstant:30],
        [self.plusButton.bottomAnchor constraintEqualToAnchor:self.textView.bottomAnchor constant:-3],

        [self.textView.leadingAnchor constraintEqualToAnchor:self.plusButton.trailingAnchor constant:6],
        [self.textView.trailingAnchor constraintEqualToAnchor:self.sendButton.leadingAnchor constant:-6],
        [self.textView.topAnchor constraintEqualToAnchor:self.accessoryBar.bottomAnchor constant:9],
        self.textHeight,

        [self.sendButton.trailingAnchor constraintEqualToAnchor:self.inputContainer.trailingAnchor constant:-12],
        [self.sendButton.widthAnchor constraintEqualToConstant:32],
        [self.sendButton.heightAnchor constraintEqualToConstant:32],
        [self.sendButton.bottomAnchor constraintEqualToAnchor:self.textView.bottomAnchor constant:-2],

        [self.placeholderLabel.leadingAnchor constraintEqualToAnchor:self.textView.leadingAnchor constant:14],
        [self.placeholderLabel.topAnchor constraintEqualToAnchor:self.textView.topAnchor constant:8],

        [self.imageModeChip.leadingAnchor constraintEqualToAnchor:self.accessoryBar.leadingAnchor constant:14],
        [self.imageModeChip.bottomAnchor constraintEqualToAnchor:self.accessoryBar.bottomAnchor constant:-8],
        [self.imageModeChip.heightAnchor constraintEqualToConstant:26],
        [self.imageModeChip.widthAnchor constraintEqualToConstant:64],

        [self.attachThumb.leadingAnchor constraintEqualToAnchor:self.accessoryBar.leadingAnchor constant:14],
        [self.attachThumb.bottomAnchor constraintEqualToAnchor:self.accessoryBar.bottomAnchor constant:-6],
        [self.attachThumb.widthAnchor constraintEqualToConstant:48],
        [self.attachThumb.heightAnchor constraintEqualToConstant:48],

        [self.attachRemove.leadingAnchor constraintEqualToAnchor:self.attachThumb.trailingAnchor constant:2],
        [self.attachRemove.centerYAnchor constraintEqualToAnchor:self.attachThumb.topAnchor constant:8],
        [self.attachRemove.widthAnchor constraintEqualToConstant:22],
        [self.attachRemove.heightAnchor constraintEqualToConstant:22]
    ]];

    [self updateInputLayoutAnimated:NO];
}

#pragma mark - 键盘

- (void)observeKeyboard:(BOOL)on {
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    if (on && !self.observing) {
        [nc addObserver:self selector:@selector(keyboardWillChange:) name:UIKeyboardWillChangeFrameNotification object:nil];
        [nc addObserver:self selector:@selector(keyboardWillHide:) name:UIKeyboardWillHideNotification object:nil];
        self.observing = YES;
    } else if (!on && self.observing) {
        [nc removeObserver:self name:UIKeyboardWillChangeFrameNotification object:nil];
        [nc removeObserver:self name:UIKeyboardWillHideNotification object:nil];
        self.observing = NO;
    }
}

- (void)keyboardWillChange:(NSNotification *)note {
    CGRect end = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    double duration = [note.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    CGRect inView = [self.view convertRect:end fromView:nil];
    CGFloat overlap = MAX(0, self.view.bounds.size.height - inView.origin.y);
    CGFloat safe = self.view.safeAreaInsets.bottom;
    CGFloat extra = MAX(0, overlap - safe);
    self.bottomConstraint.constant = -extra;
    [UIView animateWithDuration:MAX(duration, 0.15) animations:^{
        [self.view layoutIfNeeded];
    } completion:^(BOOL finished) {
        [self scrollToBottomAnimated:YES];
    }];
}

- (void)keyboardWillHide:(NSNotification *)note {
    double duration = [note.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    self.bottomConstraint.constant = 0;
    [UIView animateWithDuration:MAX(duration, 0.2) animations:^{
        [self.view layoutIfNeeded];
    }];
}

#pragma mark - 布局

- (void)updateInputLayoutAnimated:(BOOL)animated {
    CGFloat availW = self.textView.bounds.size.width;
    if (availW < 60) availW = MAX(180, self.view.bounds.size.width - 120);
    CGSize size = [self.textView sizeThatFits:CGSizeMake(availW, 4000)];
    CGFloat h = size.height;
    if (h < 36) h = 36;
    if (h > 110) h = 110;
    self.textView.scrollEnabled = size.height > 110;

    CGFloat acc = 0;
    BOOL hasThumb = self.pendingImagePath.length > 0;
    BOOL hasChip = self.imageMode;
    if (hasThumb) acc = 56;
    else if (hasChip) acc = 42;

    self.accessoryHeight.constant = acc;
    self.attachThumb.hidden = !hasThumb;
    self.attachRemove.hidden = !hasThumb;
    self.imageModeChip.hidden = !hasChip;

    self.textHeight.constant = h;
    self.inputHeight.constant = acc + h + 18;
    self.placeholderLabel.hidden = self.textView.text.length > 0;
    [self updateSendButton];

    if (animated) {
        [UIView animateWithDuration:0.18 animations:^{ [self.view layoutIfNeeded]; }];
    } else {
        [self.view layoutIfNeeded];
    }
}

- (void)updateSendButton {
    if (self.generating) {
        [self.sendButton setImage:[UIImage systemImageNamed:@"stop.circle.fill"] forState:UIControlStateNormal];
        self.sendButton.tintColor = [UIColor systemRedColor];
        return;
    }
    BOOL ready = self.textView.text.length > 0 || self.pendingImagePath.length > 0;
    [self.sendButton setImage:[UIImage systemImageNamed:@"arrow.up.circle.fill"] forState:UIControlStateNormal];
    self.sendButton.tintColor = ready ? [UIColor systemBlueColor] : [UIColor tertiaryLabelColor];
}

- (void)textViewDidChange:(UITextView *)textView {
    [self updateInputLayoutAnimated:YES];
}

- (void)toogleImageModeOff {
    self.imageMode = NO;
    [self updateInputLayoutAnimated:YES];
}

- (void)clearPendingImage {
    self.pendingImagePath = nil;
    self.attachThumb.image = nil;
    [self updateInputLayoutAnimated:YES];
}

- (void)dismissKeyboard {
    [self.view endEditing:YES];
}

#pragma mark - 附件与权限

- (void)showAttachMenu {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:nil message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:@"选择图片" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [self presentImagePicker];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:(self.imageMode ? @"关闭画图模式" : @"画图模式") style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        self.imageMode = !self.imageMode;
        [self updateInputLayoutAnimated:YES];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = self.plusButton;
    sheet.popoverPresentationController.sourceRect = self.plusButton.bounds;
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)presentImagePicker {
    PHPickerConfiguration *cfg = [[PHPickerConfiguration alloc] init];
    cfg.filter = [PHPickerFilter imagesFilter];
    cfg.selectionLimit = 1;
    PHPickerViewController *p = [[PHPickerViewController alloc] initWithConfiguration:cfg];
    p.delegate = self;
    [self presentViewController:p animated:YES completion:nil];
}

- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    [picker dismissViewControllerAnimated:YES completion:nil];
    PHPickerResult *r = results.firstObject;
    if (!r) return;
    NSItemProvider *provider = r.itemProvider;
    if (![provider canLoadObjectOfClass:[UIImage class]]) return;
    __weak typeof(self) weakSelf = self;
    [provider loadObjectOfClass:[UIImage class] completionHandler:^(id<NSItemProviderReading> object, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            UIImage *img = (UIImage *)object;
            if (img) [weakSelf setPendingImage:img];
        });
    }];
}

- (void)setPendingImage:(UIImage *)img {
    UIImage *small = XGDownscaleImage(img, 1400);
    NSData *data = UIImageJPEGRepresentation(small, 0.85);
    NSString *path = [[XGStore shared] saveImageData:data];
    self.pendingImagePath = path;
    self.attachThumb.image = small;
    [self updateInputLayoutAnimated:YES];
}

@end
