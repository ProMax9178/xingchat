#import <UIKit/UIKit.h>
#import "XGModels.h"

@class XGMessageCell;

@protocol XGMessageCellDelegate <NSObject>
- (void)messageCell:(XGMessageCell *)cell didTapImage:(UIImage *)image;
@end

@interface XGMessageCell : UITableViewCell

@property (nonatomic, weak) id<XGMessageCellDelegate> delegate;
@property (nonatomic, strong) UIView *bubble;
@property (nonatomic, strong) UILabel *msgLabel;
@property (nonatomic, strong) UIImageView *contentImage;
@property (nonatomic, strong) NSLayoutConstraint *bubbleLeading;
@property (nonatomic, strong) NSLayoutConstraint *bubbleTrailing;
@property (nonatomic, strong) NSLayoutConstraint *imageHeight;
@property (nonatomic, strong) NSLayoutConstraint *imageWidth;

- (void)configureWithMessage:(XGMessage *)message;

@end
