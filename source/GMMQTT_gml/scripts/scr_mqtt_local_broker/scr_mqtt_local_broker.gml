// A tiny MQTT 3.1.1 / 5 broker written in GML, only for the demo's autotest on phones (GMMQTT_LOCAL_BROKER=1): the
// test then needs nothing outside the device. It listens with GameMaker's raw TCP sockets and the demo connects to it on
// 127.0.0.1. It has what the autotest uses: QoS 0/1/2 both ways, retained messages, wildcards (mqtt_topic_matches),
// no_local, subscription ids, MQTT 5 properties passed on, wills (on a lost connection and on DISCONNECT reason 4),
// session takeover (reason 142) and a port that needs a user name and password. No TLS, no WebSockets, no sessions kept
// after a disconnect, no flow control. It is not a broker for games: use a real one (Mosquitto, EMQX, HiveMQ...).

/// The UTF-8 bytes of a string, as an array
function mqb_bytes(_s)
{
    var _n = string_byte_length(_s);
    if (_n == 0) return [];
    var _b = buffer_create(_n, buffer_fixed, 1);
    buffer_write(_b, buffer_text, _s);
    var _a = array_create(_n);
    for (var _i = 0; _i < _n; _i++) _a[_i] = buffer_peek(_b, _i, buffer_u8);
    buffer_delete(_b);
    return _a;
}

/// The string held by _n bytes of an array from _from
function mqb_text(_a, _from, _n)
{
    if (_n <= 0) return "";
    var _b = buffer_create(_n + 1, buffer_fixed, 1);
    for (var _i = 0; _i < _n; _i++) buffer_poke(_b, _i, buffer_u8, _a[_from + _i]);
    buffer_poke(_b, _n, buffer_u8, 0);
    var _s = buffer_read(_b, buffer_string);
    buffer_delete(_b);
    return _s;
}

function mqb_append(_a, _b)
{
    for (var _i = 0; _i < array_length(_b); _i++) array_push(_a, _b[_i]);
}

function mqb_u16(_a, _v)
{
    array_push(_a, (_v >> 8) & 255);
    array_push(_a, _v & 255);
}

function mqb_str(_a, _s)
{
    var _b = mqb_bytes(_s);
    mqb_u16(_a, array_length(_b));
    mqb_append(_a, _b);
}

function mqb_varint(_a, _v)
{
    for (var _i = 0; _i < 4; _i++)
    {
        var _byte = _v mod 128;
        _v = _v div 128;
        array_push(_a, _v > 0 ? _byte + 128 : _byte);
        if (_v == 0) break;
    }
}

/// Reads one packet's bytes (big-endian, as MQTT writes them)
function MqbReader(_a, _pos, _end) constructor
{
    a = _a;
    pos = _pos;
    stop = _end;
    bad = false;

    static left = function() { return stop - pos; };
    static u8 = function()
    {
        if (pos >= stop) { bad = true; return 0; }
        var _v = a[pos];
        pos++;
        return _v;
    };
    static u16 = function()
    {
        var _h = u8();
        var _l = u8();
        return _h * 256 + _l;
    };
    static varint = function()
    {
        var _v = 0, _m = 1;
        for (var _i = 0; _i < 4; _i++)
        {
            var _b = u8();
            _v += (_b & 127) * _m;
            if (_b < 128) break;
            _m *= 128;
        }
        return _v;
    };
    static bytes = function(_n)
    {
        if (_n > stop - pos) { bad = true; _n = max(0, stop - pos); }
        var _r = array_create(_n);
        array_copy(_r, 0, a, pos, _n);
        pos += _n;
        return _r;
    };
    static str = function()
    {
        var _n = u16();
        if (_n > stop - pos) { bad = true; _n = max(0, stop - pos); }
        var _s = mqb_text(a, pos, _n);
        pos += _n;
        return _s;
    };
    static bin = function()
    {
        var _n = u16();
        return bytes(_n);
    };
}

