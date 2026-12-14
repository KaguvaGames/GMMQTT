/// Tests: every feature against a real broker (see scr_mqtt_demo for the settings). Runs by itself in the autotest,
/// or with the "Run" button. Every topic is under gmmqtt/test/<random>... so runs never mix.
global.mq_page_log = [];
global.mq_page_done = false;
url = mq_url();
browser = mq_is_browser();

/// A client of the test broker that the page closes at the end
make = function(_url, _options = undefined)
{
    var _c = new MqClient(_url, _options);
    array_push(clients, _c);
    return _c;
};
options = function(_version = MqttVersion.V5, _client_id = "")
{
    var _o = new MqttOptions();
    _o.version = _version;
    if (_client_id != "") _o.client_id = _client_id;
    _o.connect_timeout_ms = 5000;
    return _o;
};
pub_opts = function(_qos, _retain = false)
{
    var _po = new MqttPublishOptions();
    _po.qos = _qos;
    _po.retain = _retain;
    return _po;
};
sub_opts = function(_qos)
{
    var _so = new MqttSubscribeOptions();
    _so.qos = _qos;
    return _so;
};
/// The callback result of a named request (undefined while it is pending)
res = function(_c, _name)
{
    var _id = reqs[$ _name];
    return is_undefined(_id) ? undefined : _c.result_of(_id);
};

/// A transport probe: connect, subscribe, publish QoS 1 to itself, wait for the echo. `_expect_ok` false: it must fail
add_probe = function(_name, _url, _o, _expect_ok = true)
{
    if (!_expect_ok) _o.auto_reconnect = false;
    var _p = { name: _name, client: make(_url, _o), phase: 0, expect_ok: _expect_ok, done: false, ok: false, detail: "", sub: 0, pub: 0 };
    if (_p.client.cid > 0) mqtt_connect(_p.client.cid);
    else { _p.done = true; _p.detail = "mqtt_create: " + mqtt_last_error(); }
    array_push(probes, _p);
};
update_probe = function(_p)
{
    if (_p.done) return;
    var _c = _p.client, _topic = base + "/probe/" + _p.name;
    if (_c.state == MqttState.Disconnected && array_length(_c.statuses) > 1)
    {
        _p.done = true;
        _p.detail = is_undefined(_c.last) ? "" : _c.last.error;
        return;
    }
    if (_p.phase == 0 && _c.is_up())
    {
        _p.sub = mqtt_subscribe(_c.cid, _topic, sub_opts(1), _c.on_result);
        _p.phase = 1;
    }
    if (_p.phase == 1 && !is_undefined(_c.result_of(_p.sub)))
    {
        _p.pub = mqtt_publish(_c.cid, _topic, "probe " + _p.name, pub_opts(1), _c.on_result);
        _p.phase = 2;
    }
    if (_p.phase == 2 && !is_undefined(_c.msg_on(_topic, "probe " + _p.name)) && !is_undefined(_c.result_of(_p.pub)))
    {
        _p.done = true;
        _p.ok = _c.result_of(_p.pub).ok;
        _p.detail = "echo received";
    }
};

// ---------------------------------------------------------------------------------------------------------------------
// The scenario
// ---------------------------------------------------------------------------------------------------------------------

