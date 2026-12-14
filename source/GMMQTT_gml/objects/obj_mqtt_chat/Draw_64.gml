var _w = display_get_gui_width(), _h = display_get_gui_height();
mq_draw_header("Chat  -  you are " + nick, "Type and press ENTER. Run a second copy (or the HTML5 build) to talk. Topic: " + room_topic);
mq_ui_text(24, 64, "connection: " + mq_status_text(client), client.is_up() ? MQ_COL_OK : MQ_COL_WARN);

// Messages
mq_ui_panel(24, 96, _w - 330, _h - 210);
var _y = 108;
for (var _i = 0; _i < array_length(lines); _i++)
{
    var _l = lines[_i];
    mq_ui_text(40, _y, _l.who, _l.col == MQ_COL_OK ? MQ_COL_OK : MQ_COL_ACCENT);
    mq_ui_text(190, _y, string_copy(_l.text, 1, 90), _l.col == MQ_COL_OK ? MQ_COL_TEXT : _l.col);
    _y += 26;
}

// People
var _px = _w - 290;
mq_ui_panel(_px, 96, 266, _h - 210);
mq_ui_text(_px + 14, 106, "people", MQ_COL_DIM);
var _names = variable_struct_get_names(people);
array_sort(_names, true);
_y = 136;
for (var _i = 0; _i < min(array_length(_names), 18); _i++)
{
    var _on = people[$ _names[_i]] == "online";
    draw_set_colour(_on ? MQ_COL_OK : MQ_COL_DIM);
    draw_circle(_px + 22, _y + 9, 5, false);
    mq_ui_text(_px + 36, _y, _names[_i] + (_names[_i] == nick ? " (you)" : ""), _on ? MQ_COL_TEXT : MQ_COL_DIM);
    _y += 26;
}

// Input line
var _iy = _h - 100;
mq_ui_panel(24, _iy, _w - 190, 44);
var _caret = (current_time div 500) mod 2 ? "|" : "";
mq_ui_text(40, _iy + 12, input + _caret, MQ_COL_TEXT);
if (mouse_check_button_pressed(mb_left) && mq_ui_hot(24, _iy, _w - 190, 44)) keyboard_virtual_show(kbv_type_default, kbv_returnkey_send, kbv_autocapitalize_sentences, false);
if (mq_ui_button(_w - 150, _iy, 126, 44, "Send"))
{
    send(input);
    keyboard_string = "";
}
