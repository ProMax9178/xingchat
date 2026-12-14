#import "XGAPI.h"
#import "XGStore.h"

UIImage *XGDownscaleImage(UIImage *img, CGFloat maxSide) {
    if (!img) return nil;
    CGSize s = img.size;
    if (s.width < 1 || s.height < 1) return img;
    CGFloat scale = MIN(1.0, maxSide / MAX(s.width, s.height));
    if (scale >= 1.0) return img;
    CGSize n = CGSizeMake(floor(s.width * scale), floor(s.height * scale));
    if (n.width < 1) n.width = 1;
    if (n.height < 1) n.height = 1;
    UIGraphicsBeginImageContextWithOptions(n, YES, 1.0);
    [img drawInRect:CGRectMake(0, 0, n.width, n.height)];
    UIImage *out = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return out ?: img;
}

static NSString *XGTrim(NSString *s) {
    return [(s ?: @"") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

@interface XGStreamCtx : NSObject
@property (nonatomic, copy) XGChunkBlock onChunk;
@property (nonatomic, copy) XGChatDone onDone;
@property (nonatomic, strong) NSMutableData *buf;
@property (nonatomic, strong) NSMutableData *raw;
@property (nonatomic, strong) NSMutableString *full;
@property (nonatomic) NSInteger status;
@property (nonatomic) BOOL finished;
@end

@implementation XGStreamCtx
- (instancetype)init {
    if ((self = [super init])) {
        _buf = [NSMutableData data];
        _raw = [NSMutableData data];
        _full = [NSMutableString string];
        _status = 0;
    }
    return self;
}
@end

@interface XGAPI () <NSURLSessionDataDelegate>
@property (nonatomic, strong) NSURLSession *streamSession;
@property (nonatomic, strong) NSURLSession *plainSession;
@property (nonatomic, strong) NSMutableDictionary<NSNumber *, XGStreamCtx *> *ctxs;
@end

@implementation XGAPI

+ (instancetype)shared {
    static XGAPI *s = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [[XGAPI alloc] init]; });
    return s;
}

- (instancetype)init {
    if ((self = [super init])) {
        _ctxs = [NSMutableDictionary dictionary];
        NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration defaultSessionConfiguration];
        cfg.timeoutIntervalForRequest = 120;
        cfg.timeoutIntervalForResource = 300;
        cfg.HTTPShouldSetCookies = NO;
        _streamSession = [NSURLSession sessionWithConfiguration:cfg delegate:self delegateQueue:[NSOperationQueue mainQueue]];

        NSURLSessionConfiguration *pcfg = [NSURLSessionConfiguration defaultSessionConfiguration];
        pcfg.timeoutIntervalForRequest = 180;
        pcfg.timeoutIntervalForResource = 300;
        _plainSession = [NSURLSession sessionWithConfiguration:pcfg];
    }
    return self;
}

#pragma mark - 工具

- (NSError *)errorWith:(NSString *)message {
    return [NSError errorWithDomain:@"XGAPI" code:-1 userInfo:@{NSLocalizedDescriptionKey: message ?: @"未知错误"}];
}

- (NSString *)endpointWithBase:(NSString *)base suffix:(NSString *)suffix {
    NSString *b = XGTrim(base);
    if (!b.length) return nil;
    while ([b hasSuffix:@"/"]) b = [b substringToIndex:b.length - 1];
    if ([b hasSuffix:suffix]) return b;
    return [b stringByAppendingString:suffix];
}

- (NSError *)errorFromBody:(NSData *)data status:(NSInteger)status {
    NSString *msg = nil;
    if (data.length) {
        id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
        if ([obj isKindOfClass:[NSDictionary class]]) {
            id err = obj[@"error"];
            if ([err isKindOfClass:[NSDictionary class]]) msg = err[@"message"];
            else if ([err isKindOfClass:[NSString class]]) msg = err;
            if (!msg) msg = obj[@"message"];
            if (!msg) msg = obj[@"msg"];
        }
        if (!msg.length) {
            msg = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
            if (msg.length > 300) msg = [msg substringToIndex:300];
        }
    }
    if (!msg.length) msg = [NSString stringWithFormat:@"请求失败（HTTP %ld）", (long)status];
    else if (status >= 400) msg = [NSString stringWithFormat:@"HTTP %ld · %@", (long)status, msg];
    return [self errorWith:msg];
}

