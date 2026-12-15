# macOS

The `mac/` folder is the native layer of the mod for the macOS build of Civilization VI (the Aspyr port sold on Steam). On Windows the mod's Lua talks to a replacement `LightFX.dll`, built from the `extern/civ6-accessibility-lua-integration` submodule, for speech, sounds, configuration, text input and the update check. On the Mac the same Lua talks to `libcai.dylib`, built from `mac/native/`, which Steam loads into the game through a small launch wrapper. The mod's Lua is shared between the two platforms; the Mac-specific Lua paths are listed under "The Lua side" below.

Supported: Apple Silicon, macOS 13 or later, Civilization VI 1.4.6 build 376653.178. The dylib reads the bundle version at startup and stays idle on any other build, and also if any game export it relies on is missing, so a game update degrades to "no accessibility layer" rather than a crash. On an Intel Mac the wrapper starts the game without the mod.

## Layout

- `mac/native/`: the dylib sources and the CMake build. `cai.h` declares what the units share; `entry.cpp` holds logging, the build guard and the capture of Lua errors; `handshake.cpp` captures the Lua state; `inject.cpp` creates `ExposedMembers.CAI`; `hks.h` and `hks.cpp` are the Havok Script binding; `luaapi.cpp` implements the `CAI.*` functions and the INI configuration; `audio.cpp` with `miniaudio_impl.c` is the sound engine; `speechRouter.cpp` chooses what speaks, and `speech.mm` with `speech_samples.h` is the system voice; `keyboard.mm` is the key monitor and the typed-character queue; `platform.mm` is clipboard, window focus, paths and the release check; `steam_launch.c` is the native launcher for Steam's launch option.
- `mac/steam_launch.sh`: the launch wrapper the native launcher runs.
- `mac/dev/`: `build.sh`, `deploy.sh`, `link.sh`, `run.sh` and `kill.sh` for development.

## How the mod gets into the game

### Injection

The Windows DLL ships as `LightFX.dll` because the game loads that library for Alienware lighting. The Mac binary has no such loader, but its hardened runtime carries the `allow-dyld-environment-variables` and `disable-library-validation` entitlements, so the game accepts `DYLD_INSERT_LIBRARIES` and loads an ad-hoc signed dylib. The dylib's constructor runs before the game's `main` and nothing in the game bundle is modified.

Inline hooks are not possible: the runtime lacks `allow-unsigned-executable-memory`, so a patched code page kills the process with a code-signature `SIGKILL`. dyld interposing works only for calls that cross an image boundary, and the executable calls its own Lua functions directly, so the Lua state cannot be learned from a hook either.

### The handshake

`caiUtils.lua` runs `pcall(os.date, "ExposedMembers", 1234567890)` at the top of every context that includes it. Havok Script's `os.date` calls libc `gmtime` or `localtime`, cross-image calls the dylib interposes, and at that moment the `lua_State*` is still live in a callee-saved register of the `os.date` frame. A naked stub in `handshake.cpp` saves x0 to x30, and the C side checks that the time argument is the magic value, validates the register candidates against the state layout below, and injects `ExposedMembers.CAI` into the globals of that state. `ExposedMembers` is shared by every Lua context, so one injection serves the whole game; the handshake still runs per context because each context gets its own `print` replacement. The magic value must fit in 32 bits because `os.date` truncates its time argument. On Windows the call is harmless, since the DLL has injected the table long before.

### The Lua log

The Mac build writes no `Lua.log` and Lua `print` reaches nothing. The dylib provides the equivalent in `~/Library/Logs/CAI/cai_native.log`, with the previous run kept as `cai_native.log.1`. `print` is replaced per context in `inject.cpp`. Runtime errors are caught by interposing the libc `snprintf` family, through which the executable formats its "Runtime Error" text and traceback frames. Only libc functions are interposed, never a game export: an `__interpose` entry is an eager bind, and a game update that dropped the symbol would stop the dylib from loading instead of leaving it idle. The log lives under `~/Library/Logs` because the game empties its own `Logs` folder at startup. Setting `Debug=1` in the `[Logging]` section of the INI adds a line per native call.

