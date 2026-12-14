#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "XGModels.h"

typedef void (^XGChunkBlock)(NSString *delta);
typedef void (^XGChatDone)(NSString *full, NSError *error);
typedef void (^XGImageDone)(NSString *localPath, NSError *error);

@interface XGAPI : NSObject

+ (instancetype)shared;

// 对话（支持流式）
- (void)sendChatForBot:(XGBot *)bot
               history:(NSArray<XGMessage *> *)history
               onChunk:(XGChunkBlock)onChunk
                onDone:(XGChatDone)onDone;

// 画图
- (void)generateImage:(NSString *)prompt onDone:(XGImageDone)onDone;

- (void)cancelAll;

@end

// 供其它模块复用的图片工具
UIImage *XGDownscaleImage(UIImage *img, CGFloat maxSide);