- (NSArray *)requestMessagesForBot:(XGBot *)bot history:(NSArray<XGMessage *> *)history {
    NSMutableArray *out = [NSMutableArray array];
    NSString *instr = XGTrim(bot.instructions);
    if (instr.length) {
        [out addObject:@{@"role": @"system", @"content": instr}];
    }
    NSArray *list = history ?: @[];
    if (list.count > 30) list = [list subarrayWithRange:NSMakeRange(list.count - 30, 30)];
    for (XGMessage *m in list) {
        if (![m isKindOfClass:[XGMessage class]]) continue;
        if (m.errorText.length) continue;
        if (m.isGeneratedImage) {
            [out addObject:@{@"role": @"assistant", @"content": @"（已生成一张图片）"}];
            continue;
        }
        NSString *text = m.text ?: @"";
        if (m.localImagePath.length && [m.role isEqualToString:@"user"]) {
            UIImage *img = [UIImage imageWithContentsOfFile:m.localImagePath];
            if (img) {
                UIImage *small = XGDownscaleImage(img, 1024);
                NSData *jpg = UIImageJPEGRepresentation(small, 0.82);
                if (jpg.length) {
                    NSString *b64 = [jpg base64EncodedStringWithOptions:0];
                    NSString *url = [@"data:image/jpeg;base64," stringByAppendingString:b64];
                    NSArray *content = @[
                        @{@"type": @"text", @"text": text.length ? text : @"这张图里是什么？"},
                        @{@"type": @"image_url", @"image_url": @{@"url": url}}
                    ];
                    [out addObject:@{@"role": @"user", @"content": content}];
                    continue;
                }
            }
        }
        if (!text.length) continue;
        [out addObject:@{@"role": ([m.role isEqualToString:@"assistant"] ? @"assistant" : @"user"), @"content": text}];
    }
    return out;
}

#pragma mark - 对话

- (void)sendChatForBot:(XGBot *)bot
               history:(NSArray<XGMessage *> *)history
               onChunk:(XGChunkBlock)onChunk
                onDone:(XGChatDone)onDone {
    XGStore *st = [XGStore shared];
    NSString *model = bot.model.length ? XGTrim(bot.model) : [st resolvedChatModel];
    NSString *url = [self endpointWithBase:st.apiBase suffix:@"/chat/completions"];
    if (!url.length || !model.length) {
        if (onDone) onDone(@"", [self errorWith:@"还没配置接口地址或模型，去「设置」里填一下"]);
        return;
    }
    NSArray *msgs = [self requestMessagesForBot:bot history:history];
    if (msgs.count == 0) msgs = @[@{@"role": @"user", @"content": @"你好"}];

    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"model"] = model;
    body[@"messages"] = msgs;
    body[@"stream"] = @(st.streamEnabled);

    NSError *jsonErr = nil;
    NSData *json = [NSJSONSerialization dataWithJSONObject:body options:0 error:&jsonErr];
    if (!json) {
        if (onDone) onDone(@"", jsonErr ?: [self errorWith:@"请求体序列化失败"]);
        return;
    }
    NSURL *u = [NSURL URLWithString:url];
    if (!u) {
        if (onDone) onDone(@"", [self errorWith:[NSString stringWithFormat:@"接口地址不合法：%@", url]]);
        return;
    }
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:u];
    req.HTTPMethod = @"POST";
    [req setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    [req setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    if (st.apiKey.length) [req setValue:[@"Bearer " stringByAppendingString:XGTrim(st.apiKey)] forHTTPHeaderField:@"Authorization"];
    req.HTTPBody = json;
    req.timeoutInterval = 180;

    if (st.streamEnabled) {
        NSURLSessionDataTask *task = [self.streamSession dataTaskWithRequest:req];
        XGStreamCtx *ctx = [[XGStreamCtx alloc] init];
        ctx.onChunk = onChunk;
        ctx.onDone = onDone;
        self.ctxs[@(task.taskIdentifier)] = ctx;
        [task resume];
    } else {
        NSURLSessionDataTask *task = [self.plainSession dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *resp, NSError *err) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (err) { if (onDone) onDone(@"", err); return; }
                NSInteger status = [(NSHTTPURLResponse *)resp statusCode];
                if (status >= 400) { if (onDone) onDone(@"", [self errorFromBody:data status:status]); return; }
                id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
                NSString *content = nil;
                if ([obj isKindOfClass:[NSDictionary class]]) {
                    id choices = obj[@"choices"];
                    if ([choices isKindOfClass:[NSArray class]] && [choices count] > 0) {
                        id c0 = choices[0];
                        id msg = c0[@"message"];
                        if ([msg isKindOfClass:[NSDictionary class]]) content = msg[@"content"];
                        if (![content isKindOfClass:[NSString class]] && [c0[@"text"] isKindOfClass:[NSString class]]) content = c0[@"text"];
                        if ([content isKindOfClass:[NSArray class]]) {
                            NSMutableString *acc = [NSMutableString string];
                            for (id part in (NSArray *)content) {
                                if ([part isKindOfClass:[NSDictionary class]] && [part[@"text"] isKindOfClass:[NSString class]]) {
                                    [acc appendString:part[@"text"]];
                                }
                            }
                            content = acc;
                        }
                    }
                }
                if (![content isKindOfClass:[NSString class]] || ![(NSString *)content length]) {
                    if (onDone) onDone(@"", [self errorFromBody:data status:status]);
                    return;
                }
                if (onChunk) onChunk(content);
                if (onDone) onDone(content, nil);
            });
        }];
        [task resume];
    }
}

