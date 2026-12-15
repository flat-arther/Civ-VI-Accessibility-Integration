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
// A key went down: stop the system voice, as a screen reader stops its own
// speech on a key press. A Prism backend is left alone; it stops its own
// speech. Called by the key monitor on the
// main thread, which must not wait, so without wait the call only tries the
// locks and returns false when one is busy; the caller then repeats it with
// wait from a worker thread.
bool KeyPressed(bool wait);
// What speaks, for DetectScreenReader and the log; empty when nothing does.
std::string ActiveName();
}
