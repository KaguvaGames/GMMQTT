// GMMQTT demo: settings, a client wrapper that records what its callbacks deliver, a small immediate-mode UI (Draw GUI
// only) and the step runner that the autotest uses.
//
// Broker: environment variables (or, in a browser, URL parameters such as ?GMMQTT_HOST=192.168.1.10&GMMQTT_WS=9001):
//   GMMQTT_HOST      broker host (default 127.0.0.1; in a browser, the page's own host)
//   GMMQTT_TCP       mqtt:// port (1883)            GMMQTT_TLS   mqtts:// port (8883, 0 = skip)
//   GMMQTT_WS        ws:// port (9001)              GMMQTT_WSS   wss:// port (0 = skip)
//   GMMQTT_AUTH      port that needs a user name (0 = skip), with GMMQTT_USER / GMMQTT_PASSWORD
//   GMMQTT_MTLS      port that needs a client certificate (0 = skip)
//   GMMQTT_LOCAL_BROKER=1   the demo runs its own small broker (scr_mqtt_local_broker) on 127.0.0.1:18830 and 18831
//                    (password port) and uses it: no TLS or WebSocket tests. For phones, where nothing else may be used
// Where there are neither (Android, iOS), lines NAME=value in gmmqtt_autotest_settings.txt, in the save folder or among
// the included files; tools/android/build_android_apk.ps1 adds that file to its copy of the project, never to the repo.
// TLS tests read gmmqtt_autotest_ca.crt (and _client.crt / _client.key for GMMQTT_MTLS) from the save folder (or the included files): the test
// scripts copy the throwaway test broker's certificates there.

#macro MQ_COL_PANEL   make_colour_rgb(30, 36, 46)
#macro MQ_COL_BTN     make_colour_rgb(46, 56, 72)
#macro MQ_COL_BTN_HOT make_colour_rgb(64, 80, 104)
#macro MQ_COL_ACCENT  make_colour_rgb(102, 72, 214)
#macro MQ_COL_TEXT    make_colour_rgb(230, 232, 238)
#macro MQ_COL_DIM     make_colour_rgb(140, 148, 164)
#macro MQ_COL_OK      make_colour_rgb(90, 210, 120)
#macro MQ_COL_BAD     make_colour_rgb(255, 96, 84)
#macro MQ_COL_WARN    make_colour_rgb(240, 190, 80)

/// A setting: the environment variable, else a URL parameter NAME=value (HTML5), else the default
function mq_setting(_name, _default)
{
    var _v = environment_get_variable(_name);
    if (_v != "") return _v;
    var _n = parameter_count();
    for (var _i = 0; _i <= _n && _i < 64; _i++)
    {
        var _p = parameter_string(_i);
        var _at = string_pos("=", _p);
        if (_at > 1)
        {
            var _k = string_copy(_p, 1, _at - 1);
            if (string_char_at(_k, 1) == "?" || string_char_at(_k, 1) == "&" || string_char_at(_k, 1) == "-") _k = string_delete(_k, 1, 1);
            if (string_upper(_k) == _name) return string_delete(_p, 1, _at);
        }
    }
    return mq_setting_from_file(_name, _default);
}

/// The same setting from gmmqtt_autotest_settings.txt (see the top of this script)
function mq_setting_from_file(_name, _default)
{
    static _lines = undefined;
    if (_lines == undefined) _lines = mq_is_browser() ? [] : string_split(string_replace_all(mq_read_text("gmmqtt_autotest_settings.txt"), "\r", ""), "\n", true);
    for (var _i = 0; _i < array_length(_lines); _i++)
    {
        if (string_pos(_name + "=", _lines[_i]) == 1) return string_delete(_lines[_i], 1, string_length(_name) + 1);
    }
    return _default;
}

function mq_is_browser()
{
    return os_browser != browser_not_a_browser;
}

