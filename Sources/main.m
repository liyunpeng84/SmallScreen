#import <Cocoa/Cocoa.h>
#import <ServiceManagement/ServiceManagement.h>
#import "VirtualDisplay.h"

// One virtual monitor, with unscaled desktop pixels for remote streaming.
typedef struct { unsigned w, h; } PixelSize;
static PixelSize sizes[] = {
    {1152,720}, {1280,800}, {1440,900}, {1600,1000}, {1920,1200},
    {1280,720}, {1600,900}, {1920,1080}, {0,0}
};
static const NSInteger count = sizeof(sizes)/sizeof(sizes[0])-1; // Last slot is custom.

static NSString *tr(NSString *zh, NSString *en) {
    return [NSLocale.preferredLanguages.firstObject hasPrefix:@"zh"] ? zh : en;
}

static BOOL matches(CGDisplayModeRef m, PixelSize s) {
    return m && CGDisplayModeGetWidth(m)==s.w && CGDisplayModeGetHeight(m)==s.h
        && CGDisplayModeGetPixelWidth(m)==s.w && CGDisplayModeGetPixelHeight(m)==s.h;
}

static BOOL valid(PixelSize s) {
    return s.w >= 640 && s.h >= 480 && s.w <= 4096 && s.h <= 4096 && s.w*s.h <= 4096*2160;
}

@interface Controller : NSObject <NSApplicationDelegate, NSMenuDelegate>
@property(strong) NSStatusItem *item;
@property(strong) CGVirtualDisplay *screen;
@property NSInteger generation;
@property BOOL preview;
@property BOOL removing;
@property PixelSize previous;
@property NSInteger previousIndex;
@end

@implementation Controller
- (void)applicationDidFinishLaunching:(NSNotification *)note {
    self.item = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
    self.item.button.image = [NSImage imageWithSystemSymbolName:@"display" accessibilityDescription:@"SmallScreen"];
    self.item.button.toolTip = @"SmallScreen";
    self.item.menu = [NSMenu new];
    self.item.menu.delegate = self;
    [NSUserDefaults.standardUserDefaults registerDefaults:@{@"preset":@1}];
    NSInteger i = [NSUserDefaults.standardUserDefaults integerForKey:@"preset"];
    NSUserDefaults *prefs = NSUserDefaults.standardUserDefaults;
    sizes[count] = (PixelSize){[prefs integerForKey:@"width"],[prefs integerForKey:@"height"]};
    if (!valid(sizes[count])) sizes[count] = (PixelSize){0,0};
    if (i < 0 || i > count || !valid(sizes[i])) i = 1;
    [self selectIndex:i];
}

- (BOOL)connect {
    CGVirtualDisplayDescriptor *d = [CGVirtualDisplayDescriptor new];
    d.name = @"SmallScreen";
    d.vendorID = 0x534D;
    d.productID = 0x1610;
    d.serialNum = 1;
    d.maxPixelsWide = 4096;
    d.maxPixelsHigh = 4096;
    d.sizeInMillimeters = CGSizeMake(480,300);
    d.queue = dispatch_get_main_queue();
    d.redPrimary = CGPointMake(.64,.33);
    d.greenPrimary = CGPointMake(.30,.60);
    d.bluePrimary = CGPointMake(.15,.06);
    d.whitePoint = CGPointMake(.3127,.3290);
    self.screen = [[CGVirtualDisplay alloc] initWithDescriptor:d];
    return [self updateModes];
}

- (BOOL)updateModes {
    NSMutableArray *modes = [NSMutableArray array];
    for (NSInteger i=0; i<=count; i++) {
        if (!valid(sizes[i])) continue;
        id mode = [[CGVirtualDisplayMode alloc] initWithWidth:sizes[i].w height:sizes[i].h refreshRate:60];
        if (!mode) return NO;
        [modes addObject:mode];
    }
    CGVirtualDisplaySettings *settings = [CGVirtualDisplaySettings new];
    settings.hiDPI = 0;
    settings.modes = modes;
    return [self.screen applySettings:settings];
}

- (void)warn:(NSString *)message {
    NSAlert *alert = [NSAlert new];
    alert.messageText = @"SmallScreen";
    alert.informativeText = message;
    [NSApp activateIgnoringOtherApps:YES];
    [alert runModal];
}

- (void)selectIndex:(NSInteger)i {
    NSInteger token = ++self.generation;
    if (!self.screen || !CGDisplayIsOnline(self.screen.displayID)) {
        self.screen = nil;
        if (![self connect]) {
            self.removing = NO;
            self.preview = NO;
            [self warn:tr(@"无法创建虚拟显示器。", @"Could not create the virtual display.")];
            return;
        }
    }
    [self apply:i token:token attempts:16];
}