st_basics = function()
{
    mq_log($"broker {url}, topics under {base}");
    var _v = mqtt_version();
    mq_check("mqtt_version", is_string(_v) && string_pos("GMMQTT", _v) == 1, _v);
    mq_check("topic_matches a/+/c ~ a/b/c", mqtt_topic_matches("a/+/c", "a/b/c"));
    mq_check("topic_matches a/# ~ a (parent level)", mqtt_topic_matches("a/#", "a"));
    mq_check("topic_matches a/# ~ a/b/c", mqtt_topic_matches("a/#", "a/b/c"));
    mq_check("topic_matches +/b !~ a/b/c", !mqtt_topic_matches("+/b", "a/b/c"));
    mq_check("topic_matches # !~ $SYS/x", !mqtt_topic_matches("#", "$SYS/x"));
    mq_check("topic_matches $SYS/# ~ $SYS/x", mqtt_topic_matches("$SYS/#", "$SYS/x"));
    mq_check("topic_matches $share/g/a/+ ~ a/b", mqtt_topic_matches("$share/g/a/+", "a/b"));
    mq_check("topic_matches rejects the bad filter a/b#", !mqtt_topic_matches("a/b#", "a/b#"));
    mq_check("topic_matches a/+ !~ a/b/c", !mqtt_topic_matches("a/+", "a/b/c"));
    var _noop = function(_x) {};
    var _r = mqtt_create("no scheme here", undefined, _noop, _noop);
    mq_check("mqtt_create: a bad URL is InvalidArgument", _r == MqttResult.InvalidArgument && mqtt_last_error() != "", mqtt_last_error());
    _r = mqtt_create("http://localhost", undefined, _noop, _noop);
    mq_check("mqtt_create: an unknown scheme is refused", _r < 0, mqtt_last_error());
    if (browser)
    {
        _r = mqtt_create("mqtt://localhost:1883", undefined, _noop, _noop);
        mq_check("browser: mqtt:// is Unsupported", _r == MqttResult.Unsupported, mqtt_last_error());
    }
    var _o = options();
    _o.will_topic = "a/+";
    _r = mqtt_create(url, _o, _noop, _noop);
    mq_check("mqtt_create: a will topic with + is refused", _r == MqttResult.InvalidArgument, mqtt_last_error());
    _o = options();
    _o.keep_alive = 70000;
    _r = mqtt_create(url, _o, _noop, _noop);
    mq_check("mqtt_create: keep_alive 70000 is refused", _r == MqttResult.InvalidArgument, mqtt_last_error());
    mq_check("mqtt_connect(unknown) is InvalidClient", mqtt_connect(987654) == MqttResult.InvalidClient);
    mq_check("mqtt_get_state(unknown) is InvalidClient", mqtt_get_state(987654) == MqttResult.InvalidClient);
    mq_check("mqtt_is_connected(unknown) is false", !mqtt_is_connected(987654));
    mq_check("mqtt_payload_free(unknown) is false", !mqtt_payload_free(987654));
};

st_connect = function()
{
    // A: MQTT 5 (the main client), B: MQTT 3.1.1
    A = make(url, options(MqttVersion.V5, "gmmqtt-a-" + mq_random_hex(6)));
    B = make(url, options(MqttVersion.V311, "gmmqtt-b-" + mq_random_hex(6)));
    mq_check("mqtt_create A (v5) and B (v3.1.1)", A.cid > 0 && B.cid > 0 && A.cid != B.cid);
    mq_check("a new client is Disconnected", mqtt_get_state(A.cid) == MqttState.Disconnected);
    // (GML evaluates arguments right to left: call first, then read mqtt_last_error)
    var _r = mqtt_publish(A.cid, "a/+", "x");
    mq_check("publish to a/+ is refused", _r == MqttResult.InvalidArgument, mqtt_last_error());
    _r = mqtt_subscribe(A.cid, "a/#/b");
    mq_check("subscribe to a/#/b is refused", _r == MqttResult.InvalidArgument, mqtt_last_error());
    var _so = new MqttSubscribeOptions();
    _so.subscription_id = 5;
    _r = mqtt_subscribe(B.cid, "x", _so);
    mq_check("v3.1.1: subscription_id is Unsupported", _r == MqttResult.Unsupported, mqtt_last_error());
    // Queued while offline: B's publish waits for the connection (A subscribes before B connects)
    reqs.queued = mqtt_publish(B.cid, base + "/queued", "sent before connecting", pub_opts(1), B.on_result);
    mq_check("publish while disconnected is queued", reqs.queued > 0 && mqtt_get_pending(B.cid) == 1, $"{reqs.queued}, pending {mqtt_get_pending(B.cid)}");
    reqs.a_all = mqtt_subscribe(A.cid, base + "/#", sub_opts(2), A.on_result);
    mq_check("subscribe while disconnected is queued", reqs.a_all > 0);
    mq_check("mqtt_connect A", mqtt_connect(A.cid) == MqttResult.Ok);
};

st_wait_a = function(_f)
{
    if (!A.is_up() && _f < 60 * 8 && !(A.state == MqttState.Disconnected && array_length(A.statuses) > 1)) return false;
    mq_check("A connected", A.is_up(), mq_status_text(A));
    mq_check("A: statuses Connecting then Connected", array_length(A.statuses) >= 2 && A.statuses[0].state == MqttState.Connecting);
    if (A.is_up())
    {
        mq_check("A: the status says MQTT 5", A.last.version == 5 && A.last.client == A.cid, A.last.version);
        mq_check("mqtt_is_connected(A)", mqtt_is_connected(A.cid));
    }
    return true;
};

st_wait_a_sub = function(_f)
{
    var _r = res(A, "a_all");
    if (is_undefined(_r) && _f < 60 * 5) return false;
    mq_check("A subscribed to base/# with QoS 2", !is_undefined(_r) && _r.ok && array_length(_r.reason_codes) == 1 && _r.reason_codes[0] == 2,
        is_undefined(_r) ? "no answer" : string(_r.reason_codes) + " " + _r.error);
    mqtt_connect(B.cid);
    return true;
};

