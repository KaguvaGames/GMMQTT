#!/bin/bash
# Builds the GMMQTT demo with the Mac's Igor (VM) and runs its autotest in the logged-in desktop session, against the
# throwaway Mosquitto of ~/Github/GMMQTT_broker (tools/broker/: build_broker.sh, server.sh). Igor's .app signing fails over SSH (locked keychain),
# but the game data and the extension are built by then.
#     bash gmmqtt_test_mac.sh [host]        (default 127.0.0.1)
#     GMMQTT_LOCAL_BROKER=1 bash gmmqtt_test_mac.sh   (the demo's own GML broker instead)
set -u
REPO=$(cd "$(dirname "$0")/../.." && pwd)
BROKER="${GMMQTT_BROKER_DIR:-$HOME/Github/GMMQTT_broker}"
YYP="$REPO/source/GMMQTT_gml/GMMQTT_Demo.yyp"
HOST="${1:-127.0.0.1}"
RT=$(ls -d /Users/Shared/GameMakerStudio2/Cache/runtimes/runtime-* | sort -V | tail -1)
IGOR="$RT/bin/igor/osx/arm64/Igor"
UF=$(dirname "$(ls -t "$HOME/Library/Application Support/GameMakerStudio2"/*/licence.plist | head -1)")
WORK="$REPO/_work_mac"; BIN="$WORK/bin"
rm -rf "$WORK/cache" "$WORK/temp" "$BIN"; mkdir -p "$BIN"

echo "building with $(basename "$RT") ..."
( cd "$WORK" && "$IGOR" -j=8 "--project=$YYP" --config=Default "--rp=$RT" "--uf=$UF" "--cache=$WORK/cache" "--temp=$WORK/temp" \
    "--of=$BIN/game.ios" "--tf=$BIN/game.zip" -r=VM -- mac PackageZip ) > "$WORK/igor.log" 2>&1
if [ ! -f "$BIN/game.zip" ] && [ ! -f "$BIN/assets/game.ios" ]; then echo "COMPILE FAILED"; grep -E "Error|error" "$WORK/igor.log" | head -30; tail -15 "$WORK/igor.log"; exit 1; fi
echo "build ok"
# Run it the way the IDE does: the stock YoYo Runner on the zip's assets/ folder (game.ios and the dylib side by side)
GAME="$BIN/zipx/assets"
if [ -f "$BIN/game.zip" ]; then ( cd "$BIN" && rm -rf zipx && mkdir zipx && cd zipx && unzip -q ../game.zip ); else GAME="$BIN/assets"; fi
xattr -cr "$GAME"
ls "$GAME" | grep -i dylib | sed 's/^/  /'

OUT="$WORK/out"; rm -rf "$OUT"; mkdir -p "$OUT"
SAVE="$HOME/Library/Application Support/com.yoyogames.macyoyorunner"
mkdir -p "$SAVE"
rm -f "$SAVE"/gmmqtt_autotest_*
cp "$BROKER/certs/ca.crt" "$SAVE/gmmqtt_autotest_ca.crt"
cp "$BROKER/certs/client.crt" "$SAVE/gmmqtt_autotest_client.crt"
cp "$BROKER/certs/client.key" "$SAVE/gmmqtt_autotest_client.key"
if [ "${GMMQTT_LOCAL_BROKER:-}" = 1 ]; then   # the demo's own broker in GML (what phones use): no outside broker
  open -n -W -a "$RT/mac/YoYo Runner.app" --env GMMQTT_AUTOTEST=1 --env GMMQTT_LOCAL_BROKER=1 \
    --stdout "$OUT/runner.log" --stderr "$OUT/runner.log" --args -game "$GAME/game.ios" &
else
open -n -W -a "$RT/mac/YoYo Runner.app" --env GMMQTT_AUTOTEST=1 --env GMMQTT_HOST="$HOST" --env GMMQTT_TCP=1883 \
    --env GMMQTT_AUTH=1884 --env GMMQTT_USER=gmmqtt_test --env GMMQTT_PASSWORD="$(cat "$BROKER/password")" \
    --env GMMQTT_TLS=8883 --env GMMQTT_MTLS=8884 --env GMMQTT_WS=9101 --env GMMQTT_WSS=9543 \
    --stdout "$OUT/runner.log" --stderr "$OUT/runner.log" --args -game "$GAME/game.ios" &
fi
OPENPID=$!
T=0
while kill -0 $OPENPID 2>/dev/null && [ $T -lt 400 ]; do sleep 1; T=$((T + 1)); done
if kill -0 $OPENPID 2>/dev/null; then echo "TIMEOUT: killing"; pkill -f "game $GAME/game.ios"; fi
wait $OPENPID 2>/dev/null
cp "$SAVE"/gmmqtt_autotest_log.txt "$SAVE"/gmmqtt_autotest_screen.png "$OUT/" 2>/dev/null
rm -f "$SAVE"/gmmqtt_autotest_client.key
grep -iE "error|exception" "$OUT/runner.log" | grep -v "GMMQTT demo" | head -20
if [ -f "$OUT/gmmqtt_autotest_log.txt" ]; then cat "$OUT/gmmqtt_autotest_log.txt"; else echo "no gmmqtt_autotest_log.txt (did the runner start? is someone logged in?)"; tail -30 "$OUT/runner.log"; fi