## Havok Script on this binary

The binding uses only symbols the game executable exports, plus the state layout below. Used: `hks_pushnamedcclosure`, `lua_createtable`, `luaL_checklstring`, `luaL_checknumber`, `luaL_checkinteger`, `hks_obj_getfield`, `hks_obj_rawgeti`, `hks_obj_settable`, `hks_obj_setmetatable`, `hks_obj_tolstring`, `hks_obj_newlstringhashed` and `hks::CallStack::growApiStack`. Their mangled names are resolved with `dlsym` into a function-pointer table (`hks::Bind` in `hks.cpp`) at startup, so the dylib links against nothing in the game; if one is missing the dylib stays idle. Not exported: `lua_gettop`, `lua_settop`, `lua_getfield`, `lua_setfield`, `lua_type`, `lua_toboolean`, the `lua_push*` family, `luaL_ref`, `luaL_unref`, `lua_pcall` and `luaL_loadbuffer`. The stack functions are slot reads and writes once the layout is known, and `lua_pcall` is not needed: the only native-to-Lua call the Windows DLL makes is the character input handler, which on the Mac is a queue that Lua polls.

Layout of `lua_State`, offsets from the state pointer, arm64, build 1.4.6:

- `+0x10`: `global_State*`.
- `+0x18` to `+0x40`: the call stack (records, last record, current record, current Lua pc, hook return address, hook level).
- `+0x48`: `HksObject* top`; `+0x50`: `base`; `+0x58`: `alloc_top`; `+0x60`: `bottom`. This is the API stack. The arguments of a C function are `base[0..n)` with `n = top - base`. Pushing is a slot write and `top += 1`; popping is `top -= 1`.
- `+0x70`: `HksObject globals`, the globals table of this thread.
- `+0x80`: `cEnv`; `+0x90`: call sites; `+0x98`: number of C calls; `+0xa8`: name; `+0xb0`: `lua_State* nextState`, a linked list of all states.

`HksObject` is 16 bytes: a `uint32` tag, masked with `0xf`, padding, then an 8 byte value. It is passed and returned in x0:x1, so `hks_obj_getfield` returns its result in registers. Tags: nil 0, boolean 1, lightuserdata 2, number 3, string 4, table 5, function 6, userdata 7, thread 8, ifunction 9, cfunction 10. An interned string points at a `TString` whose length sits at `+0x08` with two flag bits in the top of the word (mask `0x3fffffffffffffff`), the `uint32` hash at `+0x10` and the NUL terminated characters at `+0x14`.

`hks_obj_newlstringhashed` needs the caller to supply the hash: Bob Jenkins' lookup3 `hashlittle` with `a = b = c = 0x6b6f7265 + length`, the length capped at 31 bytes for both the seed and the loop, full 12 byte blocks read as little-endian words and the tail bytes packed big-endian. `hks::Hash` implements it; the empty string hashes to `0x6b6f7265` and `"CAI"` to `0xbd5e268d`. The executable's exported `String::Hash` and `Platform::memhash` are different functions and must not be used for Lua strings.

The dylib constructor runs under dyld's lock before any static initializer of the game, so speech, audio and the release check start from the first Lua call that needs them, never in the constructor.

## Sound

`audio.cpp` ports the Windows `AudioManager` and `Sound` classes onto miniaudio (CoreAudio backend, WAV decoder only, `MA_NO_RUNTIME_LINKING`, compiled once as C in `miniaudio_impl.c`). The per-sound and listener state is cached so the engine can be torn down and rebuilt without the Lua side noticing when the device stops or fails to restart; a rebuild that fails is retried a few times, seconds apart, before sounds are given up. A change of the default output device is handled by miniaudio itself, which moves its audio unit before it reports the reroute. `CAI.PlaySoundDelayed`, which the Windows DLL lacks, schedules a start on the engine's own clock, so a delayed sound does not wait for the next Lua frame.

## Speech

`CAI.Output` and `CAI.Speak` go through `speechRouter.cpp`, which picks what speaks the first time a line arrives and names it for `CAI.DetectScreenReader`. `CAI.Silence` stops it and `CAI.IsSpeaking` reports it. `CAI.Braille` and `CAI.PreferSapi` are accepted and do nothing. The choice, in order:

