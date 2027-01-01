#import <Foundation/Foundation.h>
#import <AVFoundation/AVFoundation.h>
#import <AVFAudio/AVFAudio.h>
#import <AppKit/AppKit.h>
#include "audio_shim.h"
#include <stdlib.h>
#include <math.h>
#include <stdatomic.h>
#ifndef M_PI
#define M_PI 3.14159265358979323846
#endif

@interface BloodAudioPlayer : NSObject {
@public
    float _visBands[8];
    float _visLevel;
}
@property (nonatomic, strong) AVPlayer *player;
@property (nonatomic, strong) AVAudioFile *visFile;
@property (nonatomic, assign) int32_t finished;
@end

@implementation BloodAudioPlayer
- (instancetype)init {
    if ((self = [super init])) {
        _player = [[AVPlayer alloc] init];
        _finished = 0;
        _visBands[0] = 0.0f;
        for (int i = 0; i < 8; i++) _visBands[i] = 0.0f;
        _visLevel = 0.0f;
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(itemDidFinish:)
            name:AVPlayerItemDidPlayToEndTimeNotification object:nil];
    }
    return self;
}
- (void)itemDidFinish:(NSNotification *)note {
    (void)note;
    self.finished = 1;
}
- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [_player pause];
}
@end

static BloodAudioPlayer *cast(int64_t h) { return (__bridge BloodAudioPlayer *)(void *)(uintptr_t)h; }

int64_t blood_audio_player_create(void) {
    BloodAudioPlayer *p = [[BloodAudioPlayer alloc] init];
    return (int64_t)(uintptr_t)(__bridge_retained void *)p;
}
void blood_audio_player_destroy(int64_t h) {
    if (!h) return;
    BloodAudioPlayer *p = (__bridge_transfer BloodAudioPlayer *)(void *)(uintptr_t)h;
    (void)p;
}
static NSString *blood_audio_nsstring(const uint8_t *s, size_t n) {
    if (!s || n == 0) return @"";
    return [[NSString alloc] initWithBytes:s length:n encoding:NSUTF8StringEncoding];
}

void blood_audio_set_url(int64_t h, const uint8_t *url, size_t url_len,
                         const uint8_t *auth, size_t auth_len) {
    BloodAudioPlayer *p = cast(h);
    if (!p || !url || url_len == 0) return;
    NSString *url_str = blood_audio_nsstring(url, url_len);
    NSString *auth_str = blood_audio_nsstring(auth, auth_len);
    if (!url_str) return;
    NSURL *u = [NSURL URLWithString:url_str];
    if (!u) return;
    AVURLAsset *asset;
    if (auth_str.length > 0) {
        NSDictionary *opts = @{@"AVURLAssetHTTPHeaderFieldsKey": @{@"Authorization": auth_str}};
        asset = [[AVURLAsset alloc] initWithURL:u options:opts];
    } else {
        asset = [AVURLAsset URLAssetWithURL:u options:nil];
    }
    AVPlayerItem *item = [AVPlayerItem playerItemWithAsset:asset];
    p.finished = 0;
    p.visFile = nil;
    [p.player replaceCurrentItemWithPlayerItem:item];
}
void blood_audio_set_path(int64_t h, const uint8_t *path, size_t path_len) {
    BloodAudioPlayer *p = cast(h);
    if (!p || !path || path_len == 0) return;
    NSString *path_str = blood_audio_nsstring(path, path_len);
    if (!path_str) return;
    NSURL *u = [NSURL fileURLWithPath:path_str];
    AVURLAsset *asset = [AVURLAsset URLAssetWithURL:u options:nil];
    AVPlayerItem *item = [AVPlayerItem playerItemWithAsset:asset];
    p.finished = 0;
    [p.player replaceCurrentItemWithPlayerItem:item];
    p.visFile = nil;
    NSError *verr = nil;
    p.visFile = [[AVAudioFile alloc] initForReading:u commonFormat:AVAudioPCMFormatFloat32 interleaved:NO error:&verr];
    for (int i = 0; i < 8; i++) p->_visBands[i] = 0.0f;
    p->_visLevel = 0.0f;
}

