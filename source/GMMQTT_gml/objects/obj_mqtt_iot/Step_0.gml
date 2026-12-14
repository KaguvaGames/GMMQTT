if (client.cid <= 0) exit;
if (client.state != last_state)
{
    if (client.state == MqttState.Connected)
    {
        publish_value("status", "online", true);
        sent_lamp = -1;
        sent_fan = -1;
    }
    last_state = client.state;
}
if (!client.is_up()) exit;

// Controls: publish when they change (retained, so new dashboards see the current value)
if (lamp != sent_lamp) { publish_value("lamp", lamp, true); sent_lamp = lamp; }
if (fan != sent_fan) { publish_value("fan", fan, true); sent_fan = fan; }

// Sensors: once a second
tick += delta_time / 1000000;
if (tick >= 1)
{
    tick -= 1;
    var _t = current_time / 1000 + phase;
    var _temp = 21 + 3 * sin(_t / 9) + lamp / 40 - fan * 0.6 + random_range(-0.2, 0.2);
    var _hum = 45 + 10 * sin(_t / 13 + 1) + random_range(-0.5, 0.5);
    publish_value("temperature", string_format(_temp, 1, 1), false);
    publish_value("humidity", string_format(_hum, 1, 1), false);
}