st_wait_b = function(_f)
{
    var _r = res(B, "queued");
    if ((!B.is_up() || is_undefined(_r) || is_undefined(A.msg_on(base + "/queued"))) && _f < 60 * 8) return false;
    mq_check("B connected (v3.1.1)", B.is_up() && B.last.version == 4, mq_status_text(B));
    mq_check("B's queued QoS 1 publish completed", !is_undefined(_r) && _r.ok && _r.result == MqttResult.Ok && _r.reason_code == -1,
        is_undefined(_r) ? "no answer" : $"{_r.result} {_r.reason_code} {_r.error}");
    mq_check("A received B's queued message", !is_undefined(A.msg_on(base + "/queued", "sent before connecting")));
    mq_check("mqtt_get_pending(B) is 0", mqtt_get_pending(B.cid) == 0);
    reqs.b_sub = mqtt_subscribe(B.cid, base + "/b/+", sub_opts(1), B.on_result);
    return true;
};

st_qos = function(_f)
{
    if (_f == 0)
    {
        reqs.q0 = mqtt_publish(A.cid, base + "/a/q0", "zero", pub_opts(0), A.on_result);
        reqs.q1 = mqtt_publish(A.cid, base + "/a/q1", "one", pub_opts(1), A.on_result);
        reqs.q2 = mqtt_publish(A.cid, base + "/a/q2", "two", pub_opts(2), A.on_result);
        reqs.utf = mqtt_publish(A.cid, base + "/a/ñandú", "ñandú ✓ 日本", pub_opts(1), A.on_result);
        mq_check("publish returns request ids", reqs.q0 > 0 && reqs.q1 > reqs.q0 && reqs.q2 > reqs.q1);
        return false;
    }
    var _all = !is_undefined(res(A, "q0")) && !is_undefined(res(A, "q1")) && !is_undefined(res(A, "q2"))
        && !is_undefined(A.msg_on(base + "/a/q0")) && !is_undefined(A.msg_on(base + "/a/q1")) && !is_undefined(A.msg_on(base + "/a/q2"))
        && !is_undefined(A.msg_on(base + "/a/ñandú")) && !is_undefined(res(B, "b_sub"));
    if (!_all && _f < 60 * 5) return false;
    var _r0 = res(A, "q0"), _r1 = res(A, "q1"), _r2 = res(A, "q2");
    mq_check("QoS 0 publish result", !is_undefined(_r0) && _r0.ok && _r0.request == reqs.q0);
    mq_check("QoS 1 publish result (PUBACK, reason 0)", !is_undefined(_r1) && _r1.ok && _r1.reason_code == 0, is_undefined(_r1) ? "" : _r1.reason_code);
    mq_check("QoS 2 publish result (PUBCOMP)", !is_undefined(_r2) && _r2.ok && _r2.reason_code == 0, is_undefined(_r2) ? "" : _r2.reason_code);
    var _m0 = A.msg_on(base + "/a/q0"), _m1 = A.msg_on(base + "/a/q1"), _m2 = A.msg_on(base + "/a/q2");
    mq_check("received QoS 0 / 1 / 2 with their QoS", !is_undefined(_m0) && !is_undefined(_m1) && !is_undefined(_m2)
        && _m0.qos == 0 && _m1.qos == 1 && _m2.qos == 2 && _m2.text == "two" && _m2.size == 3);
    mq_check("each received once (QoS 2 exactly once)", A.msgs_on(base + "/a/q1") == 1 && A.msgs_on(base + "/a/q2") == 1);
    var _mu = A.msg_on(base + "/a/ñandú");
    mq_check("UTF-8 topic and text", !is_undefined(_mu) && _mu.text == "ñandú ✓ 日本" && _mu.size == string_byte_length("ñandú ✓ 日本"));
    mq_check("message fields: client, not retained, no handle", !is_undefined(_m1) && _m1.client == A.cid && !_m1.retain && _m1.payload == 0);
    var _rb = res(B, "b_sub");
    mq_check("v3.1.1 SUBACK: QoS 1 granted", !is_undefined(_rb) && _rb.ok && _rb.reason_codes[0] == 1);
    return true;
};

st_cross = function(_f)
{
    if (_f == 0)
    {
        mqtt_publish(B.cid, base + "/b/7", "from B", pub_opts(1));
        mqtt_publish(B.cid, base + "/c/7", "not for B", pub_opts(1));
        return false;
    }
    if ((is_undefined(A.msg_on(base + "/b/7")) || is_undefined(A.msg_on(base + "/c/7")) || is_undefined(B.msg_on(base + "/b/7"))) && _f < 60 * 5) return false;
    if (_f < 20) return false;  // a moment for anything that shouldn't come
    mq_check("A (base/#) got B's messages", !is_undefined(A.msg_on(base + "/b/7", "from B")) && !is_undefined(A.msg_on(base + "/c/7")));
    mq_check("B (base/b/+) got base/b/7 only", !is_undefined(B.msg_on(base + "/b/7")) && is_undefined(B.msg_on(base + "/c/7")));
    var _m = A.msg_on(base + "/b/7");
    mq_check("B's message arrives at A with QoS 1", !is_undefined(_m) && _m.qos == 1);
    return true;
};

