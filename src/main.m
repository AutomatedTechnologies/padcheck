/* PadCheck — Xbox controller test bench for macOS.
   Detroit Automation Academy. Native Objective-C, AppKit +
   GameController frameworks, macOS 10.15+.
   Xbox is a trademark of Microsoft; this app is not affiliated
   with or endorsed by Microsoft. Compatibility is nominative. */
#import <Cocoa/Cocoa.h>
#import <GameController/GameController.h>
#import <objc/message.h>
#import <IOKit/hid/IOHIDManager.h>
#include "padcore.h"
#include <string.h>

static NSString *const kVersion = @"0.2.0";

@interface PadView : NSView
@property (nonatomic) PadState state;
@property (nonatomic, copy) NSString *headline;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *identity;
@property (nonatomic, copy) NSString *deviceLine;
@property (nonatomic, copy) NSString *rawLine;
@property (nonatomic, copy) NSString *statusLine;
@end

@implementation PadView
- (BOOL)isFlipped { return YES; }
- (void)drawRect:(NSRect)dirty {
    (void)dirty;
    NSRect b = self.bounds;
    [[NSColor colorWithCalibratedWhite:0.09 alpha:1.0] setFill];
    NSRectFill(b);
    PadState s = self.state;
    NSDictionary *titleAttrs = @{
        NSFontAttributeName: [NSFont boldSystemFontOfSize:20],
        NSForegroundColorAttributeName: NSColor.whiteColor};
    NSDictionary *bodyAttrs = @{
        NSFontAttributeName: [NSFont systemFontOfSize:13],
        NSForegroundColorAttributeName:
            [NSColor colorWithCalibratedWhite:0.85 alpha:1.0]};
    [self.headline drawAtPoint:NSMakePoint(24, 20) withAttributes:titleAttrs];
    [self.detail drawAtPoint:NSMakePoint(24, 52) withAttributes:bodyAttrs];
    NSDictionary *smallAttrs = @{
        NSFontAttributeName: [NSFont systemFontOfSize:11],
        NSForegroundColorAttributeName:
            [NSColor colorWithCalibratedWhite:0.65 alpha:1.0]};
    [self.identity drawAtPoint:NSMakePoint(24, 74)
                withAttributes:smallAttrs];
    [self.deviceLine drawAtPoint:NSMakePoint(24, 92)
                withAttributes:smallAttrs];

    /* Thumbsticks */
    [self drawStickAt:NSMakePoint(150, 210) x:s.lx y:s.ly
              pressed:(s.buttons & PAD_BTN_LS) label:@"L"];
    [self drawStickAt:NSMakePoint(330, 270) x:s.rx y:s.ry
              pressed:(s.buttons & PAD_BTN_RS) label:@"R"];
    /* D-pad */
    [self drawPadButton:NSMakeRect(228, 196, 34, 34)
                     on:(s.buttons & PAD_BTN_DPAD_UP) label:@"^"];
    [self drawPadButton:NSMakeRect(228, 264, 34, 34)
                     on:(s.buttons & PAD_BTN_DPAD_DOWN) label:@"v"];
    [self drawPadButton:NSMakeRect(194, 230, 34, 34)
                     on:(s.buttons & PAD_BTN_DPAD_LEFT) label:@"<"];
    [self drawPadButton:NSMakeRect(262, 230, 34, 34)
                     on:(s.buttons & PAD_BTN_DPAD_RIGHT) label:@">"];
    /* ABXY */
    [self drawFaceButton:NSMakePoint(520, 176) on:(s.buttons & PAD_BTN_Y)
                   label:@"Y" color:[NSColor systemYellowColor]];
    [self drawFaceButton:NSMakePoint(520, 248) on:(s.buttons & PAD_BTN_A)
                   label:@"A" color:[NSColor systemGreenColor]];
    [self drawFaceButton:NSMakePoint(484, 212) on:(s.buttons & PAD_BTN_X)
                   label:@"X" color:[NSColor systemBlueColor]];
    [self drawFaceButton:NSMakePoint(556, 212) on:(s.buttons & PAD_BTN_B)
                   label:@"B" color:[NSColor systemRedColor]];
    /* Bumpers + triggers */
    [self drawPadButton:NSMakeRect(84, 118, 132, 30)
                     on:(s.buttons & PAD_BTN_LB) label:@"LB"];
    [self drawPadButton:NSMakeRect(464, 118, 132, 30)
                     on:(s.buttons & PAD_BTN_RB) label:@"RB"];
    [self drawTrigger:NSMakeRect(84, 96, 132, 14) value:s.lt label:@"LT"];
    [self drawTrigger:NSMakeRect(464, 96, 132, 14) value:s.rt label:@"RT"];
    /* Menu / View */
    [self drawPadButton:NSMakeRect(292, 150, 44, 26)
                     on:(s.buttons & PAD_BTN_VIEW) label:@"View"];
    [self drawPadButton:NSMakeRect(344, 150, 44, 26)
                     on:(s.buttons & PAD_BTN_MENU) label:@"Menu"];

    [self drawPadButton:NSMakeRect(318, 184, 44, 26)
                     on:(s.buttons & PAD_BTN_SHARE) label:@"Share"];
    [self drawPadButton:NSMakeRect(318, 118, 44, 26)
                     on:(s.buttons & PAD_BTN_GUIDE) label:@"Xbox"];
    char buf[256];
    pad_format_summary(&s, buf, sizeof buf);
    NSString *summary = [NSString stringWithUTF8String:buf];
    [summary drawAtPoint:NSMakePoint(24, NSHeight(b) - 96)
          withAttributes:bodyAttrs];
    [self.rawLine drawAtPoint:NSMakePoint(24, NSHeight(b) - 76)
          withAttributes:smallAttrs];
    [self.statusLine drawAtPoint:NSMakePoint(24, NSHeight(b) - 58)
          withAttributes:smallAttrs];
    [@"Firmware update / button remapping / profiles: Xbox Accessories app only (official) - not on macOS."
        drawAtPoint:NSMakePoint(24, NSHeight(b) - 40)
          withAttributes:smallAttrs];
}
- (void)drawStickAt:(NSPoint)c x:(float)x y:(float)y
            pressed:(BOOL)pressed label:(NSString *)label {
    NSRect ring = NSMakeRect(c.x - 52, c.y - 52, 104, 104);
    [[NSColor colorWithCalibratedWhite:0.25 alpha:1.0] setStroke];
    NSBezierPath *p = [NSBezierPath bezierPathWithOvalInRect:ring];
    [p setLineWidth:2]; [p stroke];
    NSPoint knob = NSMakePoint(c.x + x * 36, c.y - y * 36);
    NSRect kr = NSMakeRect(knob.x - 24, knob.y - 24, 48, 48);
    [(pressed ? NSColor.systemTealColor
              : [NSColor colorWithCalibratedWhite:0.55 alpha:1.0]) setFill];
    [[NSBezierPath bezierPathWithOvalInRect:kr] fill];
    NSDictionary *a = @{NSFontAttributeName: [NSFont boldSystemFontOfSize:13],
                        NSForegroundColorAttributeName: NSColor.whiteColor};
    [label drawAtPoint:NSMakePoint(knob.x - 4, knob.y - 8) withAttributes:a];
}
- (void)drawPadButton:(NSRect)r on:(BOOL)on label:(NSString *)label {
    [(on ? NSColor.systemTealColor
         : [NSColor colorWithCalibratedWhite:0.22 alpha:1.0]) setFill];
    [[NSBezierPath bezierPathWithRoundedRect:r xRadius:7 yRadius:7] fill];
    NSDictionary *a = @{NSFontAttributeName: [NSFont systemFontOfSize:12],
                        NSForegroundColorAttributeName: NSColor.whiteColor};
    NSSize sz = [label sizeWithAttributes:a];
    [label drawAtPoint:NSMakePoint(NSMidX(r) - sz.width / 2,
                                   NSMidY(r) - sz.height / 2)
        withAttributes:a];
}
- (void)drawFaceButton:(NSPoint)c on:(BOOL)on label:(NSString *)label
                 color:(NSColor *)color {
    NSRect r = NSMakeRect(c.x - 19, c.y - 19, 38, 38);
    [(on ? color : [color colorWithAlphaComponent:0.25]) setFill];
    [[NSBezierPath bezierPathWithOvalInRect:r] fill];
    NSDictionary *a = @{NSFontAttributeName: [NSFont boldSystemFontOfSize:14],
                        NSForegroundColorAttributeName: NSColor.whiteColor};
    [label drawAtPoint:NSMakePoint(c.x - 5, c.y - 9) withAttributes:a];
}
- (void)drawTrigger:(NSRect)r value:(float)v label:(NSString *)label {
    [[NSColor colorWithCalibratedWhite:0.22 alpha:1.0] setFill];
    [[NSBezierPath bezierPathWithRoundedRect:r xRadius:4 yRadius:4] fill];
    NSRect fill = r; fill.size.width *= pad_clamp01(v);
    [NSColor.systemTealColor setFill];
    [[NSBezierPath bezierPathWithRoundedRect:fill xRadius:4 yRadius:4] fill];
    NSDictionary *a = @{NSFontAttributeName: [NSFont systemFontOfSize:11],
                        NSForegroundColorAttributeName: NSColor.whiteColor};
    [label drawAtPoint:NSMakePoint(NSMidX(r) - 8, NSMinY(r) - 16)
        withAttributes:a];
}
@end


