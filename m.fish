function m --description 'memoria :: cyberpunk link archive'
    if not _memoria_require_deps
        return 1
    end
    if not _memoria_db_ensure
        return 1
    end
    set -l cmd $argv[1]
    set -l rest $argv[2..-1]
    switch "$cmd"
        case add a
            _memoria_cmd_add $rest
        case grab g
            _memoria_cmd_grab $rest
        case dupe dupes dup
            _memoria_cmd_dupe $rest
        case tag tags
            _memoria_cmd_tag $rest
        case find f
            _memoria_cmd_find $rest
        case recent r
            _memoria_cmd_recent $rest
        case dash d
            _memoria_cmd_dash
        case list ls
            _memoria_cmd_list $rest
        case folder
            _memoria_cmd_folder $rest
        case workspace ws
            _memoria_cmd_workspace $rest
        case archive
            _memoria_cmd_archive $rest
        case restore
            _memoria_cmd_restore $rest
        case browser
            _memoria_cmd_browser $rest
        case help -h --help ''
            _memoria_cmd_help
        case '*'
            _memoria_error "unknown command '$cmd'"
            _memoria_cmd_help
            return 1
    end
end

function _memoria_require_deps
    if not command -q sqlite3
        _memoria_error 'sqlite3 not found in PATH — memoria needs it to store the grid'
        return 1
    end
    if not command -q fzf
        _memoria_error 'fzf not found — install it with: brew install fzf'
        return 1
    end
    return 0
end

function _memoria_cmd_add
    argparse 't/title=' 'd/desc=' 'g/tag=' 'f/folder=' 'y/yes' -- $argv
    or return 1
    set -l url $argv[1]
    if test -z "$url"
        _memoria_error 'usage: m add <url> [-t title] [-d desc] [-g tag] [-f folder] [-y]'
        return 1
    end
    if not string match -qr '^[a-zA-Z][a-zA-Z0-9+.-]*://' -- $url
        set url "https://$url"
    end
    if not set -q _flag_yes; and test (_memoria_url_active_count "$url") -gt 0
        _memoria_info 'this link already lives in your memory deck:'
        echo '   '(set_color $MEMORIA_DIM)$url(set_color normal)
        set -l p (set_color --bold $MEMORIA_MAGENTA)' add it anyway? [Y/n] ▶ '(set_color normal)
        read -l -P "$p" answer
        or begin
            _memoria_info 'aborted — nothing added to the grid'
            return 0
        end
        switch (string lower -- (string trim -- "$answer"))
            case n no
                _memoria_info 'aborted — nothing added to the grid'
                return 0
        end
    end
    set -l folder_val NULL
    set -l folder_note ''
    if set -q _flag_folder
        set folder_val (_memoria_folder_id_or_create $_flag_folder)
        set folder_note " → [$_flag_folder]"
    end
    set -l u (_memoria_sql_text "$url")
    set -l t (_memoria_sql_text "$_flag_title")
    set -l d (_memoria_sql_text "$_flag_desc")
    set -l g (_memoria_sql_text "$_flag_tag")
    if set -q _flag_tag; and test -n "$_flag_tag"
        _memoria_tag_register $_flag_tag
    end
    _memoria_db_query "INSERT INTO items (url, title, description, tag, folder_id) VALUES ($u, $t, $d, $g, $folder_val);"
    _memoria_ok "link stored in the grid :: $url$folder_note"
end

