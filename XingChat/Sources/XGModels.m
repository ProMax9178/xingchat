#import "XGModels.h"

@implementation XGBot

+ (instancetype)defaultBot {
    XGBot *b = [[XGBot alloc] init];
    b.botId = [[NSUUID UUID] UUIDString];
    b.name = @"助理";
    b.instructions = @"";
    b.model = @"";
    b.colorIndex = 0;
    b.updatedAt = [[NSDate date] timeIntervalSince1970];
    return b;
}

+ (UIColor *)tintColorAtIndex:(NSInteger)idx {
    NSArray *colors = @[
        [UIColor systemBlueColor],
        [UIColor systemIndigoColor],
        [UIColor systemTealColor],
        [UIColor systemGreenColor],
        [UIColor systemOrangeColor],
        [UIColor systemPinkColor]
    ];
    NSInteger i = idx % (NSInteger)colors.count;
    if (i < 0) i = 0;
    return colors[(NSUInteger)i];
}

- (UIColor *)tintColor {
    return [XGBot tintColorAtIndex:self.colorIndex];
}

- (instancetype)initWithCoder:(NSCoder *)c {
    if ((self = [super init])) {
        _botId = [c decodeObjectForKey:@"botId"];
        _name = [c decodeObjectForKey:@"name"];
        _instructions = [c decodeObjectForKey:@"instructions"];
        _model = [c decodeObjectForKey:@"model"];
        _colorIndex = [c decodeIntegerForKey:@"colorIndex"];
        _updatedAt = [c decodeDoubleForKey:@"updatedAt"];
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)c {
    [c encodeObject:self.botId forKey:@"botId"];
    [c encodeObject:self.name forKey:@"name"];
    [c encodeObject:self.instructions forKey:@"instructions"];
    [c encodeObject:self.model forKey:@"model"];
    [c encodeInteger:self.colorIndex forKey:@"colorIndex"];
    [c encodeDouble:self.updatedAt forKey:@"updatedAt"];
}

@end

@implementation XGMessage

- (instancetype)init {
    if ((self = [super init])) {
        _msgId = [[NSUUID UUID] UUIDString];
        _createdAt = [[NSDate date] timeIntervalSince1970];
        _text = @"";
    }
    return self;
}

+ (instancetype)userMessage:(NSString *)text {
    XGMessage *m = [[XGMessage alloc] init];
    m.role = @"user";
    m.text = text ?: @"";
    return m;
}

+ (instancetype)assistantMessage {
    XGMessage *m = [[XGMessage alloc] init];
    m.role = @"assistant";
    return m;
}

- (instancetype)initWithCoder:(NSCoder *)c {
    if ((self = [super init])) {
        _msgId = [c decodeObjectForKey:@"msgId"];
        _role = [c decodeObjectForKey:@"role"];
        _text = [c decodeObjectForKey:@"text"];
        _localImagePath = [c decodeObjectForKey:@"localImagePath"];
        _isGeneratedImage = [c decodeBoolForKey:@"isGeneratedImage"];
        _createdAt = [c decodeDoubleForKey:@"createdAt"];
        _errorText = [c decodeObjectForKey:@"errorText"];
        _note = [c decodeObjectForKey:@"note"];
        _streaming = NO;
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)c {
    [c encodeObject:self.msgId forKey:@"msgId"];
    [c encodeObject:self.role forKey:@"role"];
    [c encodeObject:self.text forKey:@"text"];
    [c encodeObject:self.localImagePath forKey:@"localImagePath"];
    [c encodeBool:self.isGeneratedImage forKey:@"isGeneratedImage"];
    [c encodeDouble:self.createdAt forKey:@"createdAt"];
    [c encodeObject:self.errorText forKey:@"errorText"];
    [c encodeObject:self.note forKey:@"note"];
}

@end
