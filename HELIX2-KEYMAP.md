# Helix2 — declared keymap reference

Generated from 0.0.18 source (`helix.json` plus `helix2.json`). Explicit `unbind` entries are unavailable. This is a static press-map audit, not a complete runtime or terminal verification. Other runtime bindings may exist.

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
| `ctrl+a` | `["unbind"]` | Helix2 |
| `ctrl+x` | `["unbind"]` | Helix2 |
| `ctrl+^` | `["open_previous_file"]` | Helix |
| `ctrl+w v` | `["add_split"]` | Helix |
| `ctrl+w c` | `["toggle_centered_view"]` | Helix |
| `ctrl+w h` | `["focus_prev_split"]` | Helix |
| `ctrl+w left` | `["focus_prev_split"]` | Helix |
| `ctrl+w l` | `["focus_next_split"]` | Helix |
| `ctrl+w right` | `["focus_next_split"]` | Helix |
| `ctrl+w H` | `["unbind"]` | Helix2 |
| `ctrl+w L` | `["unbind"]` | Helix2 |
| `ctrl+w F` | `["unbind"]` | Helix2 |
| `ctrl+w q` | `["close_split"]` | Helix |
| `ctrl+w o` | `["unbind"]` | Helix2 |
| `alt+.` | `["unbind"]` | Helix2 |
| `alt+d` | `["delete_backward"]` | Helix |
| `alt+c` | `["unbind"]` | Helix2 |
| `alt+s` | `["split_selection_on_newline"]` | Helix |
| `alt+-` | `["unbind"]` | Helix2 |
| `alt+_` | `["unbind"]` | Helix2 |
| `alt+;` | `["selections_reverse"]` | Helix2 |
| `alt+o` | `["expand_selection"]` | Helix |
| `alt+up` | `["expand_selection"]` | Helix |
| `alt+i` | `["shrink_selection"]` | Helix |
| `alt+down` | `["shrink_selection"]` | Helix |
| `alt+p` | `["select_prev_sibling"]` | Helix |
| `alt+left` | `["select_prev_sibling"]` | Helix |
| `alt+n` | `["select_next_sibling"]` | Helix |
| `alt+right` | `["select_next_sibling"]` | Helix |
| `alt+e` | `["unbind"]` | Helix2 |
| `alt+b` | `["unbind"]` | Helix2 |
| `alt+a` | `["unbind"]` | Helix2 |
| `alt+x` | `["unbind"]` | Helix2 |
| `alt+u` | `["undo"]` | Helix |
| `alt+,` | `["unbind"]` | Helix2 |
| `alt+I` | `["unbind"]` | Helix2 |
| `alt+shift+down` | `["unbind"]` | Helix2 |
| `alt+U` | `["redo"]` | Helix |
| `alt+J` | `["unbind"]` | Helix2 |
| `alt+(` | `["unbind"]` | Helix2 |
| `alt+)` | `["unbind"]` | Helix2 |
| `alt+\|` | `["unbind"]` | Helix2 |
| `alt+!` | `["unbind"]` | Helix2 |
| `F` | `["move_to_char","select_to_char_left_helix"]` | Helix |
| `T` | `["move_to_char","select_till_char_left_helix"]` | Helix |
| `B` | `["science_long_words_backward"]` | Helix2 |
| `b` | `["science_words_backward"]` | Helix2 |
| `e` | `["move_next_word_end"]` | Helix |
| `w` | `["science_words_forward"]` | Helix2 |
| `E` | `["move_next_long_word_end"]` | Helix |
| `W` | `["science_long_words_forward"]` | Helix2 |
| `t` | `["move_to_char","select_till_char_right_helix"]` | Helix |
| `f` | `["move_to_char","select_to_char_right_helix"]` | Helix |
| `I` | `[["enter_mode","insert"],["smart_move_begin"]]` | Helix |
| `A` | `[["enter_mode","insert"],["move_end"]]` | Helix |
| `O` | `[["enter_mode","insert"],["smart_insert_line_before"]]` | Helix |
| `C` | `["add_cursor_down"]` | Helix |
| `alt+C` | `["add_cursor_up"]` | Helix |
| `S` | `["unbind"]` | Helix2 |
| `X` | `["science_lines_up"]` | Helix2 |
| `?` | `["unbind"]` | Helix2 |
| `N` | `["goto_prev_match"]` | Helix |
| `*` | `["search_selection"]` | Helix |
| `~` | `["switch_case"]` | Helix |
| ``` | `["to_lower"]` | Helix |
| `alt+`` | `["to_upper"]` | Helix |
| `r` | `["replace"]` | Helix |
| `P` | `["paste_clipboard_before"]` | Helix |
| `R` | `["replace_selections_with_clipboard"]` | Helix |
| `p` | `["paste_after"]` | Helix |
| `>` | `["indent"]` | Helix |
| `<` | `["unindent"]` | Helix |
| `J` | `["unbind"]` | Helix2 |
| `:` | `["open_command_palette"]` | Helix |
| `&` | `["unbind"]` | Helix2 |
| `_` | `["unbind"]` | Helix2 |
| `(` | `["unbind"]` | Helix2 |
| `)` | `["unbind"]` | Helix2 |
| `"` | `["unbind"]` | Helix2 |
| `\|` | `["unbind"]` | Helix2 |
| `!` | `["unbind"]` | Helix2 |
| `$` | `["unbind"]` | Helix2 |
| `h` | `["move_left"]` | Helix |
| `j` | `["helix2_move_down"]` | Helix2 |
| `k` | `["helix2_move_up"]` | Helix2 |
| `l` | `["move_right"]` | Helix |
| `home` | `["move_begin"]` | Helix |
| `end` | `["move_end"]` | Helix |
| `v` | `["enter_mode","select"]` | Helix |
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
| `g t` | `["helix2_window_top"]` | Helix2 |
| `g c` | `["helix2_window_center"]` | Helix2 |
| `g b` | `["helix2_window_bottom"]` | Helix2 |
| `g a` | `["open_previous_file"]` | Helix |
| `g m` | `["open_most_recent_file"]` | Helix |
| `g u` | `["science_previous_pane"]` | Helix2 |
| `g z` | `["science_next_pane"]` | Helix2 |
| `g n` | `["next_tab"]` | Helix |
| `g p` | `["previous_tab"]` | Helix |
| `g k` | `["helix2_move_up"]` | Helix2 |
| `g .` | `["helix2_last_modification"]` | Helix2 |
| `g w` | `["goto_word"]` | Helix |
| `g D` | `["goto_declaration"]` | Helix |
| `i` | `[["helix2_insert_before"],["enter_mode","insert"]]` | Helix2 |
| `a` | `[["enter_mode","insert"],["move_right"]]` | Helix |
| `o` | `[["enter_mode","insert"],["smart_insert_line_after"]]` | Helix |
| `d` | `["cut_forward_internal_inclusive"]` | Helix |
| `c` | `[["enable_selection"],["enter_mode","insert"],["helix2_change_cut"]]` | Helix2 |
| `s` | `["helix2_select_search_matches"]` | Helix2 |
| `;` | `["helix2_collapse_selections"]` | Helix2 |
| `x` | `["science_lines_down"]` | Helix2 |
| `m m` | `["match_brackets"]` | Helix |
| `m a` | `["match","select_textobject_around"]` | Helix |
| `m i` | `["match","select_textobject_inner"]` | Helix |
| `m d` | `["match","surround_delete"]` | Helix |
| `m r` | `["match","surround_replace"]` | Helix |
| `m s` | `["match","surround_add"]` | Helix |
| `[ D` | `["unbind"]` | Helix2 |
| `[ G` | `["unbind"]` | Helix2 |
| `[ T` | `["unbind"]` | Helix2 |
| `[ d` | `["goto_prev_diagnostic"]` | Helix |
| `[ g` | `["goto_prev_change"]` | Helix |
| `[ f` | `["unbind"]` | Helix2 |
| `[ t` | `["unbind"]` | Helix2 |
| `[ a` | `["unbind"]` | Helix2 |
| `[ c` | `["unbind"]` | Helix2 |
| `[ e` | `["unbind"]` | Helix2 |
| `[ p` | `["move_par_begin"]` | Helix |
| `[ space` | `["unbind"]` | Helix2 |
| `] D` | `["unbind"]` | Helix2 |
| `] G` | `["unbind"]` | Helix2 |
| `] T` | `["unbind"]` | Helix2 |
| `] d` | `["goto_next_diagnostic"]` | Helix |
| `] g` | `["goto_next_change"]` | Helix |
| `] f` | `["unbind"]` | Helix2 |
| `] t` | `["unbind"]` | Helix2 |
| `] a` | `["unbind"]` | Helix2 |
| `] c` | `["unbind"]` | Helix2 |
| `] e` | `["unbind"]` | Helix2 |
| `] p` | `["move_par_end"]` | Helix |
| `] space` | `["unbind"]` | Helix2 |
| `/` | `["find"]` | Helix |
| `n` | `["goto_next_match"]` | Helix |
| `u` | `["undo"]` | Helix |
| `U` | `["redo"]` | Helix |
| `y` | `[["enable_selection"],["copy_helix"],["enter_mode","normal"]]` | Helix |
| `%` | `["select_all"]` | Helix |
| `q` | `["unbind"]` | Helix2 |
| `Q` | `["unbind"]` | Helix2 |
| `=` | `["unbind"]` | Helix2 |
| `,` | `["keep_primary_selection"]` | Helix |
| `escape` | `["helix2_cancel"]` | Helix2 |
| `page_up` | `["move_scroll_page_up"]` | Helix |
| `page_down` | `["move_scroll_page_down"]` | Helix |
| `space F` | `["unbind"]` | Helix2 |
| `space e` | `["open_file_tree"]` | Helix2 |
| `space S` | `["unbind"]` | Helix2 |
| `space D` | `["unbind"]` | Helix2 |
| `space P` | `["helix2_system_paste_before"]` | Helix2 |
| `space R` | `["replace_selections_with_clipboard"]` | Helix |
| `space ?` | `["unbind"]` | Helix2 |
| `space f` | `["find_file"]` | Helix2 |
| `space g` | `["unbind"]` | Helix2 |
| `space b` | `["switch_buffers"]` | Helix |
| `space j` | `["unbind"]` | Helix2 |
| `space s` | `["show_symbols"]` | Helix |
| `space d` | `["show_diagnostics"]` | Helix |
| `space a` | `["code_action"]` | Helix |
| `space '` | `["unbind"]` | Helix2 |
| `space y` | `["copy"]` | Helix |
| `space p` | `["helix2_system_paste_after"]` | Helix2 |
| `space /` | `["find_in_files"]` | Helix2 |
| `space k` | `["hover"]` | Helix |
| `space r` | `["rename_symbol"]` | Helix |
| `space h` | `["unbind"]` | Helix2 |
| `space c` | `["toggle_comment"]` | Helix |
| `0` | `["add_integer_argument_digit",0]` | Helix |
| `1` | `["add_integer_argument_digit",1]` | Helix |
| `2` | `["add_integer_argument_digit",2]` | Helix |
| `3` | `["add_integer_argument_digit",3]` | Helix |
| `4` | `["add_integer_argument_digit",4]` | Helix |
| `5` | `["add_integer_argument_digit",5]` | Helix |
| `6` | `["add_integer_argument_digit",6]` | Helix |
| `7` | `["add_integer_argument_digit",7]` | Helix |
| `8` | `["add_integer_argument_digit",8]` | Helix |
| `9` | `["add_integer_argument_digit",9]` | Helix |
| `down` | `["helix2_move_down"]` | Helix2 |
| `up` | `["helix2_move_up"]` | Helix2 |
| `f4` | `["toggle_input_mode"]` | Helix2 |
| `space z` | `["spell_suggestions"]` | Helix2 |
| `space Z` | `["spell_add_word"]` | Helix2 |
| `space l` | `["focus_filelist"]` | Helix2 |
| `space t` | `["open_terminal"]` | Helix2 |
| `space g s` | `[["helix2_git_info","status"]]` | Helix2 |
| `space g l` | `[["helix2_git_info","oneline"]]` | Helix2 |
| `space g L` | `[["helix2_git_info","log"]]` | Helix2 |
| `space g d` | `[["helix2_git_info","diff"]]` | Helix2 |
| `space g b` | `[["helix2_git_info","branch"]]` | Helix2 |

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
| `ctrl+a` | `["unbind"]` | Helix2 |
| `ctrl+x` | `["unbind"]` | Helix2 |
| `ctrl+^` | `["open_previous_file"]` | Helix |
| `alt+.` | `["unbind"]` | Helix2 |
| `alt+`` | `["unbind"]` | Helix2 |
| `alt+d` | `["delete_backward"]` | Helix |
| `alt+c` | `[["enter_mode","insert"],["delete_backward"]]` | Helix |
| `alt+s` | `["split_selection_on_newline"]` | Helix |
| `alt+-` | `["unbind"]` | Helix2 |
| `alt+_` | `["unbind"]` | Helix2 |
| `alt+;` | `["selections_reverse"]` | Helix2 |
| `alt+o` | `["expand_selection"]` | Helix |
| `alt+i` | `["shrink_selection"]` | Helix |
| `alt+p` | `["select_prev_sibling"]` | Helix |
| `alt+n` | `["select_next_sibling"]` | Helix |
| `alt+up` | `["expand_selection"]` | Helix |
| `alt+down` | `["shrink_selection"]` | Helix |
| `alt+left` | `["select_prev_sibling"]` | Helix |
| `alt+right` | `["select_next_sibling"]` | Helix |
| `alt+e` | `["unbind"]` | Helix2 |
| `alt+b` | `["unbind"]` | Helix2 |
| `alt+a` | `["unbind"]` | Helix2 |
| `alt+x` | `["unbind"]` | Helix2 |
| `alt+u` | `["undo"]` | Helix |
| `alt+,` | `["unbind"]` | Helix2 |
| `C` | `["add_cursor_down"]` | Helix |
| `alt+C` | `["add_cursor_up"]` | Helix |
| `alt+I` | `["unbind"]` | Helix2 |
| `alt+shift+down` | `["unbind"]` | Helix2 |
| `alt+U` | `["redo"]` | Helix |
| `alt+J` | `["unbind"]` | Helix2 |
| `alt+(` | `["unbind"]` | Helix2 |
| `alt+)` | `["unbind"]` | Helix2 |
| `alt+\|` | `["unbind"]` | Helix2 |
| `alt+!` | `["unbind"]` | Helix2 |
| `~` | `["switch_case"]` | Helix |
| `F` | `["move_to_char","extend_to_char_left_helix"]` | Helix |
| `T` | `["move_to_char","extend_till_char_left_helix"]` | Helix |
| `B` | `["science_extend_long_words_backward"]` | Helix2 |
| `b` | `["science_extend_words_backward"]` | Helix2 |
| `e` | `["extend_next_word_end"]` | Helix |
| `w` | `["science_extend_words_forward"]` | Helix2 |
| `E` | `["extend_next_long_word_end"]` | Helix |
| `W` | `["science_extend_long_words_forward"]` | Helix2 |
| `t` | `["move_to_char","extend_till_char_right_helix"]` | Helix |
| `f` | `["move_to_char","extend_to_char_right_helix"]` | Helix |
| `G` | `["select_to_line"]` | Helix |
| `I` | `[["enter_mode","insert"],["smart_move_begin"]]` | Helix |
| `A` | `[["enter_mode","insert"],["move_end"]]` | Helix |
| `O` | `[["enter_mode","insert"],["smart_insert_line_before"]]` | Helix |
| `S` | `["unbind"]` | Helix2 |
| `X` | `["science_lines_up"]` | Helix2 |
| `?` | `["unbind"]` | Helix2 |
| `N` | `["unbind"]` | Helix2 |
| `*` | `["search_selection"]` | Helix |
| `r` | `["replace"]` | Helix |
| `P` | `["paste_clipboard_before"]` | Helix |
| `R` | `[["replace_selections_with_clipboard"],["enter_mode","normal"]]` | Helix |
| `p` | `["paste_after"]` | Helix |
| `>` | `["indent"]` | Helix |
| `<` | `["unindent"]` | Helix |
| `J` | `["unbind"]` | Helix2 |
| `:` | `["open_command_palette"]` | Helix |
| `&` | `["unbind"]` | Helix2 |
| `_` | `["unbind"]` | Helix2 |
| `(` | `["unbind"]` | Helix2 |
| `)` | `["unbind"]` | Helix2 |
| `"` | `["unbind"]` | Helix2 |
| `\|` | `["unbind"]` | Helix2 |
| `!` | `["unbind"]` | Helix2 |
| `$` | `["unbind"]` | Helix2 |
| `h` | `["select_left_helix"]` | Helix |
| `j` | `["select_down"]` | Helix |
| `k` | `["select_up"]` | Helix |
| `l` | `["select_right_helix"]` | Helix |
| `left` | `["select_left_helix"]` | Helix |
| `down` | `["select_down"]` | Helix |
| `up` | `["select_up"]` | Helix |
| `right` | `["select_right_helix"]` | Helix |
| `%` | `["select_all"]` | Helix |
| ``` | `["switch_to_lowercase"]` | Helix |
| `home` | `["science_select_begin"]` | Helix2 |
| `end` | `["science_select_end"]` | Helix2 |
| `v` | `["enter_mode","normal"]` | Helix |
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
| `g t` | `["helix2_window_top"]` | Helix2 |
| `g c` | `["helix2_window_center"]` | Helix2 |
| `g b` | `["helix2_window_bottom"]` | Helix2 |
| `g a` | `["open_previous_file"]` | Helix |
| `g m` | `["open_most_recent_file"]` | Helix |
| `g u` | `["science_previous_pane"]` | Helix2 |
| `g z` | `["science_next_pane"]` | Helix2 |
| `g n` | `["next_tab"]` | Helix |
| `g p` | `["previous_tab"]` | Helix |
| `g k` | `["move_up"]` | Helix |
| `g .` | `["helix2_last_modification"]` | Helix2 |
| `g w` | `["goto_word"]` | Helix |
| `g D` | `["goto_declaration"]` | Helix |
| `i` | `[["helix2_insert_before"],["enter_mode","insert"]]` | Helix2 |
| `a` | `[["enter_mode","insert"],["move_right"]]` | Helix |
| `o` | `[["enter_mode","insert"],["smart_insert_line_after"]]` | Helix |
| `d` | `[["cut"],["enter_mode","normal"]]` | Helix |
| `c` | `[["enable_selection"],["enter_mode","insert"],["helix2_change_cut"]]` | Helix2 |
| `s` | `["helix2_select_search_matches"]` | Helix2 |
| `;` | `["helix2_collapse_selections"]` | Helix2 |
| `x` | `["science_lines_down"]` | Helix2 |
| `m m` | `["match_brackets","helix_sel_mode"]` | Helix |
| `m a` | `["match","select_textobject_around"]` | Helix |
| `m i` | `["match","select_textobject_inner"]` | Helix |
| `m d` | `["match","surround_delete"]` | Helix |
| `m r` | `["match","surround_replace"]` | Helix |
| `m s` | `["match","surround_add"]` | Helix |
| `[ D` | `["unbind"]` | Helix2 |
| `[ G` | `["unbind"]` | Helix2 |
| `[ T` | `["unbind"]` | Helix2 |
| `[ d` | `["goto_prev_diagnostic"]` | Helix |
| `[ g` | `["goto_prev_change"]` | Helix |
| `[ f` | `["unbind"]` | Helix2 |
| `[ t` | `["unbind"]` | Helix2 |
| `[ a` | `["unbind"]` | Helix2 |
| `[ c` | `["unbind"]` | Helix2 |
| `[ e` | `["unbind"]` | Helix2 |
| `[ p` | `["select_par_begin"]` | Helix |
| `[ space` | `["unbind"]` | Helix2 |
| `] D` | `["unbind"]` | Helix2 |
| `] G` | `["unbind"]` | Helix2 |
| `] T` | `["unbind"]` | Helix2 |
| `] d` | `["goto_next_diagnostic"]` | Helix |
| `] g` | `["goto_next_change"]` | Helix |
| `] f` | `["unbind"]` | Helix2 |
| `] t` | `["unbind"]` | Helix2 |
| `] a` | `["unbind"]` | Helix2 |
| `] c` | `["unbind"]` | Helix2 |
| `] e` | `["unbind"]` | Helix2 |
| `] p` | `["select_par_end"]` | Helix |
| `] space` | `["unbind"]` | Helix2 |
| `/` | `["find"]` | Helix |
| `n` | `["add_next_match_helix"]` | Helix |
| `u` | `["undo"]` | Helix |
| `U` | `["redo"]` | Helix |
| `y` | `[["copy_helix"],["enter_mode","normal"]]` | Helix |
| `q` | `["unbind"]` | Helix2 |
| `Q` | `["unbind"]` | Helix2 |
| `=` | `["unbind"]` | Helix2 |
| `,` | `["keep_primary_selection"]` | Helix |
| `escape` | `["enter_mode","normal"]` | Helix |
| `space F` | `["unbind"]` | Helix2 |
| `space S` | `["unbind"]` | Helix2 |
| `space D` | `["unbind"]` | Helix2 |
| `space P` | `["helix2_system_paste_before"]` | Helix2 |
| `space R` | `["replace_selections_with_clipboard"]` | Helix |
| `space ?` | `["unbind"]` | Helix2 |
| `space f` | `["find_file"]` | Helix2 |
| `space b` | `["switch_buffers"]` | Helix |
| `space j` | `["unbind"]` | Helix2 |
| `space s` | `["show_symbols"]` | Helix |
| `space d` | `["show_diagnostics"]` | Helix |
| `space a` | `["code_action"]` | Helix |
| `space '` | `["unbind"]` | Helix2 |
| `space y` | `["copy"]` | Helix |
| `space p` | `["helix2_system_paste_after"]` | Helix2 |
| `space /` | `["find_in_files"]` | Helix2 |
| `space k` | `["hover"]` | Helix |
| `space r` | `["rename_symbol"]` | Helix |
| `space h` | `["unbind"]` | Helix2 |
| `space c` | `["toggle_comment"]` | Helix |
| `0` | `["add_integer_argument_digit",0]` | Helix |
| `1` | `["add_integer_argument_digit",1]` | Helix |
| `2` | `["add_integer_argument_digit",2]` | Helix |
| `3` | `["add_integer_argument_digit",3]` | Helix |
| `4` | `["add_integer_argument_digit",4]` | Helix |
| `5` | `["add_integer_argument_digit",5]` | Helix |
| `6` | `["add_integer_argument_digit",6]` | Helix |
| `7` | `["add_integer_argument_digit",7]` | Helix |
| `8` | `["add_integer_argument_digit",8]` | Helix |
| `9` | `["add_integer_argument_digit",9]` | Helix |
| `f4` | `["toggle_input_mode"]` | Helix2 |
| `space l` | `["focus_filelist"]` | Helix2 |
| `space e` | `["open_file_tree"]` | Helix2 |
| `space g` | `["unbind"]` | Helix2 |
| `space t` | `["open_terminal"]` | Helix2 |
| `space g s` | `[["helix2_git_info","status"]]` | Helix2 |
| `space g l` | `[["helix2_git_info","oneline"]]` | Helix2 |
| `space g L` | `[["helix2_git_info","log"]]` | Helix2 |
| `space g d` | `[["helix2_git_info","diff"]]` | Helix2 |
| `space g b` | `[["helix2_git_info","branch"]]` | Helix2 |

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
| `ctrl+c` | `["enter_mode","normal"]` | Helix |
| `ctrl+o` | `["unbind"]` | Helix2 |
| `ctrl+k` | `["delete_to_end"]` | Helix |
| `escape` | `["enter_mode","normal"]` | Helix |
| `f4` | `["toggle_input_mode"]` | Helix2 |
| `tab` | `["helix2_tab"]` | Helix2 |
| `ctrl+i` | `["helix2_tab"]` | Helix2 |
| `space D` | `["unbind"]` | Helix2 |
| `space '` | `["unbind"]` | Helix2 |

