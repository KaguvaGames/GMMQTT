/// Chat: one room topic, a presence topic per user (retained "online", and a last will that says "offline" when the
/// app vanishes without disconnecting).
global.mq_page_log = [];
nick = "player-" + mq_random_hex(4);
room_topic = "gmmqtt/demo/chat/messages";
presence_root = "gmmqtt/demo/chat/presence/";
lines = [];         // { who, text, col }
people = {};        // nick -> "online" / "offline"
input = "";
keyboard_string = "";

var _o = new MqttOptions();
_o.client_id = "gmmqtt-chat-" + nick;
_o.keep_alive = 30;
_o.will_topic = presence_root + nick;
_o.will_payload = "offline";
_o.will_qos = 1;
_o.will_retain = true;
client = new MqClient(mq_url(), _o);

add_line = function(_who, _text, _col = MQ_COL_TEXT)
{
    array_push(lines, { who: _who, text: _text, col: _col });
    if (array_length(lines) > 18) array_delete(lines, 0, 1);
};

client.on_msg_extra = function(_m)
{
    if (_m.topic == room_topic)
    {
        // Messages are JSON: {"from": nick, "text": "..."}
        var _j = undefined;
        try { _j = json_parse(_m.text); } catch (_e) { _j = undefined; }
        if (is_struct(_j) && variable_struct_exists(_j, "from") && variable_struct_exists(_j, "text"))
            add_line(string(_j.from), string(_j.text), _j.from == nick ? MQ_COL_OK : MQ_COL_TEXT);
        else
            add_line("?", _m.text, MQ_COL_DIM);
    }
    else if (string_pos(presence_root, _m.topic) == 1)
    {
        var _who = string_delete(_m.topic, 1, string_length(presence_root));
        if (_m.text == "") { variable_struct_remove(people, _who); return; }
        var _was = people[$ _who];
        people[$ _who] = _m.text;
        if (!_m.retain && _who != nick && _was != _m.text) add_line("*", _who + " is " + _m.text, MQ_COL_DIM);
    }
};

last_state = -1;
send = function(_text)
{
    if (_text == "") return;
    var _po = new MqttPublishOptions();
    _po.qos = 1;
    _po.content_type = "application/json";
    var _r = mqtt_publish(client.cid, room_topic, json_stringify({ from: nick, text: _text }), _po);
    if (_r < 0) add_line("!", "not sent: " + mqtt_last_error(), MQ_COL_BAD);
};

if (client.cid > 0)
{
    var _so = new MqttSubscribeOptions();
    _so.qos = 1;
    mqtt_subscribe_multiple(client.cid, [room_topic, presence_root + "+"], _so);
    mqtt_connect(client.cid);
}