function _memoria_cmd_grab
    argparse 't/title=' 'd/desc=' 'g/tag=' 'f/folder=' -- $argv
    or return 1
    set -l tab (_memoria_active_tab)
    or return 1
    set -l url $tab[1]
    set -l title $tab[2]
    if test (_memoria_url_active_count "$url") -gt 0
        set -l shown $title
        if test -z "$shown"
            set shown $url
        end
        _memoria_info "already in your memory deck :: $shown"
        return 0
    end
    if set -q _flag_title
        set title $_flag_title
    end
    set -l folder_val NULL
    set -l folder_note ''
    if set -q _flag_folder
        set folder_val (_memoria_folder_id_or_create $_flag_folder)
        set folder_note " → [$_flag_folder]"
    end
    set -l u (_memoria_sql_text "$url")
    set -l t (_memoria_sql_text "$title")
    set -l d (_memoria_sql_text "$_flag_desc")
    set -l g (_memoria_sql_text "$_flag_tag")
    if set -q _flag_tag; and test -n "$_flag_tag"
        _memoria_tag_register $_flag_tag
    end
    _memoria_db_query "INSERT INTO items (url, title, description, tag, folder_id) VALUES ($u, $t, $d, $g, $folder_val);"
    set -l shown $title
    if test -z "$shown"
        set shown $url
    end
    _memoria_ok "grabbed from the grid :: $shown$folder_note"
end

function _memoria_cmd_dupe
    set -l action $argv[1]
    if test -z "$action"
        set action scan
    end
    switch "$action"
        case scan
            _memoria_dupe_scan
        case '*'
            _memoria_error "unknown action '$action' (scan)"
            return 1
    end
end

function _memoria_dupe_scan
    while true
        set -l rows (_memoria_db_query (_memoria_dupes_select) | _memoria_format_item_rows)
        if test -z "$rows"
            _memoria_ok 'no duplicates detected — the grid is clean'
            return 0
        end
        set -l groups (_memoria_db_query "SELECT COUNT(*) FROM (SELECT url FROM items WHERE archived_at IS NULL GROUP BY url HAVING COUNT(*) > 1);")
        set -l out (printf '%s\n' $rows | _memoria_item_picker \
            --expect=enter,ctrl-a,ctrl-x \
            --header=" ⟨$groups duplicate groups⟩ ENTER open · ^A archive one · ^X purge all dupes · ESC quit " \
            --prompt='DUPES// ')
        set -l st $status
        if test $st -ge 2
            return 0
        end
        set -l key $out[1]
        set -l sel $out[2]
        switch "$key"
            case ctrl-x
                set -l purged (_memoria_db_query "UPDATE items SET archived_at = datetime('now', 'localtime') WHERE archived_at IS NULL AND url IN (SELECT url FROM items WHERE archived_at IS NULL GROUP BY url HAVING COUNT(*) > 1) AND id NOT IN (SELECT MIN(id) FROM items WHERE archived_at IS NULL GROUP BY url); SELECT changes();")
                _memoria_ok "purged $purged duplicate(s) — kept the original of each"
                continue
        end
        if test -z "$sel"
            continue
        end
        set -l id (string split \t -- $sel)[1]
        switch "$key"
            case enter
                _memoria_open_item $id
            case ctrl-a
                _memoria_db_query "UPDATE items SET archived_at = datetime('now', 'localtime') WHERE id = $id;"
                _memoria_ok "item $id flatlined (archived)"
        end
    end
end

function _memoria_cmd_tag
    set -l action $argv[1]
    if test -z "$action"
        set action list
    end
    switch "$action"
        case list ls
            _memoria_tag_list_cmd
        case search find
            _memoria_tag_search_cmd $argv[2]
        case filter
            _memoria_tag_filter_cmd $argv[2]
        case new create
            _memoria_tag_new_cmd $argv[2]
        case rename mv
            _memoria_tag_rename_cmd $argv[2] $argv[3]
        case archive rm
            _memoria_tag_archive_cmd $argv[2]
        case '*'
            _memoria_error "unknown action '$action' (list | search | filter | new | rename | archive)"
            return 1
    end
end

function _memoria_print_tag_line
    set -l off (set_color normal)
    echo -n ' '(set_color --bold $MEMORIA_AMBER)'#'$argv[1]$off
    echo ' '(set_color $MEMORIA_DIM)"($argv[2] items)"$off
end