st_binary = function(_f)
{
    if (_f == 0)
    {
        var _b = buffer_create(16, buffer_fixed, 1);
        buffer_write(_b, buffer_u8, 9);   // skipped: the data starts at offset 1
        var _bytes = [1, 0, 2, 255, 128, 0];
        for (var _i = 0; _i < array_length(_bytes); _i++) buffer_write(_b, buffer_u8, _bytes[_i]);
        reqs.bin = mqtt_publish_buffer(A.cid, base + "/bin", _b, 1, 6, pub_opts(1), A.on_result);
        mq_check("mqtt_publish_buffer", reqs.bin > 0, reqs.bin > 0 ? "" : mqtt_last_error());
        mq_check("publish_buffer: a range outside the buffer is refused", mqtt_publish_buffer(A.cid, base + "/bin", _b, 10, 7) == MqttResult.InvalidArgument);
        buffer_delete(_b);
        var _e = buffer_create(1, buffer_fixed, 1);
        reqs.empty = mqtt_publish_buffer(A.cid, base + "/empty", _e, 0, 0, pub_opts(1), A.on_result);
        buffer_delete(_e);
        return false;
    }
    var _m = A.msg_on(base + "/bin"), _me = A.msg_on(base + "/empty");
    if ((is_undefined(_m) || is_undefined(_me)) && _f < 60 * 5) return false;
    mq_check("binary payload: a handle, not text", !is_undefined(_m) && _m.payload != 0 && _m.text == "" && _m.size == 6);
    mq_check("binary payload: mqtt_payload_read gives the bytes", !is_undefined(_m) && array_equals(_m.bytes, [1, 0, 2, 255, 128, 0]), is_undefined(_m) ? "" : string(_m.bytes));
    if (!is_undefined(_m))
    {
        var _t = buffer_create(8, buffer_fixed, 1);
        mq_check("a read payload is gone", mqtt_payload_read(_m.payload, _t, 0) == -1);
        buffer_delete(_t);
    }
    mq_check("empty payload", !is_undefined(_me) && _me.size == 0 && _me.text == "" && _me.payload == 0);
    return true;
};

st_v5_props = function(_f)
{
    if (_f == 0)
    {
        var _po = pub_opts(1);
        _po.content_type = "application/json";
        _po.response_topic = base + "/reply";
        _po.correlation_data = "corr-42";
        _po.user_properties = ["team", "red", "level", "3"];
        _po.payload_is_utf8 = true;
        _po.message_expiry = 120;
        reqs.props = mqtt_publish(A.cid, base + "/props", "{\"hp\":7}", _po, A.on_result);
        var _so = sub_opts(1);
        _so.subscription_id = 42;
        reqs.sid = mqtt_subscribe(A.cid, base + "_sid/#", _so, A.on_result);
        return false;
    }
    var _m = A.msg_on(base + "/props");
    if ((is_undefined(_m) || is_undefined(res(A, "sid"))) && _f < 60 * 5) return false;
    mq_check("v5: content type, response topic, correlation data", !is_undefined(_m) && _m.content_type == "application/json"
        && _m.response_topic == base + "/reply" && _m.correlation_data == "corr-42");
    mq_check("v5: user properties in order", !is_undefined(_m) && array_equals(_m.user_properties, ["team", "red", "level", "3"]), is_undefined(_m) ? "" : string(_m.user_properties));
    mq_check("v5: payload format 1 and message expiry", !is_undefined(_m) && _m.payload_format == 1 && _m.message_expiry > 100 && _m.message_expiry <= 120,
        is_undefined(_m) ? "" : $"{_m.payload_format} {_m.message_expiry}");
    var _r = res(A, "sid");
    mq_check("v5: subscribe with subscription_id", !is_undefined(_r) && _r.ok);
    var _plain = A.msg_on(base + "/a/q1");
    mq_check("a message without properties: -1 / empty", !is_undefined(_plain) && _plain.payload_format == -1 && _plain.message_expiry == -1 && _plain.content_type == "");
    mqtt_publish(B.cid, base + "_sid/x", "with id", pub_opts(1));
    return true;
};

