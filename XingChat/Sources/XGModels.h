#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

// 机器人（每个机器人有自己的工作说明和模型）
@interface XGBot : NSObject <NSCoding>
@property (nonatomic, copy) NSString *botId;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *instructions;   // 工作说明 / 系统提示
@property (nonatomic, copy) NSString *model;          // 留空用全局默认
@property (nonatomic) NSInteger colorIndex;           // 0..5 头像配色
@property (nonatomic) NSTimeInterval updatedAt;

+ (instancetype)defaultBot;
- (UIColor *)tintColor;
+ (UIColor *)tintColorAtIndex:(NSInteger)idx;
@end

// 一条消息
@interface XGMessage : NSObject <NSCoding>
@property (nonatomic, copy) NSString *msgId;
@property (nonatomic, copy) NSString *role;           // user / assistant
@property (nonatomic, copy) NSString *text;
@property (nonatomic, copy) NSString *localImagePath; // 本地图片（附件或生成结果）
@property (nonatomic) BOOL isGeneratedImage;          // 这一条是 AI 画出来的
@property (nonatomic) NSTimeInterval createdAt;
@property (nonatomic) BOOL streaming;                 // 正在输出
@property (nonatomic, copy) NSString *errorText;
@property (nonatomic, copy) NSString *note;           // 例如「正在画图」

+ (instancetype)userMessage:(NSString *)text;
+ (instancetype)assistantMessage;
@end
