# Helix2 — declared keymap reference

Generated from the 0.0.11 `helix.json` and `helix2.json` source files. Exact matching entries in Helix2 override inherited entries here. This is a static reference, not a dispatcher trace or a guarantee of implementation. Other default bindings may come from the runtime.

## normal

| Key | Dispatch | Origin |
| --- | --- | --- |
| `alt+page_up` | `["science_previous_pane"]` | Helix |
| `alt+page_down` | `["science_next_pane"]` | Helix |
| `ctrl+page_up` | `["science_previous_buffer"]` | Helix |
| `ctrl+page_down` | `["science_next_buffer"]` | Helix |
| `ctrl+b` | `["move_scroll_page_up"]` | Helix |
| `ctrl+f` | `["move_scroll_page_down"]` | Helix |
| `ctrl+u` | `["move_scroll_half_page_up"]` | Helix |
| `ctrl+d` | `["move_scroll_half_page_down"]` | Helix |
| `z t` | `["scroll_view_top"]` | Helix |
| `z c` | `["scroll_view_center"]` | Helix |
| `z z` | `["scroll_view_center"]` | Helix |
| `z b` | `["scroll_view_bottom"]` | Helix |
| `ctrl+c` | `["toggle_comment"]` | Helix |
| `ctrl+i` | `["jump_forward"]` | Helix |
| `ctrl+o` | `["jump_back"]` | Helix |
| `ctrl+s` | `["save_selection"]` | Helix |
| `ctrl+a` | `["increment"]` | Helix |
| `ctrl+x` | `["decrement"]` | Helix |
| `ctrl+^` | `["open_previous_file"]` | Helix |
| `ctrl+w v` | `["add_split"]` | Helix |
| `ctrl+w c` | `["toggle_centered_view"]` | Helix |
| `ctrl+w h` | `["focus_prev_split"]` | Helix |
| `ctrl+w left` | `["focus_prev_split"]` | Helix |
| `ctrl+w l` | `["focus_next_split"]` | Helix |
| `ctrl+w right` | `["focus_next_split"]` | Helix |
| `ctrl+w H` | `["swap_left_split"]` | Helix |
| `ctrl+w L` | `["swap_right_split"]` | Helix |
| `ctrl+w F` | `["goto_file_split"]` | Helix |
| `ctrl+w q` | `["close_split"]` | Helix |
| `ctrl+w o` | `["close_other_splits"]` | Helix |
| `alt+.` | `["repeat_last_motion"]` | Helix |
| `alt+d` | `["delete_backward"]` | Helix |
| `alt+c` | `["change_backward_helix"]` | Helix |
| `alt+s` | `["split_selection_on_newline"]` | Helix |
| `alt+-` | `["merge_selections"]` | Helix |
| `alt+_` | `["merge_consecutive_selections"]` | Helix |
| `alt+;` | `["flip_selections"]` | Helix |
| `alt+o` | `["expand_selection"]` | Helix |
| `alt+up` | `["expand_selection"]` | Helix |
| `alt+i` | `["shrink_selection"]` | Helix |
| `alt+down` | `["shrink_selection"]` | Helix |
| `alt+p` | `["select_prev_sibling"]` | Helix |
| `alt+left` | `["select_prev_sibling"]` | Helix |
| `alt+n` | `["select_next_sibling"]` | Helix |
| `alt+right` | `["select_next_sibling"]` | Helix |
| `alt+e` | `["move_parent_node_end"]` | Helix |
| `alt+b` | `["move_parent_node_start"]` | Helix |
| `alt+a` | `["select_all_siblings"]` | Helix |
| `alt+x` | `["shrink_to_line_bounds"]` | Helix |
| `alt+u` | `["undo"]` | Helix |
| `alt+,` | `["remove_primary_selection"]` | Helix |
| `alt+I` | `["select_all_children"]` | Helix |
| `alt+shift+down` | `["select_all_children"]` | Helix |
| `alt+U` | `["redo"]` | Helix |
| `alt+J` | `["join_selections_space"]` | Helix |
| `alt+(` | `["rotate_selection_contents_backward"]` | Helix |
| `alt+)` | `["rotate_selection_contents_forward"]` | Helix |
| `alt+&#124;` | `["shell_pipe_to"]` | Helix |
| `alt+!` | `["shell_append_output"]` | Helix |
| `F` | `["move_to_char", "select_to_char_left_helix"]` | Helix |
| `T` | `["move_to_char", "select_till_char_left_helix"]` | Helix |
| `B` | `["science_long_words_backward"]` | Helix2 |
| `b` | `["science_words_backward"]` | Helix2 |
| `e` | `["move_next_word_end"]` | Helix |
| `w` | `["science_words_forward"]` | Helix2 |
| `E` | `["move_next_long_word_end"]` | Helix |
| `W` | `["science_long_words_forward"]` | Helix2 |
| `t` | `["move_to_char", "select_till_char_right_helix"]` | Helix |
| `f` | `["move_to_char", "select_to_char_right_helix"]` | Helix |
| `I` | `[["enter_mode", "insert"], ["smart_move_begin"]]` | Helix |
| `A` | `[["enter_mode", "insert"], ["move_end"]]` | Helix |
| `O` | `[["enter_mode", "insert"], ["smart_insert_line_before"]]` | Helix |
| `C` | `["add_cursor_down"]` | Helix |
| `alt+C` | `["add_cursor_up"]` | Helix |
| `S` | `["split_selection"]` | Helix |
| `X` | `["science_lines_up"]` | Helix2 |
| `?` | `["rfind"]` | Helix |
| `N` | `["goto_prev_match"]` | Helix |
| `*` | `["search_selection"]` | Helix |
| `~` | `["switch_case"]` | Helix |
| `&#96;` | `["to_lower"]` | Helix |
| `alt+&#96;` | `["to_upper"]` | Helix |
| `r` | `["replace"]` | Helix |
| `P` | `["paste_clipboard_before"]` | Helix |
| `R` | `["replace_selections_with_clipboard"]` | Helix |
| `p` | `["paste_after"]` | Helix |
| `>` | `["indent"]` | Helix |
| `<` | `["unindent"]` | Helix |
| `J` | `["join_selections"]` | Helix |
| `:` | `["open_command_palette"]` | Helix |
| `&` | `["align_selections"]` | Helix |
| `_` | `["trim_selections"]` | Helix |
| `(` | `["rotate_selections_backward"]` | Helix |
| `)` | `["rotate_selections_forward"]` | Helix |
| `"` | `["select_register"]` | Helix |
| `&#124;` | `["shell_pipe"]` | Helix |
| `!` | `["shell_insert_output"]` | Helix |
| `$` | `["shell_keep_pipe"]` | Helix |
| `h` | `["move_left"]` | Helix |
| `j` | `["move_down"]` | Helix |
| `k` | `["move_up"]` | Helix |
| `l` | `["move_right"]` | Helix |
| `home` | `["move_begin"]` | Helix |
| `end` | `["move_end"]` | Helix |
| `v` | `["enter_mode", "select"]` | Helix |
| `G` | `["goto_line"]` | Helix |
| `g g` | `["goto_line_vim"]` | Helix |
| `g e` | `["move_buffer_end"]` | Helix |
| `g f` | `["open_file"]` | Helix |
| `g h` | `["science_line_start"]` | Helix2 |
| `g l` | `["science_line_end"]` | Helix2 |
| `g s` | `["science_line_first_nonblank"]` | Helix2 |
| `g d` | `["goto_definition"]` | Helix |
| `g y` | `["goto_type_definition"]` | Helix |
| `g r` | `["references"]` | Helix |
| `g i` | `["goto_implementation"]` | Helix |
| `g t` | `["goto_window_top"]` | Helix |
| `g c` | `["goto_window_center"]` | Helix |
| `g b` | `["goto_window_bottom"]` | Helix |
| `g a` | `["open_previous_file"]` | Helix |
| `g m` | `["open_most_recent_file"]` | Helix |
| `g n` | `["next_tab"]` | Helix |
| `g p` | `["previous_tab"]` | Helix |
| `g k` | `["move_up"]` | Helix |
| `g .` | `["goto_last_modification"]` | Helix |
| `g w` | `["goto_word"]` | Helix |
| `g D` | `["goto_declaration"]` | Helix |
| `i` | `[["helix2_insert_before"], ["enter_mode", "insert"]]` | Helix2 |
| `a` | `[["enter_mode", "insert"], ["move_right"]]` | Helix |
| `o` | `[["enter_mode", "insert"], ["smart_insert_line_after"]]` | Helix |
| `d` | `["cut_forward_internal_inclusive"]` | Helix |
| `c` | `[["enable_selection"], ["enter_mode", "insert"], ["cut_forward_internal_inclusive"]]` | Helix |
| `s` | `["select_regex"]` | Helix |
| `;` | `["collapse_selections"]` | Helix |
| `x` | `["science_lines_down"]` | Helix2 |
| `m m` | `["match_brackets"]` | Helix |
| `m a` | `["match", "select_textobject_around"]` | Helix |
| `m i` | `["match", "select_textobject_inner"]` | Helix |
| `m d` | `["match", "surround_delete"]` | Helix |
| `m r` | `["match", "surround_replace"]` | Helix |
| `m s` | `["match", "surround_add"]` | Helix |
| `[ D` | `["goto_first_diag"]` | Helix |
| `[ G` | `["goto_first_change"]` | Helix |
| `[ T` | `["goto_prev_test"]` | Helix |
| `[ d` | `["goto_prev_diagnostic"]` | Helix |
| `[ g` | `["goto_prev_change"]` | Helix |
| `[ f` | `["goto_prev_function"]` | Helix |
| `[ t` | `["goto_prev_class"]` | Helix |
| `[ a` | `["goto_prev_parameter"]` | Helix |
| `[ c` | `["goto_prev_comment"]` | Helix |
| `[ e` | `["goto_prev_entry"]` | Helix |
| `[ p` | `["move_par_begin"]` | Helix |
| `[ space` | `["add_newline_above"]` | Helix |
| `] D` | `["goto_last_diag"]` | Helix |
| `] G` | `["goto_last_change"]` | Helix |
| `] T` | `["goto_next_test"]` | Helix |
| `] d` | `["goto_next_diagnostic"]` | Helix |
| `] g` | `["goto_next_change"]` | Helix |
| `] f` | `["goto_next_function"]` | Helix |
| `] t` | `["goto_next_class"]` | Helix |
| `] a` | `["goto_next_parameter"]` | Helix |
| `] c` | `["goto_next_comment"]` | Helix |
| `] e` | `["goto_next_entry"]` | Helix |
| `] p` | `["move_par_end"]` | Helix |
| `] space` | `["add_newline_below"]` | Helix |
| `/` | `["find"]` | Helix |
| `n` | `["goto_next_match"]` | Helix |
| `u` | `["undo"]` | Helix |
| `U` | `["redo"]` | Helix |
| `y` | `[["enable_selection"], ["copy_helix"], ["enter_mode", "normal"]]` | Helix |
| `%` | `["select_all"]` | Helix |
| `q` | `["record_macro"]` | Helix |
| `Q` | `["replay_macro"]` | Helix |
| `=` | `["format_selections"]` | Helix |
| `,` | `["keep_primary_selection"]` | Helix |
| `escape` | `["cancel"]` | Helix |
| `page_up` | `["move_scroll_page_up"]` | Helix |
| `page_down` | `["move_scroll_page_down"]` | Helix |
| `space F` | `["find_file"]` | Helix |
| `space e` | `["open_file_tree"]` | Helix |
| `space S` | `["workspace_symbol_picker"]` | Helix |
| `space D` | `["show_diagnostics"]` | Helix |
| `space P` | `["system_paste"]` | Helix |
| `space R` | `["replace_selections_with_clipboard"]` | Helix |
| `space ?` | `["open_command_palette"]` | Helix |
| `space f` | `["find_file"]` | Helix |
| `space g` | `["show_vcs_status"]` | Helix |
| `space b` | `["switch_buffers"]` | Helix |
| `space j` | `["jumplist_picker"]` | Helix |
| `space s` | `["show_symbols"]` | Helix |
| `space d` | `["show_diagnostics"]` | Helix |
| `space a` | `["code_action"]` | Helix |
| `space '` | `["last_palette"]` | Helix |
| `space y` | `["copy"]` | Helix |
| `space p` | `["system_paste_after"]` | Helix |
| `space /` | `["find_in_files"]` | Helix |
| `space k` | `["hover"]` | Helix |
| `space r` | `["rename_symbol"]` | Helix |
| `space h` | `["select_references_to_symbol_under_cursor"]` | Helix |
| `space c` | `["toggle_comment"]` | Helix |
| `0` | `["add_integer_argument_digit", 0]` | Helix |
| `1` | `["add_integer_argument_digit", 1]` | Helix |
| `2` | `["add_integer_argument_digit", 2]` | Helix |
| `3` | `["add_integer_argument_digit", 3]` | Helix |
| `4` | `["add_integer_argument_digit", 4]` | Helix |
| `5` | `["add_integer_argument_digit", 5]` | Helix |
| `6` | `["add_integer_argument_digit", 6]` | Helix |
| `7` | `["add_integer_argument_digit", 7]` | Helix |
| `8` | `["add_integer_argument_digit", 8]` | Helix |
| `9` | `["add_integer_argument_digit", 9]` | Helix |
| `f4` | `["toggle_input_mode"]` | Helix2 |
| `space z` | `["spell_suggestions"]` | Helix2 |
| `space Z` | `["spell_add_word"]` | Helix2 |

