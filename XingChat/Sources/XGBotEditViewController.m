#import "XGBotEditViewController.h"
#import "XGStore.h"

@interface XGBotEditViewController () <UITextFieldDelegate, UITextViewDelegate>
@property (nonatomic, strong) XGBot *bot;
@property (nonatomic) BOOL isNew;
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UITextField *modelField;
@property (nonatomic, strong) UITextView *instructionsView;
@property (nonatomic, strong) UILabel *instructionsPlaceholder;
@property (nonatomic, strong) NSMutableArray<UIButton *> *colorButtons;
@property (nonatomic) NSInteger selectedColor;
@property (nonatomic, strong) UIButton *makeActiveButton;
@end

@implementation XGBotEditViewController

- (instancetype)initWithBot:(XGBot *)bot isNew:(BOOL)isNew {
    if ((self = [super init])) {
        _bot = bot;
        _isNew = isNew;
        _selectedColor = bot ? bot.colorIndex : 0;
        _colorButtons = [NSMutableArray array];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemGroupedBackgroundColor];
    self.title = self.isNew ? @"新建机器人" : @"编辑机器人";
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"保存" style:UIBarButtonItemStyleDone target:self action:@selector(save)];
    [self buildUI];
    [self fillForm];
}

- (void)buildUI {
    self.scroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
    self.scroll.translatesAutoresizingMaskIntoConstraints = NO;
    self.scroll.alwaysBounceVertical = YES;
    self.scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:self.scroll];

    UIStackView *stack = [[UIStackView alloc] init];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 8;
    stack.alignment = UIStackViewAlignmentFill;
    [self.scroll addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [self.scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [self.scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.scroll.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        [stack.topAnchor constraintEqualToAnchor:self.scroll.topAnchor constant:16],
        [stack.leadingAnchor constraintEqualToAnchor:self.scroll.leadingAnchor constant:20],
        [stack.trailingAnchor constraintEqualToAnchor:self.scroll.trailingAnchor constant:-20],
        [stack.bottomAnchor constraintEqualToAnchor:self.scroll.bottomAnchor constant:-40]
    ]];

    [stack addArrangedSubview:[self sectionLabel:@"名称"]];
    self.nameField = [self fieldWithPlaceholder:@"比如 翻译官、写手、英语老师"];
    self.nameField.textContentType = nil;
    [stack addArrangedSubview:self.nameField];
    [stack setCustomSpacing:22 afterView:self.nameField];

    [stack addArrangedSubview:[self sectionLabel:@"模型（留空则用设置里的默认模型）"]];
    self.modelField = [self fieldWithPlaceholder:@"例如 gpt-4o-mini"];
    self.modelField.textContentType = nil;
    [stack addArrangedSubview:self.modelField];
    [stack setCustomSpacing:22 afterView:self.modelField];

    [stack addArrangedSubview:[self sectionLabel:@"头像颜色"]];
    UIStackView *colors = [[UIStackView alloc] init];
    colors.axis = UILayoutConstraintAxisHorizontal;
    colors.spacing = 10;
    colors.alignment = UIStackViewAlignmentCenter;
    for (NSInteger i = 0; i < 6; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
        b.translatesAutoresizingMaskIntoConstraints = NO;
        b.tag = i;
        b.backgroundColor = [XGBot tintColorAtIndex:i];
        b.layer.cornerRadius = 15;
        b.layer.borderWidth = 0;
        [b.widthAnchor constraintEqualToConstant:30].active = YES;
        [b.heightAnchor constraintEqualToConstant:30].active = YES;
        [b addTarget:self action:@selector(colorTapped:) forControlEvents:UIControlEventTouchUpInside];
        [colors addArrangedSubview:b];
        [self.colorButtons addObject:b];
    }
    [stack addArrangedSubview:colors];
    [stack setCustomSpacing:22 afterView:colors];

    [stack addArrangedSubview:[self sectionLabel:@"工作说明"]];
    UILabel *hint = [[UILabel alloc] init];
    hint.numberOfLines = 0;
    hint.font = [UIFont systemFontOfSize:12];
    hint.textColor = [UIColor secondaryLabelColor];
    hint.text = @"告诉它它是谁、怎么说话、要遵守什么。每次对话都会先读这段。";
    [stack addArrangedSubview:hint];

    UIView *box = [[UIView alloc] init];
    box.translatesAutoresizingMaskIntoConstraints = NO;
    box.backgroundColor = [UIColor secondarySystemGroupedBackgroundColor];
    box.layer.cornerRadius = 12;
    box.layer.cornerCurve = kCACornerCurveContinuous;
    [stack addArrangedSubview:box];
    [box.heightAnchor constraintEqualToConstant:220].active = YES;

    self.instructionsView = [[UITextView alloc] init];
    self.instructionsView.translatesAutoresizingMaskIntoConstraints = NO;
    self.instructionsView.backgroundColor = [UIColor clearColor];
    self.instructionsView.font = [UIFont systemFontOfSize:15];
    self.instructionsView.textContainerInset = UIEdgeInsetsMake(10, 8, 10, 8);
    self.instructionsView.delegate = self;
    [box addSubview:self.instructionsView];
    [NSLayoutConstraint activateConstraints:@[
        [self.instructionsView.topAnchor constraintEqualToAnchor:box.topAnchor],
        [self.instructionsView.leadingAnchor constraintEqualToAnchor:box.leadingAnchor],
        [self.instructionsView.trailingAnchor constraintEqualToAnchor:box.trailingAnchor],
        [self.instructionsView.bottomAnchor constraintEqualToAnchor:box.bottomAnchor]
    ]];

    self.instructionsPlaceholder = [[UILabel alloc] init];
    self.instructionsPlaceholder.translatesAutoresizingMaskIntoConstraints = NO;
    self.instructionsPlaceholder.numberOfLines = 0;
    self.instructionsPlaceholder.font = [UIFont systemFontOfSize:15];
    self.instructionsPlaceholder.textColor = [UIColor placeholderTextColor];
    self.instructionsPlaceholder.text = @"例如：你是一个简洁的助理，回答用中文，先说结论，不写废话。不确定的事情直接说不知道。";
    [box addSubview:self.instructionsPlaceholder];
    [NSLayoutConstraint activateConstraints:@[
        [self.instructionsPlaceholder.topAnchor constraintEqualToAnchor:box.topAnchor constant:12],
        [self.instructionsPlaceholder.leadingAnchor constraintEqualToAnchor:box.leadingAnchor constant:13],
        [self.instructionsPlaceholder.trailingAnchor constraintEqualToAnchor:box.trailingAnchor constant:-13]
    ]];

    self.makeActiveButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.makeActiveButton setTitle:@"设为当前对话" forState:UIControlStateNormal];
    self.makeActiveButton.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];
    self.makeActiveButton.backgroundColor = [UIColor secondarySystemGroupedBackgroundColor];
    self.makeActiveButton.layer.cornerRadius = 12;
    self.makeActiveButton.layer.cornerCurve = kCACornerCurveContinuous;
    self.makeActiveButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.makeActiveButton.heightAnchor constraintEqualToConstant:48].active = YES;
    [self.makeActiveButton addTarget:self action:@selector(makeActive) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:self.makeActiveButton];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissKeyboard)];
    tap.cancelsTouchesInView = NO;
    [self.scroll addGestureRecognizer:tap];
}