#pragma mark - NSURLSessionDataDelegate

- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)task didReceiveResponse:(NSURLResponse *)response completionHandler:(void (^)(NSURLSessionResponseDisposition))completionHandler {
    XGStreamCtx *ctx = self.ctxs[@(task.taskIdentifier)];
    if (ctx) ctx.status = [(NSHTTPURLResponse *)response statusCode];
    completionHandler(NSURLSessionResponseAllow);
}

- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)task didReceiveData:(NSData *)data {
    XGStreamCtx *ctx = self.ctxs[@(task.taskIdentifier)];
    if (!ctx || ctx.finished) return;
    [ctx.raw appendData:data];
    [ctx.buf appendData:data];

    NSString *s = [[NSString alloc] initWithData:ctx.buf encoding:NSUTF8StringEncoding];
    if (!s) return;
    NSRange lastNL = [s rangeOfString:@"\n" options:NSBackwardsSearch];
    if (lastNL.location == NSNotFound) return;
    NSString *complete = [s substringToIndex:lastNL.location + 1];
    NSString *tail = [s substringFromIndex:lastNL.location + 1];
    ctx.buf = [[tail dataUsingEncoding:NSUTF8StringEncoding] mutableCopy];

    NSArray *lines = [complete componentsSeparatedByString:@"\n"];
    for (NSString *lineRaw in lines) {
        NSString *line = XGTrim(lineRaw);
        if (!line.length) continue;
        if ([line hasPrefix:@":"]) continue;
        if ([line hasPrefix:@"event:"]) continue;
        if ([line hasPrefix:@"data:"]) line = XGTrim([line substringFromIndex:5]);
        if (!line.length) continue;
        if ([line isEqualToString:@"[DONE]"]) { ctx.finished = YES; continue; }
        if ([line characterAtIndex:0] != '{') continue;
        NSData *ld = [line dataUsingEncoding:NSUTF8StringEncoding];
        id obj = [NSJSONSerialization JSONObjectWithData:ld options:0 error:NULL];
        if (![obj isKindOfClass:[NSDictionary class]]) continue;
        id errObj = obj[@"error"];
        if (errObj) {
            NSString *m = nil;
            if ([errObj isKindOfClass:[NSDictionary class]]) m = errObj[@"message"];
            else if ([errObj isKindOfClass:[NSString class]]) m = errObj;
            if (m.length) {
                ctx.finished = YES;
                if (ctx.onDone) ctx.onDone(ctx.full, [self errorWith:m]);
                self.ctxs[@(task.taskIdentifier)] = nil;
                return;
            }
        }
        NSString *delta = nil;
        id choices = obj[@"choices"];
        if ([choices isKindOfClass:[NSArray class]] && [choices count] > 0) {
            id c0 = choices[0];
            id d = c0[@"delta"];
            if ([d isKindOfClass:[NSDictionary class]]) {
                id c = d[@"content"];
                if ([c isKindOfClass:[NSString class]]) delta = c;
                else if ([c isKindOfClass:[NSArray class]]) {
                    NSMutableString *acc = [NSMutableString string];
                    for (id part in (NSArray *)c) {
                        if ([part isKindOfClass:[NSDictionary class]] && [part[@"text"] isKindOfClass:[NSString class]]) {
                            [acc appendString:part[@"text"]];
                        }
                    }
                    if (acc.length) delta = acc;
                }
            }
            if (!delta) {
                id msg = c0[@"message"];
                if ([msg isKindOfClass:[NSDictionary class]] && [msg[@"content"] isKindOfClass:[NSString class]]) {
                    delta = msg[@"content"];
                }
            }
            if (!delta && [c0[@"text"] isKindOfClass:[NSString class]]) delta = c0[@"text"];
        }
        if (delta.length) {
            [ctx.full appendString:delta];
            if (ctx.onChunk) ctx.onChunk(delta);
        }
    }
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    XGStreamCtx *ctx = self.ctxs[@(task.taskIdentifier)];
    if (!ctx) return;
    self.ctxs[@(task.taskIdentifier)] = nil;
    if (ctx.finished) return;

    if (error) {
        if (ctx.full.length) { if (ctx.onDone) ctx.onDone(ctx.full, nil); }
        else if (ctx.onDone) ctx.onDone(@"", error);
        return;
    }
    if (ctx.status >= 400) {
        if (ctx.onDone) ctx.onDone(@"", [self errorFromBody:ctx.raw status:ctx.status]);
        return;
    }
    if (ctx.full.length) {
        if (ctx.onDone) ctx.onDone(ctx.full, nil);
        return;
    }
    id obj = [NSJSONSerialization JSONObjectWithData:ctx.raw options:0 error:NULL];
    NSString *content = nil;
    if ([obj isKindOfClass:[NSDictionary class]]) {
        id choices = obj[@"choices"];
        if ([choices isKindOfClass:[NSArray class]] && [choices count] > 0) {
            id c0 = choices[0];
            id msg = c0[@"message"];
            if ([msg isKindOfClass:[NSDictionary class]] && [msg[@"content"] isKindOfClass:[NSString class]]) content = msg[@"content"];
            if (!content && [c0[@"text"] isKindOfClass:[NSString class]]) content = c0[@"text"];
        }
    }
    if (content.length) {
        if (ctx.onChunk) ctx.onChunk(content);
        if (ctx.onDone) ctx.onDone(content, nil);
    } else {
        if (ctx.onDone) ctx.onDone(@"", [self errorFromBody:ctx.raw status:ctx.status ?: 200]);
    }
}