void blood_audio_play(int64_t h) {
    BloodAudioPlayer *p = cast(h);
    if (!p) return;
    if (p.finished) { p.finished = 0; [p.player seekToTime:kCMTimeZero]; }
    [p.player play];
}
void blood_audio_pause(int64_t h) {
    BloodAudioPlayer *p = cast(h);
    if (p) [p.player pause];
}
void blood_audio_toggle(int64_t h) {
    BloodAudioPlayer *p = cast(h);
    if (!p) return;
    if (p.player.rate > 0) { [p.player pause]; }
    else { if (p.finished) { p.finished = 0; [p.player seekToTime:kCMTimeZero]; } [p.player play]; }
}
double blood_audio_duration_secs(int64_t h) {
    BloodAudioPlayer *p = cast(h);
    if (!p || !p.player.currentItem) return 0.0;
    CMTime d = p.player.currentItem.duration;
    if (CMTIME_IS_INVALID(d) || CMTIME_IS_INDEFINITE(d)) return 0.0;
    double s = CMTimeGetSeconds(d);
    return isfinite(s) ? s : 0.0;
}
double blood_audio_position_secs(int64_t h) {
    BloodAudioPlayer *p = cast(h);
    if (!p) return 0.0;
    double s = CMTimeGetSeconds(p.player.currentTime);
    return isfinite(s) ? s : 0.0;
}
void blood_audio_seek_secs(int64_t h, double secs) {
    BloodAudioPlayer *p = cast(h);
    if (!p) return;
    [p.player seekToTime:CMTimeMakeWithSeconds(secs, 600)];
    p.finished = 0;
}
void blood_audio_set_volume(int64_t h, double vol) {
    BloodAudioPlayer *p = cast(h);
    if (p) p.player.volume = (float)vol;
}
int32_t blood_audio_is_playing(int64_t h) {
    BloodAudioPlayer *p = cast(h);
    return (p && p.player.rate > 0.0f) ? 1 : 0;
}
int32_t blood_audio_did_finish(int64_t h) {
    BloodAudioPlayer *p = cast(h);
    return (p && p.finished) ? 1 : 0;
}

// --- audio visualization: 8-band spectrum from the file around the playhead --------
int32_t blood_audio_update_spectrum(int64_t h) {
    BloodAudioPlayer *p = cast(h);
    if (!p) return 0;
    for (int i = 0; i < 8; i++) p->_visBands[i] *= 0.72f;
    p->_visLevel *= 0.72f;
    if (!p.visFile || !p.player.currentItem || p.player.rate <= 0.0f) return 0;
    double t = CMTimeGetSeconds(p.player.currentTime);
    if (!isfinite(t) || t < 0.0) return 0;
    AVAudioFramePosition total = p.visFile.length;
    double sr = p.visFile.processingFormat.sampleRate;
    if (sr <= 0.0 || total <= 0) return 0;
    const AVAudioFrameCount N = 1024;
    AVAudioFramePosition frame = (AVAudioFramePosition)(t * sr);
    if (frame < 0) frame = 0;
    if (frame + N > total) {
        if (total > N) frame = total - N; else return 0;
    }
    NSError *err = nil;
    p.visFile.framePosition = frame;
    AVAudioPCMBuffer *buf = [[AVAudioPCMBuffer alloc] initWithPCMFormat:p.visFile.processingFormat frameCapacity:N];
    if (![p.visFile readIntoBuffer:buf error:&err]) return 0;
    AVAudioFrameCount got = buf.frameLength;
    if (got == 0 || !buf.floatChannelData || !buf.floatChannelData[0]) return 0;
    float *data = buf.floatChannelData[0];
    double fmin = 60.0;
    double fmax = sr * 0.45;
    if (fmax > 12000.0) fmax = 12000.0;
    if (fmax < 2000.0) fmax = 2000.0;
    int M = got < 512 ? (int)got : 512;
    double sum = 0.0;
    for (int b = 0; b < 8; b++) {
        double fc = fmin * pow(fmax / fmin, (b + 0.5) / 8.0);
        double w = 2.0 * M_PI * fc / sr;
        double re = 0.0, im = 0.0, wsum = 0.0;
        for (int i = 0; i < M; i++) {
            double win = 0.5 - 0.5 * cos(2.0 * M_PI * i / (double)(M > 1 ? M - 1 : 1));
            double v = (double)data[i] * win;
            double ang = w * i;
            re += v * cos(ang);
            im += v * sin(ang);
            wsum += win;
        }
        double amp = 2.0 * sqrt(re * re + im * im) / (wsum + 1e-9);
        double db = 20.0 * log10(amp + 1e-6);
        double norm = (db + 54.0) / 54.0;
        if (norm < 0.0) norm = 0.0;
        if (norm > 1.0) norm = 1.0;
        float old = p->_visBands[b];
        float sm = (float)norm;
        p->_visBands[b] = sm > old ? sm : (old * 0.72f + sm * 0.28f);
        sum += p->_visBands[b];
    }
    p->_visLevel = (float)(sum / 8.0);
    return 1;
}
double blood_audio_band(int64_t h, int32_t index) {
    BloodAudioPlayer *p = cast(h);
    if (!p || index < 0 || index >= 8) return 0.0;
    return (double)p->_visBands[index];
}
double blood_audio_level(int64_t h) {
    BloodAudioPlayer *p = cast(h);
    return p ? (double)p->_visLevel : 0.0;
}