1. VoiceOver, through Prism, when the Mac-only setting "Speak through VoiceOver" (`[Speech] SpeakThroughVoiceOver`, off by default) is on and the VoiceOver process runs. VoiceOver's announcement API cannot queue, so one line can cut off the next, which is why it is opt-in.
2. A Prism plugin backend: every `*.dylib` under `~/Library/Application Support/*/prism/` is added to Prism's built-in backends, and the plugin backend with the highest priority that initializes speaks. Prism's built-in backends are not candidates here.
3. The system voice, below.

Prism's own "best backend" choice is never used. Its VoiceOver backend speaks through an AppleScript command that starts VoiceOver when it is off, and reports itself supported whether VoiceOver runs or not, so VoiceOver is picked by name and only while its process runs; the mod never starts VoiceOver. The choice is made once and again only when the VoiceOver setting changes (`CAI.SetConfigValue` tells the router). With a Prism backend, an interrupting line first stops the backend, so nothing it had queued is spoken after it, as on Windows.

The system voice (`speech.mm`) is the voice and rate chosen under Spoken Content in System Settings, read once at startup, at full volume. It speaks the way a screen reader does: lines queued without interrupt follow each other with a 50 ms pause, and an interrupt cuts the current line at once. `AVSpeechSynthesizer` on its own cannot do either: its queue leaves a long gap between utterances, and stopping it waits for a word boundary. So the synthesizer never plays audio. Each line is rendered to PCM buffers with `writeUtterance:toBufferCallback:`, much faster than it plays. The silence around the line is trimmed and the edges are faded in over 2 ms and out over 4 ms, so a line cut mid-waveform does not click (`speech_samples.h`). The result is scheduled on an `AVAudioPlayerNode` of the dylib's own `AVAudioEngine`, which plays scheduled buffers back to back. An interrupt stops the player node, which drops what it holds. A render cannot be aborted, so an interrupt abandons the synthesizer together with its render, and a fresh synthesizer takes the next line at once.

A line's audio is complete when the synthesizer's delegate reports the utterance finished or cancelled, or when a nil buffer arrives. It is not complete at the first empty buffer: AVSpeech splits a text longer than about 200 characters at sentence ends and sends an empty buffer after each piece, so ending there would drop every sentence after the first. A render that delivers nothing for 5 seconds is abandoned. Abandoned synthesizers are released on the main queue once AVSpeech can send them nothing more; releasing one elsewhere while AVSpeech was still inside its completion crashed the game. If the audio engine cannot start, lines go to AVSpeech's own queue instead, gaps included.

Two stand-alone targets test this outside the game: `cmake --build --preset default --target samplestest` checks the trim and fades, and `--target speechtest` builds a driver that speaks a set of lines, interruptions and a long paragraph aloud and logs the timing (`build/speechtest --runloop`).

## Keyboard and text input

`keyboard.mm` installs one `NSEvent` local monitor for key-down and modifier-change events when `ExposedMembers.CAI` is injected. A local monitor sees an event before the game's window does, on the main thread.