#pragma mark - 画图

- (void)generateImage:(NSString *)prompt onDone:(XGImageDone)onDone {
    XGStore *st = [XGStore shared];
    NSString *p = XGTrim(prompt);
    if (!p.length) {
        if (onDone) onDone(nil, [self errorWith:@"提示词不能为空"]);
        return;
    }
    NSString *url = [self endpointWithBase:[st resolvedImageBase] suffix:@"/images/generations"];
    if (!url.length) {
        if (onDone) onDone(nil, [self errorWith:@"还没配置生图接口地址，去「设置」里填一下"]);
        return;
    }
    NSDictionary *body = @{
        @"model": [st resolvedImageModel],
        @"prompt": p,
        @"n": @1,
        @"size": @"1024x1024"
    };
    NSData *json = [NSJSONSerialization dataWithJSONObject:body options:0 error:NULL];
    NSURL *u = [NSURL URLWithString:url];
    if (!json || !u) {
        if (onDone) onDone(nil, [self errorWith:[NSString stringWithFormat:@"生图接口地址不合法：%@", url]]);
        return;
    }
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:u];
    req.HTTPMethod = @"POST";
    [req setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    NSString *key = XGTrim([st resolvedImageKey]);
    if (key.length) [req setValue:[@"Bearer " stringByAppendingString:key] forHTTPHeaderField:@"Authorization"];
    req.HTTPBody = json;
    req.timeoutInterval = 240;

    NSURLSessionDataTask *task = [self.plainSession dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *resp, NSError *err) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (err) { if (onDone) onDone(nil, err); return; }
            NSInteger status = [(NSHTTPURLResponse *)resp statusCode];
            if (status >= 400) { if (onDone) onDone(nil, [self errorFromBody:data status:status]); return; }
            id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
            NSString *b64 = nil;
            NSString *remote = nil;
            if ([obj isKindOfClass:[NSDictionary class]]) {
                id errObj = obj[@"error"];
                if (errObj) {
                    NSString *m = [errObj isKindOfClass:[NSDictionary class]] ? errObj[@"message"] : ([errObj isKindOfClass:[NSString class]] ? errObj : nil);
                    if (onDone) onDone(nil, [self errorWith:m ?: @"生图接口返回错误"]);
                    return;
                }
                id arr = obj[@"data"];
                if ([arr isKindOfClass:[NSArray class]] && [arr count] > 0) {
                    id d0 = arr[0];
                    if ([d0 isKindOfClass:[NSDictionary class]]) {
                        if ([d0[@"b64_json"] isKindOfClass:[NSString class]]) b64 = d0[@"b64_json"];
                        if ([d0[@"url"] isKindOfClass:[NSString class]]) remote = d0[@"url"];
                    }
                }
                if (!b64 && !remote) {
                    id imgs = obj[@"images"];
                    if ([imgs isKindOfClass:[NSArray class]] && [imgs count] > 0 && [imgs[0] isKindOfClass:[NSString class]]) remote = imgs[0];
                }
            }
            if (b64.length) {
                NSData *imgData = [[NSData alloc] initWithBase64EncodedString:b64 options:NSDataBase64DecodingIgnoreUnknownCharacters];
                NSString *path = imgData ? [[XGStore shared] saveImageData:imgData] : nil;
                if (path) { if (onDone) onDone(path, nil); }
                else if (onDone) onDone(nil, [self errorWith:@"图片解码失败"]);
                return;
            }
            if (remote.length) {
                [self downloadImage:remote onDone:onDone];
                return;
            }
            if (onDone) onDone(nil, [self errorFromBody:data status:status]);
        });
    }];
    [task resume];
}

