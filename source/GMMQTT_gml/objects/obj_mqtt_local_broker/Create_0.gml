/// The demo's own broker on this device (GMMQTT_LOCAL_BROKER=1, see scr_mqtt_local_broker): the autotest on a phone
/// then needs nothing outside it. Persistent: lives across the demo's rooms.
broker = new MqLocalBroker(global.mq_tcp, global.mq_auth, global.mq_user, global.mq_password);
mq_check($"local broker listens on ports {global.mq_tcp} and {global.mq_auth}", broker.ok);
