#import <Cocoa/Cocoa.h>
#import <ImageIO/ImageIO.h>
#import "timing.h"

static const double sizeChoices[] = {.544, .720, .920, 1.136};
static double now(void) {
    return [NSProcessInfo processInfo].systemUptime;
}
static NSRect clamped(NSRect rect, NSScreen *screen) {
    if (!screen)
        return rect;
    NSRect bounds = screen.visibleFrame;
    rect.origin.x =
        round(fmin(NSMaxX(bounds) - rect.size.width, fmax(NSMinX(bounds), NSMinX(rect))));
    rect.origin.y =
        round(fmin(NSMaxY(bounds) - rect.size.height, fmax(NSMinY(bounds), NSMinY(rect))));
    return rect;
}
static NSScreen *atPoint(NSPoint pt) {
    for (NSScreen *s in NSScreen.screens)
        if (NSPointInRect(pt, s.frame))
            return s;
    return nil;
}
@interface Froggy : NSView {
    NSArray<NSImage *> *_sprites;
    int _frame, _action, _dragRow;
    double _start;
    BOOL _mouseDown, _dragging;
    NSPoint _origin, _cursor;
}
@property(readonly) int currentCell;
@property(nonatomic, strong) NSMenu *actions;
@property(nonatomic) BOOL paused;
- (instancetype)initWithSpriteURL:(NSURL *)file;
- (void)tick;
- (void)advanceTo:(double)time;
- (void)play:(int)row;
@end
@implementation Froggy
- (instancetype)initWithSpriteURL:(NSURL *)file {
    if (!(self = [super initWithFrame:NSMakeRect(0, 0, 192, 208)]))
        return nil;
    if (!file)
        return nil;
    CGImageSourceRef source = CGImageSourceCreateWithURL((__bridge CFURLRef)file, NULL);
    if (!source)
        return nil;
    CGImageRef sheet = CGImageSourceCreateImageAtIndex(source, 0, NULL);
    CFRelease(source);
    if (!sheet)
        return nil;
    if (CGImageGetWidth(sheet) != Columns * 192 || CGImageGetHeight(sheet) != MotionCount * 208) {
        CGImageRelease(sheet);
        return nil;
    }
    NSMutableArray *frames = [NSMutableArray array];
    for (int n = 0; n < MotionCount * Columns; n++) {
        CGImageRef part = CGImageCreateWithImageInRect(
            sheet, CGRectMake((n % Columns) * 192, (n / Columns) * 208, 192, 208));
        NSImage *image = [[NSImage alloc] initWithCGImage:part size:NSMakeSize(192, 208)];
        [frames addObject:image];
        CGImageRelease(part);
    }
    CGImageRelease(sheet);
    _sprites = frames;
    _start = now();
    _frame = 0;
    _action = -1;
    return self;
}
- (int)currentCell {
    return _frame;
}
- (BOOL)acceptsFirstMouse:(NSEvent *)event {
    return YES;
}
- (BOOL)mouseDownCanMoveWindow {
    return NO;
}
- (BOOL)isOpaque {
    return NO;
}
- (void)drawRect:(NSRect)dirty {
    [NSGraphicsContext currentContext].imageInterpolation = NSImageInterpolationHigh;
    [_sprites[_frame] drawInRect:self.bounds
                        fromRect:NSZeroRect
                       operation:NSCompositingOperationCopy
                        fraction:1.0
                  respectFlipped:NO
                           hints:nil];
}
- (void)play:(int)row {
    if (row < -1 || row >= MotionCount)
        return;
    _action = row;
    _start = now();
    [self advanceTo:_start];
}
- (void)tick {
    [self advanceTo:now()];
}
- (void)advanceTo:(double)time {
    double t = fmax(0., time - _start);
    int index = -1;
    if (_dragging)
        index = sequenceFrame(_dragRow, t, 1);
    if (index < 0 && _action >= 0) {
        index = sequenceFrame(_action, t, 0);
        if (index < 0) {
            _action = -1;
            _start = time;
            t = 0;
        }
    }
    if (index < 0)
        index = self.paused ? 0 : sequenceFrame(Idle, t, 1);
    if (index != _frame) {
        _frame = index;
        [self setNeedsDisplay:YES];
    }
}
- (void)mouseDown:(NSEvent *)event {
    if (event.modifierFlags & NSEventModifierFlagControl) {
        [self rightMouseDown:event];
        return;
    }
    _mouseDown = YES;
    _dragging = NO;
    _cursor = [self.window convertPointToScreen:event.locationInWindow];
    _origin = self.window.frame.origin;
}
- (void)mouseDragged:(NSEvent *)event {
    if (!_mouseDown)
        return;
    NSPoint p = [self.window convertPointToScreen:event.locationInWindow];
    NSPoint delta = NSMakePoint(p.x - _cursor.x, p.y - _cursor.y);
    if (!_dragging && hypot(delta.x, delta.y) < 3)
        return;
    if (!_dragging) {
        _dragging = YES;
        _start = now();
        _action = -1;
        _dragRow = delta.x > 0 ? RunRight : RunLeft;
    }
    if (fabs(event.deltaX) > .3)
        _dragRow = event.deltaX > 0 ? RunRight : RunLeft;
    [self.window setFrameOrigin:NSMakePoint(_origin.x + delta.x, _origin.y + delta.y)];
    [self tick];
}
- (void)mouseUp:(NSEvent *)event {
    if (!_mouseDown)
        return;
    BOOL wasDragging = _dragging;
    _dragging = NO;
    _mouseDown = NO;
    if (wasDragging) {
        NSScreen *screen=atPoint([self.window convertPointToScreen:event.locationInWindow])?:self.window.screen?:NSScreen.mainScreen;
        [self.window setFrame:clamped(self.window.frame, screen) display:YES];
        [self play:-1];
    } else
        [self play:BellyLaugh];
}
- (void)rightMouseDown:(NSEvent *)event {
    [NSMenu popUpContextMenu:self.actions withEvent:event forView:self];
}
@end

