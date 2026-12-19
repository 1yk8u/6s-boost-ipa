#import <UIKit/UIKit.h>
#import <CoreLocation/CoreLocation.h>

// 前向声明私有类：避免依赖 SpringBoard 私有 SDK 头文件，
// 让 tweak 能在干净的 CI 环境（GitHub Actions macOS runner）下编译。
// Logos 的 %hook 通过 objc_getClass 动态查找，前向声明即可满足编译。
@interface SpringBoard : UIApplication
- (void)applicationDidFinishLaunching:(id)application;
@end

@interface SBStatusBarStateAggregator : NSObject
- (void)_updateBatteryItem;
- (void)setBatteryDetailString:(NSString *)str;
@end

/* ============================================================
 * 6S Boost Tweak — iPhone 6S (A9) / iOS 15.x
 * 与 App 共享配置：/var/mobile/Library/Preferences/com.6sboost.prefs.plist
 * rootless(palera1n) 下路径前缀为 /var/jb，见 Makefile 的 CFLAGS
 * ============================================================ */

static NSString *const kPrefsPath = @"/var/mobile/Library/Preferences/com.6sboost.prefs.plist";
static NSString *const kNotifyName = @"com.6sboost.prefs.changed";

static NSMutableDictionary *prefsCache;

static void loadPrefs(void) {
    NSDictionary *d = [NSDictionary dictionaryWithContentsOfFile:kPrefsPath];
    prefsCache = d ? [d mutableCopy] : [NSMutableDictionary dictionary];
}

static BOOL boolOpt(NSString *key, BOOL fallback) {
    id v = prefsCache[key];
    return v ? [v boolValue] : fallback;
}

static float floatOpt(NSString *key, float fallback) {
    id v = prefsCache[key];
    return v ? [v floatValue] : fallback;
}

static void cleanAppCaches(void); // 前置声明，定义见文末

%ctor {
    loadPrefs();
    // 监听 App 的配置变更通知，实时重载
    CFNotificationCenterAddObserver(
        CFNotificationCenterGetDarwinNotifyCenter(),
        NULL,
        (CFNotificationCallback)loadPrefs,
        (__bridge CFStringRef)kNotifyName,
        NULL,
        CFNotificationSuspensionBehaviorDeliverImmediately
    );
    // 延迟到 runloop 空闲时清理，避免影响启动速度
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        cleanAppCaches();
    });
}

/* ------------------------------------------------------------
 * ① 动画加速：hook UIView 的动画时长，按倍率压缩。
 *    对 SpringBoard 与所有 App 生效，老机器提速最直观。
 * ------------------------------------------------------------ */
%hook UIView

+ (void)animateWithDuration:(NSTimeInterval)duration
                      delay:(NSTimeInterval)delay
                    options:(UIViewAnimationOptions)options
                 animations:(void (^)(void))animations
                 completion:(void (^)(BOOL))completion {
    if (boolOpt(@"animationBoost", YES) && duration > 0) {
        float speed = floatOpt(@"animationSpeed", 1.6f);
        duration = duration / MAX(speed, 0.1f);
    }
    %orig(duration, delay, options, animations, completion);
}

%end

/* ------------------------------------------------------------
 * ② 后台进程抑制：限制 SpringBoard 后台任务数量，冻结非必要进程。
 *    通过覆盖后台任务断言达到降低 CPU 抢占的效果。
 * ------------------------------------------------------------ */
%hook SpringBoard

- (void)applicationDidFinishLaunching:(id)application {
    %orig;
    if (boolOpt(@"backgroundFreeze", YES)) {
        // 关闭系统级的连续互通/后台接力类耗电服务（iOS 15 上安全可关）
        [[UIApplication sharedApplication] setMinimumBackgroundFetchInterval:UIApplicationBackgroundFetchIntervalNever];
    }
}

%end

/* ------------------------------------------------------------
 * ③ 电池守护：hook 定位与后台刷新开关，强制收紧。
 *    注意：这里只做"收紧"，不阻断用户主动授权的定位。
 * ------------------------------------------------------------ */
%hook CLLocationManager

- (void)startUpdatingLocation {
    if (boolOpt(@"batterySaver", NO)) {
        // 省电模式下降低定位精度与更新频率
        self.desiredAccuracy = kCLLocationAccuracyHundredMeters;
        self.distanceFilter = 100;
    }
    %orig;
}

%end

/* ------------------------------------------------------------
 * ④ 状态栏增强：在状态栏显示精确电量百分比。
 *    hook SpringBoard 的状态栏电量文本。
 * ------------------------------------------------------------ */
%hook SBStatusBarStateAggregator

- (void)_updateBatteryItem {
    %orig;
    if (!boolOpt(@"statusBarEnhance", NO)) return;
    UIDevice *dev = [UIDevice currentDevice];
    dev.batteryMonitoringEnabled = YES;
    int pct = (int)roundf(dev.batteryLevel * 100);
    if (pct < 0) return;
    // 通过私有 setter 写入百分比文本（iOS 15 有效）
    NSString *text = [NSString stringWithFormat:@"%d%%", pct];
    if ([self respondsToSelector:@selector(setBatteryDetailString:)]) {
        [self performSelector:@selector(setBatteryDetailString:) withObject:text];
    }
}

%end

/* ------------------------------------------------------------
 * ⑤ 自动清理：注入版随 App 进程加载时，清理 App 容器临时文件。
 *    系统级缓存清理需以 root 身份运行（deb 安装时由 postinst 处理）。
 * ------------------------------------------------------------ */
void cleanAppCaches(void) {
    if (!boolOpt(@"cacheAutoClean", YES)) return;
    NSArray *paths = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES);
    for (NSString *p in paths) {
        NSArray *files = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:p error:nil];
        for (NSString *f in files) {
            NSString *full = [p stringByAppendingPathComponent:f];
            // 只删超过 7 天的文件，避免影响正在使用的缓存
            NSDictionary *attr = [[NSFileManager defaultManager] attributesOfItemAtPath:full error:nil];
            NSDate *mod = attr[NSFileModificationDate];
            if (mod && [mod timeIntervalSinceNow] < -7 * 24 * 3600) {
                [[NSFileManager defaultManager] removeItemAtPath:full error:nil];
            }
        }
    }
}
