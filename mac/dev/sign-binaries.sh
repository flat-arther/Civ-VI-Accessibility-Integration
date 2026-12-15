#!/bin/sh
# Build libcai.dylib and steam_launch, sign them with a Developer ID, have
# Apple notarize them, and put them in mac/bin with the third-party license
# texts. The release workflow packages mac/bin as it is, since it runs on
# Windows and cannot build them. Run this on a Mac after any change under
# mac/native/, once that change is committed, then commit mac/bin.
#
#   CAI_SIGN_IDENTITY   a "Developer ID Application: ..." identity in the keychain
#   CAI_NOTARY_PROFILE  a notarytool keychain profile (xcrun notarytool store-credentials)
#
# mac/bin/SOURCE records the git tree of mac/native the binaries were built
# from. mac/package.py refuses to package binaries whose SOURCE differs from
# the packaged commit's mac/native, so a native change cannot be released
# with old binaries.
set -e
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
NATIVE="$ROOT/mac/native"
BIN="$ROOT/mac/bin"
fail() { echo "error: $*" >&2; exit 1; }

[ -n "$CAI_SIGN_IDENTITY" ] || fail "set CAI_SIGN_IDENTITY to a Developer ID Application identity"
[ -n "$CAI_NOTARY_PROFILE" ] || fail "set CAI_NOTARY_PROFILE to a notarytool keychain profile"
# SOURCE must name exactly what is built: no uncommitted or untracked change
# under mac/native.
git -C "$ROOT" diff --quiet HEAD -- mac/native || fail "mac/native has uncommitted changes; commit them first"
[ -z "$(git -C "$ROOT" ls-files --others --exclude-standard -- mac/native)" ] || fail "mac/native has untracked files"
TREE="$(git -C "$ROOT" rev-parse HEAD:mac/native)"

cd "$NATIVE"
cmake --preset default
cmake --build --preset default
DYLIB="$NATIVE/build/libcai.dylib"
LAUNCHER="$NATIVE/build/steam_launch"

# Notarization requires the hardened runtime and a secure timestamp. The game
# loads the dylib whatever its signature, since its own entitlements disable
# library validation.
codesign --force --options runtime --timestamp -s "$CAI_SIGN_IDENTITY" "$DYLIB" "$LAUNCHER"
NDIR="$NATIVE/build/cai-notarize"
NZIP="$NDIR.zip"
rm -rf "$NDIR" "$NZIP"
mkdir -p "$NDIR"
cp "$DYLIB" "$LAUNCHER" "$NDIR/"
ditto -c -k --keepParent "$NDIR" "$NZIP"
OUT="$(xcrun notarytool submit "$NZIP" --keychain-profile "$CAI_NOTARY_PROFILE" --wait 2>&1)" || { echo "$OUT" >&2; fail "notarytool failed"; }
echo "$OUT"
# notarytool exits 0 for a rejected submission too; only Accepted counts.
echo "$OUT" | grep -q "status: Accepted" || fail "notarization was not accepted; see xcrun notarytool log <id> --keychain-profile $CAI_NOTARY_PROFILE"
# A dylib or bare executable cannot be stapled; Gatekeeper checks the ticket
# online.
codesign --verify --strict --verbose=1 "$DYLIB" "$LAUNCHER"

rm -rf "$BIN"
mkdir -p "$BIN/licenses"
cp "$DYLIB" "$BIN/libcai.dylib"
cp "$LAUNCHER" "$BIN/steam_launch"
chmod +x "$BIN/steam_launch"
# Third-party notices: Prism ships its NOTICE and LICENSES folder; miniaudio
# and SimpleIni carry their license text inside the header.
DEPS="$NATIVE/build/_deps"
cp "$DEPS/prism-src/NOTICE" "$BIN/licenses/prism-NOTICE.txt"
cp -R "$DEPS/prism-src/LICENSES" "$BIN/licenses/prism"
awk '/This software is available as a choice of the following licenses/{p=1} p' "$DEPS/miniaudio-src/miniaudio.h" > "$BIN/licenses/miniaudio.txt"
[ -s "$BIN/licenses/miniaudio.txt" ] || fail "miniaudio license text not found"
awk '/@section licence MIT LICENCE/{p=1; next} p&&/DEALINGS IN THE SOFTWARE\./{print; exit} p' "$DEPS/simpleini-src/SimpleIni.h" | sed 's/^    //' > "$BIN/licenses/SimpleIni.txt"
[ -s "$BIN/licenses/SimpleIni.txt" ] || fail "SimpleIni license text not found"
echo "$TREE" > "$BIN/SOURCE"
echo "mac/bin now holds binaries signed by $CAI_SIGN_IDENTITY and notarized, built from mac/native tree $TREE; commit mac/bin"