st_sub_id = function(_f)
{
    var _m = A.msg_on(base + "_sid/x");
    if (is_undefined(_m) && _f < 60 * 5) return false;
    mq_check("v5: the message carries subscription id 42", !is_undefined(_m) && array_length(_m.subscription_ids) == 1 && _m.subscription_ids[0] == 42,
        is_undefined(_m) ? "none" : string(_m.subscription_ids));
    return true;
};

st_retain = function(_f)
{
    if (_f == 0)
    {
        reqs.ret = mqtt_publish(A.cid, base + "_r/state", "kept", pub_opts(1, true), A.on_result);
        return false;
    }
    if (is_undefined(C))
    {
        if (is_undefined(res(A, "ret")) && _f < 60 * 5) return false;
        C = make(url, options());   // no client id: the broker assigns one (MQTT 5)
        reqs.c_sub = mqtt_subscribe(C.cid, base + "_r/#", sub_opts(1), C.on_result);
        mqtt_connect(C.cid);
        return false;
    }
    var _m = C.msg_on(base + "_r/state");
    if (is_undefined(_m) && _f < 60 * 6) return false;
    mq_check("a new subscriber gets the retained message", !is_undefined(_m) && _m.retain && _m.text == "kept");
    mq_check("v5 with no client id: the status has assigned_client_id", C.is_up() && C.last.assigned_client_id != "", C.is_up() ? C.last.assigned_client_id : mq_status_text(C));
    mqtt_publish(A.cid, base + "_r/state", "", pub_opts(1, true));  // clears it
    return true;
};

st_no_local = function(_f)
{
    if (_f == 0)
    {
        var _so = sub_opts(1);
        _so.no_local = true;
        reqs.nl = mqtt_subscribe(C.cid, base + "_nl", _so, C.on_result);
        return false;
    }
    if (!nl_sent)
    {
        if (is_undefined(res(C, "nl")) && _f < 60 * 5) return false;
        nl_sent = true;
        mqtt_publish(C.cid, base + "_nl", "self", pub_opts(1));
        mqtt_publish(A.cid, base + "_nl", "other", pub_opts(1));
        nl_frame = _f;
        return false;
    }
    if (is_undefined(C.msg_on(base + "_nl", "other")) && _f - nl_frame < 60 * 5) return false;
    if (_f - nl_frame < 20) return false;
    mq_check("v5 no_local: C gets A's message, not its own", !is_undefined(C.msg_on(base + "_nl", "other")) && is_undefined(C.msg_on(base + "_nl", "self")));
    reqs.unsub = mqtt_unsubscribe(C.cid, base + "_nl", C.on_result);
    return true;
};

st_unsub = function(_f)
{
    var _r = res(C, "unsub");
    if (unsub_frame < 0)
    {
        if (is_undefined(_r) && _f < 60 * 5) return false;
        mq_check("unsubscribe result", !is_undefined(_r) && _r.ok && array_length(_r.reason_codes) == 1 && _r.reason_codes[0] == 0,
            is_undefined(_r) ? "no answer" : string(_r.reason_codes));
        mqtt_publish(A.cid, base + "_nl", "after unsubscribe", pub_opts(1));
        unsub_frame = _f;
        return false;
    }
    if (_f - unsub_frame < 40) return false;
    mq_check("no message after unsubscribe", is_undefined(C.msg_on(base + "_nl", "after unsubscribe")));
    return true;
};

st_will = function(_f)
{
    if (is_undefined(D))
    {
        var _o = options();
        _o.will_topic = base + "/will";
        _o.will_payload = "D vanished";
        _o.will_qos = 1;
        D = make(url, _o);
        mqtt_connect(D.cid);
        return false;
    }
    if (!will_fired)
    {
        if (!D.is_up() && _f < 60 * 5) return false;
        mq_check("D (with a will) connected", D.is_up(), mq_status_text(D));
        d_statuses = array_length(D.statuses);
        d_cid = D.cid;
        D.close();      // no DISCONNECT: the broker publishes the will
        will_fired = true;
        will_frame = _f;
        return false;
    }
    var _m = A.msg_on(base + "/will");
    // A browser can't drop a WebSocket without a close frame, and Mosquitto takes that as a clean end: no will there
    // (it still comes on a network loss or a keep-alive timeout)
    if (browser)
    {
        if (_f - will_frame < 10) return false;
        mq_skip("the will arrives after mqtt_destroy", "a browser always sends a WebSocket close frame");
    }
    else
    {
        if ((is_undefined(_m) && _f - will_frame < 60 * 6) || _f - will_frame < 10) return false;
        mq_check("the will arrives after mqtt_destroy", !is_undefined(_m) && _m.text == "D vanished" && _m.qos == 1);
    }
    mq_check("no callback after mqtt_destroy", array_length(D.statuses) == d_statuses, $"{array_length(D.statuses)} vs {d_statuses}");
    mq_check("mqtt_destroy again is InvalidClient", mqtt_destroy(d_cid) == MqttResult.InvalidClient);
    return true;
};

