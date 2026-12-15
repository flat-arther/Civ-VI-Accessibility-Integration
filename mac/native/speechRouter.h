// Who speaks for the mod on macOS. See speechRouter.cpp.
//
// Every function takes the router's mutex and may be called from any thread;
// in the game they all arrive on the Lua thread.
#pragma once
#include <string>

namespace speech {
// Choose who speaks, once; later calls do nothing.
void EnsureActive();
void Say(const char* text, bool interrupt);
void Stop();
bool IsSpeaking();
// What speaks, for DetectScreenReader and the log; empty when nothing does.
std::string ActiveName();
}
