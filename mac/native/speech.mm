// CAI macOS speech: the system voice as a gapless queue. See speech.h.
//
// - AVSpeechSynthesizer never plays audio here. Each line is rendered with
//   writeUtterance:toBufferCallback:, which delivers AVAudioPCMBuffer chunks
//   in the voice's native format (Eloquence 16 kHz, compact voices 22.05 kHz)
//   in a fraction of the line's playing time. Channel 0 is collected, the
//   silence AVSpeech leaves around the line is trimmed, the edges are faded
//   over a few milliseconds so a line that ends mid-waveform does not click,
//   and the result plus 50 ms of silence is scheduled on an
//   AVAudioPlayerNode attached to our own AVAudioEngine. The player plays
//   scheduled buffers back to back, so consecutive lines have no gap beyond
//   that 50 ms. The voice plays at its own loudness.
//
// - The audio of a line is complete when the synthesizer's delegate hears
//   didFinishSpeechUtterance, not at the first zero-frame buffer. AVSpeech
//   splits a text longer than about 200 characters at sentence ends and
//   delivers a zero-frame buffer after each piece (measured December 2026,
//   macOS 27: a 365-character line gave 19.5 s of audio with a zero-frame
//   buffer at 12.3 s), so ending there would drop everything after the first
//   piece. A nil buffer also ends a render, and promises no further
//   callbacks. Until the delegate has been heard once, a zero-frame buffer
//   followed by kZeroQuietSeconds without progress also ends a render, in
//   case the delegate is never called; once it has, only the stall timeout
//   does. The quiet must be long: the next piece of a long text can take more
//   than a second to start on a slow voice or a busy Mac.
//
// - One render is in flight at a time; further lines wait in a pending queue.
//   A render cannot be aborted (stopSpeakingAtBoundary: does not touch a
//   write), so an interrupt "retires" the render in flight together with its
//   synthesizer, and a fresh synthesizer takes the next line at once. A
//   render that finished without its nil buffer is retired the same way
//   rather than its synthesizer reused. A retired synthesizer is released
//   once AVSpeech can send it nothing more (the nil buffer arrived, or the
//   render has been quiet past the stall timeout), on the main queue:
//   releasing one from another thread while AVSpeech was still inside the
//   write's completion crashed the game inside the TextToSpeech framework.
//   The player node's stop discards its scheduled buffers, which is the
//   audible half of the interrupt.
//
// - Threading: Lua calls in on a game thread, and AVSpeech delivers its
//   buffer callbacks and delegate calls on the main dispatch queue. A
//   callback only touches the Render it was created for, under that Render's
//   own mutex, and hands the end of a render to a private serial dispatch
//   queue, which trims, schedules and starts the next render under the
//   stream's mutex. The public API takes the same mutex. No code here waits
//   for the main run loop. A timer on the serial queue ends renders whose
//   delegate stays silent and abandons stalled ones.
//
// - If the audio engine cannot start, or a synthesizer cannot be created,
//   lines go to AVSpeech's own queue instead, with its gaps.
//
// - Every entry point wraps its work in @autoreleasepool, because the game
//   thread that calls us may not drain one.

#import <AVFoundation/AVFoundation.h>
#import <AppKit/AppKit.h>
#import <Foundation/Foundation.h>

#include <atomic>
#include <chrono>
#include <cstdarg>
#include <cstdio>
#include <cstring>
#include <deque>
#include <memory>
#include <mutex>
#include <string>
#include <vector>

#include "speech.h"
#include "speech_samples.h"

