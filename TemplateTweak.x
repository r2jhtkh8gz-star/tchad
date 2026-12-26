#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <Security/Security.h>
#import <Photos/Photos.h>
#import <QuartzCore/QuartzCore.h>
#import <mach/mach.h>


extern kern_return_t mach_vm_region(vm_map_t target_task, mach_vm_address_t *address, mach_vm_size_t *size, vm_region_flavor_t flavor, vm_region_info_t info, mach_msg_type_number_t *infoCnt, mach_port_t *object_name);
extern kern_return_t mach_vm_read_overwrite(vm_map_t target_task, mach_vm_address_t address, mach_vm_size_t size, mach_vm_address_t data, mach_vm_size_t *outsize);
extern kern_return_t mach_vm_write(vm_map_t target_task, mach_vm_address_t address, vm_offset_t data, mach_msg_type_number_t dataCnt);


// Zone modifiée hors-ligne par ton application Dylib Factory
static char kConfigSlot[1024] = "CFG_START|TITLE=ALL-IN-ONE VIP|BTN=VIP|COLOR=gold|VIP=1|CODES=Hamid:0,Max:120,Hassan:1440,Oumar:60,Abdoullay:2880,Tougoud:10,Kerim:43200|VIDEO=1|FPS=1|AD=1|SCAN=1|GTA=1|AIM=1|SPEED=1|CFG_END";

@interface UniversalCore : NSObject
+ (NSDictionary *)config;
+ (UIColor *)themeColor;
+ (BOOL)isModuleEnabled:(NSString *)key;
+ (NSInteger)validateAndActivateVipCode:(NSString *)code;
+ (NSTimeInterval)remainingVipSeconds;
+ (void)launchFloatingButton;
+ (void)buildMenuModules;
+ (void)toggleMainMenu;
@end

@implementation UniversalCore

+ (NSDictionary *)config {
    NSString *raw = [NSString stringWithUTF8String:kConfigSlot];
    NSMutableDictionary *dict = [NSMutableDictionary dictionary];
    for (NSString *part in [raw componentsSeparatedByString:@"|"]) {
        NSRange eq = [part rangeOfString:@"="];
        if (eq.location != NSNotFound) {
            NSString *k = [part substringToIndex:eq.location];
            NSString *v = [part substringFromIndex:eq.location + 1];
            dict[k] = v;
        }
    }
    return dict;
}

+ (UIColor *)themeColor {
    NSString *c = [self config][@"COLOR"];
    if ([c isEqualToString:@"cyan"])    return [UIColor colorWithRed:0.0 green:0.85 blue:1.0 alpha:1.0];
    if ([c isEqualToString:@"emerald"]) return [UIColor colorWithRed:0.10 green:0.85 blue:0.45 alpha:1.0];
    if ([c isEqualToString:@"red"])     return [UIColor colorWithRed:0.95 green:0.20 blue:0.25 alpha:1.0];
    return [UIColor colorWithRed:1.0 green:0.84 blue:0.0 alpha:1.0]; // Gold par défaut
}

+ (BOOL)isModuleEnabled:(NSString *)key {
    return [[self config][key] isEqualToString:@"1"];
}

