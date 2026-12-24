#define STILL_TEST 1
#include "Naiwa.m"
#define check(x)                                                                                   \
    do {                                                                                           \
        if (!(x)) {                                                                                \
            fprintf(stderr, "Failed %s at %d\n", #x, __LINE__);                                    \
            return 1;                                                                              \
        }                                                                                          \
    } while (0)
static NSEvent *eventFor(NSWindow *win, NSEventType t, NSPoint pt) {
    return [NSEvent mouseEventWithType:t
                              location:pt
                         modifierFlags:0
                             timestamp:now()
                          windowNumber:win.windowNumber
                               context:nil
                           eventNumber:1
                            clickCount:1
                              pressure:1];
}
int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
        PetPanel *panel = [[PetPanel alloc]
            initWithContentRect:NSMakeRect(185, 160, 192, 208)
                      styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel
                        backing:NSBackingStoreBuffered
                          defer:NO];
        panel.alphaValue = 0;
        panel.acceptsMouseMovedEvents = NO;
        Froggy *v = [[Froggy alloc]
            initWithSpriteURL:[NSURL fileURLWithPath:@"奶蛙.app/Contents/Resources/Naiwa.png"]];
        check(v != nil);
        panel.contentView = v;
        Naiwa *delegate = [Naiwa new];
        delegate.panel = panel;
        delegate.view = v;
        v.actions = [delegate makeMenu];
        check([v.actions itemWithTitle:@"暂停待机动画"] != nil &&
              [v.actions itemWithTitle:@"跟随鼠标"] == nil);
        unsigned total = 0;
        NSMenu *menu = [v.actions itemWithTitle:@"做个动作"].submenu;
        check(menu.numberOfItems == 10);
        check([menu itemWithTitle:@"捧腹大笑"].tag == BellyLaugh &&
              [menu itemWithTitle:@"捧腹笑跳"].tag == LaughJump);
        const int supported[] = {6, 8, 8, 4, 5, 8, 6, 6, 6, 8};
        const int oldMS[] = {1100, 1060, 1060, 700, 840, 1220, 1010, 820, 1030};
        FILE *timeline = fopen("../timeline.tsv", "w");
        check(timeline != NULL);
        for (int row = 0; row < MotionCount; row++) {
            NSMenuItem *item = [menu itemWithTag:row];
            check(item && item.target == delegate && item.action == @selector(move:));
            [delegate move:item];
            double time = now();
            int used = 0, ms = 0;
            for (int c = 0; c < motions[row].length; c++) {
                Step step = motions[row].steps[c];
                check(step.cell < supported[row] && step.ms >= 80 && (step.ms % 40) == 0);
                used |= (1 << step.cell);
                [v advanceTo:time + (ms + step.ms * .5) / 1000.];
                check(v.currentCell == row * Columns + step.cell);
                fprintf(timeline, "%d\t%d\t%d\n", row, v.currentCell, step.ms);
                total++;
                ms += step.ms;
            }
            check(used == (1 << supported[row]) - 1);
            check(ms == durationMS(row));
            check(row == BellyLaugh ? ms == 3600 : ms > oldMS[row]);
            check(sequenceFrame(row, ms / 1000. + .001, 1) == row * Columns);
            [v advanceTo:time + ms / 1000. + .03];
            check(v.currentCell == 0);
            printf("%s  %d ms / %d poses / %d steps\n", item.title.UTF8String, ms, supported[row],
                   motions[row].length);
        }
        fclose(timeline);
        int moves = 0;
        for (int k = 0; k < 4; k++) {
            NSMenuItem *size = [NSMenuItem new];
            size.tag = k;
            [delegate setPetSize:size];
            [v play:-1];
            double tm = now();
            NSRect frame = panel.frame;
            const double prior[] = {.68, .90, 1.15, 1.42};
            check(fabs(sizeChoices[k] - prior[k] * .8) < .00001);
            check(frame.size.width == round(192 * prior[k] * .8) &&
                  frame.size.height == round(208 * prior[k] * .8));
            check(NSEqualSizes(v.bounds.size, frame.size));
            printf("preset %d  %.0f x %.0f pt  scale %.3f\n", k, frame.size.width,
                   frame.size.height, sizeChoices[k]);
            NSBitmapImageRep *bitmap = [v bitmapImageRepForCachingDisplayInRect:v.bounds];
            [v cacheDisplayInRect:v.bounds toBitmapImageRep:bitmap];
            NSData *shot = [bitmap representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
            [shot writeToFile:[NSString stringWithFormat:@"../view-%d.png", k] atomically:YES];
            for (int f = 0; f < 6; f++) {
                [v advanceTo:tm + .03];
                check(v.currentCell == f);
                for (int j = 0; j < 16; j++) {
                    double a = M_PI * j / 8;
                    NSPoint p =
                        NSMakePoint(NSMidX(v.bounds) + sin(a) * 34, NSMidY(v.bounds) + cos(a) * 34);
                    NSEvent *motion = eventFor(panel, NSEventTypeMouseMoved, p);
                    [v mouseMoved:motion];
                    [v advanceTo:tm + .04];
                    check(v.currentCell == f && NSEqualRects(panel.frame, frame));
                    moves++;
                }
                tm += motions[Idle].steps[f].ms / 1000.;
            }
        }
        NSPoint mid = NSMakePoint(NSMidX(v.bounds), NSMidY(v.bounds));
        for (int pause = 0; pause < 2; pause++) {
            if (pause) {
                [delegate togglePause:nil];
                for (int i = 0; i < 150; i++) {
                    [v advanceTo:now() + i * .1];
                    check(v.currentCell == 0);
                }
            }
            NSRect before = panel.frame;
            [v mouseDown:eventFor(panel, NSEventTypeLeftMouseDown, mid)];
            [v mouseDragged:eventFor(panel, NSEventTypeLeftMouseDragged,
                                     NSMakePoint(mid.x + 1, mid.y + 1))];
            [v mouseUp:eventFor(panel, NSEventTypeLeftMouseUp, mid)];
            double t0 = now();
            check(v.currentCell == 72);
            unsigned shown = 0;
            for (int m = 20; m < 3600; m += 40) {
                [v advanceTo:t0 + m / 1000.];
                check(v.currentCell >= 72 && v.currentCell <= 79 &&
                      NSEqualRects(before, panel.frame));
                shown |= 1u << (v.currentCell - 72);
            }
            check(shown == 255);
            [v advanceTo:t0 + 3.61];
            check(v.currentCell == 0);
            [v advanceTo:t0 + 4.38];
            check(v.currentCell == (pause ? 0 : 1));
        }
        [delegate togglePause:nil];
        check(!v.paused);
        NSRect origin = panel.frame;
        [v mouseDown:eventFor(panel, NSEventTypeLeftMouseDown, mid)];
        [v mouseDragged:eventFor(panel, NSEventTypeLeftMouseDragged,
                                 NSMakePoint(mid.x + 38, mid.y + 13))];
        check(fabs(NSMinX(panel.frame) - NSMinX(origin) - 38) < 1 &&
              fabs(NSMinY(panel.frame) - NSMinY(origin) - 13) < 1);
        check(v.currentCell >= 8 && v.currentCell < 16);
        [v mouseUp:eventFor(panel, NSEventTypeLeftMouseUp, mid)];
        check(v.currentCell == 0);
        NSBitmapImageRep *bmp = [v bitmapImageRepForCachingDisplayInRect:v.bounds];
        [v cacheDisplayInRect:v.bounds toBitmapImageRep:bmp];
        NSData *png = [bmp representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
        check(png.length > 1000);
        [png writeToFile:@"../idle-check.png" atomically:YES];
        printf("OK: %d mouse moves without changes at four sizes, %u animation frames. Pause, "
               "click, intentional drag, release and idle passed.\n",
               moves, total);
        return 0;
    }
}
