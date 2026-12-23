/* PadCheck — Xbox controller test bench for macOS.
   Detroit Automation Academy. Native Objective-C, AppKit +
   GameController frameworks, macOS 10.15+.
   Xbox is a trademark of Microsoft; this app is not affiliated
   with or endorsed by Microsoft. Compatibility is nominative. */
#import <Cocoa/Cocoa.h>
#import <GameController/GameController.h>
#import <objc/message.h>
#include "padcore.h"
#include <string.h>

static NSString *const kVersion = @"0.1.0";

@interface PadView : NSView
@property (nonatomic) PadState state;
@property (nonatomic, copy) NSString *headline;
@property (nonatomic, copy) NSString *detail;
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

    char buf[256];
    pad_format_summary(&s, buf, sizeof buf);
    NSString *summary = [NSString stringWithUTF8String:buf];
    [summary drawAtPoint:NSMakePoint(24, NSHeight(b) - 34)
          withAttributes:bodyAttrs];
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

@interface AppDelegate : NSObject <NSApplicationDelegate>
@property (nonatomic, strong) NSWindow *window;
@property (nonatomic, strong) PadView *view;
@property (nonatomic, strong) NSTimer *timer;
@end

@implementation AppDelegate
- (void)applicationDidFinishLaunching:(NSNotification *)note {
    (void)note;
    [self buildMenu];
    NSRect frame = NSMakeRect(0, 0, 680, 440);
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
    self.timer = [NSTimer scheduledTimerWithTimeInterval:1.0 / 30.0
                                                  target:self
                                                selector:@selector(refresh)
                                                userInfo:nil repeats:YES];
    [self refresh];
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
- (GCController *)pickController {
    GCController *fallback = nil;
    for (GCController *c in GCController.controllers) {
        if (!fallback) fallback = c;
        if (pad_is_xbox(c.vendorName.UTF8String,
                        c.productCategory.UTF8String))
            return c;
    }
    return fallback;
}
- (void)refresh {
    GCController *c = [self pickController];
    PadState s; memset(&s, 0, sizeof s); s.battery = -1.0f;
    if (!c) {
        self.view.state = s;
        self.view.headline = @"No controller connected";
        self.view.detail = @"Pair an Xbox controller over Bluetooth or USB, "
                           @"then press any button.";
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
    BOOL xbox = pad_is_xbox(c.vendorName.UTF8String,
                            c.productCategory.UTF8String);
    self.view.state = s;
    self.view.headline = c.vendorName ?: @"Controller";
    self.view.detail = [NSString stringWithFormat:
        @"%@ · %@ · %lu controller(s) seen",
        xbox ? @"Xbox family" : @"Non-Xbox pad (shown anyway)",
        [NSString stringWithUTF8String:bbuf],
        (unsigned long)GCController.controllers.count];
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
        char buf[256];
        pad_format_summary(&s, buf, sizeof buf);
        printf("PadCheck %s selftest: %s\n", kVersion.UTF8String, buf);
        return strstr(buf, "A LT=") ? 0 : 1;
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
