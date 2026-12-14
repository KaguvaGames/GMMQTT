var _w = display_get_gui_width();
mq_draw_header("IoT dashboard  -  this copy is " + device, "Move the sliders; every copy on the broker shows every device. Topics: " + root + "<device>/...");
mq_ui_text(24, 64, "connection: " + mq_status_text(client), client.is_up() ? MQ_COL_OK : MQ_COL_WARN);

// This device's controls
mq_ui_panel(24, 100, 300, 300);
mq_ui_text(40, 112, "my controls", MQ_COL_DIM);
lamp = mq_ui_slider(44, 146, 256, "lamp brightness %", lamp, 0, 100, 5);
fan = mq_ui_slider(44, 216, 256, "fan speed", fan, 0, 3, 1);
mq_ui_text(40, 290, "sensors are simulated: the lamp", MQ_COL_DIM);
mq_ui_text(40, 314, "warms the room, the fan cools it", MQ_COL_DIM);

// Every device the broker told us about
var _names = variable_struct_get_names(devices);
array_sort(_names, true);
var _cx = 344, _cy = 100, _cw = (_w - _cx - 24 - 16) / 2, _ch = 260;
for (var _i = 0; _i < min(array_length(_names), 4); _i++)
{
    var _x = _cx + (_i mod 2) * (_cw + 16), _y = _cy + (_i div 2) * (_ch + 16);
    var _d = devices[$ _names[_i]];
    mq_ui_panel(_x, _y, _cw, _ch);
    var _on = _d.status == "online";
    draw_set_colour(_on ? MQ_COL_OK : MQ_COL_DIM);
    draw_circle(_x + 20, _y + 21, 6, false);
    mq_ui_text(_x + 34, _y + 12, _names[_i] + (_names[_i] == device ? " (this copy)" : "") + "  " + _d.status, _on ? MQ_COL_TEXT : MQ_COL_DIM);

    // Lamp: a glow; fan: spinning blades
    var _lx = _x + 50, _ly = _y + 90;
    var _b = max(0, _d.lamp) / 100;
    draw_set_colour(merge_colour(c_dkgray, c_yellow, _b));
    draw_set_alpha(0.25 + 0.75 * _b);
    draw_circle(_lx, _ly, 14 + 16 * _b, false);
    draw_set_alpha(1);
    mq_ui_text(_lx, _ly + 40, "lamp " + (_d.lamp < 0 ? "?" : string(_d.lamp) + "%"), MQ_COL_DIM, fa_center);
    var _fx = _x + 140, _fy = _ly, _a = current_time * 0.3 * max(0, _d.fan);
    draw_set_colour(MQ_COL_TEXT);
    for (var _k = 0; _k < 3; _k++) draw_line_width(_fx, _fy, _fx + lengthdir_x(24, _a + _k * 120), _fy + lengthdir_y(24, _a + _k * 120), 6);
    mq_ui_text(_fx, _fy + 40, "fan " + (_d.fan < 0 ? "?" : string(_d.fan)), MQ_COL_DIM, fa_center);

    // Sensor charts
    var _gx = _x + 200, _gw = _cw - 216;
    var _series = [["temperature", " C", 10, 35, make_colour_rgb(255, 140, 90)], ["humidity", " %", 20, 70, make_colour_rgb(90, 170, 255)]];
    for (var _s = 0; _s < 2; _s++)
    {
        var _arr = _d[$ _series[_s][0]], _gy = _y + 48 + _s * 104, _gh = 70;
        draw_set_colour(MQ_COL_BTN);
        draw_rectangle(_gx, _gy, _gx + _gw, _gy + _gh, true);
        var _n = array_length(_arr);
        mq_ui_text(_gx, _gy - 4 + _gh + 6, _series[_s][0] + " " + (_n ? string(_arr[_n - 1]) + _series[_s][1] : "-"), MQ_COL_DIM);
        draw_set_colour(_series[_s][4]);
        for (var _p = 1; _p < _n; _p++)
        {
            var _x1 = _gx + _gw * (_p - 1) / 59, _x2 = _gx + _gw * _p / 59;
            var _y1 = _gy + _gh * (1 - clamp((_arr[_p - 1] - _series[_s][2]) / (_series[_s][3] - _series[_s][2]), 0, 1));
            var _y2 = _gy + _gh * (1 - clamp((_arr[_p] - _series[_s][2]) / (_series[_s][3] - _series[_s][2]), 0, 1));
            draw_line_width(_x1, _y1, _x2, _y2, 2);
        }
    }
}
if (array_length(_names) == 0) mq_ui_text(_cx, _cy, "no device yet (waiting for the broker)", MQ_COL_DIM);
