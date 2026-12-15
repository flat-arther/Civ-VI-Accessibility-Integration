// Who speaks for the mod on macOS, chosen on the first line and again when
// the VoiceOver setting changes, in this order:
//
// 1. VoiceOver through Prism, when [Speech] SpeakThroughVoiceOver is on and
//    the VoiceOver process runs. VoiceOver is off by default because its
//    announcement API cannot queue, so one line can cut off the next, and
//    the mod's speech leans on a queue.
// 2. A Prism plugin backend. Every *.dylib under
//    ~/Library/Application Support/*/prism/ joins Prism's built-in backends,
//    and the plugin backend with the highest priority that initializes
//    speaks. Built-in backends are never picked here.
// 3. The mod's own system voice (speech.mm).
//
// Never Prism's "best" backend: its VoiceOver backend speaks through an
// AppleScript command that starts VoiceOver when it is not running, and it
// reports itself supported whether or not VoiceOver runs. VoiceOver is
// therefore picked by name, and only while its process runs; the mod never
// starts it.
#include "speechRouter.h"
#include "cai.h"
#include "speech.h"
#include <prism.h>
#include <algorithm>
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <dirent.h>
#include <mutex>
#include <set>
#include <string>
#include <vector>

namespace {
constexpr const char* kSection = "Speech";
constexpr const char* kKeyVoiceOver = "SpeakThroughVoiceOver";
constexpr const char* kVoiceOverPrefix = "VoiceOver";   // Prism's built-in VoiceOver backend

std::mutex g_mutex;
bool g_chosen = false;          // a choice has been made; reset by a change of the VoiceOver setting
bool g_preferVoiceOver = false; // the setting the current choice was made with
PrismContext* g_ctx = nullptr;
PrismBackend* g_backend = nullptr;
uint64_t g_features = 0;
std::string g_backendName;
bool g_systemVoice = false;

void PrismLog(void*, PrismLogLevel level, const char* source, const char* message) {
    if (level >= PRISM_LOG_LEVEL_WARN) Log("[prism] %s: %s", source ? source : "", message ? message : "");
    else LogDebug("[prism] %s: %s", source ? source : "", message ? message : "");
}

void SpeechLog(cai_speech_log_level level, const char* line) {
    if (level >= CAI_SPEECH_LOG_WARNING) Log("[speech] %s", line);
    else LogDebug("[speech] %s", line);
}

bool ReadPreferVoiceOver() {
    std::string v = CaiConfigGet(kSection, kKeyVoiceOver, "false");
    std::transform(v.begin(), v.end(), v.begin(), [](unsigned char c) { return (char)tolower(c); });
    return v == "true" || v == "1" || v == "yes" || v == "on";
}

bool StartsWith(const std::string& s, const char* prefix) { return s.compare(0, strlen(prefix), prefix) == 0; }

// ---- Prism -------------------------------------------------------------------
void ShutdownLocked() {
    if (g_systemVoice) cai_speech_shutdown();
    g_systemVoice = false;
    if (g_backend) {
        if (g_features & PRISM_BACKEND_SUPPORTS_STOP) (void)prism_backend_stop(g_backend);
        prism_backend_free(g_backend);
        g_backend = nullptr;
    }
    g_features = 0;
    g_backendName.clear();
    if (g_ctx) {
        prism_shutdown(g_ctx);
        g_ctx = nullptr;
    }
}

// Every *.dylib under ~/Library/Application Support/*/prism/, sorted.
std::vector<std::string> PluginPaths() {
    std::vector<std::string> paths;
    const char* home = getenv("HOME");
    if (!home || !*home) return paths;
    std::string support = std::string(home) + "/Library/Application Support";
    DIR* apps = opendir(support.c_str());
    if (!apps) return paths;
    while (dirent* app = readdir(apps)) {
        if (app->d_name[0] == '.') continue;
        std::string prismDir = support + "/" + app->d_name + "/prism";
        DIR* dir = opendir(prismDir.c_str());
        if (!dir) continue;
        while (dirent* f = readdir(dir)) {
            size_t n = strlen(f->d_name);
            if (n > 6 && strcmp(f->d_name + n - 6, ".dylib") == 0) paths.push_back(prismDir + "/" + f->d_name);
        }
        closedir(dir);
    }
    closedir(apps);
    std::sort(paths.begin(), paths.end());
    return paths;
}

// Prism's built-in backends plus every plugin found; null when no plugin
// loaded, since the built-in set alone has nothing step 2 would pick.
PrismRegistry* BuildPluginRegistry() {
    PrismRegistryBuilder* builder = prism_registry_builder_new();
    if (!builder) {
        Log("prism: no registry builder; plugins cannot be loaded");
        return nullptr;
    }
    int loaded = 0;
    for (const std::string& path : PluginPaths()) {
        size_t added = 0;
        PrismError err = prism_registry_builder_add_library(builder, path.c_str(), -1, &added);
        if (err == PRISM_OK) {
            ++loaded;
            Log("prism: plugin loaded (%zu backend%s): %s", added, added == 1 ? "" : "s", path.c_str());
        } else {
            Log("prism: plugin not loaded (%s): %s", prism_error_string(err), path.c_str());
        }
    }
    PrismRegistry* registry = loaded > 0 ? prism_registry_freeze(builder) : nullptr;
    prism_registry_builder_free(builder);
    if (loaded == 0) LogDebug("prism: no plugin found");
    return registry;
}

// The names of Prism's built-in backends, read from its default registry.
std::set<std::string> BuiltInBackendNames() {
    std::set<std::string> names;
    PrismConfig cfg = prism_config_init();
    PrismContext* ctx = prism_init(&cfg);
    if (!ctx) return names;
    for (size_t i = 0, n = prism_registry_count(ctx); i < n; ++i) {
        const char* name = prism_registry_name(ctx, prism_registry_id_at(ctx, i));
        names.insert(name ? name : "");
    }
    prism_shutdown(ctx);
    return names;
}

struct Candidate {
    PrismBackendId id;
    std::string name;
    int priority;
};

// The backends to try, best first: VoiceOver alone, or every plugin backend.
std::vector<Candidate> Candidates(bool voiceOver) {
    std::vector<Candidate> all;
    for (size_t i = 0, n = prism_registry_count(g_ctx); i < n; ++i) {
        PrismBackendId id = prism_registry_id_at(g_ctx, i);
        const char* name = prism_registry_name(g_ctx, id);
        all.push_back({ id, name ? name : "", prism_registry_priority(g_ctx, id) });
    }
    std::vector<Candidate> out;
    if (voiceOver) {
        for (const Candidate& c : all)
            if (StartsWith(c.name, kVoiceOverPrefix)) out.push_back(c);
        return out;
    }
    std::set<std::string> builtIn = BuiltInBackendNames();
    for (const Candidate& c : all)
        if (!builtIn.count(c.name)) out.push_back(c);
    std::stable_sort(out.begin(), out.end(), [](const Candidate& a, const Candidate& b) { return a.priority > b.priority; });
    return out;
}

// Stand up one Prism backend: VoiceOver by name, or else the best plugin
// backend. False, with the reason logged, when none answers.
bool TryStartPrismLocked(bool voiceOver) {
    static bool logSet = false;
    if (!logSet) { logSet = true; prism_set_log_handler(PrismLogHandler{ PrismLog, nullptr }); }

    PrismRegistry* registry = voiceOver ? nullptr : BuildPluginRegistry();
    if (!voiceOver && !registry) return false;
    PrismConfig cfg = prism_config_init();
    cfg.registry = registry;
    g_ctx = prism_init(&cfg);
    if (registry) prism_registry_release(registry);
    if (!g_ctx) {
        Log("prism %s: init failed", prism_version_string());
        return false;
    }
    for (const Candidate& c : Candidates(voiceOver)) {
        PrismBackend* backend = prism_registry_create(g_ctx, c.id);
        if (!backend) {
            Log("prism: backend '%s' could not be created", c.name.c_str());
            continue;
        }
        PrismError err = prism_backend_initialize(backend);
        if (err != PRISM_OK && err != PRISM_ERROR_ALREADY_INITIALIZED) {
            Log("prism: backend '%s' did not initialize (%s)", c.name.c_str(), prism_error_string(err));
            prism_backend_free(backend);
            continue;
        }
        g_backend = backend;
        g_features = prism_backend_get_features(backend);
        g_backendName = c.name;
        Log("speech: Prism %s backend %s (features 0x%llx)", prism_version_string(), c.name.c_str(), (unsigned long long)g_features);
        return true;
    }
    ShutdownLocked();
    return false;
}

bool TryStartSystemVoiceLocked() {
    cai_speech_set_log(SpeechLog);
    if (!cai_speech_init()) {
        Log("speech: no speech is available (no Prism backend answered and the system voice failed)");
        return false;
    }
    g_systemVoice = true;
    char description[256];
    cai_speech_describe(description, sizeof description);
    Log("speech: system voice, %s", description);
    return true;
}

void ChooseLocked() {
    g_chosen = true;
    g_preferVoiceOver = ReadPreferVoiceOver();
    if (g_preferVoiceOver) {
        if (PlatformIsVoiceOverRunning()) {
            if (TryStartPrismLocked(true)) return;
        } else {
            Log("speech: VoiceOver is not running, so it is not used (the mod never starts it)");
        }
    }
    if (TryStartPrismLocked(false)) return;
    TryStartSystemVoiceLocked();
}
}