namespace {

#ifndef CAI_SPEECH_INITIAL_RATE
#define CAI_SPEECH_INITIAL_RATE 22050       // build with another value to force the reconnect path in a test
#endif
constexpr double kInitialRate = CAI_SPEECH_INITIAL_RATE; // the player's format until the first render says otherwise
constexpr float kGapSeconds = 0.05f;        // silence between utterances, as a screen reader would pause
constexpr double kStallTimeoutSeconds = 5;  // a render that delivers nothing for this long is abandoned
constexpr double kZeroQuietSeconds = 3;     // after a zero-frame buffer, this long without progress ends a render while the delegate is unproven
constexpr double kSlowRenderSeconds = 2;    // a render slower than this is noted in the log
constexpr double kMainQueueWarnSeconds = 2; // how long after init an undrained main queue is worth a warning
constexpr int64_t kTickNanos = NSEC_PER_SEC / 4; // the timer period

using Clock = std::chrono::steady_clock;

// ---- logging ----

std::atomic<cai_speech_log_fn> g_logFn{nullptr};
const Clock::time_point g_epoch = Clock::now();

double NowMs() {
    return std::chrono::duration<double, std::milli>(Clock::now() - g_epoch).count();
}

// The host's callback gets the bare line and stamps it itself; without a
// callback the line goes to stderr with the milliseconds since load.
void LogV(cai_speech_log_level level, const char* fmt, va_list args) {
    char body[1024];
    vsnprintf(body, sizeof body, fmt, args);
    if (cai_speech_log_fn fn = g_logFn.load()) {
        fn(level, body);
    } else {
        fprintf(stderr, "[%9.1f ms] %s%s\n", NowMs(), level >= CAI_SPEECH_LOG_WARNING ? "warning: " : "", body);
        fflush(stderr);
    }
}
// The normal flow of a render.
void Log(const char* fmt, ...) __attribute__((format(printf, 1, 2)));
void Log(const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    LogV(CAI_SPEECH_LOG_INFO, fmt, args);
    va_end(args);
}
// A failure or a dropped line.
void Warn(const char* fmt, ...) __attribute__((format(printf, 1, 2)));
void Warn(const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    LogV(CAI_SPEECH_LOG_WARNING, fmt, args);
    va_end(args);
}

std::string ToStd(NSString* s) {
    return s ? std::string([s UTF8String] ?: "") : std::string();
}

// The delegate has ended a render, so it works on this Mac.
std::atomic<bool> g_finishHeard{false};

// ---- one utterance being rendered ----

struct Render {
    std::mutex mutex;
    std::vector<float> samples;
    double sampleRate = 0;
    std::string problem;              // set when the delivered audio is unusable
    std::atomic<bool> done{false};    // the audio is complete: the delegate reported the utterance finished, or the nil buffer arrived
    std::atomic<bool> ended{false};   // the nil buffer arrived: AVSpeech promises no further callbacks
    std::atomic<bool> sawZero{false}; // a zero-frame buffer arrived: the end of a piece of the text, maybe the last
    std::atomic<int> chunks{0};
    const void* utterance = nullptr;  // identity of the utterance being rendered, for the delegate
    id delegate = nil;                // the synthesizer's delegate, which holds the synthesizer only weakly
    const Clock::time_point started = Clock::now();
    std::atomic<Clock::time_point> lastProgress{Clock::now()};
    std::string text;                 // for the log only

    double SecondsSinceStart() const {
        return std::chrono::duration<double>(Clock::now() - started).count();
    }
    double SecondsSinceProgress() const {
        return std::chrono::duration<double>(Clock::now() - lastProgress.load()).count();
    }

    // AVSpeech is finished with the synthesizer.
    bool SynthesizerReleasable() const {
        return ended.load() || SecondsSinceProgress() > kStallTimeoutSeconds;
    }

    // The audio is complete; nothing more is written to the samples. Returns
    // true the first time.
    bool Close() {
        std::lock_guard<std::mutex> lock(mutex);
        return !done.exchange(true);
    }

    void Fail(const std::string& why) {
        std::lock_guard<std::mutex> lock(mutex);
        if (problem.empty()) problem = why;
    }

    // One buffer from AVSpeech. Returns true when this buffer closed the audio.
    bool Append(AVAudioBuffer* buffer) {
        lastProgress.store(Clock::now());
        if (buffer == nil) {
            // Not documented, but the only sensible meaning of a nil buffer:
            // the render is over, nothing more is coming.
            ended.store(true);
            return Close();
        }
        if (![buffer isKindOfClass:[AVAudioPCMBuffer class]]) {
            Fail("AVSpeech delivered a buffer that is not PCM");
            return false;
        }
        AVAudioPCMBuffer* pcm = (AVAudioPCMBuffer*)buffer;
        AVAudioFrameCount frames = pcm.frameLength;
        if (frames == 0) {
            sawZero.store(true); // the end of one piece; more may follow
            return false;
        }

        AVAudioFormat* format = pcm.format;
        double rate = format.sampleRate;
        AVAudioChannelCount channels = format.channelCount;
        size_t stride = format.isInterleaved ? channels : 1;

        std::lock_guard<std::mutex> lock(mutex);
        // The audio was already closed; the stream's queue may be reading the
        // samples, so nothing after that is written.
        if (done.load()) return false;
        if (chunks++ == 0) {
            Log("render first chunk after %.0f ms: %u frames, %.0f Hz, %u ch (\"%s\")",
                SecondsSinceStart() * 1000, frames, rate, channels, text.c_str());
        }
        if (sampleRate <= 0) {
            sampleRate = rate;
        } else if (rate != sampleRate) {
            if (problem.empty()) problem = "sample rate changed within one utterance";
            return false;
        }
        size_t base = samples.size();
        samples.resize(base + frames);
        if (format.commonFormat == AVAudioPCMFormatFloat32 && pcm.floatChannelData) {
            const float* src = pcm.floatChannelData[0];
            for (AVAudioFrameCount i = 0; i < frames; i++) samples[base + i] = src[i * stride];
        } else if (format.commonFormat == AVAudioPCMFormatInt16 && pcm.int16ChannelData) {
            const int16_t* src = pcm.int16ChannelData[0];
            for (AVAudioFrameCount i = 0; i < frames; i++) samples[base + i] = src[i * stride] / 32768.0f;
        } else {
            samples.resize(base);
            if (problem.empty()) problem = "AVSpeech delivered a buffer in an unsupported sample format";
        }
        return false;
    }
};

using RenderPtr = std::shared_ptr<Render>;

struct Retired {
    AVSpeechSynthesizer* synth;
    RenderPtr render;
};

struct Stream;
void OnRenderEnded(const std::weak_ptr<Stream>& stream, const RenderPtr& render);

} // namespace