/* HID identity fallback. On macOS 10.15 GameController can report an
   Xbox pad as vendorName "Unknown" with no useful productCategory;
   the HID vendor ID still identifies Microsoft hardware (0x045E).
   Enumerate gamepad/joystick HID devices, Microsoft first. */
typedef struct {
    int vendorID, productID;
    NSString *manufacturer, *product;
} HIDIdentity;

static HIDIdentity hidIdentity(void) {
    HIDIdentity out; out.vendorID = -1; out.productID = -1;
    out.manufacturer = nil; out.product = nil;
    IOHIDManagerRef mgr = IOHIDManagerCreate(kCFAllocatorDefault,
                                            kIOHIDOptionsTypeNone);
    if (!mgr) return out;
    NSMutableArray *matching = [NSMutableArray array];
    for (NSNumber *usage in @[@4, @5]) { /* joystick, gamepad */
        [matching addObject:@{
            @kIOHIDDeviceUsagePageKey: @1,
            @kIOHIDDeviceUsageKey: usage}];
    }
    IOHIDManagerSetDeviceMatchingMultiple(mgr,
        (__bridge CFArrayRef)matching);
    CFSetRef devices = IOHIDManagerCopyDevices(mgr);
    if (devices) {
        for (id devObj in (__bridge NSSet *)devices) {
            IOHIDDeviceRef dev = (__bridge IOHIDDeviceRef)devObj;
            NSNumber *vid = (__bridge NSNumber *)
                IOHIDDeviceGetProperty(dev, CFSTR(kIOHIDVendorIDKey));
            NSNumber *pid = (__bridge NSNumber *)
                IOHIDDeviceGetProperty(dev, CFSTR(kIOHIDProductIDKey));
            NSString *mfr = (__bridge NSString *)
                IOHIDDeviceGetProperty(dev, CFSTR(kIOHIDManufacturerKey));
            NSString *prod = (__bridge NSString *)
                IOHIDDeviceGetProperty(dev, CFSTR(kIOHIDProductKey));
            BOOL microsoft = vid && vid.intValue == 0x045E;
            if (out.vendorID < 0 || microsoft) {
                out.vendorID = vid ? vid.intValue : -1;
                out.productID = pid ? pid.intValue : -1;
                out.manufacturer = mfr;
                out.product = prod;
            }
            if (microsoft) break;
        }
        CFRelease(devices);
    }
    CFRelease(mgr);
    return out;
}

