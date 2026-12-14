#import "XGMessageCell.h"
#import "XGStore.h"
#import <QuartzCore/QuartzCore.h>

@interface XGMessageCell ()
@property (nonatomic, strong) NSArray *constraintsNoImage;
@property (nonatomic, strong) NSArray *constraintsWithImage;
@property (nonatomic, strong) NSArray *imageBottomOnly;
@property (nonatomic, strong) NSArray *imageLabelGroup;
@property (nonatomic) BOOL isUser;
@property (nonatomic, strong) NSLayoutConstraint *pinConstraint;
@end

@implementation XGMessageCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    if ((self = [super initWithStyle:style reuseIdentifier:reuseIdentifier])) {
        self.backgroundColor = [UIColor clearColor];
        self.contentView.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        _bubble = [[UIView alloc] init];
        _bubble.translatesAutoresizingMaskIntoConstraints = NO;
        _bubble.layer.cornerRadius = 18;
        _bubble.layer.cornerCurve = kCACornerCurveContinuous;
        _bubble.clipsToBounds = YES;
        [self.contentView addSubview:_bubble];

        _msgLabel = [[UILabel alloc] init];
        _msgLabel.translatesAutoresizingMaskIntoConstraints = NO;
        _msgLabel.numberOfLines = 0;
        _msgLabel.font = [UIFont systemFontOfSize:16.5];
        [_bubble addSubview:_msgLabel];

        _contentImage = [[UIImageView alloc] init];
        _contentImage.translatesAutoresizingMaskIntoConstraints = NO;
        _contentImage.contentMode = UIViewContentModeScaleAspectFill;
        _contentImage.clipsToBounds = YES;
        _contentImage.layer.cornerRadius = 12;
        _contentImage.layer.cornerCurve = kCACornerCurveContinuous;
        _contentImage.userInteractionEnabled = YES;
        [_bubble addSubview:_contentImage];
        [_contentImage addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleImageTap)]];

        _bubbleLeading = [_bubble.leadingAnchor constraintGreaterThanOrEqualToAnchor:self.contentView.leadingAnchor constant:16];
        _bubbleTrailing = [_bubble.trailingAnchor constraintLessThanOrEqualToAnchor:self.contentView.trailingAnchor constant:-16];
        [NSLayoutConstraint activateConstraints:@[
            [_bubble.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:3],
            [_bubble.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-3],
            _bubbleLeading,
            _bubbleTrailing,
            [NSLayoutConstraint constraintWithItem:_msgLabel attribute:NSLayoutAttributeWidth relatedBy:NSLayoutRelationLessThanOrEqual
                                            toItem:self.contentView attribute:NSLayoutAttributeWidth multiplier:0.76 constant:0],
            [_msgLabel.leadingAnchor constraintEqualToAnchor:_bubble.leadingAnchor constant:13],
            [_msgLabel.trailingAnchor constraintEqualToAnchor:_bubble.trailingAnchor constant:-13]
        ]];

        _imageWidth = [_contentImage.widthAnchor constraintEqualToConstant:220];
        _imageHeight = [_contentImage.heightAnchor constraintEqualToConstant:220];

        NSLayoutConstraint *imgTop = [_contentImage.topAnchor constraintEqualToAnchor:_bubble.topAnchor constant:6];
        NSLayoutConstraint *imgLead = [_contentImage.leadingAnchor constraintEqualToAnchor:_bubble.leadingAnchor constant:6];
        NSLayoutConstraint *imgTrail = [_contentImage.trailingAnchor constraintEqualToAnchor:_bubble.trailingAnchor constant:-6];

        NSLayoutConstraint *labelTopWithImage = [_msgLabel.topAnchor constraintEqualToAnchor:_contentImage.bottomAnchor constant:8];
        NSLayoutConstraint *labelTopNoImage = [_msgLabel.topAnchor constraintEqualToAnchor:_bubble.topAnchor constant:11];
        NSLayoutConstraint *labelBottom = [_msgLabel.bottomAnchor constraintEqualToAnchor:_bubble.bottomAnchor constant:-11];
        NSLayoutConstraint *imgBottom = [_contentImage.bottomAnchor constraintEqualToAnchor:_bubble.bottomAnchor constant:-6];

        _constraintsNoImage = @[imgTop, imgLead, imgTrail, labelTopNoImage, labelBottom];
        _constraintsWithImage = @[imgTop, imgLead, imgTrail, labelTopWithImage, labelBottom];
        _imageBottomOnly = @[imgTop, imgLead, imgTrail, imgBottom];
        _imageLabelGroup = @[labelTopWithImage, labelBottom];
    }
    return self;
}