// The delegate of the synthesizer rendering one line: its end callbacks close
// that line's audio. The utterance must match too, because a synthesizer
// whose nil buffer came first is reused, and a late callback for its last
// utterance must not end the next one.
@interface CAISpeechFinish : NSObject <AVSpeechSynthesizerDelegate>
@end

@implementation CAISpeechFinish {
    std::weak_ptr<Render> _render;
    std::weak_ptr<Stream> _stream;
    dispatch_queue_t _queue;
}

- (instancetype)initWithRender:(const RenderPtr&)render stream:(std::weak_ptr<Stream>)stream queue:(dispatch_queue_t)queue {
    if ((self = [super init])) {
        _render = render;
        _stream = std::move(stream);
        _queue = queue;
    }
    return self;
}

- (void)finished:(AVSpeechUtterance*)utterance {
    RenderPtr render = _render.lock();
    if (!render || render->utterance != (__bridge const void*)utterance) return;
    g_finishHeard.store(true);
    if (!render->Close()) return;
    std::weak_ptr<Stream> stream = _stream;
    dispatch_async(_queue, ^{
        @autoreleasepool { OnRenderEnded(stream, render); }
    });
}

- (void)speechSynthesizer:(AVSpeechSynthesizer*)synthesizer didFinishSpeechUtterance:(AVSpeechUtterance*)utterance {
    [self finished:utterance];
}

- (void)speechSynthesizer:(AVSpeechSynthesizer*)synthesizer didCancelSpeechUtterance:(AVSpeechUtterance*)utterance {
    [self finished:utterance];
}
@end

namespace {

struct Pending {
    std::string text;
};

// ---- the stream ----

struct Stream : std::enable_shared_from_this<Stream> {
    std::mutex mutex;
    dispatch_queue_t queue = nullptr;    // serial: finishes renders, starts the next, runs the timer
    dispatch_source_t timer = nullptr;

    AVAudioEngine* engine = nil;         // nil when the engine could not start: lines go to direct
    AVAudioPlayerNode* player = nil;
    AVAudioFormat* format = nil;         // float32 mono at formatRate: the player's connection to the mixer
    double formatRate = 0;
    std::vector<float> gap;              // kGapSeconds of silence at formatRate

    AVSpeechSynthesizer* synth = nil;    // renders now, or nil until the next render needs one; never speaks aloud
    RenderPtr inFlight;
    std::vector<Retired> retired;
    std::deque<Pending> pending;
    bool broken = false;                 // no renderer can be made: lines go to direct
    bool warnedNoFinish = false;

    // AVSpeech's own queue, for when the stream cannot be used.
    AVSpeechSynthesizer* direct = nil;

    std::string voiceId;                 // the Spoken Content voice; empty for AVSpeech's default
    AVSpeechSynthesisVoice* voice = nil; // resolved from voiceId at init
    float rate = 0.5f;                   // AVSpeech's [0, 1] scale

    int linesEnqueued = 0;
    int linesScheduled = 0;

    // Buffers scheduled on the player and not yet played back, for
    // cai_speech_is_speaking. Shared with the completion blocks, which may
    // outlive the stream; the generation lets a stop discard the blocks of
    // buffers it threw away.
    struct PlayState { std::atomic<int> outstanding{0}; std::atomic<uint64_t> generation{0}; };
    std::shared_ptr<PlayState> play = std::make_shared<PlayState>();

