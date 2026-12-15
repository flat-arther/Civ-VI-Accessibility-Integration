// CAI macOS speech: the system voice, spoken by the mod itself as a gapless
// queue.
//
// Each line is rendered offline through AVSpeechSynthesizer
// (writeUtterance:toBufferCallback:) and played back to back on an
// AVAudioPlayerNode of our own, because AVSpeech's own playback queue leaves
// 120 to 250 ms of silence between utterances. See speech.mm for the design.
// Voice and rate are the ones set under System Settings, Accessibility,
// Spoken Content, read once at init; the mod has no settings of its own for
// them.
//
// Every function is safe to call from any thread. None of them blocks on
// audio or on the synthesizer.
#pragma once

#include <stdbool.h>
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

// Read the Spoken Content voice and rate and start the audio engine. If the
// engine cannot start, lines go to AVSpeech's own queue instead, with its
// gaps. False only if AVSpeech itself cannot be reached. Idempotent.
bool cai_speech_init(void);

// Stop playback, abandon any render in flight, and release the engine.
void cai_speech_shutdown(void);

// Queue a line. With interrupt, everything queued or playing is dropped first,
// which also happens for empty or whitespace-only text; such text is then
// not queued, so an interrupt with an empty line is a plain stop.
void cai_speech_say(const char* utf8, bool interrupt);

// Drop everything queued or playing.
void cai_speech_stop(void);

// cai_speech_stop for a caller that must not wait, the key monitor on the
// main thread: when another thread holds one of the stream's locks, nothing
// is done and false is returned.
bool cai_speech_try_stop(void);

// True while a line is queued, being rendered, or still playing (including
// the short gap after it).
bool cai_speech_is_speaking(void);

// What init set up, for the log: the voice, the rate, and which queue.
// Copied into the caller's buffer and truncated to fit.
void cai_speech_describe(char* buffer, size_t size);

// Optional: route log lines somewhere other than stderr. Pass NULL for stderr.
// The line is a NUL-terminated UTF-8 string without a trailing newline or
// timestamp; it is only valid for the duration of the call. Called from any
// thread. WARNING lines report a failure or a dropped line; INFO lines trace
// the normal flow of a render.
typedef enum { CAI_SPEECH_LOG_INFO = 0, CAI_SPEECH_LOG_WARNING = 1 } cai_speech_log_level;
typedef void (*cai_speech_log_fn)(cai_speech_log_level level, const char* line);
void cai_speech_set_log(cai_speech_log_fn fn);

#ifdef __cplusplus
}
#endif