function _memoria_tag_list_cmd
    set -l rows (_memoria_tags_list)
    if test -z "$rows"
        _memoria_info "no tags yet — add one with 'm tag new <name>' or tag a link with -g"
        return 0
    end
    _memoria_header 'tags'
    for line in $rows
        set -l f (string split \t -- $line)
        _memoria_print_tag_line "$f[1]" "$f[2]"
    end
end

function _memoria_tag_search_cmd
    set -l q $argv[1]
    set -l rows
    if test -z "$q"
        set rows (_memoria_tags_list)
        _memoria_header 'tags'
    else
        set rows (_memoria_tags_search "$q")
        _memoria_header "tags matching '$q'"
    end
    if test -z "$rows"
        _memoria_info "no tags match '$q'"
        return 0
    end
    for line in $rows
        set -l f (string split \t -- $line)
        _memoria_print_tag_line "$f[1]" "$f[2]"
    end
end

function _memoria_pick_tag
    set -l rows (_memoria_tags_list)
    if test -z "$rows"
        _memoria_info "no tags yet — add one with 'm tag new <name>'" >&2
        return 1
    end
    set -l off (set_color normal)
    set -l c_tag (set_color --bold $MEMORIA_AMBER)
    set -l c_dim (set_color $MEMORIA_DIM)
    set -l display
    for line in $rows
        set -l f (string split \t -- $line)
        set -a display (printf '%s\t%s#%s%s %s(%s items)%s' $f[1] $c_tag $f[1] $off $c_dim $f[2] $off)
    end
    set -l sel (printf '%s\n' $display | _memoria_fzf --delimiter='\t' --with-nth=2.. --query="$argv[1]" --prompt='TAG// ' --header=' pick a tag · ENTER select · ESC cancel ')
    test -n "$sel"; or return 1
    echo (string split \t -- $sel)[1]
end

function _memoria_browse_tag
    set -l tag $argv[1]
    set -l rows (_memoria_db_query (_memoria_items_by_tag_select "$tag") | _memoria_format_item_rows)
    if test -z "$rows"
        _memoria_info "no items tagged '#$tag'"
        return 0
    end
    set -l sel (printf '%s\n' $rows | _memoria_item_picker --header=" #$tag · ENTER open · ESC cancel " --prompt="#$tag// ")
    test -n "$sel"; or return 0
    set -l id (string split \t -- $sel[1])[1]
    _memoria_open_item $id
end

function _memoria_tag_filter_cmd
    set -l tag $argv[1]
    if test -z "$tag"
        set tag (_memoria_pick_tag)
        or return 0
    end
    if test -z "$tag"
        return 0
    end
    _memoria_browse_tag $tag
end

function _memoria_tag_new_cmd
    set -l name (string trim -- "$argv[1]")
    if test -z "$name"
        _memoria_error 'usage: m tag new <name>'
        return 1
    end
    set -l existing (_memoria_tag_active_id "$name")
    if test -n "$existing"
        _memoria_error "tag '#$name' already exists"
        return 1
    end
    _memoria_tag_register $name
    _memoria_ok "tag '#$name' minted"
end

function _memoria_tag_rename_cmd
    set -l old (string trim -- "$argv[1]")
    set -l new (string trim -- "$argv[2]")
    if test -z "$old"; or test -z "$new"
        _memoria_error 'usage: m tag rename <old> <new>'
        return 1
    end
    if test "$old" = "$new"
        _memoria_error 'old and new tag names are identical'
        return 1
    end
    set -l oe (_memoria_sql_escape "$old")
    set -l old_id (_memoria_db_query "SELECT id FROM tags WHERE name = '$oe';")
    if test -z "$old_id"
        _memoria_error "no tag named '#$old'"
        return 1
    end
    set -l ne (_memoria_sql_escape "$new")
    _memoria_tag_register $new
    _memoria_db_query "UPDATE items SET tag = '$ne' WHERE tag = '$oe'; DELETE FROM tags WHERE name = '$oe';"
    _memoria_ok "tag '#$old' renamed to '#$new'"
end