    // AVSpeech delivers its callbacks on the main dispatch queue, so the host
    // must drain it. A canary dispatched at init tells the log whether it does.
    std::shared_ptr<std::atomic<bool>> mainQueueDrained = std::make_shared<std::atomic<bool>>(false); // shared: the canary may outlive the stream
    bool mainQueueWarned = false;
    const Clock::time_point created = Clock::now();

    bool Streamed() const { return engine != nil && !broken; }
};

std::mutex g_api;                        // held by every public entry point; orders shutdown against the rest
std::shared_ptr<Stream> g_stream;        // set between init and shutdown; guarded by g_api
// Synthesizers whose render was still in flight at shutdown. Their callbacks
// may still run, so they are kept alive for the rest of the process rather
// than freed under a callback: a few hundred bytes each, only at shutdown
// while something was rendering.
std::vector<AVSpeechSynthesizer*> g_abandonedSynths;

// Stop the player and forget its scheduled buffers. Caller holds s.mutex.
void StopPlayer(Stream& s) {
    if (!s.player) return;
    s.play->generation.fetch_add(1);
    s.play->outstanding.store(0);
    [s.player stop];
}

AVSpeechUtterance* MakeUtterance(Stream& s, const std::string& text) {
    NSString* string = [NSString stringWithUTF8String:text.c_str()];
    if (!string) {
        Warn("line is not valid UTF-8; dropping it");
        return nil;
    }
    AVSpeechUtterance* utterance = [AVSpeechUtterance speechUtteranceWithString:string];
    if (!utterance) {
        Warn("AVSpeechUtterance returned nil; dropping the line");
        return nil;
    }
    if (s.voice) utterance.voice = s.voice;
    utterance.rate = s.rate;
    return utterance;
}

// Speak through AVSpeech's own queue: the fallback when the stream cannot be used.
void Utter(Stream& s, const std::string& text) {
    if (AVSpeechUtterance* utterance = MakeUtterance(s, text)) [s.direct speakUtterance:utterance];
}

// ---- playback ----

// Connect the player to the mixer in float32 mono at sampleRate, replacing any earlier connection.
bool Connect(Stream& s, double sampleRate) {
    AVAudioFormat* format = [[AVAudioFormat alloc] initStandardFormatWithSampleRate:sampleRate channels:1];
    if (!format) {
        Warn("AVAudioFormat init returned nil for %.0f Hz", sampleRate);
        return false;
    }
    if (s.format) [s.engine disconnectNodeOutput:s.player];
    s.format = format;
    s.formatRate = sampleRate;
    s.gap.assign((size_t)(kGapSeconds * sampleRate), 0.0f);
    [s.engine connect:s.player to:s.engine.mainMixerNode format:format];
    Log("player connected to mixer at %.0f Hz mono", sampleRate);
    return true;
}

// Fade the samples' edges, copy them plus the gap into an AVAudioPCMBuffer
// and queue it on the player node, which plays it after whatever it already
// holds. Caller holds s.mutex.
void Schedule(Stream& s, std::vector<float>& trimmed, double sampleRate, const std::string& text) {
    if (trimmed.empty()) return;

    // The engine stops on its own after an output device change; bring it back
    // first. Scheduling on a node whose engine is not running raises an
    // Objective-C exception.
    if (!s.engine.isRunning) {
        // Whatever the player still held was lost with the engine, and its
        // completion handlers may never fire; forget those buffers so the
        // outstanding count does not keep IsSpeaking true.
        StopPlayer(s);
        NSError* error = nil;
        if (![s.engine startAndReturnError:&error]) {
            Warn("AVAudioEngine failed to restart (%s); dropping the line", ToStd(error.localizedDescription).c_str());
            return;
        }
        Log("AVAudioEngine restarted");
    }

    // A voice with another native rate: the player's buffers must match its
    // connection, so reconnect. Whatever the old voice still had queued is dropped.
    if (sampleRate != s.formatRate) {
        StopPlayer(s);
        if (!Connect(s, sampleRate)) return;
    }

    speech::samples::FadeEdges(trimmed, sampleRate);
    AVAudioFrameCount frames = (AVAudioFrameCount)(trimmed.size() + s.gap.size());
    AVAudioPCMBuffer* buffer = [[AVAudioPCMBuffer alloc] initWithPCMFormat:s.format frameCapacity:frames];
    if (!buffer || !buffer.floatChannelData) {
        Warn("AVAudioPCMBuffer init failed for %u frames", frames);
        return;
    }
    float* channel = buffer.floatChannelData[0];
    memcpy(channel, trimmed.data(), trimmed.size() * sizeof(float));
    memcpy(channel + trimmed.size(), s.gap.data(), s.gap.size() * sizeof(float));
    buffer.frameLength = frames;

    int lineNo = ++s.linesScheduled;
    std::shared_ptr<Stream::PlayState> play = s.play;
    uint64_t generation = play->generation.load();
    play->outstanding.fetch_add(1);
    @try {
        [s.player scheduleBuffer:buffer
              completionCallbackType:AVAudioPlayerNodeCompletionDataPlayedBack
                   completionHandler:^(AVAudioPlayerNodeCompletionCallbackType type) {
                       if (play->generation.load() == generation) {
                           play->outstanding.fetch_sub(1);
                           Log("played back line %d (\"%s\")", lineNo, text.c_str());
                       } else {
                           Log("discarded line %d (\"%s\")", lineNo, text.c_str());
                       }
                   }];
        [s.player play]; // idempotent while playing; needed after a stop or an engine restart
    } @catch (NSException* ex) {
        if (play->generation.load() == generation) play->outstanding.fetch_sub(1);
        Warn("scheduleBuffer raised %s: %s", ToStd(ex.name).c_str(), ToStd(ex.reason).c_str());
        return;
    }
    Log("scheduled line %d: %.0f ms of speech + %.0f ms gap at %.0f Hz (\"%s\")",
        lineNo, trimmed.size() / sampleRate * 1000, kGapSeconds * 1000, sampleRate, text.c_str());
}

// ---- rendering ----

void StartNextLocked(Stream& s);

// Hand a synthesizer's last reference to the main queue. The block owns it
// until it has run, so the object is freed on the main thread, after whatever
// AVSpeech still had queued there.
void ReleaseOnMainQueue(AVSpeechSynthesizer* synth) {
    if (!synth) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        @autoreleasepool { (void)synth; }
    });
}

