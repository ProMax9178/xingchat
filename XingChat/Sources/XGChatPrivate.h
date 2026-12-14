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

- (void)setupInput;
- (void)updateInputLayoutAnimated:(BOOL)animated;
- (void)updateSendButton;
- (void)sendTapped;
- (void)refreshLastCell;
- (void)scrollToBottomAnimated:(BOOL)animated;
- (void)saveHistory;
- (void)updateEmptyState;
- (void)dismissKeyboard;

@end
