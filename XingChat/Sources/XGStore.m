#import "XGStore.h"

NSString * const XGStoreDidChangeNotification = @"XGStoreDidChangeNotification";

NSString *XGDocumentsPath(void) {
    static NSString *path = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSArray *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
        path = [paths firstObject] ?: NSTemporaryDirectory();
    });
    return path;
}

static NSString *XGK(NSString *k) {
    return [@"xgchat." stringByAppendingString:k];
}

@interface XGStore ()
@property (nonatomic, strong) NSMutableArray<XGBot *> *botList;
@property (nonatomic, copy) NSString *activeId;
@property (nonatomic, strong) NSUserDefaults *defaults;
@end

@implementation XGStore

+ (instancetype)shared {
    static XGStore *s = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [[XGStore alloc] init]; });
    return s;
}

- (instancetype)init {
    if ((self = [super init])) {
        _defaults = [NSUserDefaults standardUserDefaults];
        _botList = [NSMutableArray array];
        [self loadBots];
    }
    return self;
}

- (void)bootstrap {
    [self loadBots];
    if (self.botList.count == 0) {
        XGBot *b = [XGBot defaultBot];
        [self.botList addObject:b];
        self.activeId = b.botId;
        [self persistBots];
    }
    if (!self.activeId || ![self botWithId:self.activeId]) {
        self.activeId = self.botList.firstObject.botId;
        [self.defaults setObject:self.activeId ?: @"" forKey:XGK(@"activeBot")];
    }
    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm fileExistsAtPath:[self imagesDirectory]]) {
        [fm createDirectoryAtPath:[self imagesDirectory] withIntermediateDirectories:YES attributes:nil error:NULL];
    }
    [[NSNotificationCenter defaultCenter] postNotificationName:XGStoreDidChangeNotification object:nil];
}

#pragma mark - 配置

- (NSString *)apiBase { return [self.defaults stringForKey:XGK(@"apiBase")] ?: @""; }
- (void)setApiBase:(NSString *)v { [self.defaults setObject:v ?: @"" forKey:XGK(@"apiBase")]; [self.defaults synchronize]; }

- (NSString *)apiKey { return [self.defaults stringForKey:XGK(@"apiKey")] ?: @""; }
- (void)setApiKey:(NSString *)v { [self.defaults setObject:v ?: @"" forKey:XGK(@"apiKey")]; [self.defaults synchronize]; }

- (NSString *)chatModel { return [self.defaults stringForKey:XGK(@"chatModel")] ?: @""; }
- (void)setChatModel:(NSString *)v { [self.defaults setObject:v ?: @"" forKey:XGK(@"chatModel")]; [self.defaults synchronize]; }

- (NSString *)imageBase { return [self.defaults stringForKey:XGK(@"imageBase")] ?: @""; }
- (void)setImageBase:(NSString *)v { [self.defaults setObject:v ?: @"" forKey:XGK(@"imageBase")]; [self.defaults synchronize]; }

- (NSString *)imageKey { return [self.defaults stringForKey:XGK(@"imageKey")] ?: @""; }
- (void)setImageKey:(NSString *)v { [self.defaults setObject:v ?: @"" forKey:XGK(@"imageKey")]; [self.defaults synchronize]; }

- (NSString *)imageModel { return [self.defaults stringForKey:XGK(@"imageModel")] ?: @""; }
- (void)setImageModel:(NSString *)v { [self.defaults setObject:v ?: @"" forKey:XGK(@"imageModel")]; [self.defaults synchronize]; }

- (BOOL)streamEnabled {
    if ([self.defaults objectForKey:XGK(@"stream")] == nil) return YES;
    return [self.defaults boolForKey:XGK(@"stream")];
}
- (void)setStreamEnabled:(BOOL)v { [self.defaults setBool:v forKey:XGK(@"stream")]; [self.defaults synchronize]; }

- (BOOL)isChatConfigured {
    return self.apiBase.length > 0 && [self resolvedChatModel].length > 0;
}

- (NSString *)resolvedChatModel {
    return self.chatModel.length > 0 ? self.chatModel : @"";
}

- (NSString *)resolvedImageBase {
    return self.imageBase.length > 0 ? self.imageBase : self.apiBase;
}

- (NSString *)resolvedImageKey {
    return self.imageKey.length > 0 ? self.imageKey : self.apiKey;
}

- (NSString *)resolvedImageModel {
    return self.imageModel.length > 0 ? self.imageModel : @"gpt-image-1";
}

#pragma mark - 机器人

- (void)loadBots {
    NSString *path = [XGDocumentsPath() stringByAppendingPathComponent:@"bots.dat"];
    NSData *data = [NSData dataWithContentsOfFile:path];
    if (data) {
        @try {
            NSSet *classes = [NSSet setWithObjects:[NSArray class], [XGBot class], [NSString class], nil];
            id obj = [NSKeyedUnarchiver unarchivedObjectOfClasses:classes fromData:data error:NULL];
            if ([obj isKindOfClass:[NSArray class]]) {
                [self.botList removeAllObjects];
                [self.botList addObjectsFromArray:obj];
            }
        } @catch (__unused NSException *e) {}
    }
    NSString *aid = [self.defaults stringForKey:XGK(@"activeBot")];
    if (aid.length) self.activeId = aid;
}