// Release retired synthesizers AVSpeech is finished with. Caller holds s.mutex.
void Reap(Stream& s) {
    for (size_t i = s.retired.size(); i-- > 0;) {
        Retired& r = s.retired[i];
        if (!r.render->SynthesizerReleasable()) continue;
        Log("reaped a retired render (\"%s\", %d chunks%s)", r.render->text.c_str(), r.render->chunks.load(),
            r.render->ended.load() ? ", ended" : ", quiet past the stall timeout");
        ReleaseOnMainQueue(r.synth);
        s.retired.erase(s.retired.begin() + (long)i);
    }
}

// Move the render in flight and its synthesizer to the retired list; the
// next render gets a new synthesizer. Caller holds s.mutex.
void RetireLocked(Stream& s) {
    if (!s.inFlight) return;
    s.retired.push_back(Retired{ s.synth, s.inFlight });
    s.inFlight = nullptr;
    s.synth = nil;
}

// Drop everything queued, rendering or playing. Caller holds s.mutex. An idle
// stream is left untouched: the key monitor calls this on every key press.
void StopLocked(Stream& s) {
    if (!s.Streamed()) {
        if (s.direct.isSpeaking) [s.direct stopSpeakingAtBoundary:AVSpeechBoundaryImmediate];
        return;
    }
    if (!s.inFlight && s.pending.empty() && s.play->outstanding.load() == 0) return;
    Log("stop: dropping %zu pending line(s)%s", s.pending.size(), s.inFlight ? " and the render in flight" : "");
    s.pending.clear();
    if (s.inFlight) Log("retiring the render in flight (\"%s\")", s.inFlight->text.c_str());
    RetireLocked(s);
    StopPlayer(s);
}

// Schedule a render whose audio is complete. Its synthesizer is kept for the
// next line only if the nil buffer has arrived; otherwise a trailing callback
// could still come, so the synthesizer is retired with the render. Caller
// holds s.mutex.
void FinishLocked(Stream& s, const RenderPtr& render) {
    s.inFlight = nullptr;
    if (!render->ended.load()) {
        s.retired.push_back(Retired{ s.synth, render });
        s.synth = nil;
    }
    double seconds = render->SecondsSinceStart();
    std::vector<float> trimmed;
    double sampleRate;
    {
        std::lock_guard<std::mutex> lock(render->mutex);
        Log("render done after %.0f ms: %zu frames in %d chunks at %.0f Hz (\"%s\")%s",
            seconds * 1000, render->samples.size(), render->chunks.load(), render->sampleRate,
            render->text.c_str(), seconds > kSlowRenderSeconds ? " (slow)" : "");
        if (!render->problem.empty()) {
            Warn("rendered speech unusable: %s", render->problem.c_str());
            return;
        }
        sampleRate = render->sampleRate;
        if (render->samples.empty() || sampleRate <= 0) {
            Warn("render delivered no audio; nothing to play");
            return;
        }
        trimmed = speech::samples::Trim(render->samples.data(), render->samples.size(), sampleRate);
    }
    if (trimmed.empty()) {
        Warn("render delivered only silence; nothing to play");
        return;
    }
    Schedule(s, trimmed, sampleRate, render->text);
}