function _memoria_tag_archive_cmd
    set -l name (string trim -- "$argv[1]")
    if test -z "$name"
        _memoria_error 'usage: m tag archive <name>'
        return 1
    end
    set -l active_id (_memoria_tag_active_id "$name")
    if test -z "$active_id"
        _memoria_error "no active tag named '#$name'"
        return 1
    end
    set -l e (_memoria_sql_escape "$name")
    set -l cleared (_memoria_db_query "UPDATE items SET tag = NULL WHERE tag = '$e'; SELECT changes();")
    _memoria_db_query "UPDATE tags SET archived_at = datetime('now', 'localtime') WHERE name = '$e';"
    _memoria_ok "tag '#$name' archived — cleared from $cleared item(s), memories kept"
end

function _memoria_cmd_find
    set -l rows (_memoria_db_query (_memoria_items_select recent) | _memoria_format_item_rows)
    if test -z "$rows"
        _memoria_info "the grid is empty — 'm add <url>' to begin"
        return 0
    end
    set -l sel (printf '%s\n' $rows | _memoria_item_picker --query="$argv" --header=' ENTER open in browser · ESC cancel ')
    if test -z "$sel"
        return 0
    end
    set -l id (string split \t -- $sel[1])[1]
    _memoria_open_item $id
end

function _memoria_cmd_recent
    set -l n $argv[1]
    if not string match -qr '^\d+$' -- "$n"
        set n 15
    end
    set -l rows (_memoria_db_query (_memoria_items_select recent $n) | _memoria_format_item_rows)
    if test -z "$rows"
        _memoria_info "no recent signals — 'm add <url>' to begin"
        return 0
    end
    set -l sel (printf '%s\n' $rows | _memoria_item_picker --header=" $n most recently added · ENTER open · ESC cancel " --prompt='RECENT// ')
    if test -z "$sel"
        return 0
    end
    set -l id (string split \t -- $sel[1])[1]
    _memoria_open_item $id
end

function _memoria_cmd_dash
    set -l order recent
    while true
        set -l rows (_memoria_db_query (_memoria_items_select $order) | _memoria_format_item_rows)
        if test -z "$rows"
            _memoria_info "the grid is empty — 'm add <url>' to begin"
            return 0
        end
        set -l ws (_memoria_current_workspace_name)
        set -l out (printf '%s\n' $rows | _memoria_item_picker \
            --expect=enter,ctrl-t,ctrl-a,ctrl-f,ctrl-r \
            --header=" ⟨$ws⟩ ENTER open · ^T tag · ^A archive · ^F folder · ^R sort:$order · ESC quit " \
            --prompt='DASH// ')
        set -l st $status
        if test $st -ge 2
            return 0
        end
        set -l key $out[1]
        set -l sel $out[2]
        if test "$key" = ctrl-r
            if test "$order" = recent
                set order alpha
            else
                set order recent
            end
            continue
        end
        if test -z "$sel"
            continue
        end
        set -l id (string split \t -- $sel)[1]
        switch "$key"
            case enter
                _memoria_open_item $id
            case ctrl-t
                set -l p (set_color --bold $MEMORIA_MAGENTA)' tag (empty clears) ▶ '(set_color normal)
                read -l -P "$p" newtag
                or continue
                set -l tv (_memoria_sql_text "$newtag")
                if test -n "$newtag"
                    _memoria_tag_register $newtag
                end
                _memoria_db_query "UPDATE items SET tag = $tv WHERE id = $id;"
            case ctrl-a
                _memoria_db_query "UPDATE items SET archived_at = datetime('now', 'localtime') WHERE id = $id;"
                _memoria_ok "item $id flatlined (archived)"
            case ctrl-f
                set -l folders (_memoria_db_query "SELECT name FROM folders WHERE archived_at IS NULL ORDER BY lower(name);")
                set -l pick (printf '%s\n' $folders | _memoria_fzf --print-query --prompt='FOLDER// ' --header=' pick a folder or type a new name · ESC cancel ')
                set -l pst $status
                if test $pst -le 1
                    set -l target $pick[-1]
                    if test -n "$target"
                        set -l fid (_memoria_folder_id_or_create $target)
                        _memoria_db_query "UPDATE items SET folder_id = $fid WHERE id = $id;"
                    end
                end
        end
    end