function mq_settings_load()
{
    var _browser_host = mq_is_browser() ? url_get_domain() : "";
    global.mq_host = mq_setting("GMMQTT_HOST", _browser_host != "" ? _browser_host : "127.0.0.1");
    global.mq_tcp = real(mq_setting("GMMQTT_TCP", "1883"));
    global.mq_tls = real(mq_setting("GMMQTT_TLS", "0"));
    global.mq_ws = real(mq_setting("GMMQTT_WS", "9001"));
    global.mq_wss = real(mq_setting("GMMQTT_WSS", "0"));
    global.mq_auth = real(mq_setting("GMMQTT_AUTH", "0"));
    global.mq_mtls = real(mq_setting("GMMQTT_MTLS", "0"));
    global.mq_user = mq_setting("GMMQTT_USER", "");
    global.mq_password = mq_setting("GMMQTT_PASSWORD", "");
    global.mq_autotest = mq_setting("GMMQTT_AUTOTEST", "") != "";
    global.mq_local_broker = !mq_is_browser() && mq_setting("GMMQTT_LOCAL_BROKER", "") != "";
    if (global.mq_local_broker)
    {
        global.mq_host = "127.0.0.1";
        global.mq_tcp = 18830;
        global.mq_auth = 18831;
        global.mq_user = "gmmqtt_test";
        global.mq_password = "local-" + mq_random_hex(8);
        global.mq_tls = 0;
        global.mq_mtls = 0;
        global.mq_ws = 0;
        global.mq_wss = 0;
    }
}

/// The demo pages' broker: mqtt:// on native platforms, ws:// in a browser (browsers can't open TCP sockets)
function mq_url()
{
    if (mq_is_browser()) return $"ws://{global.mq_host}:{global.mq_ws}/mqtt";
    return $"mqtt://{global.mq_host}:{global.mq_tcp}";
}

/// Text of a file in the save folder, else of an included file ("" if there is none)
function mq_read_text(_name)
{
    var _path = game_save_id + _name;
    if (!file_exists(_path)) _path = _name;
    if (!file_exists(_path)) return "";
    var _b = buffer_load(_path);
    if (_b < 0) return "";
    var _s = buffer_read(_b, buffer_text);
    buffer_delete(_b);
    return _s;
}

function mq_random_hex(_n)
{
    var _s = "";
    repeat (_n) _s += string_char_at("0123456789abcdef", irandom(15) + 1);
    return _s;
}

// ---------------------------------------------------------------------------------------------------------------------
// A client that records everything its callbacks deliver (used by every page)
// ---------------------------------------------------------------------------------------------------------------------

function MqClient(_url, _options = undefined) constructor
{
    url = _url;
    statuses = [];      // every MqttStatus, in order
    msgs = [];          // every MqttMessage, plus `bytes` (array) when the payload came as a handle
    last = undefined;   // the last MqttStatus
    state = MqttState.Disconnected;
    results = {};       // publish / subscribe results by request id
    on_msg_extra = undefined;

    on_status = function(_s)
    {
        array_push(statuses, _s);
        last = _s;
        state = _s.state;
    };
    on_message = function(_m)
    {
        // A payload that `text` can't carry is read here, in the callback (it waits at most 60 s)
        _m.bytes = [];
        if (_m.payload != 0)
        {
            var _b = buffer_create(max(1, _m.size), buffer_fixed, 1);
            var _n = mqtt_payload_read(_m.payload, _b, 0);
            if (_n == _m.size)
            {
                buffer_seek(_b, buffer_seek_start, 0);
                repeat (_n) array_push(_m.bytes, buffer_read(_b, buffer_u8));
            }
            buffer_delete(_b);
        }
        array_push(msgs, _m);
        if (array_length(msgs) > 500) array_delete(msgs, 0, 1);
        if (!is_undefined(on_msg_extra)) on_msg_extra(_m);
    };
    /// Stores a publish / subscribe result under its request id
    on_result = function(_r) { results[$ string(_r.request)] = _r; };

    cid = mqtt_create(_url, _options, on_status, on_message);

    static result_of = function(_request) { return results[$ string(_request)]; };
    static is_up = function() { return state == MqttState.Connected; };
    static had_state = function(_st)
    {
        for (var _i = 0; _i < array_length(statuses); _i++) if (statuses[_i].state == _st) return true;
        return false;
    };
    /// The first message on `_topic` (and with `_text`, if given), or undefined
    static msg_on = function(_topic, _text = undefined)
    {
        for (var _i = 0; _i < array_length(msgs); _i++)
        {
            var _m = msgs[_i];
            if (_m.topic == _topic && (is_undefined(_text) || _m.text == _text)) return _m;
        }
        return undefined;
    };
    static msgs_on = function(_topic)
    {
        var _n = 0;
        for (var _i = 0; _i < array_length(msgs); _i++) if (msgs[_i].topic == _topic) _n++;
        return _n;
    };
    static close = function()
    {
        if (cid > 0) mqtt_destroy(cid);
        cid = 0;
    };
}