// --- menu bar status item ---------------------------------------------------------
@interface BloodMenubarController : NSObject
@property (nonatomic, strong) NSStatusItem *item;
- (void)fire:(id)sender;
@end

static BloodMenubarController *g_menubar = nil;
static _Atomic int32_t g_menubar_event = 0;

@implementation BloodMenubarController
- (void)fire:(id)sender {
    NSEvent *ev = [NSApp currentEvent];
    BOOL right = NO;
    if (ev) {
        if (ev.type == NSEventTypeRightMouseUp || ev.type == NSEventTypeRightMouseDown) right = YES;
        if ((ev.modifierFlags & NSEventModifierFlagControl) != 0) right = YES;
    }
    if (!right) {
        atomic_store(&g_menubar_event, 1);
        return;
    }
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"So7o Music"];
    NSMenuItem *compact = [[NSMenuItem alloc] initWithTitle:@"Show Compact View" action:@selector(doCompact:) keyEquivalent:@""];
    compact.target = self;
    [menu addItem:compact];
    NSMenuItem *full = [[NSMenuItem alloc] initWithTitle:@"Show Full View" action:@selector(doFull:) keyEquivalent:@""];
    full.target = self;
    [menu addItem:full];
    NSMenuItem *hide = [[NSMenuItem alloc] initWithTitle:@"Hide Window" action:@selector(doHide:) keyEquivalent:@"h"];
    hide.target = self;
    [menu addItem:hide];
    [menu addItem:[NSMenuItem separatorItem]];
    NSMenuItem *quit = [[NSMenuItem alloc] initWithTitle:@"Quit So7o Music" action:@selector(doQuit:) keyEquivalent:@"q"];
    quit.target = self;
    [menu addItem:quit];
    NSView *view = (NSView *)sender;
    [menu popUpMenuPositioningItem:nil atLocation:NSMakePoint(0, view.bounds.size.height + 4) inView:view];
}
- (void)doCompact:(id)sender { atomic_store(&g_menubar_event, 6); }
- (void)doFull:(id)sender { atomic_store(&g_menubar_event, 7); }
- (void)doQuit:(id)sender { atomic_store(&g_menubar_event, 8); }
- (void)doHide:(id)sender { atomic_store(&g_menubar_event, 9); }
@end

// Menu-bar template icon: the Lucide cassette-tape glyph (ISC), drawn monochrome
// so macOS tints it for light/dark menu bars.
static NSImage *blood_menubar_image(void) {
    NSImage *img = [[NSImage alloc] initWithSize:NSMakeSize(18.0, 18.0)];
    [img lockFocus];
    [[NSColor blackColor] setStroke];
    NSBezierPath *p = [NSBezierPath bezierPath];
    p.lineWidth = 0.7;
    p.lineCapStyle = NSLineCapStyleRound;
    p.lineJoinStyle = NSLineJoinStyleRound;
    // 24x24 viewBox mapped to 18x18 with a bottom-left origin (0.75 scale,
    // y_shim = 18 - 0.75*y_svg): cassette tape as a John Lennon face
    // (round glasses, handlebar mustache with centre gap, beard).
    [p appendBezierPathWithRoundedRect:NSMakeRect(1.5, 3.0, 15.0, 12.0) xRadius:1.5 yRadius:1.5];
    // round glasses
    [p appendBezierPathWithOvalInRect:NSMakeRect(4.5, 9.0, 3.0, 3.0)];
    [p appendBezierPathWithOvalInRect:NSMakeRect(10.5, 9.0, 3.0, 3.0)];
    [p moveToPoint:NSMakePoint(7.5, 10.5)];
    [p lineToPoint:NSMakePoint(10.5, 10.5)];
    // mouth (M10 17.5h4)
    [p moveToPoint:NSMakePoint(7.5, 4.875)];
    [p lineToPoint:NSMakePoint(10.5, 4.875)];
    // right handlebar half: M13.5 14.5H16 a1.5 1.5 0 0 1 1.5 1.5 L18 19.5
    [p moveToPoint:NSMakePoint(10.125, 7.125)];
    [p lineToPoint:NSMakePoint(12.0, 7.125)];
    [p curveToPoint:NSMakePoint(13.125, 6.0) controlPoint1:NSMakePoint(12.62132, 7.125) controlPoint2:NSMakePoint(13.125, 6.62132)];
    [p lineToPoint:NSMakePoint(13.5, 3.375)];
    // left handlebar half: M10.5 14.5H8 a1.5 1.5 0 0 0 -1.5 1.5 L6 19.5
    [p moveToPoint:NSMakePoint(7.875, 7.125)];
    [p lineToPoint:NSMakePoint(6.0, 7.125)];
    [p curveToPoint:NSMakePoint(4.875, 6.0) controlPoint1:NSMakePoint(5.37868, 7.125) controlPoint2:NSMakePoint(4.875, 6.62132)];
    [p lineToPoint:NSMakePoint(4.5, 3.375)];
    [p stroke];
    [img unlockFocus];
    img.template = YES;
    [img setSize:NSMakeSize(18.0, 18.0)];
    return img;
}