end

function _memoria_cmd_list
    argparse a/archived -- $argv
    or return 1
    set -l what $argv[1]
    if test -z "$what"
        set what items
    end
    switch "$what"
        case folders
            _memoria_list_folders
        case workspaces
            _memoria_list_workspaces
        case items
            if set -q _flag_archived
                _memoria_list_items --archived $argv[2..-1]
            else
                _memoria_list_items $argv[2..-1]
            end
        case '*'
            _memoria_error "unknown list target '$what' (items | folders | workspaces)"
            return 1
    end
end

function _memoria_list_items
    argparse a/archived -- $argv
    or return 1
    set -l folder $argv[1]
    set -l where 'i.archived_at IS NULL'
    set -l label 'memory items'
    if set -q _flag_archived
        set where 'i.archived_at IS NOT NULL'
        set label 'archived items'
    end
    if test -n "$folder"
        set -l fe (_memoria_sql_escape "$folder")
        set where "$where AND f.name = '$fe'"
        set label "$label · [$folder]"
    else if not set -q _flag_archived
        set -l ws (_memoria_current_workspace_id)
        set where "$where AND (i.folder_id IS NULL OR (f.archived_at IS NULL AND f.id IN (SELECT folder_id FROM workspace_folders WHERE workspace_id = $ws)))"
    end
    set -l rows (_memoria_db_query "SELECT i.id, COALESCE(i.title, ''), i.url, COALESCE(i.tag, ''), COALESCE(f.name, ''), substr(i.created_at, 1, 10) FROM items i LEFT JOIN folders f ON f.id = i.folder_id WHERE $where ORDER BY i.created_at DESC, i.id DESC;")
    if test -z "$rows"
        _memoria_info 'no signals on this frequency'
        return 0
    end
    _memoria_header $label
    for line in $rows
        set -l f (string split \t -- $line)
        _memoria_print_item_line $f
    end
end

function _memoria_list_folders
    set -l rows (_memoria_db_query "SELECT f.name, COALESCE(GROUP_CONCAT(w.name, ', '), ''), (SELECT COUNT(*) FROM items i WHERE i.folder_id = f.id AND i.archived_at IS NULL) FROM folders f LEFT JOIN workspace_folders wf ON wf.folder_id = f.id LEFT JOIN workspaces w ON w.id = wf.workspace_id WHERE f.archived_at IS NULL GROUP BY f.id ORDER BY lower(f.name);")
    if test -z "$rows"
        _memoria_info "no folders yet — 'm folder new <name>' to create one"
        return 0
    end
    set -l off (set_color normal)
    _memoria_header 'memory folders'
    for line in $rows
        set -l f (string split \t -- $line)
        echo -n ' '(set_color --bold $MEMORIA_BLUE)'▸ '$f[1]$off
        echo -n ' '(set_color $MEMORIA_DIM)"($f[3] items)"$off
        if test -n "$f[2]"
            echo -n (set_color $MEMORIA_DIM)' — part of '$off
            echo (set_color $MEMORIA_MAGENTA)$f[2]$off
        else
            echo
        end
    end
end

function _memoria_list_workspaces
    set -l current (_memoria_current_workspace_name)
    set -l rows (_memoria_db_query "SELECT w.name, (SELECT COUNT(*) FROM workspace_folders wf WHERE wf.workspace_id = w.id) FROM workspaces w ORDER BY lower(w.name);")
    set -l off (set_color normal)
    _memoria_header 'workspaces'
    for line in $rows
        set -l f (string split \t -- $line)
        if test "$f[1]" = "$current"
            echo -n ' '(set_color --bold $MEMORIA_MAGENTA)'◆ '$f[1]$off
        else
            echo -n ' '(set_color $MEMORIA_BLUE)'◇ '$f[1]$off
        end
        echo ' '(set_color $MEMORIA_DIM)"($f[2] folders)"$off
    end