## insert

| Key | Dispatch | Origin |
| --- | --- | --- |
| `ctrl+space` | `["completion"]` | Helix |
| `ctrl+x` | `["completion"]` | Helix |
| `alt+page_up` | `["science_previous_pane"]` | Helix |
| `alt+page_down` | `["science_next_pane"]` | Helix |
| `ctrl+page_up` | `["science_previous_buffer"]` | Helix |
| `ctrl+page_down` | `["science_next_buffer"]` | Helix |
| `ctrl+u` | `["move_scroll_page_up"]` | Helix |
| `ctrl+d` | `["move_scroll_page_down"]` | Helix |
| `ctrl+y` | `["redo"]` | Helix |
| `ctrl+c` | `["enter_mode", "normal"]` | Helix |
| `ctrl+o` | `["run_ls"]` | Helix |
| `ctrl+k` | `["delete_to_end"]` | Helix |
| `escape` | `["enter_mode", "normal"]` | Helix |
| `f4` | `["toggle_input_mode"]` | Helix2 |
| `tab` | `["helix2_tab"]` | Helix2 |
| `ctrl+i` | `["helix2_tab"]` | Helix2 |

## select

| Key | Dispatch | Origin |
| --- | --- | --- |
| `alt+page_up` | `["science_previous_pane"]` | Helix |
| `alt+page_down` | `["science_next_pane"]` | Helix |
| `ctrl+page_up` | `["science_previous_buffer"]` | Helix |
| `ctrl+page_down` | `["science_next_buffer"]` | Helix |
| `ctrl+b` | `["select_page_up"]` | Helix |
| `ctrl+f` | `["select_page_down"]` | Helix |
| `ctrl+u` | `["select_half_page_up"]` | Helix |
| `ctrl+d` | `["select_half_page_down"]` | Helix |
| `z t` | `["scroll_view_top"]` | Helix |
| `z c` | `["scroll_view_center"]` | Helix |
| `z z` | `["scroll_view_center"]` | Helix |
| `z b` | `["scroll_view_bottom"]` | Helix |
| `ctrl+c` | `["toggle_comment"]` | Helix |
| `ctrl+i` | `["jump_forward"]` | Helix |
| `ctrl+o` | `["jump_back"]` | Helix |
| `ctrl+s` | `["save_selection"]` | Helix |
| `ctrl+a` | `["increment"]` | Helix |
| `ctrl+x` | `["decrement"]` | Helix |
| `ctrl+^` | `["open_previous_file"]` | Helix |
| `alt+.` | `["repeat_last_motion"]` | Helix |
| `alt+&#96;` | `["switch_to_uppercase"]` | Helix |
| `alt+d` | `["delete_backward"]` | Helix |
| `alt+c` | `[["enter_mode", "insert"], ["delete_backward"]]` | Helix |
| `alt+s` | `["split_selection_on_newline"]` | Helix |
| `alt+-` | `["merge_selections"]` | Helix |
| `alt+_` | `["merge_consecutive_selections"]` | Helix |
| `alt+;` | `["flip_selections"]` | Helix |
| `alt+o` | `["expand_selection"]` | Helix |
| `alt+i` | `["shrink_selection"]` | Helix |
| `alt+p` | `["select_prev_sibling"]` | Helix |
| `alt+n` | `["select_next_sibling"]` | Helix |
| `alt+up` | `["expand_selection"]` | Helix |
| `alt+down` | `["shrink_selection"]` | Helix |
| `alt+left` | `["select_prev_sibling"]` | Helix |
| `alt+right` | `["select_next_sibling"]` | Helix |
| `alt+e` | `["extend_parent_node_end"]` | Helix |
| `alt+b` | `["extend_parent_node_start"]` | Helix |
| `alt+a` | `["select_all_siblings"]` | Helix |
| `alt+x` | `["shrink_to_line_bounds"]` | Helix |
| `alt+u` | `["undo"]` | Helix |
| `alt+,` | `["remove_primary_selection"]` | Helix |
| `C` | `["add_cursor_down"]` | Helix |
| `alt+C` | `["add_cursor_up"]` | Helix |
| `alt+I` | `["select_all_children"]` | Helix |
| `alt+shift+down` | `["select_all_children"]` | Helix |
| `alt+U` | `["redo"]` | Helix |
| `alt+J` | `["join_selections_space"]` | Helix |
| `alt+(` | `["rotate_selection_contents_backward"]` | Helix |
| `alt+)` | `["rotate_selection_contents_forward"]` | Helix |
| `alt+&#124;` | `["shell_pipe_to"]` | Helix |
| `alt+!` | `["shell_append_output"]` | Helix |
| `~` | `["switch_case"]` | Helix |
| `F` | `["move_to_char", "extend_to_char_left_helix"]` | Helix |
| `T` | `["move_to_char", "extend_till_char_left_helix"]` | Helix |
| `B` | `["science_extend_long_words_backward"]` | Helix2 |
| `b` | `["science_extend_words_backward"]` | Helix2 |
| `e` | `["extend_next_word_end"]` | Helix |
| `w` | `["science_extend_words_forward"]` | Helix2 |
| `E` | `["extend_next_long_word_end"]` | Helix |
| `W` | `["science_extend_long_words_forward"]` | Helix2 |
| `t` | `["move_to_char", "extend_till_char_right_helix"]` | Helix |
| `f` | `["move_to_char", "extend_to_char_right_helix"]` | Helix |
| `G` | `["select_to_line"]` | Helix |
| `I` | `[["enter_mode", "insert"], ["smart_move_begin"]]` | Helix |
| `A` | `[["enter_mode", "insert"], ["move_end"]]` | Helix |
| `O` | `[["enter_mode", "insert"], ["smart_insert_line_before"]]` | Helix |
| `S` | `["split_selection"]` | Helix |
| `X` | `["science_lines_up"]` | Helix2 |
| `?` | `["rfind"]` | Helix |
| `N` | `["extend_search_next"]` | Helix |
| `*` | `["search_selection"]` | Helix |
| `r` | `["replace"]` | Helix |
| `P` | `["paste_clipboard_before"]` | Helix |
| `R` | `[["replace_selections_with_clipboard"], ["enter_mode", "normal"]]` | Helix |
| `p` | `["paste_after"]` | Helix |
| `>` | `["indent"]` | Helix |
| `<` | `["unindent"]` | Helix |
| `J` | `["join_selections"]` | Helix |
| `:` | `["open_command_palette"]` | Helix |
| `&` | `["align_selections"]` | Helix |
| `_` | `["trim_selections"]` | Helix |
| `(` | `["rotate_selections_backward"]` | Helix |
| `)` | `["rotate_selections_forward"]` | Helix |
| `"` | `["select_register"]` | Helix |
| `&#124;` | `["shell_pipe"]` | Helix |
| `!` | `["shell_insert_output"]` | Helix |
| `$` | `["shell_keep_pipe"]` | Helix |
| `h` | `["select_left_helix"]` | Helix |
| `j` | `["select_down"]` | Helix |
| `k` | `["select_up"]` | Helix |
| `l` | `["select_right_helix"]` | Helix |
| `left` | `["select_left_helix"]` | Helix |
| `down` | `["select_down"]` | Helix |
| `up` | `["select_up"]` | Helix |
| `right` | `["select_right_helix"]` | Helix |
| `%` | `["select_all"]` | Helix |
| `&#96;` | `["switch_to_lowercase"]` | Helix |
| `home` | `["extend_to_line_start"]` | Helix |
| `end` | `["extend_to_line_end"]` | Helix |
| `v` | `["enter_mode", "normal"]` | Helix |
| `g g` | `["select_to_line_vim"]` | Helix |
| `g e` | `["select_buffer_end"]` | Helix |
| `g f` | `["open_file"]` | Helix |
| `g h` | `["science_select_begin"]` | Helix2 |
| `g l` | `["science_select_end"]` | Helix2 |
| `g s` | `["science_select_first_nonblank"]` | Helix2 |
| `g d` | `["goto_definition"]` | Helix |
| `g y` | `["goto_type_definition"]` | Helix |
| `g r` | `["references"]` | Helix |
| `g i` | `["goto_implementation"]` | Helix |
| `g t` | `["goto_window_top"]` | Helix |
| `g c` | `["goto_window_center"]` | Helix |
| `g b` | `["goto_window_bottom"]` | Helix |
| `g a` | `["open_previous_file"]` | Helix |
| `g m` | `["open_most_recent_file"]` | Helix |
| `g n` | `["next_tab"]` | Helix |
| `g p` | `["previous_tab"]` | Helix |
| `g k` | `["move_up"]` | Helix |
| `g .` | `["goto_last_modification"]` | Helix |
| `g w` | `["goto_word"]` | Helix |
| `g D` | `["goto_declaration"]` | Helix |
| `i` | `[["helix2_insert_before"], ["enter_mode", "insert"]]` | Helix2 |
| `a` | `[["enter_mode", "insert"], ["move_right"]]` | Helix |
| `o` | `[["enter_mode", "insert"], ["smart_insert_line_after"]]` | Helix |
| `d` | `[["cut"], ["enter_mode", "normal"]]` | Helix |
| `c` | `[["enter_mode", "insert"], ["cut"]]` | Helix |
| `s` | `["select_regex"]` | Helix |
| `;` | `["collapse_selections"]` | Helix |
| `x` | `["science_lines_down"]` | Helix2 |
| `m m` | `["match_brackets", "helix_sel_mode"]` | Helix |
| `m a` | `["match", "select_textobject_around"]` | Helix |
| `m i` | `["match", "select_textobject_inner"]` | Helix |
| `m d` | `["match", "surround_delete"]` | Helix |
| `m r` | `["match", "surround_replace"]` | Helix |
| `m s` | `["match", "surround_add"]` | Helix |
| `[ D` | `["goto_first_diag"]` | Helix |
| `[ G` | `["goto_first_change"]` | Helix |
| `[ T` | `["goto_prev_test"]` | Helix |
| `[ d` | `["goto_prev_diagnostic"]` | Helix |
| `[ g` | `["goto_prev_change"]` | Helix |
| `[ f` | `["goto_prev_function"]` | Helix |
| `[ t` | `["goto_prev_class"]` | Helix |
| `[ a` | `["goto_prev_parameter"]` | Helix |
| `[ c` | `["goto_prev_comment"]` | Helix |
| `[ e` | `["goto_prev_entry"]` | Helix |
| `[ p` | `["select_par_begin"]` | Helix |
| `[ space` | `["add_newline_above"]` | Helix |
| `] D` | `["goto_last_diag"]` | Helix |
| `] G` | `["goto_last_change"]` | Helix |
| `] T` | `["goto_next_test"]` | Helix |
| `] d` | `["goto_next_diagnostic"]` | Helix |
| `] g` | `["goto_next_change"]` | Helix |
| `] f` | `["goto_next_function"]` | Helix |
| `] t` | `["goto_next_class"]` | Helix |
| `] a` | `["goto_next_parameter"]` | Helix |
| `] c` | `["goto_next_comment"]` | Helix |
| `] e` | `["goto_next_entry"]` | Helix |
| `] p` | `["select_par_end"]` | Helix |
| `] space` | `["add_newline_below"]` | Helix |
| `/` | `["find"]` | Helix |
| `n` | `["add_next_match_helix"]` | Helix |
| `u` | `["undo"]` | Helix |
| `U` | `["redo"]` | Helix |
| `y` | `[["copy_helix"], ["enter_mode", "normal"]]` | Helix |
| `q` | `["record_macro"]` | Helix |
| `Q` | `["replay_macro"]` | Helix |
| `=` | `["format_selections"]` | Helix |
| `,` | `["keep_primary_selection"]` | Helix |
| `escape` | `["enter_mode", "normal"]` | Helix |
| `space F` | `["file_picker_in_current_directory"]` | Helix |
| `space S` | `["workspace_symbol_picker"]` | Helix |
| `space D` | `["show_diagnostics"]` | Helix |
| `space P` | `["system_paste"]` | Helix |
| `space R` | `["replace_selections_with_clipboard"]` | Helix |
| `space ?` | `["open_command_palette"]` | Helix |
| `space f` | `["find_file"]` | Helix |
| `space b` | `["switch_buffers"]` | Helix |
| `space j` | `["jumplist_picker"]` | Helix |
| `space s` | `["show_symbols"]` | Helix |
| `space d` | `["show_diagnostics"]` | Helix |
| `space a` | `["code_action"]` | Helix |
| `space '` | `["last_palette"]` | Helix |
| `space y` | `["copy"]` | Helix |
| `space p` | `["system_paste_after"]` | Helix |
| `space /` | `["find_in_files"]` | Helix |
| `space k` | `["hover"]` | Helix |
| `space r` | `["rename_symbol"]` | Helix |
| `space h` | `["select_references_to_symbol_under_cursor"]` | Helix |
| `space c` | `["toggle_comment"]` | Helix |
| `0` | `["add_integer_argument_digit", 0]` | Helix |
| `1` | `["add_integer_argument_digit", 1]` | Helix |
| `2` | `["add_integer_argument_digit", 2]` | Helix |
| `3` | `["add_integer_argument_digit", 3]` | Helix |
| `4` | `["add_integer_argument_digit", 4]` | Helix |
| `5` | `["add_integer_argument_digit", 5]` | Helix |
| `6` | `["add_integer_argument_digit", 6]` | Helix |
| `7` | `["add_integer_argument_digit", 7]` | Helix |
| `8` | `["add_integer_argument_digit", 8]` | Helix |
| `9` | `["add_integer_argument_digit", 9]` | Helix |
| `f4` | `["toggle_input_mode"]` | Helix2 |