- (void)prepareForReuse {
    [super prepareForReuse];
    self.contentImage.image = nil;
    self.msgLabel.text = nil;
    [NSLayoutConstraint deactivateConstraints:self.constraintsWithImage];
    [NSLayoutConstraint deactivateConstraints:self.constraintsNoImage];
    [NSLayoutConstraint deactivateConstraints:self.imageBottomOnly];
    self.imageWidth.active = NO;
    self.imageHeight.active = NO;
    self.pinConstraint.active = NO;
    self.pinConstraint = nil;
}

- (void)handleImageTap {
    if (!self.contentImage.image) return;
    if ([self.delegate respondsToSelector:@selector(messageCell:didTapImage:)]) {
        [self.delegate messageCell:self didTapImage:self.contentImage.image];
    }
}

- (void)configureWithMessage:(XGMessage *)message {
    BOOL user = [message.role isEqualToString:@"user"];
    self.isUser = user;

    [NSLayoutConstraint deactivateConstraints:self.constraintsNoImage];
    [NSLayoutConstraint deactivateConstraints:self.constraintsWithImage];
    [NSLayoutConstraint deactivateConstraints:self.imageBottomOnly];
    self.imageWidth.active = NO;
    self.imageHeight.active = NO;
    self.pinConstraint.active = NO;
    self.pinConstraint = nil;

    NSLayoutConstraint *pin;
    if (user) {
        pin = [_bubble.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16];
    } else {
        pin = [_bubble.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16];
    }
    pin.active = YES;
    self.pinConstraint = pin;

    if (user) {
        self.bubble.backgroundColor = [UIColor systemBlueColor];
        self.msgLabel.textColor = [UIColor whiteColor];
    } else {
        self.bubble.backgroundColor = [UIColor secondarySystemGroupedBackgroundColor];
        self.msgLabel.textColor = message.errorText.length ? [UIColor systemRedColor] : [UIColor labelColor];
        if (message.note.length && !message.text.length) {
            self.msgLabel.textColor = [UIColor secondaryLabelColor];
        }
    }

    UIImage *img = nil;
    if (message.localImagePath.length) {
        img = [UIImage imageWithContentsOfFile:message.localImagePath];
    }

    NSString *text = message.text;
    if (!text.length && message.note.length) text = message.note;
    if (!text.length && message.errorText.length) text = message.errorText;

    self.msgLabel.text = text;
    self.contentImage.image = img;

    if (img) {
        CGFloat w = 220.0;
        CGFloat ratio = img.size.height / MAX(img.size.width, 1.0);
        CGFloat h = w * ratio;
        if (h < 120) h = 120;
        if (h > 320) h = 320;
        self.imageHeight.constant = h;
        self.imageWidth.constant = w;
        self.imageWidth.active = YES;
        self.imageHeight.active = YES;
        self.contentImage.hidden = NO;
        self.bubble.layer.cornerRadius = 16;
        if (text.length) {
            [NSLayoutConstraint activateConstraints:self.constraintsWithImage];
        } else {
            [NSLayoutConstraint activateConstraints:self.imageBottomOnly];
        }
    } else {
        self.contentImage.hidden = YES;
        self.bubble.layer.cornerRadius = 18;
        [NSLayoutConstraint activateConstraints:self.constraintsNoImage];
        if (!text.length) {
            self.msgLabel.text = @" ";
        }
    }
    if (user) {
        self.msgLabel.textColor = [UIColor whiteColor];
    }
}

@end
