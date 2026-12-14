if (client.cid <= 0) exit;
// Announce ourselves on every (re)connect: retained, so people who come later see us too
if (client.state != last_state)
{
    if (client.state == MqttState.Connected)
    {
        var _po = new MqttPublishOptions();
        _po.qos = 1;
        _po.retain = true;
        mqtt_publish(client.cid, presence_root + nick, "online", _po);
    }
    last_state = client.state;
}

input = string_copy(keyboard_string, 1, 200);
if (keyboard_check_pressed(vk_enter))
{
    send(input);
    keyboard_string = "";
}
