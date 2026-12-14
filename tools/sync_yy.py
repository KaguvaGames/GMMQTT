"""Brings GMMQTT.yy up to date after an extgen run (extgen's patch mode owns only the native file's function list).

What it sets, every time (it is safe to run again):
  * GMMQTT.ext: every target except HTML5.
  * GMMQTT.js: the HTML5 file, with the same functions (kind 5) and the same external names, so the generated GML
    wrappers call GMMQTT.js in a browser build exactly as they call the native library elsewhere.
  * the Android INTERNET permission and the iOS Security framework.
  * HTML5 fixes in the generated GML (ExtensionCore_api.gml, GMMQTT_API.gml); found and first fixed by the GMMaps
    extension (tools/sync_yy.py there), copied here.

Run:  python tools/sync_yy.py
"""
import copy
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
YY = os.path.join(ROOT, "source", "GMMQTT_gml", "extensions", "GMMQTT", "GMMQTT.yy")

HTML5 = 32
ALL_TARGETS = 9223372036854775807


def framework(name, weak=False):
    return {"$GMExtensionFrameworkEntry": "", "%Name": name, "embed": 0, "name": name,
            "resourceType": "GMExtensionFrameworkEntry", "resourceVersion": "2.0", "weakReference": weak}


def main():
    with open(YY, encoding="utf-8") as f:
        d = json.load(f)

    files = d["files"]
    native = next(f for f in files if f["filename"] == "GMMQTT.ext")
    native["copyToTargets"] = ALL_TARGETS & ~HTML5

    js = copy.deepcopy(native)
    js["filename"] = "GMMQTT.js"
    js["copyToTargets"] = HTML5
    js["kind"] = 5
    js["ProxyFiles"] = []
    js["init"] = ""
    js["final"] = native.get("final", "")
    for fn in js["functions"]:
        fn["kind"] = 5
    d["files"] = [native, js]

    # The extension itself must be exported to every target, HTML5 included: if its own copyToTargets leaves HTML5
    # out, an HTML5 build compiles every mqtt_* call into a stub that returns "" / 0 (the JS is never called)
    d["copyToTargets"] = -1
    d["androidPermissions"] = ["android.permission.INTERNET"]
    d["html5Props"] = True
    d["iosSystemFrameworkEntries"] = [framework("Security.framework")]

    with open(YY, "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, indent=2, ensure_ascii=False)
        f.write("\n")
    print("GMMQTT.yy: %d functions in GMMQTT.ext and GMMQTT.js" % len(native["functions"]))
    patch_dispatcher()


# Two HTML5 problems in the generated dispatcher (extgen v1.eadec11 + ExtensionCore), fixed by one GML wrapper:
#  1. It passes the extension function itself as a value. The HTML5 compiler does not know an extension function as a
#     value and reads it as an instance variable (undefined): the first callback crashes ("unable to call function
#     undefined"). A GML function that calls it works everywhere.
#  2. The HTML5 runner reads a buffer_string only up to the buffer's used size, and bytes the extension writes into the
#     async buffer never move it: every string in a callback reads as "" and the packets after it fall apart. In a
#     browser the wrapper sets the used size to what GMMQTT.js wrote (the async buffer always starts with the array tag
#     254, which __ext_core_get_async_buffer overwrites, so it is put back).
API = os.path.join(ROOT, "source", "GMMQTT_gml", "scripts", "GMMQTT_API", "GMMQTT_API.gml")
DISPATCHER_OLD = "new __GMNativeFunctionDispatcher(__GMMQTT_invocation_handler, "
DISPATCHER_NEW = (
    "new __GMNativeFunctionDispatcher(function(_buffer, _size) {\n"
    "        // GMMQTT (tools/sync_yy.py): HTML5 can't pass an extension function as a value, and reads strings only\n"
    "        // up to the buffer's used size, which the extension's bytes don't move.\n"
    "        var _n = __GMMQTT_invocation_handler(_buffer, _size);\n"
    "        if (_n > 0 && os_browser != browser_not_a_browser)\n"
    "        {\n"
    "            var _async = __ext_core_get_async_buffer();\n"
    "            buffer_poke(_async, 0, buffer_u8, 254);\n"
    "            buffer_set_used_size(_async, _n);\n"
    "        }\n"
    "        return _n;\n"
    "    }, ")
DISPATCHER_V1 = "new __GMNativeFunctionDispatcher(function(_buffer, _size) { return __GMMQTT_invocation_handler(_buffer, _size); }, "


# ExtensionCore (GM-ExtensionCore 2763e92): a callback's handle is int64(ptr(callable)), which is 0 for every function
# in an HTML5 build: every callback shares handle 0 and answers reach the first function registered. When ptr() gives
# 0, the copy here hands out its own numbers (each registration is released once by the extension, so no sharing is
# needed).
CORE = os.path.join(ROOT, "source", "GMMQTT_gml", "scripts", "ExtensionCore_api", "ExtensionCore_api.gml")
REGISTER_OLD = "    var _handle = int64(ptr(_callable));\n"
REGISTER_NEW = (
    "    var _handle = int64(ptr(_callable));\n"
    "    // GMMQTT (tools/sync_yy.py): ptr() of a function is 0 in HTML5 builds; give each registration its own number\n"
    "    static __next_handle = 0;\n"
    "    if (_handle == 0) _handle = int64(++__next_handle);\n"
)


# ... and ds_map treats every int64 key as the same key in an HTML5 build (int64(1) finds the value added under
# int64(2)), so in a browser the function map is keyed by the handle's text, when registering and when dispatching.
CORE_PATCHES = [
    # (marker that shows the patch is in, old text, new text)
    ("static __next_handle", REGISTER_OLD, REGISTER_NEW),
    ("var _key = os_browser",
     "    var _ref = ds_map_find_value(_map, _handle);\n",
     "    // GMMQTT (tools/sync_yy.py): ds_map treats every int64 key as one key in HTML5 builds: key by the text there\n"
     "    var _key = os_browser != browser_not_a_browser ? string(_handle) : _handle;\n"
     "    var _ref = ds_map_find_value(_map, _key);\n"),
    ("ds_map_add(_map, _key, _ref);", "ds_map_add(_map, _handle, _ref);", "ds_map_add(_map, _key, _ref);"),
    ("GMMQTT: the same key as",
     "\t    var _handle = buffer_read(_buf, buffer_u64);\n",
     "\t    var _handle = buffer_read(_buf, buffer_u64);\n"
     "\t    if (os_browser != browser_not_a_browser) _handle = string(_handle); // GMMQTT: the same key as __ext_core_function_register\n"),
]


def patch_core():
    with open(CORE, encoding="utf-8", newline="") as f:
        text = f.read()
    crlf = "\r\n" in text
    changed = 0
    for marker, old, new in CORE_PATCHES:
        if marker in text:
            continue
        if crlf:
            old, new = old.replace("\n", "\r\n"), new.replace("\n", "\r\n")
        if text.count(old) != 1:
            sys.exit("ExtensionCore_api.gml changed (%r): check the HTML5 patches in tools/sync_yy.py" % marker)
        text = text.replace(old, new)
        changed += 1
    if changed:
        with open(CORE, "w", encoding="utf-8", newline="") as f:
            f.write(text)
    print("ExtensionCore_api.gml: %d HTML5 patch(es) applied, %d already in" % (changed, len(CORE_PATCHES) - changed))


def patch_dispatcher():
    patch_core()
    with open(API, encoding="utf-8", newline="") as f:
        text = f.read()
    if DISPATCHER_NEW in text:
        print("GMMQTT_API.gml: dispatcher already patched for HTML5")
        return
    old = DISPATCHER_V1 if DISPATCHER_V1 in text else DISPATCHER_OLD
    if old not in text:
        sys.exit("GMMQTT_API.gml: the dispatcher line changed: check the HTML5 patch in tools/sync_yy.py")
    with open(API, "w", encoding="utf-8", newline="") as f:
        f.write(text.replace(old, DISPATCHER_NEW))
    print("GMMQTT_API.gml: dispatcher patched for HTML5")


if __name__ == "__main__":
    sys.exit(main())