// WindowServer publishes modes asynchronously. A later selection cancels old retries.
- (void)apply:(NSInteger)i token:(NSInteger)token attempts:(int)left {
    if (token != self.generation) return;
    CGDirectDisplayID did = self.screen.displayID;
    CGDisplayModeRef current = CGDisplayCopyDisplayMode(did);
    BOOL ready = matches(current,sizes[i]) && CGDisplayIsActive(did);
    if (current) CGDisplayModeRelease(current);
    if (ready) {
        if (self.removing) {
            self.removing = NO;
            sizes[count] = (PixelSize){0,0};
            [NSUserDefaults.standardUserDefaults removeObjectForKey:@"width"];
            [NSUserDefaults.standardUserDefaults removeObjectForKey:@"height"];
        }
        if (self.preview) {
            if (![self confirmSize]) { [self restore]; return; }
            self.preview = NO;
            [NSUserDefaults.standardUserDefaults setInteger:sizes[i].w forKey:@"width"];
            [NSUserDefaults.standardUserDefaults setInteger:sizes[i].h forKey:@"height"];
        }
        [NSUserDefaults.standardUserDefaults setInteger:i forKey:@"preset"];
        return;
    }
    if (!left) {
        self.removing = NO;
        if (self.preview) [self restore];
        [self warn:tr(@"系统未切换到此尺寸，请选择其他分辨率。", @"Mode unavailable. Choose another resolution.")];
        return;
    }
    NSArray *modes = CFBridgingRelease(CGDisplayCopyAllDisplayModes(did,NULL));
    for (id mode in modes) {
        CGDisplayModeRef m = (__bridge CGDisplayModeRef)mode;
        if (matches(m,sizes[i]) && CGDisplaySetDisplayMode(did,m,NULL)==kCGErrorSuccess) break;
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,250*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
        [self apply:i token:token attempts:left-1];
    });
}

- (void)menuNeedsUpdate:(NSMenu *)menu {
    [menu removeAllItems];
    if (self.preview || self.removing) return;
    CGDisplayModeRef current = self.screen ? CGDisplayCopyDisplayMode(self.screen.displayID) : NULL;
    for (NSInteger i=0; i<count; i++) {
        if (i==0 || i==5) {
            if (i) [menu addItem:NSMenuItem.separatorItem];
            [menu addItemWithTitle:i==0 ? @"SmallScreen   ·   16:10" : @"16:9" action:NULL keyEquivalent:@""];
        }
        NSString *title = [NSString stringWithFormat:@"%u × %u",sizes[i].w,sizes[i].h];
        NSMenuItem *option = [menu addItemWithTitle:title action:@selector(choose:) keyEquivalent:@""];
        option.target = self;
        option.tag = i;
        option.state = matches(current,sizes[i]) ? NSControlStateValueOn : NSControlStateValueOff;
    }
    [menu addItem:NSMenuItem.separatorItem];
    if (valid(sizes[count])) {
        PixelSize s = sizes[count];
        NSMenuItem *saved = [menu addItemWithTitle:[NSString stringWithFormat:@"%u × %u",s.w,s.h] action:@selector(choose:) keyEquivalent:@""];
        saved.tag = count;
        saved.target = self;
        saved.state = matches(current,s);
    }
    [menu addItemWithTitle:tr(@"自定义…",@"Custom…") action:@selector(custom:) keyEquivalent:@""].target = self;
    if (valid(sizes[count])) {
        [menu addItemWithTitle:tr(@"删除自定义分辨率",@"Remove Custom Size") action:@selector(removeCustom:) keyEquivalent:@""].target = self;
    }
    if (current) CGDisplayModeRelease(current);
    [menu addItem:NSMenuItem.separatorItem];
    NSMenuItem *login = [menu addItemWithTitle:tr(@"登录时启动",@"Launch at Login") action:@selector(toggleLogin:) keyEquivalent:@""];
    login.target = self;
    login.state = SMAppService.mainAppService.status == SMAppServiceStatusEnabled;
    [menu addItemWithTitle:tr(@"退出并恢复原屏幕",@"Quit & Restore Display") action:@selector(terminate:) keyEquivalent:@"q"].target = NSApp;
}

- (void)removeCustom:(id)sender {
    if (self.preview || self.removing || !valid(sizes[count])) return;
    NSInteger selected = [NSUserDefaults.standardUserDefaults integerForKey:@"preset"];
    // Only forget the saved size after a preset is confirmed active.
    self.removing = YES;
    [self selectIndex:selected >= 0 && selected < count ? selected : 1];
}

- (void)choose:(NSMenuItem *)sender {
    if (!self.preview) [self selectIndex:sender.tag];
}