end

function _memoria_cmd_folder
    set -l action $argv[1]
    set -l name $argv[2]
    switch "$action"
        case new
            if test -z "$name"
                _memoria_error 'usage: m folder new <name> [workspace]'
                return 1
            end
            set -l ws_id ''
            if test -n "$argv[3]"
                set ws_id (_memoria_workspace_id_by_name $argv[3])
                if test -z "$ws_id"
                    _memoria_error "no workspace named '$argv[3]'"
                    return 1
                end
            end
            set -l existing (_memoria_folder_id_by_name $name)
            if test -n "$existing"
                _memoria_error "folder '$name' already exists"
                return 1
            end
            _memoria_folder_id_or_create $name $ws_id >/dev/null
            _memoria_ok "folder '$name' materialized"
        case share unshare
            set -l ws_name $argv[3]
            if test -z "$name"; or test -z "$ws_name"
                _memoria_error "usage: m folder $action <folder> <workspace>"
                return 1
            end
            set -l fid (_memoria_folder_id_by_name $name)
            if test -z "$fid"
                _memoria_error "no folder named '$name'"
                return 1
            end
            set -l wid (_memoria_workspace_id_by_name $ws_name)
            if test -z "$wid"
                _memoria_error "no workspace named '$ws_name'"
                return 1
            end
            if test "$action" = share
                _memoria_db_query "INSERT OR IGNORE INTO workspace_folders (workspace_id, folder_id) VALUES ($wid, $fid);"
                _memoria_ok "folder '$name' shared into '$ws_name'"
            else
                _memoria_db_query "DELETE FROM workspace_folders WHERE workspace_id = $wid AND folder_id = $fid;"
                _memoria_ok "folder '$name' unlinked from '$ws_name'"
            end
        case archive
            if test -z "$name"
                _memoria_error 'usage: m folder archive <name>'
                return 1
            end
            set -l fe (_memoria_sql_escape "$name")
            set -l changed (_memoria_db_query "UPDATE folders SET archived_at = datetime('now', 'localtime') WHERE name = '$fe' AND archived_at IS NULL; SELECT changes();")
            if test "$changed" = 0
                _memoria_error "no active folder named '$name'"
                return 1
            end
            _memoria_ok "folder '$name' flatlined (archived)"
        case restore
            if test -z "$name"
                _memoria_error 'usage: m folder restore <name>'
                return 1
            end
            set -l fe (_memoria_sql_escape "$name")
            set -l changed (_memoria_db_query "UPDATE folders SET archived_at = NULL WHERE name = '$fe' AND archived_at IS NOT NULL; SELECT changes();")
            if test "$changed" = 0
                _memoria_error "no archived folder named '$name'"
                return 1
            end
            _memoria_ok "folder '$name' resurrected"
        case list ''
            _memoria_list_folders
        case '*'
            _memoria_error "unknown action '$action' (new | share | unshare | archive | restore | list)"
            return 1
    end
end

function _memoria_cmd_workspace
    set -l action $argv[1]
    set -l name $argv[2]
    switch "$action"
        case new
            if test -z "$name"
                _memoria_error 'usage: m workspace new <name>'
                return 1
            end
            set -l existing (_memoria_workspace_id_by_name $name)
            if test -n "$existing"
                _memoria_error "workspace '$name' already exists"
                return 1
            end
            set -l e (_memoria_sql_escape "$name")
            _memoria_db_query "INSERT INTO workspaces (name) VALUES ('$e');"
            _memoria_ok "workspace '$name' online"
        case use
            if test -z "$name"
                _memoria_error 'usage: m workspace use <name>'
                return 1
            end
            set -l existing (_memoria_workspace_id_by_name $name)
            if test -z "$existing"
                _memoria_error "no workspace named '$name'"
                return 1
            end
            _memoria_config_set current_workspace $name
            _memoria_ok "jacked into workspace '$name'"
        case list ''
            _memoria_list_workspaces
        case '*'
            _memoria_error "unknown action '$action' (new | use | list)"
            return 1
    end