static PadIdentity identityFor(GCController *c, HIDIdentity hid) {
    PadIdentity id; memset(&id, 0, sizeof id);
    id.vendor = c.vendorName.UTF8String;
    id.product_category = c.productCategory.UTF8String;
    id.hid_manufacturer = hid.manufacturer.UTF8String;
    id.hid_product = hid.product.UTF8String;
    id.hid_vendor_id = hid.vendorID;
    id.hid_product_id = hid.productID;
    id.has_extended_gamepad = c.extendedGamepad != nil;
    return id;
}


/* --- HID direct engine (observed Xbox Bluetooth report format;
   Microsoft does not publish the wire format). GameController on
   Catalina gives profile=none for this pad, so live input, battery,
   and rumble go through IOKit HID reports directly. --- */

static NSString *hidStringProp(IOHIDDeviceRef dev, const char *key) {
    CFTypeRef v = IOHIDDeviceGetProperty(dev, CFStringCreateWithCString(
        kCFAllocatorDefault, key, kCFStringEncodingUTF8));
    return [(__bridge id)v isKindOfClass:NSString.class] ? (__bridge NSString *)v : nil;
}
static NSNumber *hidNumberProp(IOHIDDeviceRef dev, const char *key) {
    CFTypeRef v = IOHIDDeviceGetProperty(dev, CFStringCreateWithCString(
        kCFAllocatorDefault, key, kCFStringEncodingUTF8));
    return [(__bridge id)v isKindOfClass:NSNumber.class] ? (__bridge NSNumber *)v : nil;
}

