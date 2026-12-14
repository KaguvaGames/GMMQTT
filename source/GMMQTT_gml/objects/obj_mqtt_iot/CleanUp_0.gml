if (client.cid > 0 && client.is_up())
{
    publish_value("status", "offline", true);
    mqtt_disconnect(client.cid, 0);
}
client.close();