- Every key press, modifiers included, stops the system voice, as a screen reader stops its own speech; on Windows the screen reader does this and on the Mac nothing else would. A Prism backend is left alone, since it stops its own speech. The stop lands before the game thread handles the key and Lua speaks for it. The main thread must not wait on the game thread, which may be inside an AVSpeech or AVAudioEngine call under the stream's lock, so the stop first tries its locks without blocking (`cai_speech_try_stop`) and, when one is busy, repeats from a worker thread. An idle stream costs two uncontended locks per key.
- Typed characters. The Windows DLL hooks `WM_CHAR` and calls the registered Lua handler directly. The dylib cannot call into Lua, so `CAI.RegisterGlobalCharInputHandler` only switches a queue on, the monitor queues the characters typed into the game window, and `UIScreenManager:PollCharInput` drains them through `CAI.PollCharInput()`. Characters typed with Command, Control, Option or Fn held are not queued, since those are key bindings and Option types dead-key characters, and neither are control and navigation characters.
- The queue is drained in two places. Per frame from the contexts that own an update hook (`IntroScreen.lua`, `MainMenu.lua`, `WorldInput_CAI.lua`), and on every key-up at the top of `UIScreenManager:HandleInput`, because a context's update callback stops while a popup such as game setup or the leader picker sits above it, while key events still reach the manager. By the key-up the key-down has been handled and the character queued, which keeps the Windows order of key-down, then character.
- Each queued character carries the time its key went down, on the clock of `CAI.GetTime()`, as the second value of `CAI.PollCharInput()`. `UIScreenManager:MarkCharInputBarrier()` records that clock when a root is pushed and when an edit box begins editing, and `HandleCharInput` drops a character typed before it. On Windows the `WM_CHAR` of a letter hotkey reaches Lua before the engine acts on the key-down, so the letter lands on the old focus; on the Mac the game thread has already opened the screen when the letter is drained, and without the barrier M would place a map tack and type "m" into its name field.
- Input method composition, for `CAI.IsImeComposing()`, the Mac side of the Windows DLL's `WM_IME_STARTCOMPOSITION` hook. The game's view adopts `NSTextInputClient`, so a Japanese, Chinese or Korean input source composes through it, and the current text input context's client reports the marked text. The state is sampled before the window sees a key, when marked text means the key edits or commits a composition, and again on the next turn of the main run loop, when marked text means the key started one; a character is queued only when neither is the case. The committed text arrives through `insertText:` on the game's view, not as a key event, so it does not reach a mod field either.
- Option is Alt: the Aspyr build reports Option as Alt (`IsAltDown`), so every Alt binding works unchanged, and key help says Option on the Mac. `FormatBinding` speaks the mod's own bindings that way, and `GetGestureDisplayText` in `caiUtils.lua` renames the Alt modifier in the engine's gesture strings for every place that speaks an input action's keys. Alt is not mapped to Command because the mod's Alt+Q, Alt+H, Alt+M and Alt+Space would land on Cmd+Q (quit), Cmd+H (hide), Cmd+M (minimize) and Cmd+Space (Spotlight).
- Command reaches Lua as a key of its own, `Keys.VK_LWIN` (118), with normal key-down and key-up events and no modifier flag; a key pressed with Command held arrives as the plain key, and Command stacks with Shift. `InputStruct:GetFlags()` knows Shift 4, Control 8 and Alt 16 only. `CAI.IsCommandDown()` reads the live state through `CGEventSourceFlagsState`, which is safe from the game thread and cannot get stuck when the window loses focus; `IsCommandDown()` in `caiUtils.lua` falls back to tracking `VK_LWIN` events when the native layer is absent.
- The one remapping: a Control binding on one of the four arrow keys is Command on the Mac, Shift stacking, because all four Ctrl+arrow combinations are Mission Control shortcuts that macOS keeps by default and never reach the game. The affected bindings are the column jumps in tables and grids and word movement in edit boxes. Control is not swapped for Command wholesale because Cmd+Space, Cmd+Tab, Cmd+Q, Cmd+W, Cmd+M and the screenshot keys belong to macOS, and because the engine's gesture strings can only express Ctrl, Alt and Shift. The rule lives in `IsMacCommandKey` in `caiUtils.lua`, the modifier check in `UIWidget:OnHandleInput` and `FormatBinding` in the input help, and nowhere else.
- Combinations macOS or the app menu take first stay unusable and no binding may use them: Cmd+Tab, Cmd+Space, Cmd+Q, Cmd+H, Cmd+M, Cmd+W, Cmd+backtick and the screenshot keys. Clashes that depend on the player's settings are not remapped: Ctrl+Space (input source switching), Ctrl+1 to Ctrl+9 (switch to desktop) and F11 (Show Desktop) when those shortcuts are on, and the function keys unless "Use F1, F2, etc. keys as standard function keys" is on.
- Option+arrow key-down events occasionally do not reach Lua while the key-up always does; plain and Shift+arrow are reliable. Do not bind Option+arrow on key-down.
- Dead keys are not compositions. The game feeds every key through `interpretKeyEvents:`, so a dead key such as Option+E on the US layout leaves marked text on the view until the next key, exactly as an input method does. Marked text counts as a composition only while the selected input source is an input method (`TISCopyCurrentKeyboardInputSource` with a type other than `kTISTypeKeyboardLayout`); otherwise the manager would swallow the key events of the mod's Option+E, Option+U, Option+I and Option+N bindings and of the key after them.