namespace speech {
void EnsureActive() {
    std::lock_guard<std::mutex> lock(g_mutex);
    if (!g_chosen) ChooseLocked();
}

void SettingChanged(const char* section, const char* key) {
    if (strcmp(section, kSection) != 0 || strcmp(key, kKeyVoiceOver) != 0) return;
    std::lock_guard<std::mutex> lock(g_mutex);
    if (!g_chosen || ReadPreferVoiceOver() == g_preferVoiceOver) return;
    Log("speech: the VoiceOver setting changed; choosing again");
    ShutdownLocked();
    ChooseLocked();
}

void Say(const char* text, bool interrupt) {
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_systemVoice) {
        cai_speech_say(text, interrupt);
        return;
    }
    if (!g_backend) return;
    // A backend's interrupting output cuts the utterance in flight and may
    // resume its own queue afterwards; the mod's interrupt means that
    // everything pending goes, as on Windows.
    if (interrupt && (g_features & PRISM_BACKEND_SUPPORTS_STOP)) (void)prism_backend_stop(g_backend);
    PrismError err = (g_features & PRISM_BACKEND_SUPPORTS_OUTPUT) ? prism_backend_output(g_backend, text, interrupt)
                                                                  : prism_backend_speak(g_backend, text, interrupt);
    if (err != PRISM_OK) Log("prism: output failed (%s), line not spoken: %s", prism_error_string(err), text);
}

void Stop() {
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_systemVoice) cai_speech_stop();
    else if (g_backend && (g_features & PRISM_BACKEND_SUPPORTS_STOP)) (void)prism_backend_stop(g_backend);
}

bool KeyPressed(bool wait) {
    std::unique_lock<std::mutex> lock(g_mutex, std::defer_lock);
    if (wait) lock.lock();
    else if (!lock.try_lock()) return false;
    if (!g_systemVoice) return true;
    if (wait) {
        cai_speech_stop();
        return true;
    }
    return cai_speech_try_stop();
}

bool IsSpeaking() {
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_systemVoice) return cai_speech_is_speaking();
    if (!g_backend || !(g_features & PRISM_BACKEND_SUPPORTS_IS_SPEAKING)) return false;
    bool speaking = false;
    return prism_backend_is_speaking(g_backend, &speaking) == PRISM_OK && speaking;
}

std::string ActiveName() {
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_systemVoice) return "System voice";
    return g_backendName;
}
}