end

function _memoria_cmd_archive
    if not string match -qr '^\d+$' -- "$argv[1]"
        _memoria_error 'usage: m archive <item-id>'
        return 1
    end
    set -l changed (_memoria_db_query "UPDATE items SET archived_at = datetime('now', 'localtime') WHERE id = $argv[1] AND archived_at IS NULL; SELECT changes();")
    if test "$changed" = 0
        _memoria_error "no active item with id $argv[1]"
        return 1
    end
    _memoria_ok "item $argv[1] flatlined (archived)"
end

function _memoria_cmd_restore
    if not string match -qr '^\d+$' -- "$argv[1]"
        _memoria_error 'usage: m restore <item-id>'
        return 1
    end
    set -l changed (_memoria_db_query "UPDATE items SET archived_at = NULL WHERE id = $argv[1] AND archived_at IS NOT NULL; SELECT changes();")
    if test "$changed" = 0
        _memoria_error "no archived item with id $argv[1]"
        return 1
    end
    _memoria_ok "item $argv[1] resurrected"
end

function _memoria_cmd_browser
    set -l active (_memoria_config_get browser)
    if test (count $argv) -eq 0
        _memoria_header 'browser uplinks'
        for key in arc chrome firefox safari
            set -l mark '◇'
            set -l c $MEMORIA_DIM
            set -l st offline
            if _memoria_browser_installed $key
                set c $MEMORIA_GREEN
                set st installed
            end
            if test "$key" = "$active"
                set mark '◆'
                set c $MEMORIA_MAGENTA
                set st active
            end
            set_color $c
            printf '  %s %-9s %s\n' $mark $key $st
            set_color normal
        end
        if test -z "$active"
            _memoria_info "no browser set — using system default ('m browser arc' to set one)"
        end
        return 0
    end
    set -l key (string lower $argv[1])
    set -l app (_memoria_browser_app $key)
    if test -z "$app"
        _memoria_error "unknown browser '$argv[1]' (arc | chrome | firefox | safari)"
        return 1
    end
    if not _memoria_browser_installed $key
        _memoria_error "$app is not installed on this rig"
        return 1
    end
    _memoria_config_set browser $key
    _memoria_ok "uplink routed through $app"
end

function _memoria_help_line
    set -l off (set_color normal)
    echo -n '  '(set_color --bold $MEMORIA_MAGENTA)(string pad --right --width 48 $argv[1])$off
    echo (set_color $MEMORIA_DIM)$argv[2]$off
end

function _memoria_cmd_help
    _memoria_banner
    _memoria_help_line 'm add <url> [-t title] [-d desc] [-g tag] [-f folder]' 'store a link'
    _memoria_help_line 'm grab [-t title] [-d desc] [-g tag] [-f folder]' 'capture the active browser tab'
    _memoria_help_line 'm dupe scan' 'find duplicate links and purge them'
    _memoria_help_line 'm tag list|search|filter|new|rename|archive [args]' 'manage and browse tags'
    _memoria_help_line 'm find [query]' 'fuzzy search, ENTER opens in browser'
    _memoria_help_line 'm recent [n]' 'recently added links'
    _memoria_help_line 'm dash' 'interactive dashboard (tag / archive / move)'
    _memoria_help_line 'm list [items|folders|workspaces] [--archived]' 'browse the archive'
    _memoria_help_line 'm folder new|share|unshare|archive|restore <name> [ws]' 'manage folders'
    _memoria_help_line 'm workspace new|use|list [name]' 'manage workspaces'
    _memoria_help_line 'm archive <id> · m restore <id>' 'soft delete / undelete an item'
    _memoria_help_line 'm browser [arc|chrome|firefox|safari]' 'route links through a browser'
    echo
    set -l off (set_color normal)
    echo '  '(set_color $MEMORIA_DIM)'db: '$MEMORIA_DB$off
    echo
end
