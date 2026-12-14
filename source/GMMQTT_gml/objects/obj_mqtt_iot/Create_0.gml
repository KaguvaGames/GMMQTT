/// IoT dashboard: this copy is a device. It publishes two simulated sensors every second (QoS 0) and its two
/// controls (lamp brightness, fan speed) as retained QoS 1 messages; it shows every device on the broker.
/// Topics: gmmqtt/demo/iot/<device>/temperature, /humidity, /lamp, /fan, /status (retained; the last will says offline)
global.mq_page_log = [];
device = "dev-" + mq_random_hex(4);
root = "gmmqtt/demo/iot/";
devices = {};       // name -> { temperature: [], humidity: [], lamp, fan, status }
lamp = 50;
fan = 1;
sent_lamp = -1;
sent_fan = -1;
tick = 0;
phase = random(100);

var _o = new MqttOptions();
_o.client_id = "gmmqtt-iot-" + device;
_o.will_topic = root + device + "/status";
_o.will_payload = "offline";
_o.will_qos = 1;
_o.will_retain = true;
client = new MqClient(mq_url(), _o);

get_device = function(_name)
{
    var _d = devices[$ _name];
    if (is_undefined(_d))
    {
        _d = { temperature: [], humidity: [], lamp: -1, fan: -1, status: "?" };
        devices[$ _name] = _d;
    }
    return _d;
};

client.on_msg_extra = function(_m)
{
    // <root><device>/<field>
    var _rest = string_delete(_m.topic, 1, string_length(root));
    var _slash = string_pos("/", _rest);
    if (_slash <= 1) return;
    var _name = string_copy(_rest, 1, _slash - 1), _field = string_delete(_rest, 1, _slash);
    if (_m.text == "") { if (_field == "status") variable_struct_remove(devices, _name); return; }
    var _d = get_device(_name);
    switch (_field)
    {
        case "temperature": case "humidity":
            var _arr = _d[$ _field];
            array_push(_arr, real(_m.text));
            if (array_length(_arr) > 60) array_delete(_arr, 0, 1);
            break;
        case "lamp": _d.lamp = real(_m.text); break;
        case "fan": _d.fan = real(_m.text); break;
        case "status": _d.status = _m.text; break;
    }
};

publish_value = function(_field, _value, _retain)
{
    var _po = new MqttPublishOptions();
    _po.qos = _retain ? 1 : 0;
    _po.retain = _retain;
    mqtt_publish(client.cid, root + device + "/" + _field, string(_value), _po);
};

if (client.cid > 0)
{
    mqtt_subscribe(client.cid, root + "+/+");
    mqtt_connect(client.cid);
}
last_state = -1;