@interface AppDelegate : NSObject <NSApplicationDelegate>
@property (nonatomic, strong) NSWindow *window;
@property (nonatomic, strong) PadView *view;
@property (nonatomic, strong) NSTimer *timer;
@property (nonatomic) IOHIDManagerRef hidManager;
@property (nonatomic, strong) NSMutableArray *hidDevices;
@property (nonatomic) NSInteger hidSelected;
@property (nonatomic) PadState hidState;
@property (nonatomic) int hidCharging;
@property (nonatomic, copy) NSString *hidRaw;
@property (nonatomic, copy) NSString *hidStatus;
@property (nonatomic) BOOL hidOpened;
- (void)hidDeviceMatched:(IOHIDDeviceRef)dev;
- (void)hidDeviceRemoved:(IOHIDDeviceRef)dev;
- (void)hidReport:(const unsigned char *)data length:(CFIndex)len
           device:(IOHIDDeviceRef)dev;
@end

static void hidMatchedCB(void *ctx, IOReturn r, void *sender,
                         IOHIDDeviceRef dev) {
    (void)r; (void)sender;
    [(__bridge AppDelegate *)ctx hidDeviceMatched:dev];
}
static void hidRemovedCB(void *ctx, IOReturn r, void *sender,
                         IOHIDDeviceRef dev) {
    (void)r; (void)sender;
    [(__bridge AppDelegate *)ctx hidDeviceRemoved:dev];
}
static void hidReportCB(void *ctx, IOReturn r, void *sender,
                        IOHIDReportType type, uint32_t reportID,
                        uint8_t *report, CFIndex len) {
    (void)r; (void)type; (void)reportID;
    [(__bridge AppDelegate *)ctx hidReport:report length:len
                                    device:(IOHIDDeviceRef)sender];
}

@implementation AppDelegate
- (void)applicationDidFinishLaunching:(NSNotification *)note {
    (void)note;
    [self buildMenu];
    NSRect frame = NSMakeRect(0, 0, 680, 560);
    self.window = [[NSWindow alloc]
        initWithContentRect:frame
                  styleMask:(NSWindowStyleMaskTitled |
                             NSWindowStyleMaskClosable |
                             NSWindowStyleMaskMiniaturizable)
                    backing:NSBackingStoreBuffered defer:NO];
    self.window.title = @"PadCheck";
    self.view = [[PadView alloc] initWithFrame:frame];
    self.view.headline = @"No controller connected";
    self.view.detail = @"Pair an Xbox controller over Bluetooth or USB, "
                       @"then press any button.";
    self.window.contentView = self.view;
    [self.window center];
    [self.window makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:YES];

    NSNotificationCenter *nc = NSNotificationCenter.defaultCenter;
    [nc addObserver:self selector:@selector(refresh)
               name:GCControllerDidConnectNotification object:nil];
    [nc addObserver:self selector:@selector(refresh)
               name:GCControllerDidDisconnectNotification object:nil];
    if ([GCController respondsToSelector:@selector(startWirelessControllerDiscoveryWithCompletionHandler:)])
        [GCController startWirelessControllerDiscoveryWithCompletionHandler:nil];
    [self buildControls];
    [self setupHID];
    self.timer = [NSTimer scheduledTimerWithTimeInterval:1.0 / 30.0
                                                  target:self
                                                selector:@selector(refresh)
                                                userInfo:nil repeats:YES];
    [self refresh];
}

