/// GMMQTT demo app: settings, footer, autotest driver. Persistent: lives across every demo room.
randomise();
// HTML5 runner 2024.14: randomise() leaves random() at 0 forever; seed the other generator from the clock
if (os_browser != browser_not_a_browser) random_set_seed(floor(date_current_datetime() * 86400000) mod 2147483647);
mq_settings_load();
global.mq_page_log = [];
global.mq_pass = 0;
global.mq_fail = 0;
global.mq_page_done = false;

// Unattended run (test machines): GMMQTT_AUTOTEST=1 opens the test page, which logs PASS / FAIL lines (and writes
// <save folder>/gmmqtt_autotest_log.txt on native platforms), saves a screenshot and quits.
if (global.mq_autotest && !mq_is_browser() && file_exists(game_save_id + "gmmqtt_autotest_log.txt")) file_delete(game_save_id + "gmmqtt_autotest_log.txt");
autotest_started = false;
autotest_frames = 0;

if (global.mq_local_broker) instance_create_depth(0, 0, 0, obj_mqtt_local_broker);
version = mqtt_version();
if (is_undefined(version)) version = "GMMQTT is not available on this platform";
if (global.mq_autotest) mq_log($"autotest start: {version}, broker {global.mq_host}, os={os_type}, browser={os_browser}");
