#import <Foundation/Foundation.h>
#import <AVFoundation/AVFoundation.h>
#import <AVFAudio/AVFAudio.h>
#include "audio_shim.h"
#include <stdlib.h>

@interface BloodAudioPlayer : NSObject
@property (nonatomic, strong) AVPlayer *player;
@property (nonatomic, assign) int32_t finished;
@end

@implementation BloodAudioPlayer
- (instancetype)init {
    if ((self = [super init])) {
        _player = [[AVPlayer alloc] init];
        _finished = 0;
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