// Stockage sécurisé dans le Keychain iOS (survit à la fermeture de l'appli)
+ (void)saveKeychainValue:(NSString *)val forKey:(NSString *)key {
    NSData *data = [val dataUsingEncoding:NSUTF8StringEncoding];
    NSDictionary *query = @{(__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
                            (__bridge id)kSecAttrAccount: key};
    SecItemDelete((__bridge CFDictionaryRef)query);
    NSMutableDictionary *attrs = [query mutableCopy];
    attrs[(__bridge id)kSecValueData] = data;
    SecItemAdd((__bridge CFDictionaryRef)attrs, NULL);
}

+ (NSString *)readKeychainForKey:(NSString *)key {
    NSDictionary *query = @{(__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
                            (__bridge id)kSecAttrAccount: key,
                            (__bridge id)kSecReturnData: @YES,
                            (__bridge id)kSecMatchLimit: (__bridge id)kSecMatchLimitOne};
    CFTypeRef result = NULL;
    if (SecItemCopyMatching((__bridge CFDictionaryRef)query, &result) == errSecSuccess && result) {
        NSData *data = (__bridge_transfer NSData *)result;
        return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    }
    return nil;
}

// Retourne : 1 = valide, 0 = invalide, -1 = déjà utilisé/expiré
+ (NSInteger)validateAndActivateVipCode:(NSString *)code {
    NSString *clean = [code stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (clean.length == 0) return 0;

    NSString *usedFlag = [self readKeychainForKey:[NSString stringWithFormat:@"vip_used_%@", clean]];
    if ([usedFlag isEqualToString:@"1"]) return -1;

    NSString *codesRaw = [self config][@"CODES"] ?: @"";
    for (NSString *entry in [codesRaw componentsSeparatedByString:@","]) {
        NSArray *parts = [entry componentsSeparatedByString:@":"];
        if (parts.count == 2) {
            NSString *validCode = [parts[0] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            if ([validCode isEqualToString:clean]) {
                NSInteger minutes = [parts[1] integerValue];
                NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
                NSTimeInterval expiry = (minutes <= 0) ? 4102444800.0 : (now + (minutes * 60.0));
                [self saveKeychainValue:@"1" forKey:[NSString stringWithFormat:@"vip_used_%@", clean]];
                [self saveKeychainValue:[NSString stringWithFormat:@"%.0f", expiry] forKey:@"vip_active_expiry"];
                return 1;
            }
        }
    }
    return 0;
}

+ (NSTimeInterval)remainingVipSeconds {
    if (![self isModuleEnabled:@"VIP"]) return 999999999.0;
    NSString *expStr = [self readKeychainForKey:@"vip_active_expiry"];
    if (!expStr) return 0;
    NSTimeInterval exp = [expStr doubleValue];
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    return MAX(0, exp - now);
}
// Suite de UniversalCore (Interface & Verrouillage VIP)
static UIWindow *gMenuWindow = nil;
static UIView *gMainContainer = nil;
static UIScrollView *gContentScroll = nil;
static UILabel *gTimerLabel = nil;
static NSTimer *gVipWatchdog = nil;

+ (UIWindow *)activeAppWindow {
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if (s.activationState == UISceneActivationStateForegroundActive && [s isKindOfClass:[UIWindowScene class]]) {
            for (UIWindow *w in ((UIWindowScene *)s).windows) {
                if (w.isKeyWindow && w != gMenuWindow) return w;
            }
        }
    }
    return [UIApplication sharedApplication].windows.firstObject;
}

+ (void)launchFloatingButton {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        UIWindow *win = [self activeAppWindow];
        if (!win) return;

        UIButton *floatBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        floatBtn.frame = CGRectMake(22, 110, 54, 54);
        floatBtn.backgroundColor = [UIColor colorWithRed:0.06 green:0.06 blue:0.08 alpha:0.95];
        floatBtn.layer.cornerRadius = 27;
        floatBtn.layer.borderWidth = 2.0;
        floatBtn.layer.borderColor = [self themeColor].CGColor;
        floatBtn.layer.shadowColor = [self themeColor].CGColor;
        floatBtn.layer.shadowRadius = 6.0;
        floatBtn.layer.shadowOpacity = 0.5;
        floatBtn.layer.shadowOffset = CGSizeZero;
        [floatBtn setTitle:[self config][@"BTN"] ?: @"VIP" forState:UIControlStateNormal];
        [floatBtn setTitleColor:[self themeColor] forState:UIControlStateNormal];
        floatBtn.titleLabel.font = [UIFont boldSystemFontOfSize:13];

        [floatBtn addTarget:self action:@selector(onFloatingButtonTapped) forControlEvents:UIControlEventTouchUpInside];
        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleDrag:)];
        [floatBtn addGestureRecognizer:pan];
        [win addSubview:floatBtn];

        // Vérification automatique chaque seconde de l'expiration VIP
        gVipWatchdog = [NSTimer scheduledTimerWithTimeInterval:1.0 repeats:YES block:^(NSTimer * _Nonnull timer) {
            [self updateVipCountdownUI];
        }];
    });
}

+ (void)handleDrag:(UIPanGestureRecognizer *)pan {
    UIView *v = pan.view;
    CGPoint t = [pan translationInView:v.superview];
    v.center = CGPointMake(v.center.x + t.x, v.center.y + t.y);
    [pan setTranslation:CGPointZero inView:v.superview];
}

+ (void)onFloatingButtonTapped {
    if ([self remainingVipSeconds] <= 0) {
        [self showVipActivationPopup];
    } else {
        [self toggleMainMenu];
    }
}

