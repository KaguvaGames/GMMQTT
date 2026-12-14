// Footer: extension version, broker, results so far
var _w = display_get_gui_width(), _h = display_get_gui_height();
draw_set_colour(c_black);
draw_set_alpha(0.6);
draw_rectangle(0, _h - 30, _w, _h, false);
draw_set_alpha(1);
mq_ui_text(12, _h - 25, version + "   |   broker " + mq_url(), MQ_COL_DIM);
if (global.mq_pass + global.mq_fail > 0) mq_ui_text(_w - 12, _h - 25, $"checks: {global.mq_pass} passed, {global.mq_fail} failed", global.mq_fail ? MQ_COL_BAD : MQ_COL_OK, fa_right);
