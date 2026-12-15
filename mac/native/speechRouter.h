// Who speaks for the mod on macOS. See speechRouter.cpp.
//
// Every function takes the router's mutex and may be called from any thread;
// in the game they all arrive on the Lua thread.
#pragma once
#include <string>

namespace speech {
// Choose who speaks, once; later calls do nothing until the choice is reset
// by SettingChanged.
void EnsureActive();
// A configuration value was written. When it is the VoiceOver setting and
// its value differs from the one the current choice was made with, whatever
// speaks is shut down and the choice is made again.
void SettingChanged(const char* section, const char* key);
void Say(const char* text, bool interrupt);
void Stop();
bool IsSpeaking();
// What speaks, for DetectScreenReader and the log; empty when nothing does.
std::string ActiveName();
}
