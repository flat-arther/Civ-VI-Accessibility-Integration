// ExposedMembers.CAI implementation for macOS, mirroring the Windows DLL's API
// (extern/civ6-accessibility-lua-integration: luaMethods, luaUpdateManager).
// Every function uses only the hks binding layer.
#include "cai.h"
#include "hks.h"
#include "SimpleIni.h"
#include <chrono>
#include <cstdlib>
#include <cstring>
#include <string>
#include <unistd.h>

// --- Config -----------------------------------------------------------------
// Unsynchronized: every reader and writer runs on the game's Lua thread.
namespace {
struct Config {
    CSimpleIniA ini;
    std::string path;
    bool loaded = false;
    void Load() {
        if (loaded) return;
        loaded = true;
        ini.SetUnicode();
        path = PlatformUserDataDir() + "/civ6-accessibility-integration.ini";
        SI_Error err = ini.LoadFile(path.c_str());
        Log("config: %s (%s)", path.c_str(), err < 0 ? "not found, using defaults" : "loaded");
        // [Logging] Debug=1 turns on the per-call diagnostic lines.
        const char* debug = ini.GetValue("Logging", "Debug", "0");
        CaiSetDebugLogging(debug && atoi(debug) != 0);
    }
    std::string Get(const char* section, const char* key, const char* def) { Load(); const char* v = ini.GetValue(section, key, def); return v ? v : ""; }
    bool Set(const char* section, const char* key, const char* value) {
        Load();
        if (ini.SetValue(section, key, value) < 0) return false;
        return ini.SaveFile(path.c_str()) >= 0;
    }
};
Config& Cfg() { static Config c; return c; }
}
void CaiConfigInit() { Cfg().Load(); }
std::string CaiConfigGet(const char* section, const char* key, const char* def) { return Cfg().Get(section, key, def); }
bool CaiConfigSet(const char* section, const char* key, const char* value) { return Cfg().Set(section, key, value); }

namespace {
// --- Config -----------------------------------------------------------------
int l_GetConfigValue(lua_State* L) {
    const char* section = hks::CheckString(L, 1);
    const char* key = hks::CheckString(L, 2);
    const char* def = hks::CheckString(L, 3);
    hks::PushString(L, Cfg().Get(section, key, def));
    return 1;
}
int l_SetConfigValue(lua_State* L) {
    const char* section = hks::CheckString(L, 1);
    const char* key = hks::CheckString(L, 2);
    const char* value = hks::CheckString(L, 3);
    hks::PushBoolean(L, Cfg().Set(section, key, value));
    return 1;
}
// --- Misc -------------------------------------------------------------------
int l_ResetInputBindings(lua_State* L) {
    std::string p = PlatformUserDataDir() + "/Firaxis Games/Sid Meier's Civilization VI/InputSettings.json";
    bool ok = unlink(p.c_str()) == 0;
    Log("ResetInputBindings: %s -> %s", p.c_str(), ok ? "removed" : "not removed");
    hks::PushBoolean(L, ok);
    return 1;
}
int l_GetClipboardText(lua_State* L) { hks::PushString(L, PlatformClipboardText()); return 1; }
int l_IsGameWindowFocused(lua_State* L) { hks::PushBoolean(L, PlatformIsGameWindowFocused()); return 1; }
int l_GetLatestVersion(lua_State* L) { hks::PushString(L, PlatformLatestVersion()); return 1; }
int l_IsLoaded(lua_State* L) { hks::PushBoolean(L, true); return 1; }
// Seconds from a monotonic clock, as a double. Automation.GetTime() on the
// Aspyr build advances only once per second, so every CAI timer that needs
// sub-second resolution reads this through GetMonotonicTime() in caiUtils.lua.
int l_GetTime(lua_State* L) {
    using namespace std::chrono;
    hks::PushNumber(L, duration<double>(steady_clock::now().time_since_epoch()).count());
    return 1;
}

struct Entry { const char* name; lua_CFunction fn; };
const Entry kApi[] = {
    { "ResetInputBindings", l_ResetInputBindings },
    { "GetClipboardText", l_GetClipboardText },
    { "GetConfigValue", l_GetConfigValue },
    { "SetConfigValue", l_SetConfigValue },
    { "IsGameWindowFocused", l_IsGameWindowFocused },
    { "IsLoaded", l_IsLoaded },
    { "GetLatestVersion", l_GetLatestVersion },
    { "GetTime", l_GetTime },
};
}

size_t CaiApiCount() { return sizeof kApi / sizeof kApi[0]; }

void CaiRegisterApi(lua_State* L, HksObject cai) {
    HksObject* saved = hks::Top(L);
    for (const Entry& e : kApi) {
        HksObject closure = hks::PushClosure(L, e.fn, e.name);
        hks::SetField(L, cai, e.name, closure);
        hks::Pop(L, 1);
    }
    hks::Top(L) = saved;
    Log("inject: registered %zu CAI functions", CaiApiCount());
}