- (IOHIDDeviceRef)selectedHID {
    if (!self.hidDevices.count) return NULL;
    NSInteger i = MIN(MAX(self.hidSelected, 0),
                      (NSInteger)self.hidDevices.count - 1);
    return (IOHIDDeviceRef)[self.hidDevices[i] pointerValue];
}
- (void)buildControls {
    NSArray *labels = @[@"Rumble L", @"Rumble R", @"Rumble Both",
                        @"Triggers", @"Stop", @"Next pad"];
    for (NSUInteger i = 0; i < labels.count; i++) {
        NSButton *b = [[NSButton alloc]
            initWithFrame:NSMakeRect(24 + (CGFloat)i * 106, 522, 100, 28)];
        b.title = labels[i];
        b.bezelStyle = NSBezelStyleRounded;
        b.tag = (NSInteger)i;
        b.target = self;
        b.action = @selector(controlPressed:);
        [self.view addSubview:b];
    }
}
- (void)setupHID {
    self.hidDevices = [NSMutableArray array];
    PadState st; memset(&st, 0, sizeof st); st.battery = -1.0f;
    self.hidState = st;
    self.hidRaw = @"raw: (no HID report yet) dz=0.12";
    self.hidStatus = @"HID: waiting for Xbox pad (VID 045E)";
    IOHIDManagerRef mgr = IOHIDManagerCreate(kCFAllocatorDefault,
                                             kIOHIDOptionsTypeNone);
    self.hidManager = mgr;
    if (!mgr) { self.hidStatus = @"HID: manager creation failed"; return; }
    NSMutableArray *matching = [NSMutableArray array];
    for (NSNumber *usage in @[@4, @5])
        [matching addObject:@{@kIOHIDVendorIDKey: @0x045E,
                              @kIOHIDDeviceUsagePageKey: @1,
                              @kIOHIDDeviceUsageKey: usage}];
    IOHIDManagerSetDeviceMatchingMultiple(mgr, (__bridge CFArrayRef)matching);
    IOHIDManagerRegisterDeviceMatchingCallback(mgr, hidMatchedCB,
                                               (__bridge void *)self);
    IOHIDManagerRegisterDeviceRemovalCallback(mgr, hidRemovedCB,
                                              (__bridge void *)self);
    IOHIDManagerRegisterInputReportCallback(mgr, hidReportCB,
                                            (__bridge void *)self);
    IOHIDManagerScheduleWithRunLoop(mgr, CFRunLoopGetMain(),
                                    kCFRunLoopDefaultMode);
    IOReturn r = IOHIDManagerOpen(mgr, kIOHIDOptionsTypeNone);
    if (r != kIOReturnSuccess)
        self.hidStatus = [NSString stringWithFormat:
            @"HID: manager open failed (0x%x)", r];
}
- (void)openSelectedHID {
    IOHIDDeviceRef dev = [self selectedHID];
    self.hidOpened = NO;
    if (!dev) return;
    IOReturn r = IOHIDDeviceOpen(dev, kIOHIDOptionsTypeNone);
    self.hidOpened = (r == kIOReturnSuccess);
    self.hidStatus = self.hidOpened
        ? @"HID: open, reading reports directly (observed format)"
        : [NSString stringWithFormat:
           @"HID: device open failed (0x%x) - input may be OS-held", r];
}
- (void)hidDeviceMatched:(IOHIDDeviceRef)dev {
    NSValue *v = [NSValue valueWithPointer:dev];
    if (![self.hidDevices containsObject:v]) {
        [self.hidDevices addObject:v];
        if (self.hidDevices.count == 1) [self openSelectedHID];
    }
    [self refresh];
}
- (void)hidDeviceRemoved:(IOHIDDeviceRef)dev {
    [self.hidDevices removeObject:[NSValue valueWithPointer:dev]];
    if (self.hidSelected >= (NSInteger)self.hidDevices.count)
        self.hidSelected = 0;
    PadState st; memset(&st, 0, sizeof st); st.battery = -1.0f;
    self.hidState = st;
    self.hidStatus = self.hidDevices.count
        ? @"HID: pad disconnected, another remains"
        : @"HID: pad disconnected";
    if (self.hidDevices.count) [self openSelectedHID];
    [self refresh];
}
- (void)hidReport:(const unsigned char *)data length:(CFIndex)len
           device:(IOHIDDeviceRef)dev {
    if (dev != [self selectedHID]) return;
    /* IOKit may deliver report without ID byte for single-report
       devices; Xbox BT reports carry IDs 0x01/0x02/0x04. If the
       first byte is not a known ID and length is 16/17 payload,
       synthesize ID 0x01. */
    unsigned char buf[64];
    int n = (int)MIN(len, (CFIndex)sizeof buf);
    memcpy(buf, data, (size_t)n);
    PadState st = self.hidState;
    int chg = self.hidCharging;
    if (!pad_parse_bt_report(buf, n, &st, &chg) && (n == 16 || n == 15)) {
        memmove(buf + 1, buf, (size_t)n);
        buf[0] = 0x01;
        pad_parse_bt_report(buf, n + 1, &st, &chg);
        n += 1;
    }
    self.hidState = st;
    self.hidCharging = chg;
    char rbuf[256];
    pad_format_raw(buf, n, rbuf, sizeof rbuf);
    self.hidRaw = [NSString stringWithFormat:@"%s dz=0.12", rbuf];
}
- (void)sendRumbleLT:(int)lt rt:(int)rt strong:(int)strong weak:(int)weak {
    IOHIDDeviceRef dev = [self selectedHID];
    if (!dev || !self.hidOpened) {
        self.hidStatus = @"Rumble: no open HID device - not sent";
        [self refresh];
        return;
    }
    NSString *transport = hidStringProp(dev, kIOHIDTransportKey) ?: @"";
    BOOL usb = [transport localizedCaseInsensitiveContainsString:@"USB"];
    unsigned char out[16];
    int n = usb ? pad_build_rumble_usb(out, sizeof out, lt, rt, strong, weak)
                : pad_build_rumble_bt(out, sizeof out, lt, rt, strong, weak);
    IOReturn r = IOHIDDeviceSetReport(dev, kIOHIDReportTypeOutput,
                                      out[0], out, n);
    self.hidStatus = (r == kIOReturnSuccess)
        ? [NSString stringWithFormat:
           @"Rumble: sent %s report (%d bytes) LT=%d RT=%d strong=%d weak=%d",
           usb ? "USB" : "Bluetooth", n, lt, rt, strong, weak]
        : [NSString stringWithFormat:
           @"Rumble: output report refused (0x%x) - not faked", r];
    [self refresh];
}
- (void)controlPressed:(NSButton *)sender {
    switch (sender.tag) {
        case 0: [self sendRumbleLT:0 rt:0 strong:70 weak:0]; break;
        case 1: [self sendRumbleLT:0 rt:0 strong:0 weak:70]; break;
        case 2: [self sendRumbleLT:0 rt:0 strong:70 weak:70]; break;
        case 3: [self sendRumbleLT:70 rt:70 strong:0 weak:0]; break;
        case 4: [self sendRumbleLT:0 rt:0 strong:0 weak:0]; return;
        case 5:
            if (self.hidDevices.count > 1) {
                self.hidSelected =
                    (self.hidSelected + 1) % (NSInteger)self.hidDevices.count;
                [self openSelectedHID];
            }
            [self refresh];
            return;
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                 (int64_t)(0.6 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [self sendRumbleLT:0 rt:0 strong:0 weak:0];
    });
}