## overlay/palette

| Key | Dispatch | Origin |
| --- | --- | --- |
| `ctrl+w` | `["overlay_delete_word_left"]` | Helix |

## mini/file_browser

| Key | Dispatch | Origin |
| --- | --- | --- |
| `ctrl+w` | `["mini_mode_delete_to_previous_path_segment"]` | Helix |

## mini/find

| Key | Dispatch | Origin |
| --- | --- | --- |
| `ctrl+w` | `["mini_mode_delete_word_left"]` | Helix |

## mini/find_in_files

| Key | Dispatch | Origin |
| --- | --- | --- |
| `ctrl+w` | `["mini_mode_delete_word_left"]` | Helix |

## mini/replace

| Key | Dispatch | Origin |
| --- | --- | --- |
| `ctrl+g` | `["mini_mode_cancel"]` | Helix |
| `ctrl+c` | `["mini_mode_cancel"]` | Helix |
| `ctrl+l` | `["scroll_view_center_cycle"]` | Helix |
| `["tab", "Insert tab char"]` | `["mini_mode_insert_bytes", "\t"]` | Helix |
| `["enter", "Insert new line char"]` | `["mini_mode_insert_bytes", "\n"]` | Helix |
| `escape` | `["mini_mode_cancel"]` | Helix |
| `backspace` | `["mini_mode_cancel"]` | Helix |