void StartNextLocked(Stream& s) {
    while (!s.inFlight && !s.pending.empty() && !s.broken) {
        if (!s.synth) {
            s.synth = [[AVSpeechSynthesizer alloc] init];
            if (!s.synth) {
                Warn("AVSpeechSynthesizer init returned nil; speaking through AVSpeech directly from now on");
                s.broken = true;
                break;
            }
        }
        Pending next = std::move(s.pending.front());
        s.pending.pop_front();
        AVSpeechUtterance* utterance = MakeUtterance(s, next.text);
        if (!utterance) continue;

        auto render = std::make_shared<Render>();
        render->text = next.text;
        render->utterance = (__bridge const void*)utterance;
        std::weak_ptr<Stream> stream = s.weak_from_this();
        dispatch_queue_t queue = s.queue;
        render->delegate = [[CAISpeechFinish alloc] initWithRender:render stream:stream queue:queue];
        s.synth.delegate = render->delegate;
        s.inFlight = render;
        Log("render start (\"%s\")", next.text.c_str());
        // The block owns a reference to its Render, so a late callback for a
        // retired render always finds a live object. It never takes s.mutex:
        // the end-of-render work is handed to the serial queue instead, which
        // also makes a synchronous callback from inside writeUtterance safe.
        [s.synth writeUtterance:utterance toBufferCallback:^(AVAudioBuffer* buffer) {
            @autoreleasepool {
                if (render->Append(buffer)) {
                    dispatch_async(queue, ^{
                        @autoreleasepool { OnRenderEnded(stream, render); }
                    });
                }
            }
        }];
    }
    // Lines that can no longer be rendered go to AVSpeech's own queue.
    if (s.broken) {
        while (!s.pending.empty()) {
            Utter(s, s.pending.front().text);
            s.pending.pop_front();
        }
    }
}

// Runs on s.queue when a render's audio is complete.
void OnRenderEnded(const std::weak_ptr<Stream>& stream, const RenderPtr& render) {
    std::shared_ptr<Stream> live = stream.lock();
    if (!live) return;
    Stream& s = *live;
    std::lock_guard<std::mutex> lock(s.mutex);
    Reap(s);
    if (s.inFlight == render) FinishLocked(s, render);
    StartNextLocked(s);
}

// Four times a second on s.queue: reap retired renders, end a render whose
// delegate stays silent, and abandon a stalled one.
void OnTick(Stream& s) {
    std::lock_guard<std::mutex> lock(s.mutex);
    Reap(s);
    if (!s.mainQueueDrained->load() && !s.mainQueueWarned &&
        std::chrono::duration<double>(Clock::now() - s.created).count() > kMainQueueWarnSeconds) {
        s.mainQueueWarned = true;
        Warn("the main dispatch queue has not drained since init; AVSpeech render callbacks arrive there and will not run until it does");
    }
    RenderPtr render = s.inFlight;
    if (!render) return;
    double quiet = g_finishHeard.load() ? kStallTimeoutSeconds : kZeroQuietSeconds;
    if (!render->done.load() && render->sawZero.load() && render->SecondsSinceProgress() > quiet) {
        if (!s.warnedNoFinish) {
            s.warnedNoFinish = true;
            Log("AVSpeech did not report a render finished; ending it by its silence");
        }
        render->Close();
    }
    if (render->done.load()) {
        FinishLocked(s, render);
    } else if (render->SecondsSinceProgress() > kStallTimeoutSeconds) {
        std::string problem;
        {
            std::lock_guard<std::mutex> renderLock(render->mutex);
            problem = render->problem;
        }
        Warn("a render stalled (\"%s\")%s%s; abandoning it", render->text.c_str(),
             problem.empty() ? "" : ": ", problem.c_str());
        RetireLocked(s);
    }
    StartNextLocked(s);
}

// ---- Spoken Content settings ----