function mq_state_name(_st)
{
    switch (_st)
    {
        case MqttState.Disconnected: return "disconnected";
        case MqttState.Connecting: return "connecting";
        case MqttState.Connected: return "connected";
        case MqttState.WaitingToReconnect: return "waiting to reconnect";
        case MqttState.Disconnecting: return "disconnecting";
    }
    return string(_st);
}

/// One line for a client's state (and the last error)
function mq_status_text(_c)
{
    if (_c.cid <= 0) return "could not create the client: " + mqtt_last_error();
    var _s = mq_state_name(_c.state);
    if (!is_undefined(_c.last))
    {
        if (_c.state == MqttState.WaitingToReconnect) _s += $" in {_c.last.reconnect_ms} ms";
        if (_c.last.error != "") _s += ": " + _c.last.error;
    }
    return _s;
}

// ---------------------------------------------------------------------------------------------------------------------
// Log and checks
// ---------------------------------------------------------------------------------------------------------------------

/// Appends a line to the page's log (shown on screen) and, in the autotest, to <save folder>/gmmqtt_autotest_log.txt
function mq_log(_line, _col = MQ_COL_TEXT)
{
    array_push(global.mq_page_log, { text: _line, col: _col });
    if (array_length(global.mq_page_log) > 22) array_delete(global.mq_page_log, 0, 1);
    show_debug_message("[GMMQTT demo] " + _line);
    if (global.mq_autotest && !mq_is_browser())
    {
        var _f = file_text_open_append(game_save_id + "gmmqtt_autotest_log.txt");
        file_text_write_string(_f, _line);
        file_text_writeln(_f);
        file_text_close(_f);
    }
}

/// A check: logs PASS / FAIL and counts it. Returns the condition.
function mq_check(_name, _cond, _detail = "")
{
    _cond = bool(_cond);
    if (_cond) global.mq_pass++; else global.mq_fail++;
    mq_log((_cond ? "PASS " : "FAIL ") + _name + (_detail != "" ? "  (" + string(_detail) + ")" : ""), _cond ? MQ_COL_OK : MQ_COL_BAD);
    return _cond;
}

function mq_skip(_name, _why)
{
    mq_log("SKIP " + _name + "  (" + _why + ")", MQ_COL_WARN);
}

// ---------------------------------------------------------------------------------------------------------------------
// Step runner: a page lists its scenario as steps. A step is a function(frames) that returns true when it is finished
// (frames: how long the step has run). A step that returns nothing is finished at once.
// ---------------------------------------------------------------------------------------------------------------------

function MqSteps(_owner, _steps) constructor
{
    steps = [];
    for (var _i = 0; _i < array_length(_steps); _i++) steps[_i] = method(_owner, _steps[_i]);
    index = -1;
    frames = 0;
    finished = false;

    static start = function() { index = 0; frames = 0; finished = false; };
    static running = function() { return index >= 0 && !finished; };
    static update = function()
    {
        if (!running()) return;
        if (index >= array_length(steps)) { finished = true; return; }
        var _done = steps[index](frames);
        frames++;
        if (is_undefined(_done) || _done) { index++; frames = 0; }
        if (frames > 60 * 30) { mq_check($"step {index} finished in 30 s", false); index++; frames = 0; }
        if (index >= array_length(steps)) finished = true;
    };
}

// ---------------------------------------------------------------------------------------------------------------------
// UI
// ---------------------------------------------------------------------------------------------------------------------