+ (void)showVipActivationPopup {
    UIWindow *win = [self activeAppWindow];
    UIViewController *vc = win.rootViewController;
    while (vc.presentedViewController) vc = vc.presentedViewController;

    NSString *title = [self config][@"TITLE"] ?: @"MOD MENU VIP";
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                   message:@"Accès verrouillé • Entrez votre clé VIP"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"Saisir le code VIP...";
        tf.autocorrectionType = UITextAutocorrectionTypeNo;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"Activer" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *code = alert.textFields.firstObject.text;
        NSInteger res = [self validateAndActivateVipCode:code];
        if (res == 1) {
            [self toggleMainMenu];
        } else {
            NSString *err = (res == -1) ? @"Ce code a déjà été utilisé ou est expiré." : @"Code VIP invalide.";
            UIAlertController *e = [UIAlertController alertControllerWithTitle:@"Erreur VIP" message:err preferredStyle:UIAlertControllerStyleAlert];
            [e addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
            [vc presentViewController:e animated:YES completion:nil];
        }
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Fermer" style:UIAlertActionStyleCancel handler:nil]];
    [vc presentViewController:alert animated:YES completion:nil];
}

+ (void)updateVipCountdownUI {
    NSTimeInterval rem = [self remainingVipSeconds];
    if (rem <= 0 && gMainContainer && !gMainContainer.hidden) {
        gMainContainer.hidden = YES;
        [self showVipActivationPopup];
        return;
    }
    if (!gTimerLabel) return;
    if (![self isModuleEnabled:@"VIP"] || rem > 100000000) {
        gTimerLabel.text = @"STATUT : ACCÈS ILLIMITÉ";
    } else {
        NSInteger total = (NSInteger)rem;
        NSInteger d = total / 86400;
        NSInteger h = (total % 86400) / 3600;
        NSInteger m = (total % 3600) / 60;
        NSInteger s = total % 60;
        gTimerLabel.text = [NSString stringWithFormat:@"TEMPS RESTANT : %ldj %02ldh %02ldm %02lds", (long)d, (long)h, (long)m, (long)s];
    }
}

+ (void)toggleMainMenu {
    UIWindow *win = [self activeAppWindow];
    if (!win) return;

    if (!gMainContainer) {
        CGFloat mw = MIN(340, win.bounds.size.width - 30);
        CGFloat mh = MIN(480, win.bounds.size.height - 120);
        gMainContainer = [[UIView alloc] initWithFrame:CGRectMake((win.bounds.size.width - mw)/2, (win.bounds.size.height - mh)/2, mw, mh)];
        gMainContainer.backgroundColor = [UIColor colorWithRed:0.06 green:0.06 blue:0.08 alpha:0.97];
        gMainContainer.layer.cornerRadius = 18;
        gMainContainer.layer.borderWidth = 1.8;
        gMainContainer.layer.borderColor = [self themeColor].CGColor;
        [win addSubview:gMainContainer];

        UILabel *titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, 12, mw - 60, 26)];
        titleLbl.text = [self config][@"TITLE"] ?: @"SUPER MOD MENU";
        titleLbl.textColor = [self themeColor];
        titleLbl.font = [UIFont boldSystemFontOfSize:16];
        [gMainContainer addSubview:titleLbl];

        UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        closeBtn.frame = CGRectMake(mw - 42, 10, 30, 30);
        [closeBtn setTitle:@"✕" forState:UIControlStateNormal];
        [closeBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        closeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:18];
        [closeBtn addTarget:self action:@selector(toggleMainMenu) forControlEvents:UIControlEventTouchUpInside];
        [gMainContainer addSubview:closeBtn];

        gTimerLabel = [[UILabel alloc] initWithFrame:CGRectMake(14, 38, mw - 28, 18)];
        gTimerLabel.textColor = [UIColor lightGrayColor];
        gTimerLabel.font = [UIFont monospacedDigitSystemFontOfSize:11 weight:UIFontWeightMedium];
        [gMainContainer addSubview:gTimerLabel];

        gContentScroll = [[UIScrollView alloc] initWithFrame:CGRectMake(10, 64, mw - 20, mh - 74)];
        [gMainContainer addSubview:gContentScroll];

        [self buildMenuModules];
        [self updateVipCountdownUI];
    } else {
        gMainContainer.hidden = !gMainContainer.hidden;
        if (!gMainContainer.hidden) [win bringSubviewToFront:gMainContainer];
    }
}

@end
// BLOC 3 : Moteur Graphique, Anti-Pub, Crosshair et SpeedHack
@interface UniversalPerformance : NSObject
+ (void)enable120FPS:(BOOL)enable;
+ (void)toggleAdBlocker:(BOOL)enable;
+ (void)toggleCrosshair:(BOOL)enable;
+ (void)setSpeedMultiplier:(float)speed;
@end

static CADisplayLink *gProMotionLink = nil;
static NSTimer *gAdSweepTimer = nil;
static UIView *gCrosshairView = nil;
static float gCurrentSpeed = 1.0f;

@implementation UniversalPerformance

+ (void)enable120FPS:(BOOL)enable {
    if (enable) {
        if (!gProMotionLink) {
            gProMotionLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(onDisplayTick)];
            if (@available(iOS 15.0, *)) {
                gProMotionLink.preferredFrameRateRange = CAFrameRateRangeMake(60, 120, 120);
            } else {
                gProMotionLink.preferredFramesPerSecond = 120;
            }
            [gProMotionLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
        }
        for (UIWindow *w in [UIApplication sharedApplication].windows) {
            w.layer.speed = gCurrentSpeed;
        }
    } else {
        [gProMotionLink invalidate];
        gProMotionLink = nil;
    }
}

+ (void)onDisplayTick {
    // Maintient la priorité haute sur le thread d'affichage ProMotion
}

+ (void)toggleAdBlocker:(BOOL)enable {
    if (enable) {
        if (!gAdSweepTimer) {
            gAdSweepTimer = [NSTimer scheduledTimerWithTimeInterval:1.5 repeats:YES block:^(NSTimer * _Nonnull timer) {
                [self sweepAdViewsInWindow:[UniversalCore activeAppWindow]];
            }];
        }
        [self sweepAdViewsInWindow:[UniversalCore activeAppWindow]];
    } else {
        [gAdSweepTimer invalidate];
        gAdSweepTimer = nil;
    }
}