int64_t blood_menubar_create(void) {
    if (g_menubar) return (int64_t)(uintptr_t)(__bridge void *)g_menubar;
    if (![NSThread isMainThread]) return 0;
    BloodMenubarController *mb = [[BloodMenubarController alloc] init];
    NSStatusItem *item = [[NSStatusBar systemStatusBar] statusItemWithLength:NSVariableStatusItemLength];
    mb.item = item;
    NSStatusBarButton *button = item.button;
    button.image = blood_menubar_image();
    button.imagePosition = NSImageOnly;
    button.toolTip = @"So7o Music";
    button.target = mb;
    button.action = @selector(fire:);
    [button sendActionOn:(NSEventMaskLeftMouseUp | NSEventMaskRightMouseUp)];
    g_menubar = mb;
    atomic_store(&g_menubar_event, 0);
    return (int64_t)(uintptr_t)(__bridge void *)mb;
}
void blood_menubar_destroy(int64_t h) {
    (void)h;
    if (g_menubar) {
        [[NSStatusBar systemStatusBar] removeStatusItem:g_menubar.item];
        g_menubar = nil;
    }
}
int32_t blood_menubar_take_event(int64_t h) {
    (void)h;
    return atomic_exchange(&g_menubar_event, 0);
}

static NSWindow *blood_app_main_window(void) {
    for (NSWindow *w in NSApp.windows) {
        NSString *cls = NSStringFromClass([w class]);
        if ([cls containsString:@"StatusBar"]) continue;
        if (!w.contentView) continue;
        if ((w.styleMask & NSWindowStyleMaskTitled) != 0) return w;
    }
    return nil;
}
int32_t blood_menubar_place_window(int64_t h, double width, double height) {
    (void)h;
    if (!g_menubar || !g_menubar.item.button.window) return 0;
    NSWindow *win = blood_app_main_window();
    if (!win) return 0;
    NSWindow *bar_win = g_menubar.item.button.window;
    NSScreen *screen = bar_win.screen ? bar_win.screen : NSScreen.mainScreen;
    if (!screen) return 0;
    NSRect vf = screen.visibleFrame;
    NSRect bar = bar_win.frame;
    double hh = height;
    if (hh > vf.size.height - 12.0) hh = vf.size.height - 12.0;
    if (hh < 320.0) hh = 320.0;
    double top = vf.origin.y + vf.size.height - 4.0;
    double x = bar.origin.x + bar.size.width * 0.5 - width * 0.5;
    double min_x = vf.origin.x + 8.0;
    double max_x = vf.origin.x + vf.size.width - width - 8.0;
    if (max_x < min_x) max_x = min_x;
    if (x > max_x) x = max_x;
    if (x < min_x) x = min_x;
    double y = top - hh;
    if (y < vf.origin.y + 6.0) y = vf.origin.y + 6.0;
    NSRect frame = NSMakeRect(x, y, width, hh);
    [win setFrame:frame display:YES];
    return 1;
}

int32_t blood_menubar_center_window(int64_t h, double width, double height) {
    (void)h;
    NSWindow *win = blood_app_main_window();
    if (!win) return 0;
    NSScreen *screen = win.screen ? win.screen : NSScreen.mainScreen;
    if (!screen) return 0;
    NSRect vf = screen.visibleFrame;
    double hh = height;
    if (hh > vf.size.height - 8.0) hh = vf.size.height - 8.0;
    double x = vf.origin.x + (vf.size.width - width) * 0.5;
    double y = vf.origin.y + (vf.size.height - hh) * 0.5;
    [win setFrame:NSMakeRect(x, y, width, hh) display:YES];
    return 1;
}