/// The broker: `_auth_port` (0 = none) refuses clients without `_user` / `_password`. Call on_async() from the
/// Async - Networking event, update() every step and destroy() at the end.
function MqLocalBroker(_port, _auth_port, _user, _password) constructor
{
    user = _user;
    password = _password;
    server = network_create_server_raw(network_socket_tcp, _port, 32);
    server_auth = _auth_port > 0 ? network_create_server_raw(network_socket_tcp, _auth_port, 8) : -1;
    ok = server >= 0 && (_auth_port <= 0 || server_auth >= 0);
    conns = {};       // socket (as text) -> connection
    retained = {};    // topic -> message
    closing = [];     // sockets closed a few steps later, so what was sent to them goes out first

    static send = function(_c, _first, _body)
    {
        if (_c.closed) return;
        var _p = [_first];
        mqb_varint(_p, array_length(_body));
        mqb_append(_p, _body);
        var _n = array_length(_p);
        var _b = buffer_create(_n, buffer_fixed, 1);
        for (var _i = 0; _i < _n; _i++) buffer_poke(_b, _i, buffer_u8, _p[_i]);
        network_send_raw(_c.sock, _b, _n);
        buffer_delete(_b);
    };

    static close_conn = function(_c, _send_will)
    {
        if (_c.closed) return;
        _c.closed = true;
        variable_struct_remove(conns, string(_c.sock));
        var _will = _c.will;
        _c.will = undefined;
        if (_send_will && !is_undefined(_will)) route(_will, _c);
        array_push(closing, { sock: _c.sock, frames: 3 });
    };

    static update = function()
    {
        for (var _i = array_length(closing) - 1; _i >= 0; _i--)
        {
            closing[_i].frames--;
            if (closing[_i].frames <= 0)
            {
                network_destroy(closing[_i].sock);
                array_delete(closing, _i, 1);
            }
        }
    };

    static on_async = function()
    {
        var _type = async_load[? "type"];
        if (_type == network_type_connect || _type == network_type_non_blocking_connect)
        {
            var _server = async_load[? "id"];
            if (_server != server && _server != server_auth) return;
            var _s = async_load[? "socket"];
            conns[$ string(_s)] = { sock: _s, auth: _server == server_auth, data: [], version: 0, id: "", subs: [], next_pid: 0,
                q2: {}, will: undefined, up: false, closed: false };
        }
        else if (_type == network_type_disconnect)
        {
            var _c = conns[$ string(async_load[? "socket"])];
            if (!is_undefined(_c)) close_conn(_c, true);
        }
        else if (_type == network_type_data)
        {
            var _c = conns[$ string(async_load[? "id"])];
            if (is_undefined(_c)) return;
            var _b = async_load[? "buffer"];
            var _n = async_load[? "size"];
            for (var _i = 0; _i < _n; _i++) array_push(_c.data, buffer_peek(_b, _i, buffer_u8));
            parse(_c);
        }
    };

    /// Handles every whole packet received so far
    static parse = function(_c)
    {
        for (var _guard = 0; _guard < 1000 && !_c.closed; _guard++)
        {
            var _d = _c.data;
            var _len = array_length(_d);
            if (_len < 2) return;
            var _rl = 0, _m = 1, _h = 1, _done = false;
            for (; _h < 5 && _h < _len; _h++)
            {
                _rl += (_d[_h] & 127) * _m;
                _m *= 128;
                if (_d[_h] < 128) { _done = true; _h++; break; }
            }
            if (!_done)
            {
                if (_len >= 5) close_conn(_c, true);
                return;
            }
            if (_len < _h + _rl) return;
            var _r = new MqbReader(_d, _h, _h + _rl);
            handle(_c, _d[0], _r);
            array_delete(_c.data, 0, _h + _rl);
        }
    };

    static ack_body = function(_c, _pid)
    {
        var _a = [];
        mqb_u16(_a, _pid);
        if (_c.version == 5) array_push(_a, 0);   // reason 0, no properties
        return _a;
    };

    static handle = function(_c, _first, _r)
    {
        var _t = _first >> 4;
        if (!_c.up && _t != 1) { close_conn(_c, false); return; }
        switch (_t)
        {
            case 1: on_connect(_c, _r); break;
            case 3: on_publish(_c, _first & 15, _r); break;
            case 4: break;                                              // PUBACK
            case 5: send(_c, 0x62, ack_body(_c, _r.u16())); break;     // PUBREC -> PUBREL
            case 6:                                                     // PUBREL -> PUBCOMP
                var _p = _r.u16();
                variable_struct_remove(_c.q2, string(_p));
                send(_c, 0x70, ack_body(_c, _p));
                break;
            case 7: break;                                              // PUBCOMP
            case 8: on_subscribe(_c, _r); break;
            case 10: on_unsubscribe(_c, _r); break;
            case 12: send(_c, 0xD0, []); break;                         // PINGREQ -> PINGRESP
            case 14:                                                    // DISCONNECT: reason 4 keeps the will
                var _reason = _r.left() > 0 ? _r.u8() : 0;
                if (_reason != 4) _c.will = undefined;
                close_conn(_c, true);
                break;
            default: close_conn(_c, false);
        }
    };

    static on_connect = function(_c, _r)
    {
        if (_c.up) { close_conn(_c, false); return; }
        _r.str();
        var _level = _r.u8();
        var _flags = _r.u8();
        _r.u16();                                    // keep alive
        if (_level == 5) _r.bytes(_r.varint());     // properties
        var _id = _r.str();
        var _will = undefined;
        if ((_flags & 4) != 0)
        {
            if (_level == 5) _r.bytes(_r.varint());
            var _wt = _r.str();
            var _wp = _r.bin();
            _will = { topic: _wt, payload: _wp, qos: (_flags >> 3) & 3, retain: (_flags & 32) != 0, props: [] };
        }
        var _user = (_flags & 128) != 0 ? _r.str() : "";
        var _pass_bytes = (_flags & 64) != 0 ? _r.bin() : [];
        var _pass = mqb_text(_pass_bytes, 0, array_length(_pass_bytes));
        _c.version = _level;
        if (_r.bad || (_level != 4 && _level != 5)) { close_conn(_c, false); return; }
        if (_c.auth && (_user != user || _pass != password))
        {
            send(_c, 0x20, _level == 5 ? [0, 135, 0] : [0, 5]);   // Not authorized
            close_conn(_c, false);
            return;
        }
        var _assigned = "";
        if (_id == "") { _id = "auto-" + mq_random_hex(12); _assigned = _id; }
        var _keys = variable_struct_get_names(conns);
        for (var _i = 0; _i < array_length(_keys); _i++)
        {
            var _o = conns[$ _keys[_i]];
            if (_o != _c && _o.up && _o.id == _id)
            {
                if (_o.version == 5) send(_o, 0xE0, [142, 0]);   // Session taken over
                close_conn(_o, true);
            }
        }
        _c.id = _id;
        _c.will = _will;
        _c.up = true;
        var _body = [0, 0];
        if (_level == 5)
        {
            var _props = [];
            if (_assigned != "") { array_push(_props, 0x12); mqb_str(_props, _assigned); }
            mqb_varint(_body, array_length(_props));
            mqb_append(_body, _props);
        }
        send(_c, 0x20, _body);
    };

    static on_publish = function(_c, _flags, _r)
    {
        var _qos = (_flags >> 1) & 3;
        var _topic = _r.str();
        var _pid = _qos > 0 ? _r.u16() : 0;
        var _props = [];
        if (_c.version == 5) _props = _r.bytes(_r.varint());
        var _payload = _r.bytes(_r.left());
        if (_r.bad || _qos > 2) { close_conn(_c, false); return; }
        var _msg = { topic: _topic, payload: _payload, qos: _qos, retain: (_flags & 1) != 0, props: _props };
        if (_qos == 2)
        {
            if (is_undefined(_c.q2[$ string(_pid)]))
            {
                _c.q2[$ string(_pid)] = true;
                route(_msg, _c);
            }
            send(_c, 0x50, ack_body(_c, _pid));
        }
        else
        {
            route(_msg, _c);
            if (_qos == 1) send(_c, 0x40, ack_body(_c, _pid));
        }
    };

    /// Keeps a retained message, then gives a message to every client with a matching subscription (once per client)
    static route = function(_msg, _from)
    {
        if (_msg.retain)
        {
            if (array_length(_msg.payload) == 0) variable_struct_remove(retained, _msg.topic);
            else retained[$ _msg.topic] = _msg;
        }
        var _keys = variable_struct_get_names(conns);
        for (var _i = 0; _i < array_length(_keys); _i++)
        {
            var _c = conns[$ _keys[_i]];
            if (!_c.up || _c.closed) continue;
            var _best = -1;
            var _ids = [];
            for (var _j = 0; _j < array_length(_c.subs); _j++)
            {
                var _s = _c.subs[_j];
                if (_s.no_local && _c == _from) continue;
                if (!mqtt_topic_matches(_s.filter, _msg.topic)) continue;
                _best = max(_best, _s.qos);
                if (_s.sub_id > 0) array_push(_ids, _s.sub_id);
            }
            if (_best >= 0) send_publish(_c, _msg, min(_best, _msg.qos), false, _ids);
        }
    };

    static send_publish = function(_c, _msg, _qos, _retain, _ids)
    {
        var _b = [];
        mqb_str(_b, _msg.topic);
        if (_qos > 0)
        {
            _c.next_pid = (_c.next_pid mod 65535) + 1;
            mqb_u16(_b, _c.next_pid);
        }
        if (_c.version == 5)
        {
            var _p = [];
            mqb_append(_p, _msg.props);
            for (var _i = 0; _i < array_length(_ids); _i++)
            {
                array_push(_p, 0x0B);
                mqb_varint(_p, _ids[_i]);
            }
            mqb_varint(_b, array_length(_p));
            mqb_append(_b, _p);
        }
        mqb_append(_b, _msg.payload);
        send(_c, 0x30 | (_qos << 1) | (_retain ? 1 : 0), _b);
    };

    static on_subscribe = function(_c, _r)
    {
        var _pid = _r.u16();
        var _sid = 0;
        if (_c.version == 5)
        {
            var _plen = _r.varint();
            var _end = _r.pos + _plen;
            for (var _g = 0; _g < 64 && _r.pos < _end && !_r.bad; _g++)
            {
                var _id = _r.varint();
                if (_id == 0x0B) _sid = _r.varint();
                else if (_id == 0x26) { _r.str(); _r.str(); }
                else break;
            }
            _r.pos = _end;
        }
        var _codes = [];
        var _new = [];
        for (var _g = 0; _g < 100 && _r.left() > 0 && !_r.bad; _g++)
        {
            var _f = _r.str();
            var _o = _r.u8();
            var _q = min(_o & 3, 2);
            var _sub = { filter: _f, qos: _q, no_local: _c.version == 5 && (_o & 4) != 0, sub_id: _sid };
            for (var _k = array_length(_c.subs) - 1; _k >= 0; _k--) if (_c.subs[_k].filter == _f) array_delete(_c.subs, _k, 1);
            array_push(_c.subs, _sub);
            array_push(_codes, _q);
            array_push(_new, _sub);
        }
        var _b = [];
        mqb_u16(_b, _pid);
        if (_c.version == 5) array_push(_b, 0);
        mqb_append(_b, _codes);
        send(_c, 0x90, _b);
        var _rk = variable_struct_get_names(retained);
        for (var _i = 0; _i < array_length(_new); _i++)
        {
            for (var _j = 0; _j < array_length(_rk); _j++)
            {
                var _m = retained[$ _rk[_j]];
                if (mqtt_topic_matches(_new[_i].filter, _m.topic))
                    send_publish(_c, _m, min(_new[_i].qos, _m.qos), true, _new[_i].sub_id > 0 ? [_new[_i].sub_id] : []);
            }
        }
    };

    static on_unsubscribe = function(_c, _r)
    {
        var _pid = _r.u16();
        if (_c.version == 5) _r.bytes(_r.varint());
        var _codes = [];
        for (var _g = 0; _g < 100 && _r.left() > 0 && !_r.bad; _g++)
        {
            var _f = _r.str();
            var _code = 17;   // No subscription existed
            for (var _k = array_length(_c.subs) - 1; _k >= 0; _k--)
            {
                if (_c.subs[_k].filter == _f) { array_delete(_c.subs, _k, 1); _code = 0; }
            }
            array_push(_codes, _code);
        }
        var _b = [];
        mqb_u16(_b, _pid);
        if (_c.version == 5)
        {
            array_push(_b, 0);
            mqb_append(_b, _codes);
        }
        send(_c, 0xB0, _b);
    };

    static destroy = function()
    {
        var _keys = variable_struct_get_names(conns);
        for (var _i = 0; _i < array_length(_keys); _i++) network_destroy(conns[$ _keys[_i]].sock);
        conns = {};
        for (var _i = 0; _i < array_length(closing); _i++) network_destroy(closing[_i].sock);
        closing = [];
        if (server >= 0) network_destroy(server);
        if (server_auth >= 0) network_destroy(server_auth);
        server = -1;
        server_auth = -1;
    };
}