st_will4 = function(_f)
{
    // MQTT 5: mqtt_disconnect with reason 4 ("disconnect with will message") asks the broker to publish the will
    if (is_undefined(W))
    {
        var _o = options();
        _o.will_topic = base + "/will4";
        _o.will_payload = "W left on purpose";
        W = make(url, _o);
        mqtt_connect(W.cid);
        return false;
    }
    if (w_frame < 0)
    {
        if (!W.is_up() && _f < 60 * 5) return false;
        mq_check("mqtt_disconnect(W, 4)", mqtt_disconnect(W.cid, 4) == MqttResult.Ok);
        w_frame = _f;
        return false;
    }
    var _m = A.msg_on(base + "/will4");
    if ((is_undefined(_m) || W.state != MqttState.Disconnected) && _f - w_frame < 60 * 6) return false;
    mq_check("v5 reason 4: the broker publishes the will", !is_undefined(_m) && _m.text == "W left on purpose");
    mq_check("W ends Disconnected", W.state == MqttState.Disconnected, mq_status_text(W));
    return true;
};

st_queue_limits = function(_f)
{
    if (_f == 0)
    {
        var _o = options();
        _o.max_queued = 2;
        E = make(url, _o);
        reqs.e1 = mqtt_publish(E.cid, base + "/e", "1", pub_opts(1), E.on_result);
        reqs.e2 = mqtt_publish(E.cid, base + "/e", "2", pub_opts(1), E.on_result);
        var _r3 = mqtt_publish(E.cid, base + "/e", "3", pub_opts(1), E.on_result);
        mq_check("max_queued: the third publish is QueueFull", reqs.e1 > 0 && reqs.e2 > 0 && _r3 == MqttResult.QueueFull, _r3);
        _o = options();
        _o.max_queued = 0;
        var _z = make(url, _o);
        mq_check("max_queued 0: publish while offline is NotConnected", mqtt_publish(_z.cid, base + "/e", "x") == MqttResult.NotConnected);
        // Destroying a client answers its queued publishes' callbacks: Cancelled
        E.close();
        return false;
    }
    var _a = res(E, "e1"), _b = res(E, "e2");
    if ((is_undefined(_a) || is_undefined(_b)) && _f < 60 * 3) return false;
    mq_check("queued publishes are Cancelled by mqtt_destroy", !is_undefined(_a) && !is_undefined(_b) && !_a.ok && _a.result == MqttResult.Cancelled && _b.result == MqttResult.Cancelled,
        is_undefined(_a) ? "no answer" : $"{_a.result} {_a.error}");
    return true;
};

st_refused = function(_f)
{
    if (_f == 0)
    {
        var _o = options();
        _o.auto_reconnect = false;
        _o.connect_timeout_ms = 3000;
        F = make(browser ? $"ws://{global.mq_host}:1/mqtt" : $"mqtt://{global.mq_host}:1", _o);
        mqtt_connect(F.cid);
        return false;
    }
    if ((F.state != MqttState.Disconnected || array_length(F.statuses) < 2) && _f < 60 * 6) return false;
    mq_check("a closed port: Disconnected with an error", F.state == MqttState.Disconnected && !is_undefined(F.last) && F.last.error != "",
        mq_status_text(F));
    return true;
};

