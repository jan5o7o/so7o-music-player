#ifndef BLOOD_AUDIO_SHIM_H
#define BLOOD_AUDIO_SHIM_H
#include <stdint.h>
#include <stddef.h>

/* One AVPlayer-backed audio session. Pointers are opaque handles (0 = none). */
int64_t blood_audio_player_create(void);
void blood_audio_player_destroy(int64_t h);
void blood_audio_set_url(int64_t h, const uint8_t *url, size_t url_len,
                         const uint8_t *auth, size_t auth_len);
/* Play a local file path (mp3/flac) directly from disk. */
void blood_audio_set_path(int64_t h, const uint8_t *path, size_t path_len);
void blood_audio_play(int64_t h);
void blood_audio_pause(int64_t h);
void blood_audio_toggle(int64_t h);
double blood_audio_duration_secs(int64_t h);
double blood_audio_position_secs(int64_t h);
void blood_audio_seek_secs(int64_t h, double secs);
void blood_audio_set_volume(int64_t h, double vol);
int32_t blood_audio_is_playing(int64_t h);
int32_t blood_audio_did_finish(int64_t h);
/* Audio visualization: cached 8-band spectrum + overall level, synced to the playhead. */
int32_t blood_audio_update_spectrum(int64_t h);
double blood_audio_band(int64_t h, int32_t index);
double blood_audio_level(int64_t h);

/* Menu-bar status item (opaque handle; events are polled on the main thread). */
int64_t blood_menubar_create(void);
void blood_menubar_destroy(int64_t h);
int32_t blood_menubar_take_event(int64_t h);
int32_t blood_menubar_place_window(int64_t h, double width, double height);
int32_t blood_menubar_center_window(int64_t h, double width, double height);
#endif