## home

| Key | Dispatch | Origin |
| --- | --- | --- |
| `alt+page_up` | `["science_previous_pane"]` | Helix |
| `alt+page_down` | `["science_next_pane"]` | Helix |
| `ctrl+page_up` | `["science_previous_buffer"]` | Helix |
| `ctrl+page_down` | `["science_next_buffer"]` | Helix |
| `f` | `["find_file"]` | Helix |
| `/` | `["find_in_files"]` | Helix |
| `:` | `["open_command_palette"]` | Helix |
| `b` | `["open_keybind_config"]` | Helix |
| `j` | `["home_menu_down"]` | Helix |
| `k` | `["home_menu_up"]` | Helix |
| `F` | `["change_fontface"]` | Helix |
| `h` | `["open_help"]` | Helix |
| `v` | `["open_version_info"]` | Helix |
| `q` | `["quit"]` | Helix |
| `u` | `["open_gui_config"]` | Helix |
| `g g` | `["home_menu_top"]` | Helix |
| `g e` | `["home_menu_bottom"]` | Helix |
| `ctrl+f` | `["home_menu_pagedown"]` | Helix |
| `ctrl+b` | `["home_menu_pageup"]` | Helix |
| `ctrl+i` | `["jump_forward"]` | Helix |
| `ctrl+o` | `["jump_back"]` | Helix |
| `ctrl+^` | `["open_previous_file"]` | Helix |
| `ctrl+w v` | `["add_split"]` | Helix |
| `ctrl+w c` | `["toggle_centered_view"]` | Helix |
| `ctrl+w h` | `["focus_prev_split"]` | Helix |
| `ctrl+w left` | `["focus_prev_split"]` | Helix |
| `ctrl+w l` | `["focus_next_split"]` | Helix |
| `ctrl+w right` | `["focus_next_split"]` | Helix |
| `ctrl+w H` | `["swap_left_split"]` | Helix |
| `ctrl+w L` | `["swap_right_split"]` | Helix |
| `ctrl+w F` | `["goto_file_split"]` | Helix |
| `ctrl+w q` | `["close_split"]` | Helix |
| `ctrl+w o` | `["close_other_splits"]` | Helix |
| `g f` | `["open_file"]` | Helix |
| `g a` | `["open_previous_file"]` | Helix |
| `g m` | `["open_most_recent_file"]` | Helix |
| `g n` | `["next_tab"]` | Helix |
| `g p` | `["previous_tab"]` | Helix |
| `g .` | `["goto_last_modification"]` | Helix |
| `[ D` | `["goto_first_diag"]` | Helix |
| `[ d` | `["goto_prev_diagnostic"]` | Helix |
| `] D` | `["goto_last_diag"]` | Helix |
| `] d` | `["goto_next_diagnostic"]` | Helix |
| `space F` | `["find_file"]` | Helix |
| `space e` | `["open_file_tree"]` | Helix |
| `space S` | `["workspace_symbol_picker"]` | Helix |
| `space D` | `["show_diagnostics"]` | Helix |
| `space ?` | `["open_command_palette"]` | Helix |
| `space f` | `["find_file"]` | Helix |
| `space g` | `["show_vcs_status"]` | Helix |
| `space b` | `["switch_buffers"]` | Helix |
| `space j` | `["jumplist_picker"]` | Helix |
| `space d` | `["show_diagnostics"]` | Helix |
| `space '` | `["last_palette"]` | Helix |
| `space /` | `["find_in_files"]` | Helix |