## Steam launch

The launch option is `"<path>/steam_launch" %command%`: a small arm64-only executable that runs `steam_launch.sh` next to it through `/bin/sh`. Each piece exists because a launch fails without it:

- Steam on macOS does not run launch options through a shell, so `DYLD_INSERT_LIBRARIES=... %command%` makes Steam try to spawn a program of that name. A wrapper script is the only way to set the variable.
- Steam is a universal binary and runs natively on Apple Silicon, but it spawns the launch command with the CPU preference x86_64 first, arm64 second (`posix_spawnattr_setbinpref_np` in `steamclient.dylib`). A `#!/bin/sh` script is therefore run by the x86_64 slice of `/bin/sh`, which needs Rosetta; without Rosetta the spawn fails with `EBADARCH`, and Steam's `console_log.txt` shows "Failed to spawn process" with "OS Error 0" (Steam prints `errno`, which `posix_spawn` does not set). macOS 27 removed Rosetta on upgrade, and a new Mac never has it. The kernel does not fall back to the arm64 slice of a fat binary, but a binary with only an arm64 slice takes Steam's second preference and runs natively, hence the native launcher; the shell it execs is native too. With Rosetta installed, `"<path>/steam_launch.sh" %command%` also works, with the shell translated.
- `%command%` expands to the app bundle path, not to an executable. The wrapper resolves the executable itself.
- The bundle's own executable, `Civ6_Exe`, is Aspyr's launcher, which spawns the real game, `Civ6_Exe_Child`. Started from a wrapper the launcher idles in its event loop and never spawns the game, so the wrapper starts the child directly, with the working directory set to `Contents/MacOS` and the `SteamAppId` and `SteamGameId` Steam already put in the environment. Steam tracks the process; the Steam overlay is not loaded this way.
- The game is universal and `arch -arm64` starts its native slice, which the arm64-only dylib needs, whether the wrapper's shell is native (started by the launcher) or translated (script used directly under Rosetta).
- `arch` and `sh` are protected system binaries, and dyld strips every `DYLD_` variable from their environment when they start. So the wrapper runs `arch -arm64 /bin/sh -c 'export DYLD_INSERT_LIBRARIES=...; exec game'`: the arm64 shell sets the variable itself right before it starts the game, which is entitled to receive it.
- Steam has no macOS privacy grant for Documents, Desktop or Downloads, so a wrapper placed there never starts and the launch hangs at "CreatingProcess". The native files therefore live in `~/Library/Application Support/Sid Meier's Civilization VI/CAI/`.

Whatever goes wrong, the wrapper starts the game, without the mod when the dylib is missing or the Mac is not Apple Silicon. It logs each launch to `~/Library/Logs/CAI/steam_launch.log`, keeping the previous launch as `steam_launch.log.1`.

## The Lua side

Everything Mac-specific in `src/`:

- `src/UI/shared/caiUtils.lua`: the handshake, `IsMacBuild()` and the clock `GetMonotonicTime()`. `Automation.GetTime()` advances only once per second on the Aspyr build (the native log showed every delayed cursor sound starting at the same fraction of a second, up to a second late), so every CAI timer and the audio manager's delayed playback read `CAI.GetTime()`, a `steady_clock` reading from the dylib, and `Automation.GetTime()` only on Windows. Timers count seconds, never frames, because the frame rate differs between machines; the map search debounce is 0.33 seconds.
- `src/UI/shared/audioManager_CAI.lua`: a delayed sound is handed to `CAI.PlaySoundDelayed`, which starts it on the engine's own clock, so layered cursor sounds keep exact gaps instead of waiting for the next frame.
- `src/UI/uiManager/CAIUIScreenManager.lua`: `PollCharInput`, `MarkCharInputBarrier` and the barrier check in `HandleCharInput`, described under "Keyboard and text input"; `CAIWidget_EditBox.lua` marks the barrier in `BeginEdit`. The audio manager is also serviced on every key-up, because a context's update callback stops while a popup such as game setup or the leader picker sits above it, while key events still reach the manager. A stopped or changed output device is then recovered, and a delayed sound played, under such a popup too.
- The native API has functions the Windows DLL lacks, listed in `src/ideHelpers.lua`; Lua checks for them with `CAI.X ~= nil`. So far: `GetTime`, `PlaySoundDelayed`, `PollCharInput` and `IsCommandDown`.
- `src/data/settings_CAI.sql`: `CAI_Settings.Platform` (`Any`, `Windows` or `Mac`) limits a setting to one build; `CAISettings.GetDefinitions()` lists only the rows for the running build. The Mac-only "Speak through VoiceOver" setting lives in the Speech section.