- (void)downloadImage:(NSString *)urlString onDone:(XGImageDone)onDone {
    NSURL *u = [NSURL URLWithString:urlString];
    if (!u) {
        if (onDone) onDone(nil, [self errorWith:@"图片地址不合法"]);
        return;
    }
    NSURLSessionDataTask *t = [self.plainSession dataTaskWithURL:u completionHandler:^(NSData *data, NSURLResponse *resp, NSError *err) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (err) { if (onDone) onDone(nil, err); return; }
            if (!data.length) { if (onDone) onDone(nil, [self errorWith:@"下载不到图片内容"]); return; }
            NSString *path = [[XGStore shared] saveImageData:data];
            if (onDone) onDone(path, path ? nil : [self errorWith:@"保存图片失败"]);
        });
    }];
    [t resume];
}

- (void)cancelAll {
    [self.streamSession getTasksWithCompletionHandler:^(NSArray<NSURLSessionDataTask *> *dataTasks, NSArray<NSURLSessionUploadTask *> *uploadTasks, NSArray<NSURLSessionDownloadTask *> *downloadTasks) {
        for (NSURLSessionDataTask *t in dataTasks) [t cancel];
        for (NSURLSessionUploadTask *t in uploadTasks) [t cancel];
        for (NSURLSessionDownloadTask *t in downloadTasks) [t cancel];
    }];
    [self.plainSession getTasksWithCompletionHandler:^(NSArray<NSURLSessionDataTask *> *dataTasks, NSArray<NSURLSessionUploadTask *> *uploadTasks, NSArray<NSURLSessionDownloadTask *> *downloadTasks) {
        for (NSURLSessionDataTask *t in dataTasks) [t cancel];
        for (NSURLSessionUploadTask *t in uploadTasks) [t cancel];
        for (NSURLSessionDownloadTask *t in downloadTasks) [t cancel];
    }];
    [self.ctxs removeAllObjects];
}

@end