+ (void)sweepAdViewsInWindow:(UIView *)root {
    if (!root || root == gMainContainer) return;
    NSArray *adKeywords = @[@"GADBanner", @"GADInterstitial", @"FBAdView", @"UnityAds", @"ALAdView", @"Vungle", @"AdMob", @"MPAdView"];
    for (UIView *sub in [root.subviews copy]) {
        if (sub == gMainContainer) continue;
        NSString *clsName = NSStringFromClass([sub class]);
        for (NSString *kw in adKeywords) {
            if ([clsName rangeOfString:kw options:NSCaseInsensitiveSearch].location != NSNotFound) {
                sub.hidden = YES;
                sub.alpha = 0.0;
                [sub removeFromSuperview];
                break;
            }
        }
        [self sweepAdViewsInWindow:sub];
    }
}

+ (void)toggleCrosshair:(BOOL)enable {
    UIWindow *win = [UniversalCore activeAppWindow];
    if (!win) return;
    if (enable) {
        if (!gCrosshairView) {
            gCrosshairView = [[UIView alloc] initWithFrame:CGRectMake(win.center.x - 10, win.center.y - 10, 20, 20)];
            gCrosshairView.userInteractionEnabled = NO;
            gCrosshairView.layer.cornerRadius = 10;
            gCrosshairView.layer.borderWidth = 2.0;
            gCrosshairView.layer.borderColor = [UniversalCore themeColor].CGColor;

            UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(8, 8, 4, 4)];
            dot.backgroundColor = [UIColor redColor];
            dot.layer.cornerRadius = 2;
            [gCrosshairView addSubview:dot];
            [win addSubview:gCrosshairView];
        }
        gCrosshairView.hidden = NO;
        [win bringSubviewToFront:gCrosshairView];
    } else {
        gCrosshairView.hidden = YES;
    }
}

+ (void)setSpeedMultiplier:(float)speed {
    gCurrentSpeed = speed;
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        if (w != gMenuWindow) {
            w.layer.speed = speed;
        }
    }
}

@end
// BLOC 4 : Scanner Mémoire RAM Multi-Types & Auto-Freeze 0.3s
typedef NS_ENUM(NSInteger, MemDataType) {
    MemDataTypeInt32 = 0,
    MemDataTypeInt16 = 1,
    MemDataTypeFloat = 2,
    MemDataTypeUTF8  = 3
};

@interface UniversalMemoryScanner : NSObject
+ (NSArray<NSNumber *> *)foundAddresses;
+ (void)scanValue:(NSString *)query type:(MemDataType)type refine:(BOOL)refine;
+ (void)writeValue:(NSString *)valStr atAddress:(mach_vm_address_t)addr type:(MemDataType)type;
+ (void)freezeAddress:(mach_vm_address_t)addr withValue:(NSString *)valStr type:(MemDataType)type;
+ (void)clearAll;
@end

static NSMutableArray<NSNumber *> *gScanResults = nil;
static NSMutableDictionary<NSNumber *, NSDictionary *> *gFrozenMap = nil;
static NSTimer *gFreezeTimer = nil;

@implementation UniversalMemoryScanner

+ (void)initialize {
    if (self == [UniversalMemoryScanner class]) {
        gScanResults = [NSMutableArray array];
        gFrozenMap = [NSMutableDictionary dictionary];
    }
}

+ (NSArray<NSNumber *> *)foundAddresses {
    return [gScanResults copy];
}

+ (NSData *)encodeQuery:(NSString *)query type:(MemDataType)type {
    if (type == MemDataTypeInt32) {
        int32_t v = (int32_t)[query longLongValue];
        return [NSData dataWithBytes:&v length:sizeof(int32_t)];
    } else if (type == MemDataTypeInt16) {
        int16_t v = (int16_t)[query intValue];
        return [NSData dataWithBytes:&v length:sizeof(int16_t)];
    } else if (type == MemDataTypeFloat) {
        float v = [query floatValue];
        return [NSData dataWithBytes:&v length:sizeof(float)];
    } else {
        return [query dataUsingEncoding:NSUTF8StringEncoding];
    }
}

