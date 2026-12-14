var _w = display_get_gui_width(), _h = display_get_gui_height();
mq_draw_header("Tests", "Every feature against the broker: QoS 0/1/2, retain, wills, MQTT 5 properties, reconnect, TLS, WebSockets.");
if (mq_ui_button(24, 80, 200, 44, runner.running() ? $"running {runner.index + 1}/{array_length(runner.steps)}" : "Run", runner.running()) && !runner.running())
{
    global.mq_pass = 0;
    global.mq_fail = 0;
    global.mq_page_log = [];
    reset();
    runner.start();
}
mq_ui_text(24, 140, "broker:", MQ_COL_DIM);
mq_ui_text(24, 164, url, MQ_COL_TEXT);
mq_ui_text(24, 196, "clients alive: " + string(is_array(clients) ? array_length(clients) : 0), MQ_COL_DIM);
mq_draw_log(250, 80, _w - 274, _h - 130);