- (void)buildMenu {
    NSMenu *main = [[NSMenu alloc] init];
    NSMenuItem *appItem = [[NSMenuItem alloc] init];
    NSMenu *appMenu = [[NSMenu alloc] initWithTitle:@"PadCheck"];
    [appMenu addItemWithTitle:@"About PadCheck"
                       action:@selector(orderFrontStandardAboutPanel:)
                keyEquivalent:@""];
    [appMenu addItem:[NSMenuItem separatorItem]];
    [appMenu addItemWithTitle:@"Quit PadCheck"
                       action:@selector(terminate:) keyEquivalent:@"q"];
    appItem.submenu = appMenu;
    [main addItem:appItem];
    NSApp.mainMenu = main;
}
- (GCController *)pickController:(HIDIdentity)hid {
    GCController *fallback = nil;
    for (GCController *c in GCController.controllers) {
        if (!fallback) fallback = c;
        PadIdentity id = identityFor(c, hid);
        if (pad_classify_identity(&id, NULL) == PAD_ID_XBOX)
            return c;
    }
    return fallback;
}

- (void)refresh {
    IOHIDDeviceRef dev = [self selectedHID];
    if (dev) {
        PadState s = self.hidState;
        s.connected = 1;
        NSNumber *vid = hidNumberProp(dev, kIOHIDVendorIDKey);
        NSNumber *pid = hidNumberProp(dev, kIOHIDProductIDKey);
        NSString *prod = hidStringProp(dev, kIOHIDProductKey);
        NSString *mfr = hidStringProp(dev, kIOHIDManufacturerKey);
        NSString *transport = hidStringProp(dev, kIOHIDTransportKey);
        NSString *serial = hidStringProp(dev, kIOHIDSerialNumberKey);
        NSNumber *ver = hidNumberProp(dev, kIOHIDVersionNumberKey);
        char bbuf[64];
        pad_format_battery(&s, self.hidCharging, bbuf, sizeof bbuf);
        self.view.state = s;
        self.view.headline = prod ?: @"Xbox controller";
        self.view.detail = [NSString stringWithFormat:
            @"Xbox family (HID direct) · %s%@ · pad %ld of %lu",
            bbuf, s.battery >= 0 ? @" (HID battery report)"
                                  : @" (no battery report yet)",
            (long)self.hidSelected + 1,
            (unsigned long)self.hidDevices.count];
        self.view.identity = [NSString stringWithFormat:
            @"hid=%04X:%04X product=\"%@\" manufacturer=\"%@\"",
            vid.intValue, pid.intValue, prod ?: @"(nil)", mfr ?: @"(nil)"];
        self.view.deviceLine = [NSString stringWithFormat:
            @"transport=%@ version=%@ serial=%@",
            transport ?: @"(unknown)",
            ver ? [NSString stringWithFormat:@"0x%04X", ver.intValue]
                : @"(not reported)",
            serial ?: @"(not reported)"];
        self.view.rawLine = self.hidRaw;
        self.view.statusLine = self.hidStatus;
        [self.view setNeedsDisplay:YES];
        return;
    }
    HIDIdentity hid = hidIdentity();
    GCController *c = [self pickController:hid];
    PadState s; memset(&s, 0, sizeof s); s.battery = -1.0f;
    if (!c) {
        self.view.state = s;
        self.view.headline = @"No controller connected";
        self.view.detail = @"Pair an Xbox controller over Bluetooth or USB, "
                           @"then press any button.";
        self.view.identity = @"";
        self.view.deviceLine = @"";
        self.view.rawLine = self.hidRaw;
        self.view.statusLine = self.hidStatus;
        [self.view setNeedsDisplay:YES];
        return;
    }
    s.connected = 1;
    GCExtendedGamepad *g = c.extendedGamepad;
    if (g) {
        s.lx = g.leftThumbstick.xAxis.value;
        s.ly = g.leftThumbstick.yAxis.value;
        s.rx = g.rightThumbstick.xAxis.value;
        s.ry = g.rightThumbstick.yAxis.value;
        s.lt = g.leftTrigger.value;
        s.rt = g.rightTrigger.value;
        if (g.buttonA.isPressed) s.buttons |= PAD_BTN_A;
        if (g.buttonB.isPressed) s.buttons |= PAD_BTN_B;
        if (g.buttonX.isPressed) s.buttons |= PAD_BTN_X;
        if (g.buttonY.isPressed) s.buttons |= PAD_BTN_Y;
        if (g.leftShoulder.isPressed) s.buttons |= PAD_BTN_LB;
        if (g.rightShoulder.isPressed) s.buttons |= PAD_BTN_RB;
        if (g.leftThumbstickButton.isPressed) s.buttons |= PAD_BTN_LS;
        if (g.rightThumbstickButton.isPressed) s.buttons |= PAD_BTN_RS;
        if (g.buttonMenu.isPressed) s.buttons |= PAD_BTN_MENU;
        if ([g respondsToSelector:@selector(buttonOptions)] &&
            g.buttonOptions.isPressed) s.buttons |= PAD_BTN_VIEW;
        if (g.dpad.up.isPressed) s.buttons |= PAD_BTN_DPAD_UP;
        if (g.dpad.down.isPressed) s.buttons |= PAD_BTN_DPAD_DOWN;
        if (g.dpad.left.isPressed) s.buttons |= PAD_BTN_DPAD_LEFT;
        if (g.dpad.right.isPressed) s.buttons |= PAD_BTN_DPAD_RIGHT;
    }
    /* Battery: GCDeviceBattery is macOS 11+; probe, never assume. */
    int charging = 0;
    if ([c respondsToSelector:@selector(battery)]) {
        id battery = ((id (*)(id, SEL))objc_msgSend)(c, @selector(battery));
        if (battery) {
            s.battery = ((float (*)(id, SEL))objc_msgSend)(
                battery, @selector(batteryLevel));
            long state = ((long (*)(id, SEL))objc_msgSend)(
                battery, @selector(batteryState));
            charging = (state == 2); /* GCDeviceBatteryStateCharging */
        }
    }
    char bbuf[64];
    pad_format_battery(&s, charging, bbuf, sizeof bbuf);
    PadIdentity identity = identityFor(c, hid);
    const char *reason = NULL;
    PadIdentityKind kind = pad_classify_identity(&identity, &reason);
    char ibuf[512];
    pad_format_identity(&identity, ibuf, sizeof ibuf);
    self.view.state = s;
    if (kind == PAD_ID_XBOX &&
        (!c.vendorName || [c.vendorName isEqualToString:@"Unknown"]))
        self.view.headline = hid.product ?: @"Xbox controller";
    else
        self.view.headline = c.vendorName ?: @"Controller";
    NSString *label = kind == PAD_ID_XBOX
        ? [NSString stringWithFormat:@"Xbox family (%s)", reason]
        : kind == PAD_ID_NON_XBOX
            ? @"Non-Xbox pad (shown anyway)"
            : @"Identity not reported by macOS (shown anyway)";
    self.view.detail = [NSString stringWithFormat:
        @"%@ · %@ · %lu controller(s) seen", label,
        [NSString stringWithUTF8String:bbuf],
        (unsigned long)GCController.controllers.count];
    self.view.identity = [NSString stringWithUTF8String:ibuf];
    self.view.deviceLine = @"GameController path (no HID pad open)";
    self.view.rawLine = self.hidRaw;
    self.view.statusLine = self.hidStatus;
    [self.view setNeedsDisplay:YES];
}
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)app {
    (void)app; return YES;
}
@end