function mq_ui_text(_x, _y, _text, _col = MQ_COL_TEXT, _halign = fa_left)
{
    draw_set_halign(_halign);
    draw_set_valign(fa_top);
    draw_set_colour(_col);
    draw_text(_x, _y, _text);
    draw_set_halign(fa_left);
}

function mq_ui_panel(_x, _y, _w, _h)
{
    draw_set_colour(MQ_COL_PANEL);
    draw_set_alpha(0.94);
    draw_roundrect_ext(_x, _y, _x + _w, _y + _h, 10, 10, false);
    draw_set_alpha(1);
}

function mq_ui_hot(_x, _y, _w, _h)
{
    var _mx = device_mouse_x_to_gui(0), _my = device_mouse_y_to_gui(0);
    return point_in_rectangle(_mx, _my, _x, _y, _x + _w, _y + _h);
}

/// A button; returns true on the frame it is clicked. `_on` draws it highlighted.
function mq_ui_button(_x, _y, _w, _h, _label, _on = false)
{
    var _hot = mq_ui_hot(_x, _y, _w, _h);
    draw_set_colour(_on ? MQ_COL_ACCENT : (_hot ? MQ_COL_BTN_HOT : MQ_COL_BTN));
    draw_roundrect_ext(_x, _y, _x + _w, _y + _h, 8, 8, false);
    mq_ui_text(_x + _w / 2, _y + (_h - string_height("A")) / 2, _label, MQ_COL_TEXT, fa_center);
    return _hot && mouse_check_button_pressed(mb_left);
}

/// A horizontal slider; returns the new value (whole steps of `_step`)
function mq_ui_slider(_x, _y, _w, _label, _value, _min, _max, _step = 1)
{
    mq_ui_text(_x, _y, _label + ": " + string(_value), MQ_COL_TEXT);
    var _ty = _y + 30;
    draw_set_colour(MQ_COL_BTN);
    draw_roundrect_ext(_x, _ty, _x + _w, _ty + 10, 5, 5, false);
    var _t = (_value - _min) / max(1, _max - _min);
    draw_set_colour(MQ_COL_ACCENT);
    draw_roundrect_ext(_x, _ty, _x + _w * _t, _ty + 10, 5, 5, false);
    draw_set_colour(MQ_COL_TEXT);
    draw_circle(_x + _w * _t, _ty + 5, 10, false);
    if (mouse_check_button(mb_left) && mq_ui_hot(_x - 10, _ty - 14, _w + 20, 38))
    {
        var _mx = device_mouse_x_to_gui(0);
        var _v = _min + clamp((_mx - _x) / _w, 0, 1) * (_max - _min);
        return clamp(round(_v / _step) * _step, _min, _max);
    }
    return _value;
}

/// Title, help line and the ESC hint
function mq_draw_header(_title, _help)
{
    var _w = display_get_gui_width();
    mq_ui_text(24, 14, _title, MQ_COL_ACCENT);
    mq_ui_text(24, 38, _help, MQ_COL_DIM);
    if (os_type == os_ios || os_type == os_android)   // no ESC key there: a button
    {
        var _bx = _w - 190;
        draw_set_alpha(0.25);
        draw_roundrect(_bx, 4, _bx + 182, 50, false);
        draw_set_alpha(1);
        mq_ui_text(_bx + 91, 14, "Back to menu", MQ_COL_DIM, fa_center);
        if (mouse_check_button_pressed(mb_left) && point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0), _bx, 0, _bx + 190, 54)) room_goto(rm_mqtt_menu);
    }
    else mq_ui_text(_w - 24, 14, "ESC: back to the menu", MQ_COL_DIM, fa_right);
}

/// The page log in a panel
function mq_draw_log(_x, _y, _w, _h)
{
    mq_ui_panel(_x, _y, _w, _h);
    var _ly = _y + 10;
    var _first = max(0, array_length(global.mq_page_log) - floor((_h - 20) / 24));
    for (var _i = _first; _i < array_length(global.mq_page_log); _i++)
    {
        var _l = global.mq_page_log[_i];
        mq_ui_text(_x + 12, _ly, string_copy(_l.text, 1, floor((_w - 24) / 8)), _l.col);
        _ly += 24;
    }
}
