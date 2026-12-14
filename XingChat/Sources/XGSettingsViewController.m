#import "XGSettingsViewController.h"
#import "XGStore.h"

typedef NS_ENUM(NSInteger, XGSettingsRow) {
    XGRowApiBase = 0,
    XGRowApiKey,
    XGRowChatModel,
    XGRowStream,
    XGRowImageBase,
    XGRowImageKey,
    XGRowImageModel,
    XGRowVersion
};

@interface XGSettingsViewController ()
@property (nonatomic, strong) NSArray *sections;
@end

@implementation XGSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"设置";
    self.view.backgroundColor = [UIColor systemGroupedBackgroundColor];
    self.tableView.backgroundColor = [UIColor systemGroupedBackgroundColor];
    self.sections = @[
        @[@(XGRowApiBase), @(XGRowApiKey), @(XGRowChatModel), @(XGRowStream)],
        @[@(XGRowImageBase), @(XGRowImageKey), @(XGRowImageModel)],
        @[@(XGRowVersion)]
    ];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reload) name:XGStoreDidChangeNotification object:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)reload {
    dispatch_async(dispatch_get_main_queue(), ^{ [self.tableView reloadData]; });
}

#pragma mark - Table

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return self.sections.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [(NSArray *)self.sections[section] count];
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) return @"对话模型";
    if (section == 1) return @"生图模型";
    return @"关于";
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 0) return @"填 OpenAI 兼容的地址即可，例如 https://api.openai.com/v1 或你中转站的地址。";
    if (section == 1) return @"留空就跟随上面「对话模型」的地址和 Key。生图走 /images/generations 接口。";
    return [NSString stringWithFormat:@"Xing AI %@ (%@)", [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"1.0.0", [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleVersion"] ?: @"1"];
}

- (UITableViewCell *)cellForRow:(XGSettingsRow)row {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
    cell.textLabel.font = [UIFont systemFontOfSize:16];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:15];
    cell.accessoryType = UITableViewCellAccessoryNone;
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;

    XGStore *st = [XGStore shared];
    switch (row) {
        case XGRowApiBase: {
            cell.textLabel.text = @"接口地址";
            cell.detailTextLabel.text = st.apiBase.length ? st.apiBase : @"未填写";
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            break;
        }
        case XGRowApiKey: {
            cell.textLabel.text = @"API Key";
            cell.detailTextLabel.text = st.apiKey.length ? @"已填写" : @"未填写";
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            break;
        }
        case XGRowChatModel: {
            cell.textLabel.text = @"模型";
            cell.detailTextLabel.text = st.chatModel.length ? st.chatModel : @"未填写";
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            break;
        }
        case XGRowStream: {
            cell.textLabel.text = @"流式输出";
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
            UISwitch *sw = [[UISwitch alloc] init];
            sw.on = st.streamEnabled;
            [sw addTarget:self action:@selector(streamChanged:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = sw;
            break;
        }
        case XGRowImageBase: {
            cell.textLabel.text = @"接口地址";
            cell.detailTextLabel.text = st.imageBase.length ? st.imageBase : @"跟随对话";
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            break;
        }
        case XGRowImageKey: {
            cell.textLabel.text = @"API Key";
            cell.detailTextLabel.text = st.imageKey.length ? @"已填写" : @"跟随对话";
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            break;
        }
        case XGRowImageModel: {
            cell.textLabel.text = @"模型";
            cell.detailTextLabel.text = st.imageModel.length ? st.imageModel : @"gpt-image-1";
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            break;
        }
        case XGRowVersion: {
            cell.textLabel.text = @"版本";
            cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ (%@)", [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"1.0.0", [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleVersion"] ?: @"1"];
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
            break;
        }
    }
    return cell;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSArray *rows = self.sections[indexPath.section];
    XGSettingsRow row = (XGSettingsRow)[rows[indexPath.row] integerValue];
    return [self cellForRow:row];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSArray *rows = self.sections[indexPath.section];
    XGSettingsRow row = (XGSettingsRow)[rows[indexPath.row] integerValue];
    XGStore *st = [XGStore shared];
    switch (row) {
        case XGRowApiBase: {
            [self editTitle:@"接口地址" message:@"OpenAI 兼容地址，带 /v1 结尾也可以。" current:st.apiBase secure:NO keyboard:UIKeyboardTypeURL save:^(NSString *v) { st.apiBase = v; }];
            break;
        }
        case XGRowApiKey: {
            [self editTitle:@"API Key" message:@"只保存在这台手机上。" current:st.apiKey secure:YES keyboard:UIKeyboardTypeDefault save:^(NSString *v) { st.apiKey = v; }];
            break;
        }
        case XGRowChatModel: {
            [self editTitle:@"模型" message:@"要和上面接口地址匹配，例如 gpt-4o、deepseek-chat。" current:st.chatModel secure:NO keyboard:UIKeyboardTypeDefault save:^(NSString *v) { st.chatModel = v; }];
            break;
        }
        case XGRowImageBase: {
            [self editTitle:@"生图接口地址" message:@"留空就跟随对话模型的地址。" current:st.imageBase secure:NO keyboard:UIKeyboardTypeURL save:^(NSString *v) { st.imageBase = v; }];
            break;
        }
        case XGRowImageKey: {
            [self editTitle:@"生图 API Key" message:@"留空就跟随对话模型的 Key。" current:st.imageKey secure:YES keyboard:UIKeyboardTypeDefault save:^(NSString *v) { st.imageKey = v; }];
            break;
        }
        case XGRowImageModel: {
            [self editTitle:@"生图模型" message:@"例如 gpt-image-1、dall-e-3、flux。" current:st.imageModel secure:NO keyboard:UIKeyboardTypeDefault save:^(NSString *v) { st.imageModel = v; }];
            break;
        }
        default: {
            break;
        }
    }
}

- (void)streamChanged:(UISwitch *)sw {
    [XGStore shared].streamEnabled = sw.isOn;
}

- (void)editTitle:(NSString *)title message:(NSString *)message current:(NSString *)current secure:(BOOL)secure keyboard:(UIKeyboardType)kb save:(void (^)(NSString *))saveBlock {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.text = current;
        tf.secureTextEntry = secure;
        tf.keyboardType = kb;
        tf.autocapitalizationType = UITextAutocapitalizationTypeNone;
        tf.autocorrectionType = UITextAutocorrectionTypeNo;
        tf.clearButtonMode = UITextFieldViewModeWhileEditing;
    }];
    [a addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *act) {
        NSString *v = a.textFields.firstObject.text ?: @"";
        v = [v stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        saveBlock(v);
        [self.tableView reloadData];
    }]];
    [self presentViewController:a animated:YES completion:nil];
}

@end
