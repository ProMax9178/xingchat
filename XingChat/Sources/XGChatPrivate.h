#import "XGChatViewController.h"
#import "XGStore.h"
#import "XGAPI.h"
#import "XGMessageCell.h"
#import <Photos/Photos.h>
#import <PhotosUI/PhotosUI.h>

// 对话页的私有接口，供 XGChatViewController.m 和 XGChatInput.m 共用
@interface XGChatViewController () <UITableViewDataSource, UITableViewDelegate, UITextViewDelegate, XGMessageCellDelegate, PHPickerViewControllerDelegate>

@property (nonatomic, strong) XGBot *bot;
@property (nonatomic, strong) NSMutableArray<XGMessage *> *messages;

@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UIView *inputContainer;
@property (nonatomic, strong) UITextView *textView;
@property (nonatomic, strong) UILabel *placeholderLabel;
@property (nonatomic, strong) UIButton *sendButton;
@property (nonatomic, strong) UIButton *plusButton;
@property (nonatomic, strong) UIView *accessoryBar;
@property (nonatomic, strong) UIButton *imageModeChip;
@property (nonatomic, strong) UIImageView *attachThumb;
@property (nonatomic, strong) UIButton *attachRemove;
@property (nonatomic, strong) UILabel *emptyLabel;

@property (nonatomic, strong) NSLayoutConstraint *inputHeight;
@property (nonatomic, strong) NSLayoutConstraint *textHeight;
@property (nonatomic, strong) NSLayoutConstraint *accessoryHeight;
@property (nonatomic, strong) NSLayoutConstraint *bottomConstraint;

@property (nonatomic) BOOL generating;
@property (nonatomic) BOOL imageMode;
@property (nonatomic, copy) NSString *pendingImagePath;
@property (nonatomic) NSTimeInterval lastHeightReload;
@property (nonatomic) BOOL observing;

// ---- 主实现（XGChatViewController.m）里定义、输入区会调用的方法 ----
- (void)sendTapped;
- (void)stopGenerating;
- (void)runChat:(NSArray *)history;
- (void)runImageGeneration:(NSString *)prompt;
- (void)finishWithMessage:(XGMessage *)msg error:(NSError *)error;
- (void)showAlert:(NSString *)title message:(NSString *)message;
- (void)refreshLastCell;
- (void)scrollToBottomAnimated:(BOOL)animated;
- (void)saveHistory;
- (void)updateEmptyState;

// ---- 输入区（XGChatInput.m）里定义、主实现会调用的方法 ----
- (void)setupInput;
- (void)updateInputLayoutAnimated:(BOOL)animated;
- (void)updateSendButton;
- (void)observeKeyboard:(BOOL)on;
- (void)dismissKeyboard;

@end
