var _w = display_get_gui_width();
mq_ui_text(_w / 2, 60, "GMMQTT", MQ_COL_ACCENT, fa_center);
mq_ui_text(_w / 2, 90, "MQTT 3.1.1 / 5.0 client for GameMaker: TCP, TLS and WebSockets", MQ_COL_DIM, fa_center);
mq_ui_text(_w / 2, 116, "Broker: " + mq_url() + "   (set GMMQTT_HOST, GMMQTT_TCP, GMMQTT_WS...)", MQ_COL_DIM, fa_center);

var _bx = _w / 2 - 160, _by = 180;
if (mq_ui_button(_bx, _by, 320, 48, "Chat")) room_goto(rm_mqtt_chat);
mq_ui_text(_w / 2, _by + 54, "a chat room: run two copies and talk", MQ_COL_DIM, fa_center);
_by += 110;
if (mq_ui_button(_bx, _by, 320, 48, "IoT dashboard")) room_goto(rm_mqtt_iot);
mq_ui_text(_w / 2, _by + 54, "sensors and sliders of every running copy", MQ_COL_DIM, fa_center);
_by += 110;
if (mq_ui_button(_bx, _by, 320, 48, "Tests")) room_goto(rm_mqtt_tests);
mq_ui_text(_w / 2, _by + 54, "the autotest: QoS, retain, wills, MQTT 5 properties, TLS...", MQ_COL_DIM, fa_center);