@interface PetPanel : NSPanel
@end
@implementation PetPanel
- (BOOL)canBecomeKeyWindow {
    return NO;
}
- (BOOL)canBecomeMainWindow {
    return NO;
}
@end
@interface Naiwa : NSObject <NSApplicationDelegate, NSMenuDelegate>
@property(strong) PetPanel *panel;
@property(strong) Froggy *view;
@property(strong) NSStatusItem *status;
@property(strong) NSTimer *timer;
@property int sizeIndex;
@end

@implementation Naiwa
- (NSMenuItem *)add:(NSMenu *)menu title:(NSString *)title action:(SEL)selector tag:(NSInteger)tag {
    NSMenuItem *item = [menu addItemWithTitle:title action:selector keyEquivalent:@""];
    item.target = self;
    item.tag = tag;
    return item;
}
- (void)menuNeedsUpdate:(NSMenu *)menu {
    for (NSMenuItem *item in menu.itemArray) {
        if (item.action == @selector(setPetSize:))
            item.state =
                item.tag == self.sizeIndex ? NSControlStateValueOn : NSControlStateValueOff;
        if (item.action == @selector(togglePause:))
            item.state = self.view.paused ? NSControlStateValueOn : NSControlStateValueOff;
    }
}
- (NSMenu *)makeMenu {
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"奶蛙"];
    menu.delegate = self;
    [menu addItemWithTitle:@"奶蛙" action:nil keyEquivalent:@""];
    [self add:menu title:@"暂停待机动画" action:@selector(togglePause:) tag:0];
    [self add:menu title:@"回到屏幕左下角" action:@selector(home:) tag:0];
    NSMenu *sizes = [[NSMenu alloc] initWithTitle:@"大小"];
    sizes.delegate = self;
    NSArray *s = @[ @"小", @"适中", @"大", @"特大" ];
    for (int k = 0; k < 4; k++)
        [self add:sizes title:s[k] action:@selector(setPetSize:) tag:k];
    [menu addItemWithTitle:@"大小" action:nil keyEquivalent:@""].submenu = sizes;
    NSMenu *moves = [[NSMenu alloc] initWithTitle:@"做个动作"];
    NSArray *names = @[
        @"摸肚眨眼", @"向右跑", @"向左跑", @"挥手", @"捧腹笑跳", @"抱头叹气", @"摊手等你",
        @"托腮思考", @"仔细打量", @"捧腹大笑"
    ];
    [self add:moves title:names[BellyLaugh] action:@selector(move:) tag:BellyLaugh];
    for (int k = 0; k < MotionCount; k++) {
        if (k != BellyLaugh)
            [self add:moves title:names[k] action:@selector(move:) tag:k];
    }
    [menu addItemWithTitle:@"做个动作" action:nil keyEquivalent:@""].submenu = moves;
    [menu addItem:NSMenuItem.separatorItem];
    [self add:menu title:@"退出奶蛙" action:@selector(quit:) tag:0];
    return menu;
}
- (void)togglePause:(id)sender {
    self.view.paused = !self.view.paused;
    [self.view play:-1];
}
- (void)quit:(id)sender {
    [NSApp terminate:nil];
}
- (void)move:(NSMenuItem *)sender {
    [self.view play:(int)sender.tag];
}
- (void)setPetSize:(NSMenuItem *)sender {
    self.sizeIndex = (int)sender.tag;
    double scale = sizeChoices[self.sizeIndex];
    NSRect r = self.panel.frame;
    CGFloat x = NSMidX(r);
    r.size = NSMakeSize(round(192 * scale), round(208 * scale));
    r.origin.x = x - r.size.width / 2;
    [self.panel setFrame:clamped(r, self.panel.screen ?: NSScreen.mainScreen) display:YES];
}
- (void)home:(id)sender {
    NSScreen *s = NSScreen.mainScreen ?: NSScreen.screens.firstObject;
    NSRect r = self.panel.frame;
    r.origin = NSMakePoint(NSMinX(s.visibleFrame) + 150, NSMinY(s.visibleFrame) + 12);
    [self.panel setFrame:clamped(r, s) display:YES];
}
- (void)applicationDidChangeScreenParameters:(NSNotification *)notification {
    if (!self.panel)
        return;
    if (!self.panel.screen)
        [self home:nil];
    else
        [self.panel setFrame:clamped(self.panel.frame, self.panel.screen) display:YES];
}
- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    self.view = [[Froggy alloc] initWithSpriteURL:[NSBundle.mainBundle URLForResource:@"Naiwa"
                                                                        withExtension:@"png"]];
    if (!self.view) {
        [NSApp terminate:nil];
        return;
    }
    self.sizeIndex = 1;
    double scale = sizeChoices[self.sizeIndex];
    self.panel = [[PetPanel alloc]
        initWithContentRect:NSMakeRect(0, 0, round(192 * scale), round(208 * scale))
                  styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel
                    backing:NSBackingStoreBuffered
                      defer:NO];
    self.panel.opaque = NO;
    self.panel.backgroundColor = NSColor.clearColor;
    self.panel.hasShadow = NO;
    self.panel.hidesOnDeactivate = NO;
    self.panel.becomesKeyOnlyIfNeeded = YES;
    self.panel.level = NSFloatingWindowLevel;
    self.panel.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces |
                                    NSWindowCollectionBehaviorFullScreenAuxiliary |
                                    NSWindowCollectionBehaviorIgnoresCycle;
    self.panel.acceptsMouseMovedEvents = NO;
    self.panel.animationBehavior = NSWindowAnimationBehaviorNone;
    self.panel.contentView = self.view;
    self.view.actions = [self makeMenu];
    self.status = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
    self.status.button.image = [NSImage imageWithSystemSymbolName:@"leaf"
                                         accessibilityDescription:@"奶蛙"];
    self.status.button.toolTip = @"奶蛙  ·  单击捧腹大笑，拖动换位置，右键打开菜单";
    self.status.menu = self.view.actions;
    [self home:nil];
    [self.panel orderFrontRegardless];
    [self.view tick];
    __weak Froggy *view = self.view;
    self.timer = [NSTimer timerWithTimeInterval:(1. / 25.)
                                        repeats:YES
                                          block:^(NSTimer *timer) {
                                              [view tick];
                                          }];
    self.timer.tolerance = .005;
    [NSRunLoop.mainRunLoop addTimer:self.timer forMode:NSRunLoopCommonModes];
}
- (void)applicationWillTerminate:(NSNotification *)notification {
    [self.timer invalidate];
    if (self.status)
        [NSStatusBar.systemStatusBar removeStatusItem:self.status];
}
@end
#ifndef STILL_TEST
int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        __attribute__((objc_precise_lifetime)) Naiwa *delegate = [[Naiwa alloc] init];
        app.delegate = delegate;
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        [app run];
        (void)delegate;
        return 0;
    }
}
#endif
