// Who speaks for the mod on macOS: the mod's own system voice (speech.mm).
#include "speechRouter.h"
#include "cai.h"
#include "speech.h"
#include <mutex>

namespace {
std::mutex g_mutex;
bool g_tried = false;
bool g_systemVoice = false;

void SpeechLog(cai_speech_log_level level, const char* line) {
    if (level >= CAI_SPEECH_LOG_WARNING) Log("[speech] %s", line);
    else LogDebug("[speech] %s", line);
}
}

namespace speech {
void EnsureActive() {
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_tried) return;
    g_tried = true;
    cai_speech_set_log(SpeechLog);
    g_systemVoice = cai_speech_init();
    if (!g_systemVoice) {
        Log("speech: no speech is available (the system voice failed)");
        return;
    }
    char description[256];
    cai_speech_describe(description, sizeof description);
    Log("speech: system voice, %s", description);
}

void Say(const char* text, bool interrupt) {
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_systemVoice) cai_speech_say(text, interrupt);
}

void Stop() {
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_systemVoice) cai_speech_stop();
}

bool IsSpeaking() {
    std::lock_guard<std::mutex> lock(g_mutex);
    return g_systemVoice && cai_speech_is_speaking();
}

std::string ActiveName() {
    std::lock_guard<std::mutex> lock(g_mutex);
    return g_systemVoice ? "System voice" : "";
}
}