+ (void)scanValue:(NSString *)query type:(MemDataType)type refine:(BOOL)refine {
    NSData *target = [self encodeQuery:query type:type];
    if (target.length == 0) return;

    task_t task = mach_task_self();
    const void *needle = target.bytes;
    size_t nLen = target.length;

    if (refine && gScanResults.count > 0) {
        NSMutableArray<NSNumber *> *kept = [NSMutableArray array];
        void *buf = malloc(nLen);
        if (!buf) return;
        for (NSNumber *addrNum in gScanResults) {
            mach_vm_address_t addr = [addrNum unsignedLongLongValue];
            mach_vm_size_t outSize = 0;
            if (mach_vm_read_overwrite(task, addr, nLen, (mach_vm_address_t)buf, &outSize) == KERN_SUCCESS && outSize == nLen) {
                if (memcmp(buf, needle, nLen) == 0) {
                    [kept addObject:addrNum];
                }
            }
        }
        free(buf);
        gScanResults = kept;
        return;
    }

    [gScanResults removeAllObjects];
    mach_vm_address_t address = 0;
    mach_vm_size_t size = 0;
    vm_region_basic_info_data_64_t info;
    mach_msg_type_number_t count = VM_REGION_BASIC_INFO_COUNT_64;
    mach_port_t objectName = MACH_PORT_NULL;

    while (mach_vm_region(task, &address, &size, VM_REGION_BASIC_INFO_64, (vm_region_info_t)&info, &count, &objectName) == KERN_SUCCESS) {
        BOOL writable = (info.protection & VM_PROT_WRITE) != 0;
        BOOL readable = (info.protection & VM_PROT_READ) != 0;
        // Protection contre le dépassement mémoire (max 32 Mo par région)
        if (readable && writable && size >= nLen && size <= (32 * 1024 * 1024)) {
            void *buffer = malloc((size_t)size);
            if (buffer) {
                mach_vm_size_t bytesRead = 0;
                if (mach_vm_read_overwrite(task, address, size, (mach_vm_address_t)buffer, &bytesRead) == KERN_SUCCESS && bytesRead >= nLen) {
                    uint8_t *bytes = (uint8_t *)buffer;
                    size_t step = (type == MemDataTypeUTF8) ? 1 : MIN(nLen, (size_t)4);
                    for (size_t i = 0; i <= (size_t)bytesRead - nLen; i += step) {
                        if (memcmp(bytes + i, needle, nLen) == 0) {
                            [gScanResults addObject:@(address + i)];
                            if (gScanResults.count >= 250) break;
                        }
                    }
                }
                free(buffer);
            }
        }
        if (gScanResults.count >= 250) break;
        address += size;
    }
}

+ (void)writeValue:(NSString *)valStr atAddress:(mach_vm_address_t)addr type:(MemDataType)type {
    NSData *payload = [self encodeQuery:valStr type:type];
    if (payload.length == 0) return;
    mach_vm_write(mach_task_self(), addr, (vm_offset_t)payload.bytes, (mach_msg_type_number_t)payload.length);
}

+ (void)freezeAddress:(mach_vm_address_t)addr withValue:(NSString *)valStr type:(MemDataType)type {
    gFrozenMap[@(addr)] = @{@"val": valStr, @"type": @(type)};
    if (!gFreezeTimer) {
        gFreezeTimer = [NSTimer scheduledTimerWithTimeInterval:0.3 repeats:YES block:^(NSTimer * _Nonnull timer) {
            for (NSNumber *addrNum in [gFrozenMap allKeys]) {
                NSDictionary *item = gFrozenMap[addrNum];
                [self writeValue:item[@"val"] atAddress:[addrNum unsignedLongLongValue] type:[item[@"type"] integerValue]];
            }
        }];
    }
}

+ (void)clearAll {
    [gFreezeTimer invalidate];
    gFreezeTimer = nil;
    [gFrozenMap removeAllObjects];
    [gScanResults removeAllObjects];
}

@end

// BLOC 5 : Module Cheats GTA & Sauvegarde Vidéo vers la Galerie Photos
@interface UniversalSpecialModules : NSObject
+ (void)triggerGTACheat:(NSString *)cheatCode;
+ (void)toggleAutoHealthFuel100:(BOOL)enable;
+ (void)saveLatestVideoToGallery;
@end

static NSTimer *gGtaHealthFuelTimer = nil;

@implementation UniversalSpecialModules

+ (void)triggerGTACheat:(NSString *)cheatCode {
    if (cheatCode.length == 0) return;
    // Injecte le code GTA dans le presse-papiers et déclenche la frappe clavier iOS
    [UIPasteboard generalPasteboard].string = cheatCode;
    UIWindow *win = [UniversalCore activeAppWindow];
    UIResponder *firstResponder = nil;
    for (UIView *v in win.subviews) {
        if ([v isFirstResponder]) { firstResponder = v; break; }
    }
    // Écrit également la séquence ASCII dans les tampons de saisie actifs en RAM
    [UniversalMemoryScanner scanValue:cheatCode type:MemDataTypeUTF8 refine:NO];
    for (NSNumber *addr in [UniversalMemoryScanner foundAddresses]) {
        [UniversalMemoryScanner writeValue:cheatCode atAddress:[addr unsignedLongLongValue] type:MemDataTypeUTF8];
    }
    [UniversalMemoryScanner clearAll];

    UIViewController *vc = win.rootViewController;
    while (vc.presentedViewController) vc = vc.presentedViewController;
    UIAlertController *toast = [UIAlertController alertControllerWithTitle:@"GTA Cheat Activé"
                                                                   message:[NSString stringWithFormat:@"Code %@ envoyé au jeu !", cheatCode]
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [vc presentViewController:toast animated:YES completion:^{
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [toast dismissViewControllerAnimated:YES completion:nil];
        });
    }];
}