- (void)persistBots {
    @try {
        NSData *data = [NSKeyedArchiver archivedDataWithRootObject:self.botList requiringSecureCoding:NO error:NULL];
        [data writeToFile:[XGDocumentsPath() stringByAppendingPathComponent:@"bots.dat"] atomically:YES];
    } @catch (__unused NSException *e) {}
}

- (NSArray<XGBot *> *)bots {
    return [self.botList copy];
}

- (XGBot *)botWithId:(NSString *)botId {
    if (!botId.length) return nil;
    for (XGBot *b in self.botList) {
        if ([b.botId isEqualToString:botId]) return b;
    }
    return nil;
}

- (XGBot *)activeBot {
    XGBot *b = [self botWithId:self.activeId];
    if (!b) b = self.botList.firstObject;
    return b;
}

- (void)setActiveBotId:(NSString *)botId {
    self.activeId = botId;
    [self.defaults setObject:botId ?: @"" forKey:XGK(@"activeBot")];
    [self.defaults synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:XGStoreDidChangeNotification object:nil];
}

- (void)addBot:(XGBot *)bot {
    if (!bot) return;
    [self.botList addObject:bot];
    self.activeId = bot.botId;
    [self.defaults setObject:bot.botId forKey:XGK(@"activeBot")];
    [self persistBots];
    [[NSNotificationCenter defaultCenter] postNotificationName:XGStoreDidChangeNotification object:nil];
}

- (void)saveBot:(XGBot *)bot {
    if (!bot) return;
    bot.updatedAt = [[NSDate date] timeIntervalSince1970];
    if (![self botWithId:bot.botId]) {
        [self.botList addObject:bot];
    }
    [self persistBots];
    [[NSNotificationCenter defaultCenter] postNotificationName:XGStoreDidChangeNotification object:nil];
}

- (void)deleteBot:(XGBot *)bot {
    if (!bot) return;
    [self.botList removeObject:bot];
    NSString *path = [self chatPathForBot:bot.botId];
    [[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
    if (self.botList.count == 0) {
        XGBot *nb = [XGBot defaultBot];
        [self.botList addObject:nb];
        self.activeId = nb.botId;
    } else if ([self.activeId isEqualToString:bot.botId]) {
        self.activeId = self.botList.firstObject.botId;
    }
    [self.defaults setObject:self.activeId ?: @"" forKey:XGK(@"activeBot")];
    [self persistBots];
    [[NSNotificationCenter defaultCenter] postNotificationName:XGStoreDidChangeNotification object:nil];
}

#pragma mark - 消息

- (NSString *)chatPathForBot:(NSString *)botId {
    NSString *dir = [XGDocumentsPath() stringByAppendingPathComponent:@"chats"];
    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm fileExistsAtPath:dir]) {
        [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
    }
    return [dir stringByAppendingPathComponent:[NSString stringWithFormat:@"%@.dat", botId ?: @"none"]];
}

- (NSArray<XGMessage *> *)messagesForBot:(NSString *)botId {
    if (!botId.length) return @[];
    NSData *data = [NSData dataWithContentsOfFile:[self chatPathForBot:botId]];
    if (!data) return @[];
    @try {
        NSSet *classes = [NSSet setWithObjects:[NSArray class], [XGMessage class], [NSString class], nil];
        id obj = [NSKeyedUnarchiver unarchivedObjectOfClasses:classes fromData:data error:NULL];
        if ([obj isKindOfClass:[NSArray class]]) return obj;
    } @catch (__unused NSException *e) {}
    return @[];
}

- (void)saveMessages:(NSArray<XGMessage *> *)messages forBot:(NSString *)botId {
    if (!botId.length) return;
    @try {
        NSArray *arr = messages ?: @[];
        NSData *data = [NSKeyedArchiver archivedDataWithRootObject:arr requiringSecureCoding:NO error:NULL];
        [data writeToFile:[self chatPathForBot:botId] atomically:YES];
    } @catch (__unused NSException *e) {}
}

- (void)clearMessagesForBot:(NSString *)botId {
    [self saveMessages:@[] forBot:botId];
}

#pragma mark - 文件

- (NSString *)imagesDirectory {
    return [XGDocumentsPath() stringByAppendingPathComponent:@"images"];
}

- (NSString *)saveImageData:(NSData *)data {
    if (!data) return nil;
    NSString *dir = [self imagesDirectory];
    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm fileExistsAtPath:dir]) {
        [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
    }
    NSString *name = [NSString stringWithFormat:@"%@.jpg", [[NSUUID UUID] UUIDString]];
    NSString *path = [dir stringByAppendingPathComponent:name];
    if ([data writeToFile:path atomically:YES]) return path;
    return nil;
}

@end
