# GMMQTT: MQTT for GameMaker

An MQTT client extension for GameMaker. It speaks MQTT 3.1.1 and 5.0 over TCP (`mqtt://`), TLS (`mqtts://`),
WebSockets (`ws://`) and secure WebSockets (`wss://`). On HTML5 it uses the browser's WebSocket (`ws://` and `wss://`).

- **Connect options:** client id, clean start or a kept session (with MQTT 5 session expiry), keep-alive, user name and
  password, last will (with MQTT 5 will delay and expiry), CONNECT user properties, receive maximum, maximum packet
  size, topic aliases.
- **Auto-reconnect** with a growing delay. After a reconnect into a new session it subscribes again by itself. Unacked
  QoS 1/2 messages are sent again (a kept session) or queued again (a new session). Refusals that can't change, such as
  a bad password, stop the retries.
- **Publish** with QoS 0, 1 and 2, retain, and MQTT 5 properties (message expiry, content type, response topic,
  correlation data, payload format, user properties). Text or a buffer range.
- **Subscribe and unsubscribe** with `+` and `#` wildcards, one filter or many, and shared subscriptions (`$share/...`).
  MQTT 5 options: no local, retain as published, retain handling, subscription id.
- **Callbacks:**
  - `on_status`: each change of connection state, with the broker's reason code and limits.
  - `on_message`: each message, as text or as binary through a payload handle.
  - Each publish, subscribe and unsubscribe can have a callback that is called exactly once: with the broker's
    answer, or with why the answer never came (Cancelled, NotConnected...).
- **Many clients at once.** Each native client has its own network thread.
- **TLS:** the system's trusted roots by default (the Windows store, Security.framework on Apple, the Android and Linux
  certificate folders), or your own CA (PEM text or a file). Client certificates (mutual TLS) and SNI are supported.

Events reach GML only through extgen callbacks. They are queued and called on the game's thread on a later frame, in
the order they happened. There is no poll function.

## When to use it

**A good choice for:**

- Games that talk to smart devices, sensors or services that already use MQTT, the common way for such devices to send messages.
- Chat, presence and live events through a message server (a broker), with reconnection and a message when a player vanishes.

**Better with something else:**

- Fast movement in action games: every message goes through a broker. Use GameMaker's own UDP, or GMWebRTC between players.
- A few messages to your own server: GameMaker's network functions or http_request need no broker to run.
- Accounts, saved data and rules for each player: a broker only passes messages on. GMSupabase has all of those.

## The library: why our own client

GMMQTT is its own client, written for this extension:

- **Native platforms:** about 2,500 lines of C++17. TLS is [Mbed TLS](https://github.com/Mbed-TLS/mbedtls) 3.6.8 LTS
  (Apache-2.0), compiled in: nothing extra to install or ship.
- **HTML5:** a small JavaScript client (`GMMQTT.js`) over the browser's WebSocket. It follows the same rules and gives
  the same callbacks.

| Option | Why not |
|---|---|
| Eclipse Paho C / C++ (EPL-2.0 / EDL) | Needs OpenSSL for TLS, which is heavy to build and ship for Android, iOS and Windows. EPL is also a weak-copyleft licence. |
| libmosquitto (EPL-2.0 / EDL) | Same OpenSSL dependency. MQTT 5 support is good, but its WebSocket support depends on libwebsockets. |
| MQTT.js for HTML5 | About 90 KB minified, plus Node.js polyfills in a browser. The hand-written client is about 60 KB unminified. |
| Mbed TLS + our own MQTT client | **Chosen.** One permissive licence (Apache-2.0) and the same code on 5 platforms. Mbed TLS is designed for embedded targets: no OpenSSL anywhere. |

## Platforms

| Platform | Binary | Status |
|---|---|---|
| Windows x64 | `GMMQTT.dll` (730 KB) | Built (VS 2022) and **autotested: 100/100 checks pass** (runtime 2024.14.4.268), against Mosquitto 2.1.2 on another LAN machine |
| macOS (arm64 + x86_64) | `libGMMQTT.dylib` (2.0 MB) | Built and **autotested: 100/100 checks pass**, against a local Mosquitto 2.1.2 |
| HTML5 | `GMMQTT.js` (shipped as `html5game/tph_GMMQTT.js`) | **Autotested in headless Edge: 88/88 checks pass** (3 skipped) over `ws://` against the Mosquitto above. Not tested: `wss://` in a browser (the test broker's certificate is self-signed) |
| iOS (device arm64, simulator arm64/x86_64) | `iOSSourceFromMac/GMMQTT.zip` (xcframework) | Built (Mbed TLS compiled into the static library). **Real iPhone 13: 92/92 checks pass** (2026-12-13, against the test broker over the LAN; iOS asks once for local network access) |
| Android (arm64-v8a, armeabi-v7a, x86_64) | `AndroidSource/libs/<ABI>/libGMMQTT.so` | Built with NDK r27 (16 KB pages, API 21+); adds the `INTERNET` permission. arm64 **autotested on an Android 15 emulator: 100/100 checks pass**, against Mosquitto 2.1.2 on its host. **Real Pixel 9 (Android 17): 92/92 checks pass** (2026-12-22, against the demo's own broker inside the app, `GMMQTT_LOCAL_BROKER=1`). armeabi-v7a and x86_64 are built only |
| Linux x64 | `libGMMQTT.so` (1.2 MB) | Built on Ubuntu 22.04 (needs glibc 2.34+ and libstdc++) and **autotested on Ubuntu 24.04: 101/101 checks pass** (runtime 2024.14.4.268), against a local Mosquitto 2.1.2 |
| Consoles, GX.games | — | Not supported: every call returns `undefined` |

The autotest has 100 checks on native platforms (101 on Linux: a certificate file name with capitals) and 88 in a browser. A browser skips TCP, TLS, the password port and
the will-on-destroy check (see HTML5 below). The checks cover:

- QoS 0/1/2, each received exactly once.
- Retained messages, wildcards, `no_local`, unsubscribe.
- Binary and empty payloads, UTF-8 topics.
- MQTT 5 properties and subscription ids.
- The offline queue and `max_queued`.
- Last wills: after `mqtt_destroy`, and with `mqtt_disconnect(client, 4)`.
- A refused port, user name and password (right, wrong and missing).
- Session takeover with auto-reconnect and resubscribe.
- TLS: a CA file, CA PEM text, an untrusted certificate, a wrong host name, `tls_verify` false, mutual TLS with and
  without a client certificate.
- `ws://`, `wss://`, and a clean disconnect that waits for a QoS 2 ack.

With `GMMQTT_LOCAL_BROKER=1` the demo runs its own small broker written in GML (`scr_mqtt_local_broker`) on 127.0.0.1
and tests against it, so a phone needs nothing outside it: 92 checks, without the TLS and WebSocket ones.

**Never tried:**

- TLS, `wss://` and mutual TLS on the real phones. The Pixel ran with the in-app broker only, which has no TLS. The
  iPhone ran against the LAN broker, but only on its TCP ports.
- `wss://` in a browser.
- armeabi-v7a and x86_64 Android devices.
- A public broker over the internet.

## Repository layout

```
source/GMMQTT_gml/                    demo project (open GMMQTT_Demo.yyp)
  extensions/GMMQTT/                  the extension: GMMQTT.yy, binaries, GMMQTT.js, AndroidSource, iOSSourceFromMac
    GMMQTT.js                         the HTML5 client (hand-written)
    source/spec.gmidl                 the API (extgen input)
    source/src/native/                the native client (hand-written): GMMQTT_native.cpp (sessions, API),
                                      mqtt_codec.* (packets, topics), mqtt_transport.* (TCP, TLS, WebSocket)
    source/third_party/               Mbed TLS 3.6.8 (vendor/) and our Mbed TLS configuration (config/)
    source/code_gen/, CMakeLists.txt, CMakePresets.json, cmake/   generated by extgen: don't edit
  scripts/GMMQTT_API                  generated GML wrappers (don't edit; tools/sync_yy.py patches them for HTML5)
  scripts/ExtensionCore_api, extensions/ExtensionCore   extgen's runtime (needed by every extgen extension)
  scripts/scr_mqtt_demo, objects/obj_mqtt_*, rooms/rm_mqtt_*    the demo: chat, IoT dashboard, tests
docs/extgen_docs.js                   generated doc stubs
tools/sync_yy.py                      run after extgen: adds the HTML5 JS file to GMMQTT.yy, patches ExtensionCore for HTML5
tools/make_demo_yy.py                 writes the demo's .yy files and the .yyp
tools/windows/, tools/mac/, tools/linux/   build + autotest scripts
tools/android/build_android.sh        Android build with the NDK (no CMake needed)
tools/android/build_android_apk.ps1   the demo as an APK, with the autotest's settings if asked
```

## Adding it to a game

Import these from the demo project:

- `extensions/GMMQTT`
- `scripts/GMMQTT_API`
- `extensions/ExtensionCore` and `scripts/ExtensionCore_api`, if the game doesn't have them yet (every extgen extension
  brings them)

```gml
// Create
var _o = new MqttOptions();              // option structs must be made with new (every field is optional)
_o.client_id = "player-" + string(irandom(99999));
_o.will_topic = "game/presence/me";      // the broker publishes this if the game vanishes
_o.will_payload = "offline";
_o.will_retain = true;

on_status = function(_s)                 // MqttStatus
{
    if (_s.state == MqttState.Connected) show_debug_message("MQTT up");
    else if (_s.error != "") show_debug_message("MQTT: " + _s.error);   // "connection refused", "Not authorized (135)"...
};
on_message = function(_m)                // MqttMessage
{
    show_debug_message(_m.topic + ": " + _m.text);
};

client = mqtt_create("mqtts://broker.example.com", _o, on_status, on_message);   // > 0, or a negative MqttResult
if (client < 0) show_debug_message(mqtt_last_error());

// Subscribe and publish right away: both wait in the queue until the connection is up
var _so = new MqttSubscribeOptions();
_so.qos = 1;
mqtt_subscribe(client, "game/room/42/#", _so, function(_r) { if (!_r.ok) show_debug_message(_r.error); });

var _po = new MqttPublishOptions();
_po.qos = 1;
_po.retain = true;
mqtt_publish(client, "game/presence/me", "online", _po);
mqtt_connect(client);

// Clean Up
mqtt_disconnect(client, 0);   // a normal end (the broker drops the will); waits up to 5 s for acks
mqtt_destroy(client);         // or only this: closes the connection at once (the broker publishes the will)
```

URLs:

- `mqtt://host[:1883]` and `mqtts://host[:8883]`. `tcp://`, `ssl://` and `tls://` are also accepted.
- `ws://host[:80]/path` and `wss://host[:443]/path`. The path defaults to `/mqtt`.
- Put the user name and password in `MqttOptions`, not in the URL.

### Functions

| Function | Returns |
|---|---|
| `mqtt_create(url, options, on_status, on_message)` | client id (> 0) or a negative `MqttResult`. Doesn't connect yet |
| `mqtt_connect(client)` | `MqttResult`. Connects (and keeps reconnecting with `auto_reconnect`) |
| `mqtt_disconnect(client, reason_code)` | `MqttResult`. Sends what is queued, waits up to 5 s for acks, then DISCONNECT. MQTT 5 `reason_code` 4 asks the broker to publish the will |
| `mqtt_destroy(client)` | `MqttResult`. Closes at once without DISCONNECT (the broker publishes the will). No callback of this client is called afterwards except the pending operation callbacks, which get `Cancelled` |
| `mqtt_get_state(client)` / `mqtt_is_connected(client)` / `mqtt_get_pending(client)` | `MqttState` / bool / publishes not yet acknowledged |
| `mqtt_publish(client, topic, text, options, callback)` | request id (> 0) or a negative `MqttResult` |
| `mqtt_publish_buffer(client, topic, buffer, offset, size, options, callback)` | the same, with bytes from a buffer |
| `mqtt_subscribe(client, filter, options, callback)` / `mqtt_subscribe_multiple(client, filters, options, callback)` | request id or a negative `MqttResult` |
| `mqtt_unsubscribe(client, filter, callback)` / `mqtt_unsubscribe_multiple(client, filters, callback)` | request id or a negative `MqttResult` |
| `mqtt_payload_read(payload, buffer, offset)` | bytes copied; `-size` if the buffer is too small (the payload is kept), -1 if the handle is unknown |
| `mqtt_payload_free(payload)` | bool |
| `mqtt_topic_matches(filter, topic)` | bool (the broker's matching rules, `$`-topics included) |
| `mqtt_version()`, `mqtt_last_error()`, `mqtt_shutdown()` | text, text, nothing (`mqtt_shutdown` runs by itself when the game ends) |

Callbacks of `mqtt_publish*` get an `MqttPublishResult`:

- `ok`, `result` (an `MqttResult`) and `error`.
- `reason_code`: the broker's PUBACK or PUBCOMP code with MQTT 5, -1 otherwise.
- When it comes: QoS 0 when the message is handed to the socket, QoS 1 at PUBACK, QoS 2 at PUBCOMP.

Callbacks of `mqtt_subscribe*` and `mqtt_unsubscribe*` get an `MqttSubscribeResult`:

- `reason_codes`: one per filter. For a subscribe this is the granted QoS (0, 1 or 2), or 128 and up for a refusal.
- `ok` is false if any filter was refused.

### Binary payloads

`MqttMessage.text` holds the payload when it is UTF-8 without a 0 byte. Otherwise `text` is `""` and `payload` is a
handle. Copy it inside the callback (an unread payload is dropped after 60 s):

```gml
on_message = function(_m)
{
    if (_m.payload != 0)
    {
        var _b = buffer_create(max(1, _m.size), buffer_fixed, 1);
        mqtt_payload_read(_m.payload, _b, 0);   // returns _m.size
        // ... read _b ...
        buffer_delete(_b);
    }
};
```

## HTML5

- Only `ws://` and `wss://` work. Browsers can't open TCP sockets: `mqtt_create("mqtt://...")` returns
  `MqttResult.Unsupported`.
- **A page served over `https://` can only open `wss://`.** The broker's certificate must be one the browser trusts.
  The `tls_*` options are ignored: the browser does TLS itself.
- **Last will:** a browser can't drop a WebSocket without sending a close frame. Mosquitto 2.1 takes a close frame as a
  clean end, so `mqtt_destroy` (and closing the tab) does not publish the will there. The will still comes on a
  network loss or a keep-alive timeout. To announce a planned leave, use `mqtt_disconnect(client, 4)` (MQTT 5) or
  publish the "offline" message yourself.
- The JS client mirrors the native one: the same results, callbacks, queue, reconnects and checks.

## The demo

Open `source/GMMQTT_gml/GMMQTT_Demo.yyp`. It has three pages:

- **Chat:** a room topic plus a presence topic per player (retained "online", and a last will that says "offline").
  Run two copies (or one native copy and the HTML5 build) to talk.
- **IoT dashboard:** each copy is a device. It publishes two simulated sensors every second (QoS 0) and its lamp and
  fan sliders (retained, QoS 1). It shows every device on the broker with charts.
- **Tests:** the autotest (the **Run** button).

Broker settings come from environment variables, or URL parameters in a browser
(`index.html?GMMQTT_HOST=192.168.1.10&GMMQTT_WS=9001`):

| Setting | Default | Notes |
|---|---|---|
| `GMMQTT_HOST` | `127.0.0.1` | In a browser: the page's own host |
| `GMMQTT_TCP` | `1883` | Port for `mqtt://` |
| `GMMQTT_WS` | `9001` | Port for `ws://` |
| `GMMQTT_TLS`, `GMMQTT_WSS`, `GMMQTT_MTLS` | `0` | `0` skips the test. They read `gmmqtt_autotest_ca.crt`, `_client.crt` and `_client.key` from the save folder |
| `GMMQTT_AUTH` | `0` | A port that needs a user name, with `GMMQTT_USER` and `GMMQTT_PASSWORD` |
| `GMMQTT_AUTOTEST=1` | | Runs the tests, writes `gmmqtt_autotest_log.txt` in the save folder (in a browser: the console) and quits |

## Testing

The test broker is Mosquitto 2.1.2, built from source on a Mac (outside this
repo), with static OpenSSL 3.5.10 and its built-in WebSockets. Its listeners:

| Port | Listener |
|---|---|
| 1883 | Anonymous |
| 1884 | Password |
| 8883 | TLS |
| 8884 | Mutual TLS |
| 9101 | WebSocket |
| 9543 | Secure WebSocket |

`tls_ca_file` needs a real file. On Android an included file isn't one (it is inside the APK): copy it to the save
folder first, or read it and use `tls_ca_pem`. On Linux, GameMaker ships included files with lower-case names; the
extension also tries the lower-case name.

All its certificates come from a throwaway CA made there. The scripts to build and run it are in `tools/broker/`.
On macOS the system check refuses that CA's 10-year server certificate even without `tls_ca_pem` ("not standards
compliant": Apple wants at most 825 days), which the autotest expects.

- Windows: `tools/windows/build_win.ps1`, then `tools/windows/mqtt_task.ps1`. It runs `mqtt_run.ps1` in the desktop
  session.
- Mac: `bash tools/mac/gmmqtt_test_mac.sh` (`GMMQTT_LOCAL_BROKER=1 bash ...` uses the demo's own broker instead).
- Linux: `bash tools/linux/gmmqtt_test_linux.sh` on the test machine. It starts its own broker on loopback and stops it
  afterwards.
- Android: `tools/android/build_android_apk.ps1 -TestFiles <folder>`. Android has no environment variables, so that APK
  carries the settings (`gmmqtt_autotest_settings.txt`, lines `NAME=value`) and the test certificates. Never ship it.
- HTML5: export with Igor (`-- HTML5 zip`), serve the folder, open
  `index.html?GMMQTT_AUTOTEST=1&GMMQTT_HOST=<broker>&GMMQTT_WS=<port>` and read the console. GameNetworkingSockets'
  `tools/html5_check` does this with headless Edge.

## Building

| Platform | Command (in `source/GMMQTT_gml/extensions/GMMQTT/source`) | Output |
|---|---|---|
| Windows | `cmake --preset win-x64-release` then `cmake --build --preset win-x64-release` | `GMMQTT.dll` |
| macOS | `cmake --preset macos-release` then `cmake --build --preset macos-release` | `libGMMQTT.dylib` |
| iOS | `cmake --preset ios-xcframework-native-release` then `cmake --build out/build/ios-xcframework-native-release --target package_ios_xcframework` | `iOSSourceFromMac/GMMQTT.zip` |
| Android | `bash tools/android/build_android.sh` (from the repo root) | `AndroidSource/libs/<ABI>/libGMMQTT.so` |
| Linux | `cmake --preset linux-clang-x64-release` then `cmake --build --preset linux-clang-x64-release` | `libGMMQTT.so` |

After changing `spec.gmidl`:

1. Run extgen (`extgen --config config.json`).
2. Run `python tools/sync_yy.py`. It adds the HTML5 JS file to `GMMQTT.yy`, exports the extension to every target, and
   patches ExtensionCore's HTML5 callback bugs.
3. Update `GMMQTT.js` by hand to match.

## Support

GMMQTT is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva Games
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licences

- GMMQTT: free to use, also in games you sell. Your game's credits must say "Uses GMMQTT by Kaguva Games". See [LICENSE](LICENSE).
- Mbed TLS 3.6.8: Apache-2.0 (`source/third_party/vendor/mbedtls/LICENSE`).