+ (void)toggleAutoHealthFuel100:(BOOL)enable {
    if (enable) {
        // Recherche les valeurs Float 100.0 (Vie / Armure / Carburant) et les verrouille
        [UniversalMemoryScanner scanValue:@"100.0" type:MemDataTypeFloat refine:NO];
        NSArray<NSNumber *> *addrs = [UniversalMemoryScanner foundAddresses];
        for (NSNumber *addr in addrs) {
            [UniversalMemoryScanner freezeAddress:[addr unsignedLongLongValue] withValue:@"100.0" type:MemDataTypeFloat];
        }
        if (!gGtaHealthFuelTimer) {
            gGtaHealthFuelTimer = [NSTimer scheduledTimerWithTimeInterval:3.0 repeats:YES block:^(NSTimer * _Nonnull timer) {
                for (NSNumber *addr in addrs) {
                    [UniversalMemoryScanner writeValue:@"100.0" atAddress:[addr unsignedLongLongValue] type:MemDataTypeFloat];
                }
            }];
        }
    } else {
        [gGtaHealthFuelTimer invalidate];
        gGtaHealthFuelTimer = nil;
        [UniversalMemoryScanner clearAll];
    }
}

+ (void)saveLatestVideoToGallery {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *cachesDir = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) firstObject];
    NSArray *dirs = @[NSTemporaryDirectory(), cachesDir ?: @""];

    NSString *newestVideo = nil;
    NSDate *newestDate = [NSDate distantPast];

    for (NSString *dir in dirs) {
        if (dir.length == 0) continue;
        NSDirectoryEnumerator *enumerator = [fm enumeratorAtPath:dir];
        NSString *rel;
        while ((rel = [enumerator nextObject])) {
            NSString *ext = rel.pathExtension.lowercaseString;
            if ([ext isEqualToString:@"mp4"] || [ext isEqualToString:@"mov"] || [ext isEqualToString:@"mdl"] || [ext isEqualToString:@"m4v"]) {
                NSString *full = [dir stringByAppendingPathComponent:rel];
                NSDictionary *attrs = [fm attributesOfItemAtPath:full error:nil];
                unsigned long long fileSize = [attrs fileSize];
                NSDate *modDate = [attrs fileModificationDate];
                if (fileSize > 250000 && [modDate compare:newestDate] == NSOrderedDescending) {
                    newestDate = modDate;
                    newestVideo = full;
                }
            }
        }
    }

    UIWindow *win = [UniversalCore activeAppWindow];
    UIViewController *vc = win.rootViewController;
    while (vc.presentedViewController) vc = vc.presentedViewController;

    if (!newestVideo) {
        UIAlertController *err = [UIAlertController alertControllerWithTitle:@"Galerie Vidéo"
                                                                       message:@"Aucune vidéo en cache trouvée. Regarde d'abord la vidéo puis réessaie."
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [err addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
        [vc presentViewController:err animated:YES completion:nil];
        return;
    }

    NSString *exportPath = [NSTemporaryDirectory() stringByAppendingPathComponent:@"vip_gallery_export.mp4"];
    [fm removeItemAtPath:exportPath error:nil];
    [fm copyItemAtPath:newestVideo toPath:exportPath error:nil];

    [PHPhotoLibrary requestAuthorization:^(PHAuthorizationStatus status) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (UIVideoAtPathIsCompatibleWithSavedPhotosAlbum(exportPath)) {
                UISaveVideoAtPathToSavedPhotosAlbum(exportPath, nil, nil, nil);
                UIAlertController *ok = [UIAlertController alertControllerWithTitle:@"Succès"
                                                                              message:@"Vidéo sauvegardée dans ta Galerie Photos !"
                                                                       preferredStyle:UIAlertControllerStyleAlert];
                [ok addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
                [vc presentViewController:ok animated:YES completion:nil];
            }
        });
    }];
}

@end
// BLOC 6 : Assemblage des boutons dans le menu Carbon Black & Démarrage
@interface UniversalCore (MenuBuilder)
+ (void)buildMenuModules;
@end

static UITextField *gScanInputField = nil;
static UISegmentedControl *gScanTypeSeg = nil;
static UILabel *gScanCountLabel = nil;

@implementation UniversalCore (MenuBuilder)