## 0.0.19 shared-profile behavior

- Shared functions and palettes are independent of input profile; editing semantics and shortcuts remain profile-specific. Flow uses Ctrl+P (file search), Ctrl+O (path), Ctrl+T (terminal), Ctrl+Shift+G (read-only Git chooser). Helix/HX2 use Space+t and Space+g. Flow retains its existing Tab acceptance; HX2 retains cyclic Tab.
- Open recent projects displays previous directories plus a path-opening entry. In HOME, filename search opens the tree rather than recursively indexing the entire home; content search requests a project directory. Default ripgrep filters exclude common venv/cache directories and VM images.
- Opening selection palettes replaces the previous overlay and hides old result/info panels. Do not terminate an existing shell just because a palette opens. Common geometry applies to primary palettes and prefix hints, with command/completion exceptions.
- Git chooser: arrows, Enter, Escape. Selecting a commit from oneline history opens details. Git operations that modify a repository belong in the terminal.
- Markdown spelling excludes link labels and destinations; ordinary prose remains checked. Start-screen profile labels are distinct.
- This is a Linux evaluation build, not a complete VS Code replacement. The full Ctrl+H replacement dialog is not implemented. Windows/macOS native builds and interactive acceptance remain open.

## 0.0.20 file navigation

| Key | Action |
|---|---|
| Space f | Open file in current project (recursive) |
| Space F | Open file in HOME (recursive) |
| Space e | Browse file tree |
| Space / | Search project file contents |
| Ctrl+Shift+n | New named file buffer |
| Alt+s (file chooser) | Switch scope |
| Alt+r/c/h (content chooser) | Regex/case/filters |
| Enter / Escape (chooser) | Open existing result / close |

Flow uses Ctrl+p, Ctrl+o, Ctrl+Shift+e, Ctrl+Shift+f and Ctrl+n for the corresponding first five actions.

### Open-file search and quick help

- `/`: shared search across open files; an existing manual selection restricts the search to that range.
- `n` / `N`: next / previous match in the active file only.
- `s`: select all matches in the active file only.
- `F6`: quick help for the active editing profile.