// The Spoken Content voice from System Settings: NSSpeechSynthesizer.defaultVoice
// carries an identifier AVSpeech shares. Empty if none or AVSpeech lacks it.
// defaultVoice is deprecated since macOS 14, but AVSpeech offers nothing that
// reports the voice chosen in System Settings, and the class method still
// answers off the main thread.
std::string SpokenContentVoice() {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    std::string identifier = ToStd([NSSpeechSynthesizer defaultVoice]);
#pragma clang diagnostic pop
    if (identifier.empty()) {
        Log("macOS reports no default speech voice; AVSpeech's default stands in");
        return {};
    }
    if (![AVSpeechSynthesisVoice voiceWithIdentifier:[NSString stringWithUTF8String:identifier.c_str()]]) {
        Warn("AVSpeech has no voice for the Spoken Content identifier %s; its default stands in", identifier.c_str());
        return {};
    }
    return identifier;
}

// The Spoken Content rate for a voice, on AVSpeech's [0, 1] scale, or -1 when
// the preference is absent. It has no public accessor: it lives in the
// com.apple.Accessibility domain, readable through NSUserDefaults without any
// permission, under the key SpokenContentDefaultVoiceSelectionsByLanguage: an
// array alternating a language code with a dictionary holding voiceId and rate.
float SpokenContentRate(const std::string& identifier) {
    NSUserDefaults* defaults = [[NSUserDefaults alloc] initWithSuiteName:@"com.apple.Accessibility"];
    id selections = [defaults objectForKey:@"SpokenContentDefaultVoiceSelectionsByLanguage"];
    if (![selections isKindOfClass:[NSArray class]]) {
        Log("macOS has no Spoken Content voice selections; keeping the default rate");
        return -1.0f;
    }
    for (id entry in (NSArray*)selections) {
        if (![entry isKindOfClass:[NSDictionary class]]) continue;
        NSDictionary* dict = (NSDictionary*)entry;
        if (ToStd([dict[@"voiceId"] description]) != identifier) continue;
        id rateValue = dict[@"rate"];
        float rate = -1.0f;
        if ([rateValue isKindOfClass:[NSNumber class]]) {
            rate = [(NSNumber*)rateValue floatValue];
        } else if ([rateValue isKindOfClass:[NSString class]]) {
            // Stored as text ("0.9"), always with a period regardless of locale.
            char* end = nullptr;
            double parsed = strtod([(NSString*)rateValue UTF8String], &end);
            if (end && *end == '\0') rate = (float)parsed;
        }
        if (rate < 0.0f || rate > 1.0f) {
            Warn("Spoken Content rate for %s is unreadable: \"%s\"", identifier.c_str(), ToStd([rateValue description]).c_str());
            return -1.0f;
        }
        return rate;
    }
    Log("no Spoken Content rate stored for %s; keeping the default rate", identifier.c_str());
    return -1.0f;
}

// Start the engine and the timer. False, with the stream unusable, if the
// engine cannot start.
bool StartEngine(const std::shared_ptr<Stream>& s) {
    s->engine = [[AVAudioEngine alloc] init];
    s->player = [[AVAudioPlayerNode alloc] init];
    [s->engine attachNode:s->player];
    NSError* error = nil;
    if (!Connect(*s, kInitialRate) || ![s->engine startAndReturnError:&error]) {
        Warn("AVAudioEngine failed to start (%s); speaking through AVSpeech directly", ToStd(error.localizedDescription).c_str());
        s->engine = nil;
        s->player = nil;
        return false;
    }
    AVAudioFormat* out = [s->engine.outputNode outputFormatForBus:0];
    Log("AVAudioEngine started; output %.0f Hz, %u ch", out.sampleRate, out.channelCount);

    s->timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, s->queue);
    dispatch_source_set_timer(s->timer, dispatch_time(DISPATCH_TIME_NOW, kTickNanos), kTickNanos, kTickNanos / 4);
    std::weak_ptr<Stream> stream = s;
    dispatch_source_set_event_handler(s->timer, ^{
        @autoreleasepool {
            if (std::shared_ptr<Stream> live = stream.lock()) OnTick(*live);
        }
    });
    dispatch_resume(s->timer);

    std::shared_ptr<std::atomic<bool>> drained = s->mainQueueDrained;
    dispatch_async(dispatch_get_main_queue(), ^{
        drained->store(true);
        Log("main dispatch queue drained (canary ran%s)", [NSThread isMainThread] ? " on the main thread" : "");
    });
    return true;
}

} // namespace

// ---- C API ----