st_takeover = function(_f)
{
    // H (auto-reconnect) loses its connection when H2 connects with the same client id; it reconnects and takes the
    // id back (H2 has no auto-reconnect). Then it must have resubscribed.
    if (_f == 0)
    {
        var _id = "gmmqtt-h-" + mq_random_hex(6);
        var _o = options(MqttVersion.V5, _id);
        _o.reconnect_min_ms = 500;
        _o.reconnect_max_ms = 1000;
        H = make(url, _o);
        mqtt_subscribe(H.cid, base + "_h", sub_opts(1));
        mqtt_connect(H.cid);
        _o = options(MqttVersion.V5, _id);
        _o.auto_reconnect = false;
        H2 = make(url, _o);
        return false;
    }
    if (takeover_phase == 0)
    {
        if (!H.is_up() && _f < 60 * 5) return false;
        mqtt_connect(H2.cid);
        takeover_phase = 1;
        return false;
    }
    if (takeover_phase == 1)
    {
        // H is thrown out, waits, reconnects (which throws H2 out for good)
        if (!(H.had_state(MqttState.WaitingToReconnect) && H.is_up() && H2.state == MqttState.Disconnected && array_length(H2.statuses) >= 3) && _f < 60 * 10) return false;
        var _w = undefined;
        for (var _i = 0; _i < array_length(H.statuses); _i++) if (H.statuses[_i].state == MqttState.WaitingToReconnect) { _w = H.statuses[_i]; break; }
        mq_check("session takeover: H waits to reconnect (reason 142)", !is_undefined(_w) && _w.reason_code == 142 && _w.reconnect_ms > 0,
            is_undefined(_w) ? "never" : $"{_w.reason_code} {_w.reconnect_ms} {_w.error}");
        mq_check("H reconnected by itself", H.is_up(), mq_status_text(H));
        mq_check("H2 (no auto-reconnect) stays Disconnected", H2.state == MqttState.Disconnected, mq_status_text(H2));
        takeover_phase = 2;
        takeover_frame = _f;
        return false;
    }
    if (takeover_phase == 2)
    {
        if (_f - takeover_frame < 30) return false;   // time for the resubscribe's SUBACK
        mqtt_publish(A.cid, base + "_h", "after reconnect", pub_opts(1));
        takeover_phase = 3;
        takeover_frame = _f;
        return false;
    }
    if (is_undefined(H.msg_on(base + "_h", "after reconnect")) && _f - takeover_frame < 60 * 5) return false;
    mq_check("H resubscribed after reconnecting", !is_undefined(H.msg_on(base + "_h", "after reconnect")));
    H.close();
    H2.close();
    return true;
};

st_transports = function(_f)
{
    if (_f == 0)
    {
        var _host = global.mq_host;
        var _ca = mq_read_text("gmmqtt_autotest_ca.crt");
        var _o;
        if (!browser)
        {
            add_probe("tcp-v311", $"mqtt://{_host}:{global.mq_tcp}", options(MqttVersion.V311));
            if (global.mq_ws > 0) add_probe("ws", $"ws://{_host}:{global.mq_ws}/mqtt", options());
            else mq_skip("ws://", "GMMQTT_WS is 0");
        }
        else add_probe("ws-v311", $"ws://{_host}:{global.mq_ws}/mqtt", options(MqttVersion.V311));

        if (!browser && global.mq_auth > 0)
        {
            _o = options();
            _o.username = global.mq_user;
            _o.password = global.mq_password;
            add_probe("auth", $"mqtt://{_host}:{global.mq_auth}", _o);
            _o = options();
            _o.username = global.mq_user;
            _o.password = "wrong-" + mq_random_hex(4);
            add_probe("auth-bad-password", $"mqtt://{_host}:{global.mq_auth}", _o, false);
            add_probe("auth-none-v311", $"mqtt://{_host}:{global.mq_auth}", options(MqttVersion.V311), false);
        }
        else mq_skip("user name / password", browser ? "the test broker's password port has no WebSocket listener" : "GMMQTT_AUTH is 0");

        if (!browser && global.mq_tls > 0 && _ca != "")
        {
            // tls_ca_file is opened by the extension, so it has to be a real file: on Android an included file isn't one
            if (!file_exists(game_save_id + "gmmqtt_autotest_ca.crt"))
            {
                var _b = buffer_create(string_byte_length(_ca), buffer_fixed, 1);
                buffer_write(_b, buffer_text, _ca);
                buffer_save(_b, game_save_id + "gmmqtt_autotest_ca.crt");
                buffer_delete(_b);
            }
            _o = options();
            _o.tls_ca_file = game_save_id + "gmmqtt_autotest_ca.crt";
            add_probe("tls-ca-file", $"mqtts://{_host}:{global.mq_tls}", _o);
            if (os_type == os_linux)
            {
                // GameMaker ships included files in lower case on Linux: a name with capitals has to find them
                _o = options();
                _o.tls_ca_file = game_save_id + "GMMQTT_Autotest_CA.crt";
                add_probe("tls-ca-file-capitals", $"mqtts://{_host}:{global.mq_tls}", _o);
            }
            _o = options(MqttVersion.V311);
            _o.tls_ca_pem = _ca;
            add_probe("tls-ca-pem-v311", $"mqtts://{_host}:{global.mq_tls}", _o);
            add_probe("tls-untrusted", $"mqtts://{_host}:{global.mq_tls}", options(), false);
            _o = options();
            _o.tls_ca_pem = _ca;
            _o.tls_server_name = "wrong.example";
            add_probe("tls-wrong-name", $"mqtts://{_host}:{global.mq_tls}", _o, false);
            _o = options();
            _o.tls_verify = false;
            add_probe("tls-no-verify", $"mqtts://{_host}:{global.mq_tls}", _o);
        }
        else if (!browser) mq_skip("mqtts://", "GMMQTT_TLS is 0 or gmmqtt_autotest_ca.crt is missing");

        if (!browser && global.mq_mtls > 0 && _ca != "")
        {
            _o = options();
            _o.tls_ca_pem = _ca;
            _o.tls_cert_pem = mq_read_text("gmmqtt_autotest_client.crt");
            _o.tls_key_pem = mq_read_text("gmmqtt_autotest_client.key");
            add_probe("mtls", $"mqtts://{_host}:{global.mq_mtls}", _o);
            _o = options();
            _o.tls_ca_pem = _ca;
            add_probe("mtls-no-cert", $"mqtts://{_host}:{global.mq_mtls}", _o, false);
        }
        else if (!browser) mq_skip("mutual TLS", "GMMQTT_MTLS is 0 or the certificates are missing");

        if (!browser && global.mq_wss > 0 && _ca != "")
        {
            _o = options();
            _o.tls_ca_pem = _ca;
            add_probe("wss", $"wss://{_host}:{global.mq_wss}/mqtt", _o);
        }
        else if (browser) mq_skip("wss://", "the test broker's certificate is self-signed: a browser won't trust it");
        else mq_skip("wss://", "GMMQTT_WSS is 0 or gmmqtt_autotest_ca.crt is missing");
        return false;
    }
    var _all = true;
    for (var _i = 0; _i < array_length(probes); _i++)
    {
        update_probe(probes[_i]);
        if (!probes[_i].done) _all = false;
    }
    if (!_all && _f < 60 * 12) return false;
    for (var _i = 0; _i < array_length(probes); _i++)
    {
        var _p = probes[_i];
        var _good = _p.expect_ok ? (_p.done && _p.ok) : (_p.done && !_p.ok && _p.detail != "");
        mq_check((_p.expect_ok ? "connects: " : "is refused: ") + _p.name, _good, _p.done ? _p.detail : "timeout: " + mq_status_text(_p.client));
    }
    return true;
};

