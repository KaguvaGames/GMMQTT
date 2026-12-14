if (keyboard_check_pressed(vk_escape))
{
    if (room != rm_mqtt_menu) room_goto(rm_mqtt_menu);
    else if (!mq_is_browser()) game_end();
}

if (!global.mq_autotest) exit;

if (!autotest_started)
{
    autotest_started = true;
    room_goto(rm_mqtt_tests);
    exit;
}
autotest_frames++;
if (global.mq_page_done || autotest_frames > 60 * 300)
{
    if (!global.mq_page_done) mq_check("the tests finished in 5 minutes", false);
    if (!mq_is_browser()) screen_save(game_save_id + "gmmqtt_autotest_screen.png");
    mq_log($"done pass={global.mq_pass} fail={global.mq_fail}");
    global.mq_autotest = false;
    mqtt_shutdown();
    if (!mq_is_browser()) game_end();
}
