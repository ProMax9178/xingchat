#import <Foundation/Foundation.h>
#import "XGModels.h"

extern NSString * const XGStoreDidChangeNotification;

NSString *XGDocumentsPath(void);

@interface XGStore : NSObject

+ (instancetype)shared;

- (void)bootstrap;

// 配置
@property (nonatomic, copy) NSString *apiBase;
@property (nonatomic, copy) NSString *apiKey;
@property (nonatomic, copy) NSString *chatModel;
@property (nonatomic, copy) NSString *imageBase;
@property (nonatomic, copy) NSString *imageKey;
@property (nonatomic, copy) NSString *imageModel;
@property (nonatomic) BOOL streamEnabled;

- (BOOL)isChatConfigured;
- (NSString *)resolvedChatModel;
- (NSString *)resolvedImageBase;
- (NSString *)resolvedImageKey;
- (NSString *)resolvedImageModel;

// 机器人
- (NSArray<XGBot *> *)bots;
- (XGBot *)activeBot;
- (void)setActiveBotId:(NSString *)botId;
- (XGBot *)botWithId:(NSString *)botId;
- (void)addBot:(XGBot *)bot;
- (void)saveBot:(XGBot *)bot;
- (void)deleteBot:(XGBot *)bot;

// 消息
- (NSArray<XGMessage *> *)messagesForBot:(NSString *)botId;
- (void)saveMessages:(NSArray<XGMessage *> *)messages forBot:(NSString *)botId;
- (void)clearMessagesForBot:(NSString *)botId;

// 文件
- (NSString *)imagesDirectory;
- (NSString *)saveImageData:(NSData *)data;

@end