- (BOOL)confirmSize {
    NSAlert *alert = [NSAlert new];
    alert.messageText = tr(@"保留这个分辨率？",@"Keep this resolution?");
    alert.informativeText = tr(@"15 秒内未确认将自动恢复。",@"Reverting in 15 seconds unless confirmed.");
    [alert addButtonWithTitle:tr(@"保留",@"Keep")];
    [alert addButtonWithTitle:tr(@"恢复",@"Revert")];
    NSTimer *timer = [NSTimer timerWithTimeInterval:15 repeats:NO block:^(NSTimer *t) { (void)t;
        [NSApp abortModal];
    }];
    [NSRunLoop.mainRunLoop addTimer:timer forMode:NSModalPanelRunLoopMode];
    [NSApp activateIgnoringOtherApps:YES];
    NSModalResponse response = [alert runModal];
    [timer invalidate];
    return response == NSAlertFirstButtonReturn;
}

- (void)restore {
    self.preview = NO;
    sizes[count] = self.previous;
    if (![self updateModes]) self.screen = nil;
    [self selectIndex:self.previousIndex];
}

- (void)custom:(id)sender {
    if (self.preview) return;
    NSAlert *alert = [NSAlert new];
    alert.messageText = tr(@"自定义分辨率",@"Custom resolution");
    alert.informativeText = tr(@"宽 × 高（像素） · 60 Hz",@"Width × height (pixels) · 60 Hz");
    NSInteger old = [NSUserDefaults.standardUserDefaults integerForKey:@"preset"];
    if (old < 0 || old > count || !valid(sizes[old])) old = 1;
    NSTextField *width = [NSTextField textFieldWithString:@(sizes[old].w).stringValue];
    NSTextField *height = [NSTextField textFieldWithString:@(sizes[old].h).stringValue];
    NSStackView *row = [NSStackView stackViewWithViews:@[width,[NSTextField labelWithString:@"×"],height]];
    row.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    row.distribution = NSStackViewDistributionFillEqually;
    row.frame = NSMakeRect(0,0,250,26);
    alert.accessoryView = row;
    [alert addButtonWithTitle:tr(@"试用",@"Try")];
    [alert addButtonWithTitle:tr(@"取消",@"Cancel")];
    alert.window.initialFirstResponder = width;
    [NSApp activateIgnoringOtherApps:YES];
    if ([alert runModal] != NSAlertFirstButtonReturn) return;
    NSPredicate *digits = [NSPredicate predicateWithFormat:@"SELF MATCHES %@",@"[0-9]{3,4}"];
    PixelSize requested = {width.intValue,height.intValue};
    if (![digits evaluateWithObject:width.stringValue] || ![digits evaluateWithObject:height.stringValue] || !valid(requested)) {
        [self warn:tr(@"宽 640–4096，高 480–4096，像素总数不超过 4096 × 2160。",@"Width 640–4096, height 480–4096, up to 4096 × 2160 pixels in total.")];
        return;
    }
    for (NSInteger i=0; i<=count; i++) {
        if (sizes[i].w==requested.w && sizes[i].h==requested.h) { [self selectIndex:i]; return; }
    }
    self.previousIndex = old;
    self.previous = sizes[count];
    self.preview = YES;
    sizes[count] = requested;
    if (![self updateModes]) {
        [self restore];
        [self warn:tr(@"系统不支持这个尺寸。",@"The system rejected this size.")];
        return;
    }
    [self selectIndex:count];
}

- (void)toggleLogin:(id)sender {
    SMAppService *service = SMAppService.mainAppService;
    NSError *error = nil;
    if (service.status == SMAppServiceStatusEnabled) [service unregisterAndReturnError:&error];
    else if (service.status != SMAppServiceStatusRequiresApproval) [service registerAndReturnError:&error];
    if (service.status == SMAppServiceStatusRequiresApproval) [SMAppService openSystemSettingsLoginItems];
    else if (error) [self warn:error.localizedDescription];
}
@end

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc == 2 && strcmp(argv[1], "--check") == 0) {
            if (!NSClassFromString(@"CGVirtualDisplay") || !NSClassFromString(@"CGVirtualDisplaySettings")) return 1;
            for (NSInteger i=0; i<count; i++) {
                if (!valid(sizes[i])) return 1;
                for (NSInteger j=0; j<i; j++)
                    if (sizes[i].w==sizes[j].w && sizes[i].h==sizes[j].h) return 1;
            }
            if (valid((PixelSize){4096,4096}) || !valid((PixelSize){1360,850})) return 1;
            puts("SmallScreen: OK");
            return 0;
        }
        NSApplication *app = NSApplication.sharedApplication;
        Controller *controller = [Controller new];
        app.delegate = controller;
        [app run];
    }
    return 0;
}
