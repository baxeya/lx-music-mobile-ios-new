//
//  LXMusicDownloadManager.m
//  LX Music 移动端 —— 歌曲下载原生模块（补丁）
//  作用：NSURLSession 拉音频流 → 保存到 Documents/LXMusicDownloads
//  配合 Info.plist 的 UIFileSharingEnabled / LSSupportsOpeningDocumentsInPlace，
//  iOS「文件」App 可直接看到并导出。
//

#import <Foundation/Foundation.h>
#import <React/RCTBridgeModule.h>

@interface LXMusicDownloadManager : NSObject <RCTBridgeModule>
@end

@implementation LXMusicDownloadManager

RCT_EXPORT_MODULE(LXMusicDownloadManager)

+ (BOOL)requiresMainQueueSetup {
  return NO;
}

- (NSDictionary *)constantsToExport {
  return @{ @"downloadDir": [self downloadDir] };
}

/// Documents/LXMusicDownloads（不存在则建）
- (NSString *)downloadDir {
  NSArray<NSString *> *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
  NSString *docs = paths.firstObject;
  NSString *dir = [docs stringByAppendingPathComponent:@"LXMusicDownloads"];
  NSFileManager *fm = [NSFileManager defaultManager];
  NSError *err = nil;
  if (![fm fileExistsAtPath:dir] && ![fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:&err]) {
    // 创建失败不致命，返回路径让上层报错
  }
  return dir;
}

/// 下载音频并保存（重名自动加序号），成功 resolve {path, fileName}
RCT_REMAP_METHOD(saveSong,
                 url:(NSString *)url
                 name:(NSString *)name
                 resolve:(RCTPromiseResolveBlock)resolve
                 reject:(RCTPromiseRejectBlock)reject) {
  NSURL *src = [NSURL URLWithString:url];
  if (!src) {
    reject(@"E_BAD_URL", @"invalid url", nil);
    return;
  }
  NSURLSession *session = [NSURLSession sharedSession];
  NSURLSessionDownloadTask *task = [session downloadTaskWithURL:src
      completionHandler:^(NSURL *location, NSURLResponse *response, NSError *error) {
        if (error || !location) {
          reject(@"E_DOWNLOAD", error.localizedDescription ?: @"download failed", error);
          return;
        }
        NSString *destDir = [self downloadDir];
        NSString *base = name.length ? name : @"song";
        NSCharacterSet *bad = [NSCharacterSet characterSetWithCharactersInString:@"/:*?\"<>|"];
        base = [[base componentsSeparatedByCharactersInSet:bad] componentsJoinedByString:@"_"];
        NSString *dest = [destDir stringByAppendingPathComponent:[base stringByAppendingPathExtension:@"mp3"]];
        NSFileManager *fm = [NSFileManager defaultManager];
        NSInteger i = 1;
        while ([fm fileExistsAtPath:dest]) {
          NSString *stem = [base stringByDeletingPathExtension];
          dest = [destDir stringByAppendingFormat:@"/%@ (%ld).mp3", stem, (long)i];
          i++;
        }
        NSError *moveErr = nil;
        if (![fm moveItemAtURL:location toURL:[NSURL fileURLWithPath:dest] error:&moveErr]) {
          reject(@"E_MOVE", moveErr.localizedDescription ?: @"move failed", moveErr);
          return;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
          resolve(@{ @"path": dest, @"fileName": [dest lastPathComponent] });
        });
      }];
  [task resume];
}

@end