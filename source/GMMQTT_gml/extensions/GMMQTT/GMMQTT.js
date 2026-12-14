// GMMQTT for HTML5: an MQTT 3.1.1 / 5.0 client over the browser's WebSocket (ws:// and wss:// only: browsers can't
// open TCP sockets, and the browser does TLS with its own trusted certificates, so the tls_* options are ignored).
//
// extgen has no web target, so this file speaks extgen's wire format itself: the generated GML wrappers
// (scripts/GMMQTT_API) call the same external functions (__EXT_NATIVE__mqtt_*) as on the native platforms. In an HTML5
// build buffer_get_address() returns the buffer's ArrayBuffer: argument buffers are read here, and callbacks are queued
// here and handed to ExtensionCore's dispatcher by __EXT_NATIVE__GMMQTT_invocation_handler, like code_gen/core/GMExtWire.h
// does natively. (The wire code follows GMMaps.js.)
// The behaviour mirrors the native client (source/src/native/GMMQTT_native.cpp): keep them in step.
(function () {
    "use strict";

    var VERSION = "1.0.0";
    var R_OK = 0, R_INVALID_CLIENT = -1, R_INVALID_ARGUMENT = -2, R_NOT_CONNECTED = -3, R_QUEUE_FULL = -4,
        R_UNSUPPORTED = -5, R_TOO_LARGE = -6, R_FAILED = -7, R_CANCELLED = -8;
    var S_DISCONNECTED = 0, S_CONNECTING = 1, S_CONNECTED = 2, S_WAITING = 3, S_DISCONNECTING = 4;
    var PAYLOAD_KEEP_MS = 60000, PAYLOAD_MAX_BYTES = 64 * 1024 * 1024, DISCONNECT_GRACE_MS = 5000;
    var MAX_REMAINING = 268435455;

    // MQTT packet types
    var CONNECT = 1, CONNACK = 2, PUBLISH = 3, PUBACK = 4, PUBREC = 5, PUBREL = 6, PUBCOMP = 7, SUBSCRIBE = 8,
        SUBACK = 9, UNSUBSCRIBE = 10, UNSUBACK = 11, PINGREQ = 12, PINGRESP = 13, DISCONNECT = 14, AUTH = 15;

    // ExtensionCore wire tags and the codec ids of the generated decoders (__GMMQTT_get_decoders)
    var TAG_ARRAY = 254, TAG_TYPED_STRUCT = 249;
    var CODEC_STATUS = 3, CODEC_MESSAGE = 4, CODEC_PUBLISH_RESULT = 5, CODEC_SUBSCRIBE_RESULT = 6;
    var CMD_EXECUTE = 1, CMD_RELEASE = 2;

    var utf8enc = new TextEncoder(), utf8dec = new TextDecoder(), utf8strict = new TextDecoder("utf-8", { fatal: true });

    // ------------------------------------------------------------------------------------------------------------
    // extgen wire: reading argument buffers (little-endian), writing callback values
    // ------------------------------------------------------------------------------------------------------------

    function Reader(ab) {
        this.dv = new DataView(ab);
        this.u8 = new Uint8Array(ab);
        this.pos = 0;
    }
    Reader.prototype.bool = function () { return this.dv.getUint8(this.pos++) !== 0; };
    Reader.prototype.i32 = function () { var v = this.dv.getInt32(this.pos, true); this.pos += 4; return v; };
    Reader.prototype.u32 = function () { var v = this.dv.getUint32(this.pos, true); this.pos += 4; return v; };
    Reader.prototype.u64 = function () {
        var lo = this.dv.getUint32(this.pos, true), hi = this.dv.getUint32(this.pos + 4, true);
        this.pos += 8;
        return hi * 4294967296 + lo;
    };
    Reader.prototype.f64 = function () { var v = this.dv.getFloat64(this.pos, true); this.pos += 8; return v; };
    Reader.prototype.str = function () {
        var n = this.u32();
        var s = utf8dec.decode(this.u8.subarray(this.pos, this.pos + n));
        this.pos += n + 1; // + NUL
        return s;
    };
    Reader.prototype.strs = function () {
        var n = this.u32(), out = new Array(n);
        for (var i = 0; i < n; i++) out[i] = this.str();
        return out;
    };
    // A callback handle: 8 bytes kept as they are and sent back as they are
    Reader.prototype.fn = function () {
        var h = this.u8.slice(this.pos, this.pos + 8);
        this.pos += 8;
        return new GMFunction(h);
    };
    Reader.prototype.opt = function (read) { return this.bool() ? read.call(this) : undefined; };
    var R = Reader.prototype;

    function Writer() { this.bytes = []; }
    Writer.prototype.u8 = function (v) { this.bytes.push(v & 255); };
    Writer.prototype.raw = function (arr) { for (var i = 0; i < arr.length; i++) this.bytes.push(arr[i]); };
    Writer.prototype.bool = function (v) { this.u8(v ? 1 : 0); };
    Writer.prototype.u16 = function (v) { this.u8(v); this.u8(v >> 8); };
    Writer.prototype.u32 = function (v) { this.u8(v); this.u8(v >> 8); this.u8(v >> 16); this.u8(v >>> 24); };
    Writer.prototype.i32 = function (v) { this.u32(v | 0); };
    var f64buf = new DataView(new ArrayBuffer(8));
    Writer.prototype.f64 = function (v) {
        f64buf.setFloat64(0, +v, true);
        for (var i = 0; i < 8; i++) this.u8(f64buf.getUint8(i));
    };
    Writer.prototype.str = function (s) {
        var b = utf8enc.encode(s == null ? "" : String(s));
        this.u32(b.length);
        this.raw(b);
        this.u8(0);
    };

    // Struct fields, in the generated codecs' order (spec.gmidl)
    function putStatus(w, s) {
        w.i32(s.client); w.i32(s.state); w.bool(s.session_present); w.i32(s.reason_code); w.str(s.error);
        w.i32(s.reconnect_ms); w.i32(s.attempt); w.i32(s.version); w.str(s.assigned_client_id);
        w.i32(s.server_keep_alive); w.i32(s.maximum_qos); w.bool(s.retain_available); w.f64(s.maximum_packet_size);
        w.i32(s.receive_maximum); w.str(s.reason_string);
    }
    function putMessage(w, m) {
        w.i32(m.client); w.str(m.topic); w.str(m.text); w.i32(m.payload); w.i32(m.size); w.i32(m.qos); w.bool(m.retain);
        w.bool(m.dup); w.str(m.content_type); w.str(m.response_topic); w.str(m.correlation_data); w.i32(m.payload_format);
        w.f64(m.message_expiry);
        w.u32(m.subscription_ids.length);
        for (var i = 0; i < m.subscription_ids.length; i++) w.f64(m.subscription_ids[i]);
        w.u32(m.user_properties.length);
        for (var j = 0; j < m.user_properties.length; j++) w.str(m.user_properties[j]);
    }
    function putPublishResult(w, r) {
        w.i32(r.client); w.i32(r.request); w.bool(r.ok); w.i32(r.result); w.i32(r.reason_code); w.str(r.error);
    }
    function putSubscribeResult(w, r) {
        w.i32(r.client); w.i32(r.request); w.bool(r.ok); w.i32(r.result);
        w.u32(r.reason_codes.length);
        for (var i = 0; i < r.reason_codes.length; i++) w.f64(r.reason_codes[i]);
        w.str(r.error);
    }
    var PUT = {};
    PUT[CODEC_STATUS] = putStatus; PUT[CODEC_MESSAGE] = putMessage;
    PUT[CODEC_PUBLISH_RESULT] = putPublishResult; PUT[CODEC_SUBSCRIBE_RESULT] = putSubscribeResult;

    function readOptions(r) {
        return {
            client_id: r.opt(R.str), version: r.opt(R.u64), clean_start: r.opt(R.bool), keep_alive: r.opt(R.i32),
            session_expiry: r.opt(R.f64), username: r.opt(R.str), password: r.opt(R.str),
            connect_timeout_ms: r.opt(R.i32), auto_reconnect: r.opt(R.bool), reconnect_min_ms: r.opt(R.i32),
            reconnect_max_ms: r.opt(R.i32), resubscribe: r.opt(R.bool), max_queued: r.opt(R.i32),
            will_topic: r.opt(R.str), will_payload: r.opt(R.str), will_qos: r.opt(R.i32), will_retain: r.opt(R.bool),
            will_delay: r.opt(R.f64), will_message_expiry: r.opt(R.f64), user_properties: r.opt(R.strs),
            receive_maximum: r.opt(R.i32), maximum_packet_size: r.opt(R.f64), topic_alias_maximum: r.opt(R.i32),
            tls_verify: r.opt(R.bool), tls_ca_pem: r.opt(R.str), tls_ca_file: r.opt(R.str), tls_cert_pem: r.opt(R.str),
            tls_key_pem: r.opt(R.str), tls_key_password: r.opt(R.str), tls_server_name: r.opt(R.str)
        };
    }
    function readPublishOptions(r) {
        return {
            qos: r.opt(R.i32), retain: r.opt(R.bool), message_expiry: r.opt(R.f64), content_type: r.opt(R.str),
            response_topic: r.opt(R.str), correlation_data: r.opt(R.str), payload_is_utf8: r.opt(R.bool),
            user_properties: r.opt(R.strs)
        };
    }
    function readSubscribeOptions(r) {
        return {
            qos: r.opt(R.i32), no_local: r.opt(R.bool), retain_as_published: r.opt(R.bool),
            retain_handling: r.opt(R.u64), subscription_id: r.opt(R.f64)
        };
    }

    // Buffers passed to a function arrive first through __GMMQTT_queue_buffer, in argument order
    var queuedBuffers = [];
    function takeBuffer() {
        var b = queuedBuffers.shift();
        return b || { ab: null, size: 0 };
    }

    // ------------------------------------------------------------------------------------------------------------
    // Callbacks: the dispatch queue that ExtensionCore drains every frame
    // ------------------------------------------------------------------------------------------------------------

    var queue = []; // packets (byte arrays)

    function GMFunction(handle) { this.handle = handle; this.released = false; }
    GMFunction.prototype.call = function (codec, value) {
        if (this.released) return;
        var w = new Writer();
        w.raw(this.handle);
        w.u8(CMD_EXECUTE);
        w.u8(TAG_ARRAY);
        w.u16(1);
        w.u8(TAG_TYPED_STRUCT);
        w.u32(codec);
        PUT[codec](w, value);
        queue.push(w.bytes);
    };
    GMFunction.prototype.release = function () {
        if (this.released) return;
        this.released = true;
        var w = new Writer();
        w.raw(this.handle);
        w.u8(CMD_RELEASE);
        queue.push(w.bytes);
    };
    // One-shot callbacks (publish / subscribe results): answer once, then let GML forget the function
    function answer(cb, codec, value) { if (cb) { cb.call(codec, value); cb.release(); } }

    // ------------------------------------------------------------------------------------------------------------
    // MQTT bytes (big-endian)
    // ------------------------------------------------------------------------------------------------------------

    function MW() { this.b = []; }
    MW.prototype.u8 = function (v) { this.b.push(v & 255); };
    MW.prototype.u16 = function (v) { this.b.push((v >> 8) & 255, v & 255); };
    MW.prototype.u32 = function (v) { this.u16(Math.floor(v / 65536) & 0xFFFF); this.u16(v & 0xFFFF); };
    MW.prototype.varint = function (v) {
        do {
            var x = v % 128;
            v = Math.floor(v / 128);
            if (v > 0) x |= 0x80;
            this.b.push(x);
        } while (v > 0);
    };
    MW.prototype.raw = function (arr) { for (var i = 0; i < arr.length; i++) this.b.push(arr[i]); };
    MW.prototype.bin = function (bytes) { this.u16(bytes.length); this.raw(bytes); };
    MW.prototype.str = function (s) { this.bin(utf8enc.encode(s)); };
    MW.prototype.props = function (p) {
        var w = new MW();
        if (p.payload_format !== undefined) { w.u8(0x01); w.u8(p.payload_format); }
        if (p.message_expiry !== undefined) { w.u8(0x02); w.u32(p.message_expiry); }
        if (p.content_type !== undefined) { w.u8(0x03); w.str(p.content_type); }
        if (p.response_topic !== undefined) { w.u8(0x08); w.str(p.response_topic); }
        if (p.correlation_data !== undefined) { w.u8(0x09); w.str(p.correlation_data); }
        if (p.subscription_ids) for (var i = 0; i < p.subscription_ids.length; i++) { w.u8(0x0B); w.varint(p.subscription_ids[i]); }
        if (p.session_expiry !== undefined) { w.u8(0x11); w.u32(p.session_expiry); }
        if (p.will_delay !== undefined) { w.u8(0x18); w.u32(p.will_delay); }
        if (p.receive_maximum !== undefined) { w.u8(0x21); w.u16(p.receive_maximum); }
        if (p.topic_alias_maximum !== undefined) { w.u8(0x22); w.u16(p.topic_alias_maximum); }
        if (p.user) for (var j = 0; j < p.user.length; j++) { w.u8(0x26); w.str(p.user[j][0]); w.str(p.user[j][1]); }
        if (p.maximum_packet_size !== undefined) { w.u8(0x27); w.u32(p.maximum_packet_size); }
        this.varint(w.b.length);
        this.raw(w.b);
    };
    function frame(header, body) {
        var w = new MW();
        w.u8(header);
        w.varint(body.length);
        var out = new Uint8Array(w.b.length + body.length);
        out.set(w.b, 0);
        out.set(body, w.b.length);
        return out;
    }

    function MR(u8, start, end) { this.u8 = u8; this.pos = start; this.end = end; this.ok = true; }
    MR.prototype.left = function () { return this.end - this.pos; };
    MR.prototype.byte = function () { if (this.pos >= this.end) { this.ok = false; return 0; } return this.u8[this.pos++]; };
    MR.prototype.u16 = function () { var a = this.byte(), b = this.byte(); return (a << 8) | b; };
    MR.prototype.u32 = function () { var a = this.u16(), b = this.u16(); return a * 65536 + b; };
    MR.prototype.varint = function () {
        var v = 0, mul = 1;
        for (var i = 0; i < 4; i++) {
            var b = this.byte();
            if (!this.ok) return 0;
            v += (b & 0x7F) * mul;
            if (!(b & 0x80)) return v;
            mul *= 128;
        }
        this.ok = false;
        return 0;
    };
    MR.prototype.bin = function () {
        var n = this.u16();
        if (!this.ok || n > this.left()) { this.ok = false; this.pos = this.end; return new Uint8Array(0); }
        var b = this.u8.subarray(this.pos, this.pos + n);
        this.pos += n;
        return b;
    };
    MR.prototype.str = function () { return utf8dec.decode(this.bin()); };
    MR.prototype.props = function () {
        var p = { subscription_ids: [], user: [] };
        var len = this.varint();
        if (!this.ok || len > this.left()) { this.ok = false; return p; }
        var r = new MR(this.u8, this.pos, this.pos + len);
        this.pos += len;
        while (r.ok && r.left() > 0) {
            var id = r.varint();
            switch (id) {
                case 0x01: p.payload_format = r.byte(); break;
                case 0x02: p.message_expiry = r.u32(); break;
                case 0x03: p.content_type = r.str(); break;
                case 0x08: p.response_topic = r.str(); break;
                case 0x09: p.correlation_data = r.str(); break;
                case 0x0B: p.subscription_ids.push(r.varint()); break;
                case 0x11: p.session_expiry = r.u32(); break;
                case 0x12: p.assigned_client_id = r.str(); break;
                case 0x13: p.server_keep_alive = r.u16(); break;
                case 0x15: case 0x1A: case 0x1C: r.str(); if (id === 0x1C) p.server_reference = "?"; break;
                case 0x16: r.bin(); break;
                case 0x17: case 0x19: r.byte(); break;
                case 0x18: r.u32(); break;
                case 0x1F: p.reason_string = r.str(); break;
                case 0x21: p.receive_maximum = r.u16(); break;
                case 0x22: p.topic_alias_maximum = r.u16(); break;
                case 0x23: p.topic_alias = r.u16(); break;
                case 0x24: p.maximum_qos = r.byte(); break;
                case 0x25: p.retain_available = r.byte(); break;
                case 0x26: var k = r.str(), v = r.str(); p.user.push([k, v]); break;
                case 0x27: p.maximum_packet_size = r.u32(); break;
                case 0x28: case 0x29: case 0x2A: r.byte(); break;
                default: r.ok = false; break;
            }
        }
        if (!r.ok) this.ok = false;
        return p;
    };

    // ------------------------------------------------------------------------------------------------------------
    // Topics
    // ------------------------------------------------------------------------------------------------------------

    function validUtf8NoNul(bytes) {
        for (var i = 0; i < bytes.length; i++) if (bytes[i] === 0) return false;
        try { utf8strict.decode(bytes); return true; } catch (e) { return false; }
    }
    function topicNameProblem(t) {
        if (typeof t !== "string" || t.length === 0) return "the topic is empty";
        var b = utf8enc.encode(t);
        if (b.length > 65535) return "the topic is longer than 65535 bytes";
        if (t.indexOf("+") >= 0 || t.indexOf("#") >= 0) return "a topic to publish to can't hold + or #";
        if (t.indexOf("\u0000") >= 0) return "the topic is not valid UTF-8 (or holds a 0 byte)";
        return "";
    }
    function topicFilterProblem(f) {
        if (typeof f !== "string" || f.length === 0) return "the topic filter is empty";
        if (utf8enc.encode(f).length > 65535) return "the topic filter is longer than 65535 bytes";
        if (f.indexOf("\u0000") >= 0) return "the topic filter is not valid UTF-8 (or holds a 0 byte)";
        var levels = f.split("/");
        for (var i = 0; i < levels.length; i++) {
            var l = levels[i];
            if (l.indexOf("#") >= 0 && (l !== "#" || i !== levels.length - 1)) return "# must be a whole level, and the last one";
            if (l.indexOf("+") >= 0 && l !== "+") return "+ must be a whole level";
        }
        return "";
    }
    function topicMatches(filter, topic) {
        if (filter.indexOf("$share/") === 0) {
            var slash = filter.indexOf("/", 7);
            if (slash < 0) return false;
            filter = filter.substring(slash + 1);
        }
        if (!filter || !topic) return false;
        if (topic.charAt(0) === "$" && (filter.charAt(0) === "+" || filter.charAt(0) === "#")) return false;
        var f = filter.split("/"), t = topic.split("/");
        for (var i = 0; i < f.length; i++) {
            if (f[i] === "#") return true;
            if (i >= t.length) return false;
            if (f[i] !== "+" && f[i] !== t[i]) return false;
        }
        return f.length === t.length;
    }

    var REASONS = {
        0x00: "Success", 0x01: "Granted QoS 1", 0x02: "Granted QoS 2", 0x04: "Disconnect with will message",
        0x10: "No matching subscribers", 0x11: "No subscription existed", 0x80: "Unspecified error",
        0x81: "Malformed packet", 0x82: "Protocol error", 0x83: "Implementation specific error",
        0x84: "Unsupported protocol version", 0x85: "Client identifier not valid", 0x86: "Bad user name or password",
        0x87: "Not authorized", 0x88: "Server unavailable", 0x89: "Server busy", 0x8A: "Banned",
        0x8B: "Server shutting down", 0x8C: "Bad authentication method", 0x8D: "Keep alive timeout",
        0x8E: "Session taken over", 0x8F: "Topic filter invalid", 0x90: "Topic name invalid",
        0x91: "Packet identifier in use", 0x92: "Packet identifier not found", 0x93: "Receive maximum exceeded",
        0x94: "Topic alias invalid", 0x95: "Packet too large", 0x96: "Message rate too high", 0x97: "Quota exceeded",
        0x98: "Administrative action", 0x99: "Payload format invalid", 0x9A: "Retain not supported",
        0x9B: "QoS not supported", 0x9C: "Use another server", 0x9D: "Server moved",
        0x9E: "Shared subscriptions not supported", 0x9F: "Connection rate exceeded", 0xA0: "Maximum connect time",
        0xA1: "Subscription identifiers not supported", 0xA2: "Wildcard subscriptions not supported"
    };
    var CONNACK311 = ["Connection accepted", "Unacceptable protocol version", "Identifier rejected", "Server unavailable",
        "Bad user name or password", "Not authorized"];
    function reasonText(code) { return (REASONS[code] || "Unknown reason") + " (" + code + ")"; }
    function fatalConnack(version, code) {
        if (version === 4) return code === 1 || code === 2 || code === 4 || code === 5;
        return [0x81, 0x82, 0x84, 0x85, 0x86, 0x87, 0x8A, 0x8C].indexOf(code) >= 0;
    }

    // ------------------------------------------------------------------------------------------------------------
    // State
    // ------------------------------------------------------------------------------------------------------------

    var S = { lastError: "", clients: {}, nextClient: 0, nextRequest: 0, payloads: new Map(), payloadBytes: 0, nextPayload: 0 };

    function fail(code, msg) { S.lastError = msg; return code; }
    function ok(v) { S.lastError = ""; return v === undefined ? R_OK : v; }
    function nextRequest() { if (S.nextRequest >= 0x7FFFFFF0) S.nextRequest = 0; return ++S.nextRequest; }
    function u32ok(v) { return typeof v === "number" && isFinite(v) && v >= 0 && v <= 4294967295; }

    function payloadStore(bytes) {
        var now = Date.now();
        for (var it = S.payloads.entries(), e = it.next(); !e.done; e = it.next()) {
            if (now - e.value[1].t <= PAYLOAD_KEEP_MS && S.payloadBytes + bytes.length <= PAYLOAD_MAX_BYTES) break;
            S.payloadBytes -= e.value[1].bytes.length;
            S.payloads.delete(e.value[0]);
        }
        if (S.nextPayload >= 0x7FFFFFF0) S.nextPayload = 0;
        var id = ++S.nextPayload;
        S.payloads.set(id, { bytes: bytes, t: now });
        S.payloadBytes += bytes.length;
        return id;
    }

    function randomHex(n) {
        var b = new Uint8Array(n), s = "";
        (window.crypto || window.msCrypto).getRandomValues(b);
        for (var i = 0; i < n; i++) s += (b[i] < 16 ? "0" : "") + b[i].toString(16);
        return s;
    }

    function parseUrl(text, out) {
        var m = /^([A-Za-z0-9+.-]+):\/\/(.*)$/.exec(text || "");
        if (!m) return "the URL needs a scheme: ws:// or wss://";
        var scheme = m[1].toLowerCase();
        if (scheme === "mqtt" || scheme === "tcp" || scheme === "mqtts" || scheme === "ssl" || scheme === "tls")
            return "only ws:// and wss:// URLs work in a browser (browsers can't open TCP sockets)";
        if (scheme !== "ws" && scheme !== "wss") return "unknown URL scheme '" + scheme + "' (ws or wss in a browser)";
        var rest = m[2], slash = rest.indexOf("/");
        var hostport = slash < 0 ? rest : rest.substring(0, slash);
        var path = slash < 0 ? "/mqtt" : rest.substring(slash);
        if (hostport.indexOf("@") >= 0) return "put the user name and password in MqttOptions, not in the URL";
        if (!hostport || hostport.charAt(0) === ":") return "the URL has no host";
        out.url = scheme + "://" + hostport + (path || "/mqtt");
        return "";
    }

    // ------------------------------------------------------------------------------------------------------------
    // A client
    // ------------------------------------------------------------------------------------------------------------

    function Client(id, cfg, onStatus, onMessage) {
        this.id = id;
        this.cfg = cfg;
        this.onStatus = onStatus;
        this.onMessage = onMessage;
        this.state = S_DISCONNECTED;
        this.ws = null;
        this.inBuf = new Uint8Array(0);
        this.awaitingConnack = false;
        this.attempt = 0;
        this.reconnectMs = 0;
        this.timer = null;          // connect timeout / reconnect / disconnect grace
        this.tick = null;           // keep-alive
        this.lastSend = 0; this.pingOut = false; this.pingSent = 0;
        this.keepAlive = cfg.keep_alive;
        this.effectiveId = "";
        this.assignedId = "";
        this.serverReceiveMax = 65535; this.serverMaxQos = 2; this.serverRetain = true; this.serverMaxPacket = 0;
        this.serverKeepAlive = -1; this.sessionPresent = false; this.reasonString = "";
        this.queue = []; this.inflight = new Map(); this.subQueue = []; this.subWait = new Map();
        this.qos2 = new Set(); this.aliases = new Map(); this.subscriptions = new Map();
        this.nextPacket = 0;
        this.queued = 0; this.pending = 0;
        this.disconnectReason = 0;
        this.destroyed = false;
    }

    Client.prototype.v5 = function () { return this.cfg.version === 5; };

    Client.prototype.setState = function (s, error, reason) {
        this.state = s;
        if (this.destroyed) return;
        this.onStatus.call(CODEC_STATUS, {
            client: this.id, state: s, session_present: s === S_CONNECTED && this.sessionPresent,
            reason_code: reason === undefined ? -1 : reason, error: error || "",
            reconnect_ms: s === S_WAITING ? this.reconnectMs : 0, attempt: this.attempt, version: this.cfg.version,
            assigned_client_id: s === S_CONNECTED ? this.assignedId : "", server_keep_alive: this.serverKeepAlive,
            maximum_qos: this.serverMaxQos, retain_available: this.serverRetain,
            maximum_packet_size: this.serverMaxPacket, receive_maximum: this.serverReceiveMax,
            reason_string: this.reasonString
        });
    };

    Client.prototype.clearTimer = function () { if (this.timer) { clearTimeout(this.timer); this.timer = null; } };

    Client.prototype.closeSocket = function () {
        if (this.tick) { clearInterval(this.tick); this.tick = null; }
        if (this.ws) {
            var ws = this.ws;
            this.ws = null;
            ws.onopen = ws.onmessage = ws.onerror = ws.onclose = null;
            try { ws.close(); } catch (e) { /* already closed */ }
        }
        this.awaitingConnack = false;
        this.pingOut = false;
        this.inBuf = new Uint8Array(0);
        this.aliases.clear();
    };

    Client.prototype.cancelEverything = function (why) {
        var self = this;
        this.queue.forEach(function (p) { if (p.stage === 0) self.queued--; self.pending--; self.publishDone(p, false, R_CANCELLED, -1, why); });
        this.queue = [];
        this.inflight.forEach(function (p) { self.pending--; self.publishDone(p, false, R_CANCELLED, -1, why); });
        this.inflight.clear();
        this.subQueue.forEach(function (s) { self.subDone(s, false, R_CANCELLED, [], why); });
        this.subQueue = [];
        this.subWait.forEach(function (s) { self.subDone(s, false, R_CANCELLED, [], why); });
        this.subWait.clear();
    };

    Client.prototype.publishDone = function (p, isOk, result, reason, error) {
        answer(p.cb, CODEC_PUBLISH_RESULT, { client: this.id, request: p.request, ok: isOk, result: result, reason_code: reason, error: error || "" });
    };
    Client.prototype.subDone = function (s, isOk, result, codes, error) {
        answer(s.cb, CODEC_SUBSCRIBE_RESULT, { client: this.id, request: s.request, ok: isOk, result: result, reason_codes: codes, error: error || "" });
    };

    Client.prototype.connect = function () {
        if (this.state === S_CONNECTED || this.state === S_CONNECTING || this.state === S_DISCONNECTING) return;
        this.clearTimer();
        this.attempt++;
        this.reasonString = "";
        var self = this;
        this.setState(S_CONNECTING);
        var ws;
        try {
            ws = new WebSocket(this.cfg.url, ["mqtt"]);
        } catch (e) {
            this.failed("could not open the WebSocket: " + (e && e.message ? e.message : e), -1, false);
            return;
        }
        ws.binaryType = "arraybuffer";
        this.ws = ws;
        this.timer = setTimeout(function () {
            self.timer = null;
            if (self.state === S_CONNECTING) self.failed("connection timed out (" + self.cfg.connect_timeout_ms + " ms)", -1, false);
        }, this.cfg.connect_timeout_ms);
        ws.onopen = function () { self.sendConnect(); };
        ws.onmessage = function (ev) { self.onData(new Uint8Array(ev.data)); };
        ws.onerror = function () { /* onclose follows with the details */ };
        ws.onclose = function (ev) {
            self.ws = null;
            var why = self.state === S_CONNECTING && !self.awaitingConnack ?
                "could not connect to " + self.cfg.url + " (WebSocket closed, code " + ev.code + ")" :
                "the connection was lost (WebSocket closed, code " + ev.code + (ev.reason ? ": " + ev.reason : "") + ")";
            self.failed(why, -1, false);
        };
    };

    Client.prototype.failed = function (error, reason, fatal) {
        if (this.destroyed) return;
        this.clearTimer();
        this.closeSocket();
        var self = this;
        // Sent but unanswered: SUBSCRIBE / UNSUBSCRIBE go again after the reconnect
        var back = [];
        this.subWait.forEach(function (s) { s.packet_id = 0; back.push(s); });
        this.subWait.clear();
        this.subQueue = back.concat(this.subQueue);
        if (this.state === S_DISCONNECTING) {
            this.cancelEverything("the connection closed during mqtt_disconnect");
            this.setState(S_DISCONNECTED, error, reason);
            return;
        }
        if (this.state === S_DISCONNECTED) return;
        if (this.cfg.auto_reconnect && !fatal) {
            var shift = Math.min(Math.max(this.attempt - 1, 0), 16);
            this.reconnectMs = Math.min(this.cfg.reconnect_min_ms * Math.pow(2, shift), this.cfg.reconnect_max_ms);
            this.timer = setTimeout(function () { self.timer = null; if (self.state === S_WAITING) self.connect(); }, this.reconnectMs);
            this.setState(S_WAITING, error, reason);
        } else {
            this.setState(S_DISCONNECTED, error, reason);
        }
    };

    Client.prototype.send = function (header, body) {
        if (!this.ws || this.ws.readyState !== 1) return false;
        try { this.ws.send(frame(header, body)); } catch (e) { return false; }
        this.lastSend = Date.now();
        return true;
    };

    Client.prototype.sendConnect = function () {
        var c = this.cfg, w = new MW();
        if (!this.effectiveId) this.effectiveId = c.client_id;
        if (!this.effectiveId && c.version === 4) this.effectiveId = "gmmqtt-" + randomHex(4);
        w.str("MQTT");
        w.u8(c.version);
        var flags = 0;
        if (c.clean_start) flags |= 0x02;
        if (c.will_topic !== undefined) flags |= 0x04 | (c.will_qos << 3) | (c.will_retain ? 0x20 : 0);
        if (c.password !== undefined) flags |= 0x40;
        if (c.username !== undefined) flags |= 0x80;
        w.u8(flags);
        w.u16(c.keep_alive);
        if (this.v5()) {
            var p = { user: c.user_properties };
            if (c.session_expiry) p.session_expiry = c.session_expiry;
            if (c.receive_maximum !== 65535) p.receive_maximum = c.receive_maximum;
            if (c.maximum_packet_size) p.maximum_packet_size = c.maximum_packet_size;
            if (c.topic_alias_maximum) p.topic_alias_maximum = c.topic_alias_maximum;
            w.props(p);
        }
        w.str(this.effectiveId);
        if (c.will_topic !== undefined) {
            if (this.v5()) w.props({ will_delay: c.will_delay, message_expiry: c.will_message_expiry });
            w.str(c.will_topic);
            w.str(c.will_payload || "");
        }
        if (c.username !== undefined) w.str(c.username);
        if (c.password !== undefined) w.str(c.password);
        this.keepAlive = c.keep_alive;
        this.awaitingConnack = true;
        this.send(CONNECT << 4, w.b);
    };

    Client.prototype.allocPacketId = function () {
        for (var i = 0; i < 65536; i++) {
            this.nextPacket = (this.nextPacket + 1) & 0xFFFF;
            if (this.nextPacket === 0) this.nextPacket = 1;
            if (!this.inflight.has(this.nextPacket) && !this.subWait.has(this.nextPacket)) return this.nextPacket;
        }
        return 0;
    };

    Client.prototype.sendPublish = function (p, dup) {
        var w = new MW();
        w.str(p.topic);
        if (p.qos > 0) w.u16(p.packet_id);
        if (this.v5()) w.props(p.props);
        w.raw(p.payload);
        return this.send((PUBLISH << 4) | (dup ? 0x08 : 0) | (p.qos << 1) | (p.retain ? 1 : 0), w.b);
    };

    Client.prototype.sendSub = function (s) {
        s.packet_id = this.allocPacketId();
        var w = new MW();
        w.u16(s.packet_id);
        if (this.v5()) w.props({ subscription_ids: !s.unsubscribe && s.sub_id ? [s.sub_id] : [] });
        for (var i = 0; i < s.filters.length; i++) {
            w.str(s.filters[i]);
            if (!s.unsubscribe) w.u8(this.v5() ? s.options : (s.options & 3));
        }
        return this.send(((s.unsubscribe ? UNSUBSCRIBE : SUBSCRIBE) << 4) | 0x02, w.b);
    };

    Client.prototype.pump = function () {
        if (this.state !== S_CONNECTED && this.state !== S_DISCONNECTING) return;
        while (this.subQueue.length) {
            var s = this.subQueue[0];
            if (!this.sendSub(s)) return;
            this.subQueue.shift();
            this.subWait.set(s.packet_id, s);
        }
        while (this.queue.length) {
            if (this.ws && this.ws.bufferedAmount > 4 * 1024 * 1024) {
                var self = this;
                setTimeout(function () { self.pump(); }, 50);  // the socket is full: wait for it
                return;
            }
            var p = this.queue[0], result = R_OK, why = "";
            if (p.qos > this.serverMaxQos) { result = R_UNSUPPORTED; why = "the broker allows QoS " + this.serverMaxQos + " at most"; }
            else if (p.retain && !this.serverRetain) { result = R_UNSUPPORTED; why = "the broker does not support retained messages"; }
            else if (this.serverMaxPacket && p.payload.length + p.topic.length + 16 > this.serverMaxPacket) {
                result = R_TOO_LARGE; why = "larger than the broker's maximum packet size (" + this.serverMaxPacket + " bytes)";
            }
            if (result !== R_OK) {
                this.queue.shift(); this.queued--; this.pending--;
                this.publishDone(p, false, result, -1, why);
                continue;
            }
            if (p.qos > 0) {
                if (this.inflight.size >= this.serverReceiveMax) return;
                p.packet_id = this.allocPacketId();
                if (!p.packet_id) return;
            }
            if (!this.sendPublish(p, false)) { p.packet_id = 0; return; }
            this.queue.shift();
            this.queued--;
            if (p.qos === 0) { this.pending--; this.publishDone(p, true, R_OK, -1, ""); }
            else { p.stage = 1; this.inflight.set(p.packet_id, p); }
        }
    };

    Client.prototype.finishPublish = function (id, isOk, result, reason, error) {
        var p = this.inflight.get(id);
        if (!p) return;
        this.inflight.delete(id);
        this.pending--;
        this.publishDone(p, isOk, result, reason, error);
    };

    Client.prototype.onData = function (bytes) {
        if (this.inBuf.length) {
            var joined = new Uint8Array(this.inBuf.length + bytes.length);
            joined.set(this.inBuf, 0);
            joined.set(bytes, this.inBuf.length);
            bytes = joined;
        }
        var pos = 0;
        while (this.ws) {
            if (bytes.length - pos < 2) break;
            var header = bytes[pos], len = 0, mul = 1, i = pos + 1, done = false;
            for (; i < bytes.length && i < pos + 5; i++) {
                len += (bytes[i] & 0x7F) * mul;
                mul *= 128;
                if (!(bytes[i] & 0x80)) { done = true; break; }
            }
            if (!done) {
                if (i >= pos + 5) { this.failed("protocol error: bad packet length", -1, false); return; }
                break;
            }
            var bodyStart = i + 1;
            if (bytes.length < bodyStart + len) break;
            if (this.cfg.maximum_packet_size && bodyStart + len - pos > this.cfg.maximum_packet_size) {
                this.failed("protocol error: the broker sent a packet larger than maximum_packet_size", -1, false);
                return;
            }
            this.handle(header, new MR(bytes, bodyStart, bodyStart + len));
            pos = bodyStart + len;
        }
        this.inBuf = this.ws ? bytes.slice(pos) : new Uint8Array(0);
    };

    Client.prototype.protocolError = function (what) { this.failed("protocol error: " + what, -1, false); };

    Client.prototype.handle = function (header, r) {
        var type = header >> 4;
        if (this.awaitingConnack && type !== CONNACK) { this.protocolError("the first packet was not CONNACK"); return; }
        switch (type) {
            case CONNACK: this.onConnack(r); break;
            case PUBLISH: this.onPublish(header, r); break;
            case PUBACK: case PUBREC: case PUBREL: case PUBCOMP: this.onAck(type, r); break;
            case SUBACK: this.onSuback(false, r); break;
            case UNSUBACK: this.onSuback(true, r); break;
            case PINGRESP: this.pingOut = false; break;
            case DISCONNECT: this.onDisconnect(r); break;
            case AUTH: this.failed("the broker asked for enhanced authentication (AUTH), which GMMQTT does not support", -1, true); break;
            default: this.protocolError("unexpected packet type " + type); break;
        }
    };

    Client.prototype.onConnack = function (r) {
        var flags = r.byte(), code = r.byte(), p = { subscription_ids: [], user: [] };
        if (this.v5() && r.left() > 0) p = r.props();
        if (!r.ok) { this.protocolError("bad CONNACK"); return; }
        this.awaitingConnack = false;
        this.clearTimer();
        this.reasonString = p.reason_string || "";
        if (code !== 0) {
            var why = this.v5() ? reasonText(code) : (CONNACK311[code] || "Unknown return code") + " (" + code + ")";
            if (this.reasonString) why += ": " + this.reasonString;
            this.failed("the broker refused the connection: " + why, code, fatalConnack(this.cfg.version, code));
            return;
        }
        this.sessionPresent = (flags & 1) !== 0;
        this.serverReceiveMax = p.receive_maximum !== undefined ? Math.max(1, p.receive_maximum) : 65535;
        this.serverMaxQos = p.maximum_qos !== undefined ? p.maximum_qos : 2;
        this.serverRetain = p.retain_available !== undefined ? p.retain_available !== 0 : true;
        this.serverMaxPacket = p.maximum_packet_size !== undefined ? p.maximum_packet_size : 0;
        this.serverKeepAlive = p.server_keep_alive !== undefined ? p.server_keep_alive : -1;
        this.keepAlive = this.serverKeepAlive >= 0 ? this.serverKeepAlive : this.cfg.keep_alive;
        if (p.assigned_client_id !== undefined) { this.assignedId = p.assigned_client_id; this.effectiveId = this.assignedId; }
        this.attempt = 0;
        var self = this;
        if (!this.sessionPresent) {
            this.qos2.clear();
            var again = [];
            this.inflight.forEach(function (q) { q.stage = 0; q.packet_id = 0; self.queued++; again.push(q); });
            this.inflight.clear();
            this.queue = again.concat(this.queue);
            if (this.cfg.resubscribe) {
                var subs = [];
                this.subscriptions.forEach(function (v, f) { subs.push({ request: 0, unsubscribe: false, filters: [f], options: v.options, sub_id: v.sub_id, cb: null, packet_id: 0 }); });
                this.subQueue = subs.concat(this.subQueue);
            }
        }
        this.setState(S_CONNECTED, "", code);
        if (this.sessionPresent) {
            this.inflight.forEach(function (q, id) {
                if (q.stage === 1) self.sendPublish(q, true);
                else { var w = new MW(); w.u16(id); self.send((PUBREL << 4) | 0x02, w.b); }
            });
        }
        if (this.keepAlive > 0) this.tick = setInterval(function () { self.keepAliveTick(); }, 500);
        this.pump();
    };

    Client.prototype.keepAliveTick = function () {
        if (this.state !== S_CONNECTED && this.state !== S_DISCONNECTING) return;
        var now = Date.now(), ka = this.keepAlive * 1000;
        if (this.pingOut && now - this.pingSent >= ka) { this.failed("keep-alive timeout: no answer from the broker", -1, false); return; }
        if (!this.pingOut && now - this.lastSend >= ka) {
            this.send(PINGREQ << 4, []);
            this.pingOut = true;
            this.pingSent = now;
        }
    };

    Client.prototype.onPublish = function (header, r) {
        var qos = (header >> 1) & 3, dup = (header & 8) !== 0, retain = (header & 1) !== 0;
        if (qos === 3) { this.protocolError("PUBLISH with QoS 3"); return; }
        var topic = r.str(), id = qos > 0 ? r.u16() : 0, p = { subscription_ids: [], user: [] };
        if (this.v5()) p = r.props();
        if (!r.ok) { this.protocolError("bad PUBLISH"); return; }
        if (p.topic_alias !== undefined) {
            var a = p.topic_alias;
            if (a === 0 || a > this.cfg.topic_alias_maximum) { this.protocolError("topic alias out of range"); return; }
            if (topic === "") {
                if (!this.aliases.has(a)) { this.protocolError("unknown topic alias"); return; }
                topic = this.aliases.get(a);
            } else this.aliases.set(a, topic);
        }
        if (topic === "") { this.protocolError("PUBLISH without a topic"); return; }
        var data = r.u8.subarray(r.pos, r.end);
        var w;
        if (qos === 2 && this.qos2.has(id)) {
            w = new MW(); w.u16(id);
            this.send(PUBREC << 4, w.b);
            return;
        }
        var m = {
            client: this.id, topic: topic, text: "", payload: 0, size: data.length, qos: qos, retain: retain, dup: dup,
            content_type: p.content_type || "", response_topic: p.response_topic || "", correlation_data: p.correlation_data || "",
            payload_format: p.payload_format !== undefined ? p.payload_format : -1,
            message_expiry: p.message_expiry !== undefined ? p.message_expiry : -1,
            subscription_ids: p.subscription_ids, user_properties: []
        };
        for (var i = 0; i < p.user.length; i++) m.user_properties.push(p.user[i][0], p.user[i][1]);
        if (validUtf8NoNul(data)) m.text = utf8dec.decode(data);
        else m.payload = payloadStore(new Uint8Array(data));
        if (!this.destroyed) this.onMessage.call(CODEC_MESSAGE, m);
        if (qos === 1) { w = new MW(); w.u16(id); this.send(PUBACK << 4, w.b); }
        else if (qos === 2) { this.qos2.add(id); w = new MW(); w.u16(id); this.send(PUBREC << 4, w.b); }
    };

    Client.prototype.onAck = function (type, r) {
        var id = r.u16(), reason = 0, p = { subscription_ids: [], user: [] };
        if (this.v5() && r.left() >= 1) reason = r.byte();
        if (this.v5() && r.left() >= 1) p = r.props();
        if (!r.ok) { this.protocolError("bad acknowledgement"); return; }
        var why = reason >= 0x80 ? reasonText(reason) + (p.reason_string ? ": " + p.reason_string : "") : "";
        var reported = this.v5() ? reason : -1, w;
        if (type === PUBREL) {
            this.qos2.delete(id);
            w = new MW(); w.u16(id);
            this.send(PUBCOMP << 4, w.b);
            return;
        }
        var q = this.inflight.get(id);
        if (!q) return;
        if (type === PUBACK) {
            if (q.qos !== 1) return;
            this.finishPublish(id, reason < 0x80, reason < 0x80 ? R_OK : R_FAILED, reported, why);
        } else if (type === PUBREC) {
            if (q.qos !== 2) return;
            if (reason >= 0x80) { this.finishPublish(id, false, R_FAILED, reported, why); return; }
            q.stage = 2;
            w = new MW(); w.u16(id);
            this.send((PUBREL << 4) | 0x02, w.b);
        } else if (type === PUBCOMP) {
            if (q.qos !== 2) return;
            this.finishPublish(id, reason < 0x80, reason < 0x80 ? R_OK : R_FAILED, reported, why);
        }
        this.pump();
    };

    Client.prototype.onSuback = function (unsub, r) {
        var id = r.u16(), p = { user: [] };
        if (this.v5()) p = r.props();
        if (!r.ok) { this.protocolError(unsub ? "bad UNSUBACK" : "bad SUBACK"); return; }
        var s = this.subWait.get(id);
        if (!s) return;
        this.subWait.delete(id);
        var codes = [];
        while (r.left() > 0) codes.push(r.byte());
        if (unsub && !this.v5()) { codes = []; for (var k = 0; k < s.filters.length; k++) codes.push(0); }
        if (codes.length !== s.filters.length) { this.protocolError("the acknowledgement has the wrong number of reason codes"); return; }
        var isOk = true, why = "";
        for (var i = 0; i < codes.length; i++) {
            if (codes[i] >= 0x80) {
                if (isOk) why = s.filters[i] + ": " + (this.v5() ? reasonText(codes[i]) : "refused (128)");
                isOk = false;
            } else if (unsub) this.subscriptions.delete(s.filters[i]);
            else this.subscriptions.set(s.filters[i], { options: s.options, sub_id: s.sub_id });
        }
        if (why && p.reason_string) why += ": " + p.reason_string;
        this.subDone(s, isOk, isOk ? R_OK : R_FAILED, codes, why);
    };

    Client.prototype.onDisconnect = function (r) {
        var reason = 0, p = { user: [] };
        if (r.left() >= 1) reason = r.byte();
        if (r.left() >= 1) p = r.props();
        this.reasonString = p.reason_string || "";
        var why = "the broker disconnected: " + reasonText(reason);
        if (this.reasonString) why += ": " + this.reasonString;
        this.failed(why, reason, false);
    };

    Client.prototype.disconnect = function (reason) {
        var self = this;
        this.disconnectReason = reason;
        if (this.state === S_CONNECTED) {
            this.setState(S_DISCONNECTING);
            var deadline = Date.now() + DISCONNECT_GRACE_MS;
            var check = function () {
                self.timer = null;
                if (self.state !== S_DISCONNECTING) return;
                var idle = !self.queue.length && !self.inflight.size && !self.subQueue.length && !self.subWait.size;
                if (idle || Date.now() >= deadline) self.finishDisconnect();
                else self.timer = setTimeout(check, 20);
            };
            this.pump();
            check();
        } else if (this.state !== S_DISCONNECTING) {
            var wasActive = this.state !== S_DISCONNECTED;
            this.clearTimer();
            this.closeSocket();
            this.cancelEverything("mqtt_disconnect was called before it was sent");
            if (wasActive) this.setState(S_DISCONNECTED);
        }
    };

    Client.prototype.finishDisconnect = function () {
        var body = this.v5() && this.disconnectReason ? [this.disconnectReason] : [];
        this.send(DISCONNECT << 4, body);
        var ws = this.ws;
        if (ws) { ws.onclose = ws.onmessage = ws.onerror = null; this.ws = null; }
        this.closeSocket();
        if (ws) { try { ws.close(1000); } catch (e) { /* closed */ } }
        this.cancelEverything("mqtt_disconnect was called before the broker answered");
        this.setState(S_DISCONNECTED, "", this.disconnectReason);
    };

    Client.prototype.destroy = function () {
        this.destroyed = true;
        this.clearTimer();
        this.closeSocket();  // no DISCONNECT: the broker publishes the will
        this.cancelEverything("the client was destroyed");
        this.onStatus.release();
        this.onMessage.release();
    };

    // ------------------------------------------------------------------------------------------------------------
    // The API (names GameMaker calls: __EXT_NATIVE__<name>)
    // ------------------------------------------------------------------------------------------------------------

    var api = {};

    api.GMMQTT_invocation_handler = function (ab, size) {
        if (queue.length === 0) return 0;
        var w = new Writer();
        var n = Math.min(queue.length, 65535);
        w.u8(TAG_ARRAY);
        w.u16(n);
        for (var i = 0; i < n; i++) w.raw(queue[i]);
        var u8 = new Uint8Array(ab);
        if (w.bytes.length > Math.min(size, u8.length)) return -w.bytes.length; // GML grows the buffer and asks again
        u8.set(w.bytes, 0);
        queue.splice(0, n);
        return w.bytes.length;
    };

    api.GMMQTT_queue_buffer = function (ab, size) {
        queuedBuffers.push({ ab: ab instanceof ArrayBuffer ? ab : null, size: size | 0 });
        if (queuedBuffers.length > 16) queuedBuffers.shift();
        return 0;
    };

    api.mqtt_version = function () { return "GMMQTT " + VERSION + " (HTML5)"; };
    api.mqtt_last_error = function () { return S.lastError; };

    api.mqtt_shutdown = function () {
        Object.keys(S.clients).forEach(function (k) { S.clients[k].destroyed = true; S.clients[k].clearTimer(); S.clients[k].closeSocket(); });
        S.clients = {};
        S.payloads.clear();
        S.payloadBytes = 0;
        queue.length = 0;
        return 0;
    };

    api.mqtt_payload_read = function (ab) {
        var r = new Reader(ab);
        var id = r.i32(), buf = takeBuffer(), offset = r.i32();
        var p = S.payloads.get(id);
        if (!p) return -1;
        var size = p.bytes.length, avail = buf.ab ? Math.min(buf.size, buf.ab.byteLength) : 0;
        if (!buf.ab || offset < 0 || offset + size > avail) return size > 1 ? -size : -2;
        new Uint8Array(buf.ab, offset, size).set(p.bytes);
        S.payloads.delete(id);
        S.payloadBytes -= size;
        return size;
    };

    api.mqtt_payload_free = function (id) {
        var p = S.payloads.get(id | 0);
        if (!p) return 0;
        S.payloads.delete(id | 0);
        S.payloadBytes -= p.bytes.length;
        return 1;
    };

    api.mqtt_topic_matches = function (filter, topic) {
        if (topicFilterProblem(filter) || !topic) return 0;
        return topicMatches(filter, topic) ? 1 : 0;
    };

    api.mqtt_create = function (ab) {
        var r = new Reader(ab);
        var url = r.str(), o = r.opt(function () { return readOptions(this); }) || {}, onStatus = r.fn(), onMessage = r.fn();
        var bad = function (msg) { onStatus.release(); onMessage.release(); return fail(R_INVALID_ARGUMENT, "mqtt_create: " + msg); };
        var u = {}, problem = parseUrl(url, u);
        if (problem) {
            onStatus.release(); onMessage.release();
            return fail(problem.indexOf("only ws://") === 0 ? R_UNSUPPORTED : R_INVALID_ARGUMENT, "mqtt_create: " + problem);
        }
        var cfg = {
            url: u.url, version: 5, client_id: "", clean_start: true, keep_alive: 60, session_expiry: 0,
            username: undefined, password: undefined, connect_timeout_ms: 10000, auto_reconnect: true,
            reconnect_min_ms: 1000, reconnect_max_ms: 30000, resubscribe: true, max_queued: 1000,
            will_topic: undefined, will_payload: "", will_qos: 0, will_retain: false, will_delay: undefined,
            will_message_expiry: undefined, user_properties: [], receive_maximum: 65535, maximum_packet_size: 0,
            topic_alias_maximum: 16
        };
        if (o.version !== undefined) {
            if (o.version !== 4 && o.version !== 5) return bad("version must be MqttVersion.V311 (4) or MqttVersion.V5 (5)");
            cfg.version = o.version;
        }
        if (o.client_id !== undefined) cfg.client_id = o.client_id;
        if (o.clean_start !== undefined) cfg.clean_start = o.clean_start;
        if (o.keep_alive !== undefined) {
            if (o.keep_alive < 0 || o.keep_alive > 65535) return bad("keep_alive must be 0..65535 seconds");
            cfg.keep_alive = o.keep_alive;
        }
        if (o.session_expiry !== undefined) {
            if (!u32ok(o.session_expiry)) return bad("session_expiry must be 0..4294967295");
            cfg.session_expiry = Math.floor(o.session_expiry);
        }
        cfg.username = o.username;
        cfg.password = o.password;
        if (cfg.version === 4 && cfg.password !== undefined && cfg.username === undefined) return bad("MQTT 3.1.1 needs a username with a password");
        if (o.connect_timeout_ms > 0) cfg.connect_timeout_ms = o.connect_timeout_ms;
        if (o.auto_reconnect !== undefined) cfg.auto_reconnect = o.auto_reconnect;
        if (o.reconnect_min_ms > 0) cfg.reconnect_min_ms = o.reconnect_min_ms;
        if (o.reconnect_max_ms > 0) cfg.reconnect_max_ms = o.reconnect_max_ms;
        if (cfg.reconnect_max_ms < cfg.reconnect_min_ms) cfg.reconnect_max_ms = cfg.reconnect_min_ms;
        if (o.resubscribe !== undefined) cfg.resubscribe = o.resubscribe;
        if (o.max_queued !== undefined) {
            if (o.max_queued < 0) return bad("max_queued must be >= 0");
            cfg.max_queued = o.max_queued;
        }
        if (o.will_topic !== undefined) {
            var tp = topicNameProblem(o.will_topic);
            if (tp) return bad("will_topic: " + tp);
            cfg.will_topic = o.will_topic;
            if (o.will_payload !== undefined) cfg.will_payload = o.will_payload;
            if (o.will_qos !== undefined) {
                if (o.will_qos < 0 || o.will_qos > 2) return bad("will_qos must be 0, 1 or 2");
                cfg.will_qos = o.will_qos;
            }
            if (o.will_retain !== undefined) cfg.will_retain = o.will_retain;
            if (o.will_delay !== undefined) { if (!u32ok(o.will_delay)) return bad("will_delay must be >= 0"); cfg.will_delay = Math.floor(o.will_delay); }
            if (o.will_message_expiry !== undefined) {
                if (!u32ok(o.will_message_expiry)) return bad("will_message_expiry must be >= 0");
                cfg.will_message_expiry = Math.floor(o.will_message_expiry);
            }
        }
        if (o.user_properties !== undefined) {
            if (o.user_properties.length % 2) return bad("user_properties must be [name, value, name, value, ...]");
            for (var i = 0; i < o.user_properties.length; i += 2) cfg.user_properties.push([o.user_properties[i], o.user_properties[i + 1]]);
        }
        if (o.receive_maximum !== undefined) {
            if (o.receive_maximum < 1 || o.receive_maximum > 65535) return bad("receive_maximum must be 1..65535");
            cfg.receive_maximum = o.receive_maximum;
        }
        if (o.maximum_packet_size !== undefined) {
            if (!u32ok(o.maximum_packet_size)) return bad("maximum_packet_size must be >= 0");
            cfg.maximum_packet_size = Math.floor(o.maximum_packet_size);
        }
        if (o.topic_alias_maximum !== undefined) {
            if (o.topic_alias_maximum < 0 || o.topic_alias_maximum > 65535) return bad("topic_alias_maximum must be 0..65535");
            cfg.topic_alias_maximum = o.topic_alias_maximum;
        }
        if (S.nextClient >= 0x7FFFFFF0) S.nextClient = 0;
        var id = ++S.nextClient;
        S.clients[id] = new Client(id, cfg, onStatus, onMessage);
        return ok(id);
    };

    function client(id, fn) {
        var c = S.clients[id | 0];
        if (!c) fail(R_INVALID_CLIENT, fn + ": unknown client " + id);
        return c;
    }

    api.mqtt_connect = function (id) {
        var c = client(id, "mqtt_connect");
        if (!c) return R_INVALID_CLIENT;
        if (c.state === S_DISCONNECTED || c.state === S_WAITING) c.connect();
        return ok();
    };

    api.mqtt_disconnect = function (id, reason) {
        var c = client(id, "mqtt_disconnect");
        if (!c) return R_INVALID_CLIENT;
        if (!(reason >= 0 && reason <= 255)) return fail(R_INVALID_ARGUMENT, "mqtt_disconnect: reason_code must be 0..255 (0 normal, 4 with will)");
        c.disconnect(reason | 0);
        return ok();
    };

    api.mqtt_destroy = function (id) {
        var c = client(id, "mqtt_destroy");
        if (!c) return R_INVALID_CLIENT;
        delete S.clients[id | 0];
        c.destroy();
        return ok();
    };

    api.mqtt_get_state = function (id) {
        var c = client(id, "mqtt_get_state");
        return c ? ok(c.state) : R_INVALID_CLIENT;
    };

    api.mqtt_is_connected = function (id) {
        var c = S.clients[id | 0];
        return c && c.state === S_CONNECTED ? 1 : 0;
    };

    api.mqtt_get_pending = function (id) {
        var c = client(id, "mqtt_get_pending");
        return c ? ok(Math.max(0, c.pending)) : R_INVALID_CLIENT;
    };

    function publishCommon(fn, id, topic, payload, o, cb) {
        var c = S.clients[id | 0];
        var refuse = function (code, msg) { if (cb) cb.release(); return fail(code, fn + ": " + msg); };
        if (!c) return refuse(R_INVALID_CLIENT, "unknown client " + id);
        var tp = topicNameProblem(topic);
        if (tp) return refuse(R_INVALID_ARGUMENT, tp);
        o = o || {};
        var p = { request: 0, topic: topic, payload: payload, qos: 0, retain: false, props: { user: [] }, cb: cb, packet_id: 0, stage: 0 };
        if (o.qos !== undefined) {
            if (o.qos < 0 || o.qos > 2) return refuse(R_INVALID_ARGUMENT, "qos must be 0, 1 or 2");
            p.qos = o.qos;
        }
        if (o.retain !== undefined) p.retain = o.retain;
        if (o.message_expiry !== undefined) {
            if (!u32ok(o.message_expiry)) return refuse(R_INVALID_ARGUMENT, "message_expiry must be >= 0");
            p.props.message_expiry = Math.floor(o.message_expiry);
        }
        if (o.content_type !== undefined) p.props.content_type = o.content_type;
        if (o.response_topic !== undefined) {
            var rp = topicNameProblem(o.response_topic);
            if (rp) return refuse(R_INVALID_ARGUMENT, "response_topic: " + rp);
            p.props.response_topic = o.response_topic;
        }
        if (o.correlation_data !== undefined) p.props.correlation_data = o.correlation_data;
        if (o.payload_is_utf8 !== undefined) p.props.payload_format = o.payload_is_utf8 ? 1 : 0;
        if (o.user_properties !== undefined) {
            if (o.user_properties.length % 2) return refuse(R_INVALID_ARGUMENT, "user_properties must be [name, value, name, value, ...]");
            for (var i = 0; i < o.user_properties.length; i += 2) p.props.user.push([o.user_properties[i], o.user_properties[i + 1]]);
        }
        if (payload.length + topic.length + 64 > MAX_REMAINING) return refuse(R_TOO_LARGE, "the payload is larger than MQTT allows (256 MB)");
        if (c.cfg.max_queued === 0 && c.state !== S_CONNECTED) return refuse(R_NOT_CONNECTED, "not connected (and max_queued is 0)");
        if (c.cfg.max_queued > 0 && c.queued >= c.cfg.max_queued) return refuse(R_QUEUE_FULL, c.queued + " messages wait to be sent (max_queued)");
        p.request = nextRequest();
        c.queued++;
        c.pending++;
        c.queue.push(p);
        if (c.state === S_CONNECTED) c.pump();
        return ok(p.request);
    }

    api.mqtt_publish = function (ab) {
        var r = new Reader(ab);
        var id = r.i32(), topic = r.str(), text = r.str();
        var o = r.opt(function () { return readPublishOptions(this); }), cb = r.opt(R.fn);
        return publishCommon("mqtt_publish", id, topic, utf8enc.encode(text), o, cb);
    };

    api.mqtt_publish_buffer = function (ab) {
        var r = new Reader(ab);
        var id = r.i32(), topic = r.str(), buf = takeBuffer(), offset = r.i32(), size = r.i32();
        var o = r.opt(function () { return readPublishOptions(this); }), cb = r.opt(R.fn);
        var avail = buf.ab ? Math.min(buf.size, buf.ab.byteLength) : 0;
        if (!buf.ab || offset < 0 || size < 0 || offset + size > avail) {
            if (cb) cb.release();
            return fail(R_INVALID_ARGUMENT, "mqtt_publish_buffer: offset / size are outside the buffer");
        }
        return publishCommon("mqtt_publish_buffer", id, topic, new Uint8Array(buf.ab.slice(offset, offset + size)), o, cb);
    }

    function subscribeCommon(fn, id, filters, unsub, o, cb) {
        var c = S.clients[id | 0];
        var refuse = function (code, msg) { if (cb) cb.release(); return fail(code, fn + ": " + msg); };
        if (!c) return refuse(R_INVALID_CLIENT, "unknown client " + id);
        if (!filters.length) return refuse(R_INVALID_ARGUMENT, "no topic filter");
        for (var i = 0; i < filters.length; i++) {
            var fp = topicFilterProblem(filters[i]);
            if (fp) return refuse(R_INVALID_ARGUMENT, "'" + filters[i] + "': " + fp);
        }
        var s = { request: 0, unsubscribe: unsub, filters: filters, options: 0, sub_id: 0, cb: cb, packet_id: 0 };
        if (o) {
            var qos = o.qos !== undefined ? o.qos : 0, rh = o.retain_handling !== undefined ? o.retain_handling : 0;
            if (qos < 0 || qos > 2) return refuse(R_INVALID_ARGUMENT, "qos must be 0, 1 or 2");
            if (rh < 0 || rh > 2) return refuse(R_INVALID_ARGUMENT, "retain_handling must be 0, 1 or 2");
            s.options = qos | (o.no_local ? 4 : 0) | (o.retain_as_published ? 8 : 0) | (rh << 4);
            if (o.subscription_id !== undefined) {
                var v = o.subscription_id;
                if (!(v >= 1 && v <= 268435455)) return refuse(R_INVALID_ARGUMENT, "subscription_id must be 1..268435455");
                if (c.cfg.version !== 5) return refuse(R_UNSUPPORTED, "subscription_id needs MQTT 5");
                s.sub_id = Math.floor(v);
            }
            if (c.cfg.version !== 5 && (s.options & 0x3C)) return refuse(R_UNSUPPORTED, "no_local, retain_as_published and retain_handling need MQTT 5");
        }
        s.request = nextRequest();
        c.subQueue.push(s);
        if (c.state === S_CONNECTED) c.pump();
        return ok(s.request);
    }

    api.mqtt_subscribe = function (ab) {
        var r = new Reader(ab);
        var id = r.i32(), filter = r.str(), o = r.opt(function () { return readSubscribeOptions(this); }), cb = r.opt(R.fn);
        return subscribeCommon("mqtt_subscribe", id, [filter], false, o, cb);
    };
    api.mqtt_subscribe_multiple = function (ab) {
        var r = new Reader(ab);
        var id = r.i32(), filters = r.strs(), o = r.opt(function () { return readSubscribeOptions(this); }), cb = r.opt(R.fn);
        return subscribeCommon("mqtt_subscribe_multiple", id, filters, false, o, cb);
    };
    api.mqtt_unsubscribe = function (ab) {
        var r = new Reader(ab);
        var id = r.i32(), filter = r.str(), cb = r.opt(R.fn);
        return subscribeCommon("mqtt_unsubscribe", id, [filter], true, null, cb);
    };
    api.mqtt_unsubscribe_multiple = function (ab) {
        var r = new Reader(ab);
        var id = r.i32(), filters = r.strs(), cb = r.opt(R.fn);
        return subscribeCommon("mqtt_unsubscribe_multiple", id, filters, true, null, cb);
    };

    // The names GameMaker calls (externalName in GMMQTT.yy)
    var root = (typeof window !== "undefined") ? window : this;
    Object.keys(api).forEach(function (k) { root["__EXT_NATIVE__" + k] = api[k]; });
})();