## Files on the Mac

- Game: `~/Library/Application Support/Steam/steamapps/common/Sid Meier's Civilization VI/Civ6.app`, Steam app id 289070. Assets under `Contents/Assets/Base/Assets/UI/` and `Contents/Assets/DLC/`, the same layout as Windows.
- Mods: `~/Library/Application Support/Sid Meier's Civilization VI/Sid Meier's Civilization VI/Mods/`. The game follows a symlink there, and APFS is case-insensitive by default, like Windows.
- Game options and logs: `~/Library/Application Support/Sid Meier's Civilization VI/Firaxis Games/Sid Meier's Civilization VI/`, with `AppOptions.txt`, `UserOptions.txt`, `Mods.sqlite` and `Logs/`.
- Native layer: `~/Library/Application Support/Sid Meier's Civilization VI/CAI/` holding `libcai.dylib`, `steam_launch` and `steam_launch.sh`.
- Configuration: `~/Library/Application Support/Sid Meier's Civilization VI/civ6-accessibility-integration.ini`.
- Log: `~/Library/Logs/CAI/cai_native.log`, previous run in `cai_native.log.1`, wrapper log in `steam_launch.log`.

## Building and developing

Requirements: Xcode or the Xcode command line tools (clang with C++17), CMake 3.24 or later and Ninja, both from Homebrew. `mac/dev/build.sh` configures with the `default` preset (Ninja, RelWithDebInfo, build tree in `mac/native/build/`, which is gitignored), builds `libcai.dylib` and `steam_launch`, which the linker ad-hoc signs, and runs `mac/dev/deploy.sh` to copy the dylib, the launcher and the wrapper into the CAI folder. The preset pins `CMAKE_OSX_SYSROOT` to `macosx`, the SDK of the toolchain `xcode-select` points at: with both Xcode and the command line tools installed, clang otherwise resolves the SDK on its own and can take the other toolchain's, and an SDK newer than the linker fails every link with `tapi error: malformed file ... unknown architecture` (Xcode 26.6 with the macOS 27 SDK of the command line tools). Select the toolchain that matches the running macOS, so the SDK the dylib is built against is the one the game runs on. The first configure downloads miniaudio 0.11.25, SimpleIni 4.26 and Prism 0.18.2, each pinned by URL and SHA-256 in `CMakeLists.txt`. No binary or vendored header is committed, and the build does not use the Windows submodule.

`mac/dev/link.sh` links the repo's `src/` into the Mods folder as `CivVi-Accessibility-Integration`, as on Windows; edits under `src/` are live. If the repo lives under `~/Documents`, Steam needs the Documents privacy grant in System Settings, because a Steam-launched game is attributed to Steam for privacy checks; without it mod discovery blocks on a permission prompt.

- `mac/dev/run.sh` launches the game with the built dylib as a launchd job in the GUI session, with Steam running. Its plist and `run.log` land next to it and are gitignored. `mac/dev/kill.sh` stops it.

## Third-party code

- miniaudio by David Reid, MIT-0 or public domain, compiled in.
- SimpleIni by Brodie Thiesfield, MIT, header only. The same library the Windows integration uses for its INI file.
- Prism by Ethin Probst, MPL-2.0, the prebuilt static library of release 0.18.2, linked in unmodified.