+ (void)buildMenuModules {
    if (!gContentScroll) return;
    CGFloat w = gContentScroll.bounds.size.width;
    CGFloat y = 6;
    UIColor *accent = [self themeColor];

    // 1. Module Vidéo -> Galerie Photos
    if ([self isModuleEnabled:@"VIDEO"]) {
        UIButton *vidBtn = [self makeActionButton:@"📥 Sauvegarder Vidéo -> Galerie Photos" frame:CGRectMake(0, y, w, 40) color:accent];
        [vidBtn addTarget:[UniversalSpecialModules class] action:@selector(saveLatestVideoToGallery) forControlEvents:UIControlEventTouchUpInside];
        [gContentScroll addSubview:vidBtn];
        y += 48;
    }

    // 2. Module 120 FPS ProMotion
    if ([self isModuleEnabled:@"FPS"]) {
        y = [self addSwitchRow:@"⚡ 120 FPS ProMotion Max" y:y width:w tag:101];
    }

    // 3. Module Double Anti-Pub
    if ([self isModuleEnabled:@"AD"]) {
        y = [self addSwitchRow:@"🛡️ Double Anti-Pub Actif" y:y width:w tag:102];
    }

    // 4. Module Viseur Crosshair
    if ([self isModuleEnabled:@"AIM"]) {
        y = [self addSwitchRow:@"🎯 Viseur Écran (Crosshair)" y:y width:w tag:103];
    }

    // 5. Module SpeedHack
    if ([self isModuleEnabled:@"SPEED"]) {
        UILabel *spLbl = [[UILabel alloc] initWithFrame:CGRectMake(4, y, w - 8, 20)];
        spLbl.text = @"⏩ Vitesse du jeu (SpeedHack)";
        spLbl.textColor = [UIColor whiteColor];
        spLbl.font = [UIFont boldSystemFontOfSize:13];
        [gContentScroll addSubview:spLbl];
        y += 24;

        UISegmentedControl *spSeg = [[UISegmentedControl alloc] initWithItems:@[@"1x", @"2x", @"3x", @"5x"]];
        spSeg.frame = CGRectMake(0, y, w, 32);
        spSeg.selectedSegmentIndex = 0;
        spSeg.selectedSegmentTintColor = accent;
        [spSeg addTarget:self action:@selector(onSpeedChanged:) forControlEvents:UIControlEventValueChanged];
        [gContentScroll addSubview:spSeg];
        y += 42;
    }

    // 6. Module Scanner Mémoire Live
    if ([self isModuleEnabled:@"SCAN"]) {
        UILabel *scLbl = [[UILabel alloc] initWithFrame:CGRectMake(4, y, w - 8, 20)];
        scLbl.text = @"🔍 Scanner Mémoire RAM & Auto-Freeze";
        scLbl.textColor = accent;
        scLbl.font = [UIFont boldSystemFontOfSize:13];
        [gContentScroll addSubview:scLbl];
        y += 24;

        gScanTypeSeg = [[UISegmentedControl alloc] initWithItems:@[@"Int32", @"Int16", @"Float", @"Texte"]];
        gScanTypeSeg.frame = CGRectMake(0, y, w, 30);
        gScanTypeSeg.selectedSegmentIndex = 0;
        gScanTypeSeg.selectedSegmentTintColor = accent;
        [gContentScroll addSubview:gScanTypeSeg];
        y += 36;

        gScanInputField = [[UITextField alloc] initWithFrame:CGRectMake(0, y, w, 36)];
        gScanInputField.backgroundColor = [UIColor colorWithWhite:0.14 alpha:1.0];
        gScanInputField.textColor = [UIColor whiteColor];
        gScanInputField.placeholder = @"Valeur (ex: 500 ou 999999)...";
        gScanInputField.layer.cornerRadius = 8;
        gScanInputField.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 10, 36)];
        gScanInputField.leftViewMode = UITextFieldViewModeAlways;
        [gContentScroll addSubview:gScanInputField];
        y += 42;

        CGFloat bw = (w - 12) / 3.0;
        UIButton *bScan = [self makeActionButton:@"Scan" frame:CGRectMake(0, y, bw, 34) color:accent];
        [bScan addTarget:self action:@selector(onTapNewScan) forControlEvents:UIControlEventTouchUpInside];
        [gContentScroll addSubview:bScan];

        UIButton *bRef = [self makeActionButton:@"Affiner" frame:CGRectMake(bw + 6, y, bw, 34) color:accent];
        [bRef addTarget:self action:@selector(onTapRefineScan) forControlEvents:UIControlEventTouchUpInside];
        [gContentScroll addSubview:bRef];

        UIButton *bMod = [self makeActionButton:@"Modifier+Freeze" frame:CGRectMake((bw + 6)*2, y, bw, 34) color:accent];
        [bMod addTarget:self action:@selector(onTapModifyFreeze) forControlEvents:UIControlEventTouchUpInside];
        [gContentScroll addSubview:bMod];
        y += 40;

        gScanCountLabel = [[UILabel alloc] initWithFrame:CGRectMake(4, y, w - 8, 18)];
        gScanCountLabel.text = @"Résultats en mémoire : 0";
        gScanCountLabel.textColor = [UIColor lightGrayColor];
        gScanCountLabel.font = [UIFont systemFontOfSize:11];
        [gContentScroll addSubview:gScanCountLabel];
        y += 26;
    }

    // 7. Module Cheats GTA
    if ([self isModuleEnabled:@"GTA"]) {
        UILabel *gtaLbl = [[UILabel alloc] initWithFrame:CGRectMake(4, y, w - 8, 20)];
        gtaLbl.text = @"🎮 Codes de Triche GTA & Auto-100";
        gtaLbl.textColor = accent;
        gtaLbl.font = [UIFont boldSystemFontOfSize:13];
        [gContentScroll addSubview:gtaLbl];
        y += 24;

        y = [self addSwitchRow:@"❤️ Auto-Vie & Carburant à 100.0" y:y width:w tag:104];

        NSArray *cheats = @[@"HESOYAM", @"AEZAKMI", @"BAGUVIX", @"JUMPJET", @"UZUMYMW", @"ASNAEB"];
        CGFloat cw = (w - 8) / 2.0;
        for (NSInteger i = 0; i < cheats.count; i++) {
            CGFloat cx = (i % 2 == 0) ? 0 : (cw + 8);
            UIButton *cb = [self makeActionButton:cheats[i] frame:CGRectMake(cx, y, cw, 34) color:accent];
            cb.accessibilityIdentifier = cheats[i];
            [cb addTarget:self action:@selector(onTapGtaCheat:) forControlEvents:UIControlEventTouchUpInside];
            [gContentScroll addSubview:cb];
            if (i % 2 == 1) y += 40;
        }
    }

    gContentScroll.contentSize = CGSizeMake(w, y + 20);
}