int main(int argc, const char *argv[]) {
    if (argc > 1 && strcmp(argv[1], "--version") == 0) {
        printf("PadCheck %s\n", kVersion.UTF8String);
        return 0;
    }
    if (argc > 1 && strcmp(argv[1], "--selftest") == 0) {
        PadState s; memset(&s, 0, sizeof s);
        s.connected = 1; s.buttons = PAD_BTN_A; s.battery = -1.0f;
        [self drawPadButton:NSMakeRect(318, 184, 44, 26)
                     on:(s.buttons & PAD_BTN_SHARE) label:@"Share"];
    [self drawPadButton:NSMakeRect(318, 118, 44, 26)
                     on:(s.buttons & PAD_BTN_GUIDE) label:@"Xbox"];
    char buf[256];
        pad_format_summary(&s, buf, sizeof buf);
        PadIdentity id; memset(&id, 0, sizeof id);
        id.vendor = "Unknown"; id.hid_vendor_id = 0x045E;
        id.hid_product_id = 0x02FD; id.has_extended_gamepad = 1;
        int xbox = pad_classify_identity(&id, NULL) == PAD_ID_XBOX;
        unsigned char rep[17] = {0x01,0,0x80,0,0x80,0,0x80,0,0x80,
                                 0,0,0,0,0,0x01,0,0x01};
        PadState hs; memset(&hs, 0, sizeof hs); hs.battery = -1.0f;
        int parsed = pad_parse_bt_report(rep, 17, &hs, NULL) &&
                     (hs.buttons & PAD_BTN_A) && (hs.buttons & PAD_BTN_SHARE);
        xbox = xbox && parsed;
        printf("PadCheck %s selftest: %s xbox-hid=%d\n",
               kVersion.UTF8String, buf, xbox);
        return (strstr(buf, "A LT=") && xbox) ? 0 : 1;
    }
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        AppDelegate *delegate = [[AppDelegate alloc] init];
        app.delegate = delegate;
        [app setActivationPolicy:NSApplicationActivationPolicyRegular];
        [app run];
    }
    return 0;
}