st_disconnect = function(_f)
{
    if (_f == 0)
    {
        reqs.last = mqtt_publish(A.cid, base + "/last", "last words", pub_opts(2), A.on_result);
        mq_check("mqtt_disconnect: a bad reason code is refused", mqtt_disconnect(A.cid, 300) == MqttResult.InvalidArgument);
        mq_check("mqtt_disconnect A", mqtt_disconnect(A.cid, 0) == MqttResult.Ok);
        return false;
    }
    if (A.state != MqttState.Disconnected && _f < 60 * 6) return false;
    var _r = res(A, "last");
    mq_check("disconnect waits for the QoS 2 publish", !is_undefined(_r) && _r.ok, is_undefined(_r) ? "no answer" : _r.error);
    mq_check("A: Disconnecting then Disconnected", A.had_state(MqttState.Disconnecting) && A.state == MqttState.Disconnected && mqtt_get_state(A.cid) == MqttState.Disconnected);
    mq_check("a clean disconnect has no error", !is_undefined(A.last) && A.last.error == "", is_undefined(A.last) ? "" : A.last.error);
    mq_check("mqtt_disconnect B", mqtt_disconnect(B.cid, 0) == MqttResult.Ok);
    return true;
};

st_end = function(_f)
{
    if (B.state != MqttState.Disconnected && _f < 60 * 6) return false;
    mq_check("B disconnected", B.state == MqttState.Disconnected);
    var _a = A.cid;
    for (var _i = 0; _i < array_length(clients); _i++) clients[_i].close();
    mq_check("a destroyed client is gone", mqtt_get_state(_a) == MqttResult.InvalidClient);
    mq_log($"tests finished: {global.mq_pass} passed, {global.mq_fail} failed", global.mq_fail ? MQ_COL_BAD : MQ_COL_OK);
    global.mq_page_done = true;
    return true;
};

reset = function()
{
    if (is_array(clients)) for (var _i = 0; _i < array_length(clients); _i++) clients[_i].close();
    clients = [];
    probes = [];
    reqs = {};
    A = undefined; B = undefined; C = undefined; D = undefined; W = undefined; w_frame = -1; E = undefined; F = undefined; H = undefined; H2 = undefined;
    nl_sent = false; nl_frame = 0;
    unsub_frame = -1;
    will_fired = false; will_frame = 0; d_statuses = 0; d_cid = 0;
    takeover_phase = 0; takeover_frame = 0;
    base = "gmmqtt/test/" + mq_random_hex(8);
};
clients = undefined;
reset();

runner = new MqSteps(self, [st_basics, st_connect, st_wait_a, st_wait_a_sub, st_wait_b, st_qos, st_cross, st_binary, st_v5_props,
    st_sub_id, st_retain, st_no_local, st_unsub, st_will, st_will4, st_queue_limits, st_refused, st_takeover, st_transports,
    st_disconnect, st_end]);
if (global.mq_autotest) runner.start();