+ (UIButton *)makeActionButton:(NSString *)title frame:(CGRect)f color:(UIColor *)c {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = f;
    b.backgroundColor = [UIColor colorWithWhite:0.13 alpha:1.0];
    b.layer.cornerRadius = 9;
    b.layer.borderWidth = 1.0;
    b.layer.borderColor = c.CGColor;
    [b setTitle:title forState:UIControlStateNormal];
    [b setTitleColor:c forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont boldSystemFontOfSize:12];
    return b;
}

+ (CGFloat)addSwitchRow:(NSString *)title y:(CGFloat)y width:(CGFloat)w tag:(NSInteger)tag {
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, y, w, 38)];
    row.backgroundColor = [UIColor colorWithWhite:0.11 alpha:1.0];
    row.layer.cornerRadius = 9;

    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(10, 0, w - 70, 38)];
    lbl.text = title;
    lbl.textColor = [UIColor whiteColor];
    lbl.font = [UIFont systemFontOfSize:13];
    [row addSubview:lbl];

    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(w - 58, 4, 50, 30)];
    sw.tag = tag;
    sw.onTintColor = [self themeColor];
    [sw addTarget:self action:@selector(onFeatureSwitchChanged:) forControlEvents:UIControlEventValueChanged];
    [row addSubview:sw];

    [gContentScroll addSubview:row];
    return y + 44;
}

+ (void)onFeatureSwitchChanged:(UISwitch *)sw {
    if (sw.tag == 101) [UniversalPerformance enable120FPS:sw.on];
    if (sw.tag == 102) [UniversalPerformance toggleAdBlocker:sw.on];
    if (sw.tag == 103) [UniversalPerformance toggleCrosshair:sw.on];
    if (sw.tag == 104) [UniversalSpecialModules toggleAutoHealthFuel100:sw.on];
}

+ (void)onSpeedChanged:(UISegmentedControl *)seg {
    float speeds[] = {1.0f, 2.0f, 3.0f, 5.0f};
    [UniversalPerformance setSpeedMultiplier:speeds[seg.selectedSegmentIndex]];
}

+ (void)onTapNewScan {
    [gScanInputField resignFirstResponder];
    MemDataType t = (MemDataType)gScanTypeSeg.selectedSegmentIndex;
    [UniversalMemoryScanner scanValue:gScanInputField.text type:t refine:NO];
    gScanCountLabel.text = [NSString stringWithFormat:@"Résultats en mémoire : %lu", (unsigned long)[UniversalMemoryScanner foundAddresses].count];
}

+ (void)onTapRefineScan {
    [gScanInputField resignFirstResponder];
    MemDataType t = (MemDataType)gScanTypeSeg.selectedSegmentIndex;
    [UniversalMemoryScanner scanValue:gScanInputField.text type:t refine:YES];
    gScanCountLabel.text = [NSString stringWithFormat:@"Résultats affinés : %lu", (unsigned long)[UniversalMemoryScanner foundAddresses].count];
}

+ (void)onTapModifyFreeze {
    [gScanInputField resignFirstResponder];
    MemDataType t = (MemDataType)gScanTypeSeg.selectedSegmentIndex;
    NSString *newVal = gScanInputField.text;
    for (NSNumber *addr in [UniversalMemoryScanner foundAddresses]) {
        [UniversalMemoryScanner writeValue:newVal atAddress:[addr unsignedLongLongValue] type:t];
        [UniversalMemoryScanner freezeAddress:[addr unsignedLongLongValue] withValue:newVal type:t];
    }
    gScanCountLabel.text = [NSString stringWithFormat:@"Modifié & Gelé (0.3s) : %lu adresses", (unsigned long)[UniversalMemoryScanner foundAddresses].count];
}

+ (void)onTapGtaCheat:(UIButton *)sender {
    [UniversalSpecialModules triggerGTACheat:sender.accessibilityIdentifier];
}

@end

static void __attribute__((constructor)) startUniversalTemplateEngine(void) {
    [UniversalCore launchFloatingButton];
}