- (UILabel *)sectionLabel:(NSString *)text {
    UILabel *l = [[UILabel alloc] init];
    l.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    l.textColor = [UIColor secondaryLabelColor];
    l.text = text;
    return l;
}

- (UITextField *)fieldWithPlaceholder:(NSString *)ph {
    UITextField *f = [[UITextField alloc] init];
    f.translatesAutoresizingMaskIntoConstraints = NO;
    f.placeholder = ph;
    f.font = [UIFont systemFontOfSize:16];
    f.backgroundColor = [UIColor secondarySystemGroupedBackgroundColor];
    f.layer.cornerRadius = 12;
    f.layer.cornerCurve = kCACornerCurveContinuous;
    f.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 1)];
    f.leftViewMode = UITextFieldViewModeAlways;
    f.rightView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 1)];
    f.rightViewMode = UITextFieldViewModeAlways;
    f.clearButtonMode = UITextFieldViewModeWhileEditing;
    f.returnKeyType = UIReturnKeyDone;
    f.delegate = self;
    [f.heightAnchor constraintEqualToConstant:44].active = YES;
    UIToolbar *tb = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, 0, 44)];
    tb.items = @[[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil],
                 [[UIBarButtonItem alloc] initWithTitle:@"完成" style:UIBarButtonItemStyleDone target:self action:@selector(dismissKeyboard)]];
    [tb sizeToFit];
    f.inputAccessoryView = tb;
    return f;
}

- (void)fillForm {
    self.nameField.text = self.bot.name;
    self.modelField.text = self.bot.model;
    self.instructionsView.text = self.bot.instructions;
    [self updatePlaceholder];
    [self updateColorSelection];
    [self updateActiveButton];
}

- (void)updatePlaceholder {
    self.instructionsPlaceholder.hidden = self.instructionsView.text.length > 0;
}

- (void)updateColorSelection {
    for (UIButton *b in self.colorButtons) {
        b.layer.borderWidth = (b.tag == self.selectedColor) ? 3.0 : 0.0;
        b.layer.borderColor = [UIColor labelColor].CGColor;
    }
}

- (void)updateActiveButton {
    XGBot *active = [[XGStore shared] activeBot];
    BOOL isActive = active && [active.botId isEqualToString:self.bot.botId];
    self.makeActiveButton.hidden = isActive || self.isNew;
}

- (void)colorTapped:(UIButton *)sender {
    self.selectedColor = sender.tag;
    [self updateColorSelection];
}

- (void)makeActive {
    [[XGStore shared] setActiveBotId:self.bot.botId];
    [self updateActiveButton];
    UIImpactFeedbackGenerator *g = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [g impactOccurred];
}

- (void)dismissKeyboard {
    [self.view endEditing:YES];
}

- (void)textViewDidChange:(UITextView *)textView {
    [self updatePlaceholder];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    return YES;
}

- (void)save {
    NSString *name = [self.nameField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!name.length) name = @"助理";
    self.bot.name = name;
    self.bot.model = [self.modelField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    self.bot.instructions = self.instructionsView.text ?: @"";
    self.bot.colorIndex = self.selectedColor;
    XGStore *st = [XGStore shared];
    if (self.isNew) {
        [st addBot:self.bot];
    } else {
        [st saveBot:self.bot];
    }
    [self.navigationController popViewControllerAnimated:YES];
}

@end