extern "C" {

void cai_speech_set_log(cai_speech_log_fn fn) {
    g_logFn.store(fn);
}

bool cai_speech_init(void) {
    std::lock_guard<std::mutex> api(g_api);
    if (g_stream) return true;
    @autoreleasepool {
        std::shared_ptr<Stream> s = std::make_shared<Stream>();
        s->direct = [[AVSpeechSynthesizer alloc] init];
        if (!s->direct) {
            Warn("AVSpeechSynthesizer init returned nil; the system voice is unavailable");
            return false;
        }
        s->voiceId = SpokenContentVoice();
        if (!s->voiceId.empty()) s->voice = [AVSpeechSynthesisVoice voiceWithIdentifier:[NSString stringWithUTF8String:s->voiceId.c_str()]];
        float rate = s->voiceId.empty() ? -1.0f : SpokenContentRate(s->voiceId);
        s->rate = rate >= 0.0f ? rate : 0.5f;
        s->queue = dispatch_queue_create("cai.speech", DISPATCH_QUEUE_SERIAL);
        StartEngine(s);
        g_stream = s;
        char description[256];
        snprintf(description, sizeof description, "%s at rate %.2f (%s)",
                 s->voiceId.empty() ? "AVSpeech default voice" : s->voiceId.c_str(), s->rate,
                 s->Streamed() ? "streamed" : "AVSpeech queue");
        Log("speech initialized: %s", description);
        return true;
    }
}

void cai_speech_shutdown(void) {
    std::lock_guard<std::mutex> api(g_api);
    std::shared_ptr<Stream> s = std::move(g_stream);
    if (!s) return;
    @autoreleasepool {
        {
            std::lock_guard<std::mutex> lock(s->mutex);
            s->pending.clear();
            RetireLocked(*s);
            StopPlayer(*s);
            [s->engine stop];
            [s->direct stopSpeakingAtBoundary:AVSpeechBoundaryImmediate];
            Reap(*s);
            for (Retired& r : s->retired) g_abandonedSynths.push_back(r.synth);
            if (!s->retired.empty()) Log("%zu render(s) still in flight at shutdown; left to finish on their own", s->retired.size());
            s->retired.clear();
            s->broken = true;
        }
        if (s->timer) dispatch_source_cancel(s->timer);
        // Drain the serial queue; a block that locked the stream after this
        // keeps it alive until it returns and finds it broken.
        dispatch_sync(s->queue, ^{});
        Log("speech shut down");
    }
}

void cai_speech_say(const char* utf8, bool interrupt) {
    if (!utf8) return;
    std::lock_guard<std::mutex> api(g_api);
    Stream* s = g_stream.get();
    if (!s) return;
    @autoreleasepool {
        std::string text(utf8);
        bool blank = true;
        for (unsigned char c : text) {
            if (c != ' ' && c != '\t' && c != '\r' && c != '\n') { blank = false; break; }
        }
        std::lock_guard<std::mutex> lock(s->mutex);
        if (interrupt) StopLocked(*s);
        if (blank) return;
        if (!s->Streamed()) {
            Utter(*s, text);
            return;
        }
        int lineNo = ++s->linesEnqueued;
        Log("enqueue line %d (\"%s\")%s", lineNo, text.c_str(), interrupt ? " [interrupt]" : "");
        s->pending.push_back(Pending{ std::move(text) });
        StartNextLocked(*s);
    }
}

void cai_speech_stop(void) {
    std::lock_guard<std::mutex> api(g_api);
    Stream* s = g_stream.get();
    if (!s) return;
    @autoreleasepool {
        std::lock_guard<std::mutex> lock(s->mutex);
        StopLocked(*s);
    }
}

bool cai_speech_try_stop(void) {
    std::unique_lock<std::mutex> api(g_api, std::try_to_lock);
    if (!api) return false;
    Stream* s = g_stream.get();
    if (!s) return true;
    @autoreleasepool {
        std::unique_lock<std::mutex> lock(s->mutex, std::try_to_lock);
        if (!lock) return false;
        StopLocked(*s);
    }
    return true;
}

bool cai_speech_is_speaking(void) {
    std::lock_guard<std::mutex> api(g_api);
    Stream* s = g_stream.get();
    if (!s) return false;
    std::lock_guard<std::mutex> lock(s->mutex);
    if (!s->Streamed()) return s->direct.isSpeaking;
    return s->inFlight != nullptr || !s->pending.empty() || s->play->outstanding.load() > 0;
}

void cai_speech_describe(char* buffer, size_t size) {
    if (!buffer || size == 0) return;
    buffer[0] = '\0';
    std::lock_guard<std::mutex> api(g_api);
    Stream* s = g_stream.get();
    if (!s) return;
    std::lock_guard<std::mutex> lock(s->mutex);
    snprintf(buffer, size, "%s at rate %.2f (%s)",
             s->voiceId.empty() ? "AVSpeech default voice" : s->voiceId.c_str(), s->rate,
             s->Streamed() ? "streamed" : "AVSpeech queue");
}

} // extern "C"
