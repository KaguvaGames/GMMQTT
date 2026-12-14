// Leave politely: clear our presence, then disconnect (a normal DISCONNECT: the broker drops the will)
if (client.cid > 0 && client.is_up())
{
    var _po = new MqttPublishOptions();
    _po.qos = 1;
    _po.retain = true;
    mqtt_publish(client.cid, presence_root + nick, "", _po);
    mqtt_disconnect(client.cid, 0);
}
client.close();
