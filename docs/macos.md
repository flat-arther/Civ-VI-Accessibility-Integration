# macOS

The `mac/` folder is the native layer of the mod for the macOS build of Civilization VI (the Aspyr port sold on Steam). On Windows the mod's Lua talks to a replacement `LightFX.dll`, built from the `extern/civ6-accessibility-lua-integration` submodule, for speech, sounds, configuration, text input and the update check. On the Mac the same Lua talks to `libcai.dylib`, built from `mac/native/`, which is injected into the game at launch. The mod's Lua is shared between the two platforms; the Mac-specific Lua paths are listed under "The Lua side" below.

Supported: Apple Silicon, macOS 13 or later, Civilization VI 1.4.6 build 376653.178. The dylib reads the bundle version at startup and stays idle on any other build, and also if any game export it relies on is missing, so a game update degrades to "no accessibility layer" rather than a crash.

## Layout

- `mac/native/`: the dylib sources and the CMake build. `cai.h` declares what the units share; `entry.cpp` holds logging, the build guard and the capture of Lua errors; `handshake.cpp` captures the Lua state; `inject.cpp` creates `ExposedMembers.CAI`; `hks.h` and `hks.cpp` are the Havok Script binding; `luaapi.cpp` implements the `CAI.*` functions and the INI configuration; `platform.mm` is clipboard, window focus, paths and the release check.
- `mac/dev/`: `build.sh`, `link.sh`, `run.sh` and `kill.sh` for development.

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

## The Lua side

Everything Mac-specific in `src/`:

- `src/UI/shared/caiUtils.lua`: the handshake and `IsMacBuild()`.

## Files on the Mac

- Game: `~/Library/Application Support/Steam/steamapps/common/Sid Meier's Civilization VI/Civ6.app`, Steam app id 289070. Assets under `Contents/Assets/Base/Assets/UI/` and `Contents/Assets/DLC/`, the same layout as Windows.
- Mods: `~/Library/Application Support/Sid Meier's Civilization VI/Sid Meier's Civilization VI/Mods/`. The game follows a symlink there, and APFS is case-insensitive by default, like Windows.
- Game options and logs: `~/Library/Application Support/Sid Meier's Civilization VI/Firaxis Games/Sid Meier's Civilization VI/`, with `AppOptions.txt`, `UserOptions.txt`, `Mods.sqlite` and `Logs/`.
- Configuration: `~/Library/Application Support/Sid Meier's Civilization VI/civ6-accessibility-integration.ini`.
- Log: `~/Library/Logs/CAI/cai_native.log`, previous run in `cai_native.log.1`.

## Building and developing

Requirements: Xcode or the Xcode command line tools (clang with C++17), CMake 3.24 or later and Ninja, both from Homebrew. `mac/dev/build.sh` configures with the `default` preset (Ninja, RelWithDebInfo, build tree in `mac/native/build/`, which is gitignored) and builds `libcai.dylib`, which the linker ad-hoc signs. The preset pins `CMAKE_OSX_SYSROOT` to `macosx`, the SDK of the toolchain `xcode-select` points at: with both Xcode and the command line tools installed, clang otherwise resolves the SDK on its own and can take the other toolchain's, and an SDK newer than the linker fails every link with `tapi error: malformed file ... unknown architecture` (Xcode 26.6 with the macOS 27 SDK of the command line tools). Select the toolchain that matches the running macOS, so the SDK the dylib is built against is the one the game runs on. The first configure downloads SimpleIni 4.26, pinned by URL and SHA-256 in `CMakeLists.txt`. No binary or vendored header is committed, and the build does not use the Windows submodule.

`mac/dev/link.sh` links the repo's `src/` into the Mods folder as `CivVi-Accessibility-Integration`, as on Windows; edits under `src/` are live. If the repo lives under `~/Documents`, Steam needs the Documents privacy grant in System Settings, because a Steam-launched game is attributed to Steam for privacy checks; without it mod discovery blocks on a permission prompt.

- `mac/dev/run.sh` launches the game with the built dylib as a launchd job in the GUI session, with Steam running. Its plist and `run.log` land next to it and are gitignored. `mac/dev/kill.sh` stops it.

## Third-party code

- SimpleIni by Brodie Thiesfield, MIT, header only. The same library the Windows integration uses for its INI file.
