set -q MEMORIA_ROOT; or set -g MEMORIA_ROOT $HOME/.config/fish/memoria

if set -q XDG_DATA_HOME
    set -g MEMORIA_DATA_DIR $XDG_DATA_HOME/memoria
else
    set -g MEMORIA_DATA_DIR $HOME/.local/share/memoria
end
set -g MEMORIA_DB $MEMORIA_DATA_DIR/memoria.db

function _memoria_db_ensure
    if set -q _memoria_db_ready
        return 0
    end
    mkdir -p $MEMORIA_DATA_DIR
    or return 1
    command sqlite3 $MEMORIA_DB <$MEMORIA_ROOT/sql/schema.sql >/dev/null
    or return 1
    set -g _memoria_db_ready 1
end

function _memoria_db_query
    command sqlite3 -batch -noheader -separator \t $MEMORIA_DB $argv[1]
end

function _memoria_sql_escape
    string replace --all "'" "''" -- "$argv[1]"
end

function _memoria_sql_text
    if test -z "$argv[1]"
        echo NULL
    else
        set -l e (_memoria_sql_escape "$argv[1]")
        echo "'$e'"
    end
end

function _memoria_config_get
    set -l k (_memoria_sql_escape "$argv[1]")
    _memoria_db_query "SELECT value FROM config WHERE key = '$k';"
end

function _memoria_config_set
    set -l k (_memoria_sql_escape "$argv[1]")
    set -l v (_memoria_sql_escape "$argv[2]")
    _memoria_db_query "INSERT INTO config (key, value) VALUES ('$k', '$v') ON CONFLICT(key) DO UPDATE SET value = excluded.value;"
end

function _memoria_workspace_id_by_name
    set -l n (_memoria_sql_escape "$argv[1]")
    _memoria_db_query "SELECT id FROM workspaces WHERE name = '$n';"
end

function _memoria_current_workspace_name
    set -l name (_memoria_config_get current_workspace)
    if test -z "$name"
        set name Main
    end
    echo $name
end

function _memoria_current_workspace_id
    set -l name (_memoria_current_workspace_name)
    set -l id (_memoria_workspace_id_by_name $name)
    if test -z "$id"
        set id (_memoria_db_query "SELECT id FROM workspaces ORDER BY id LIMIT 1;")
    end
    echo $id
end

function _memoria_folder_id_by_name
    set -l e (_memoria_sql_escape "$argv[1]")
    _memoria_db_query "SELECT id FROM folders WHERE name = '$e';"
end

function _memoria_folder_id_or_create
    set -l e (_memoria_sql_escape "$argv[1]")
    set -l ws_id $argv[2]
    set -l id (_memoria_db_query "SELECT id FROM folders WHERE name = '$e';")
    if test -z "$id"
        if test -z "$ws_id"
            set ws_id (_memoria_current_workspace_id)
        end
        set id (_memoria_db_query "INSERT INTO folders (name) VALUES ('$e'); SELECT last_insert_rowid();")
        _memoria_db_query "INSERT OR IGNORE INTO workspace_folders (workspace_id, folder_id) VALUES ($ws_id, $id);"
    end
    echo $id
end

function _memoria_tag_register
    set -l name (string trim -- "$argv[1]")
    if test -z "$name"
        return 0
    end
    set -l e (_memoria_sql_escape "$name")
    _memoria_db_query "INSERT INTO tags (name) VALUES ('$e') ON CONFLICT(name) DO UPDATE SET archived_at = NULL;"
end

function _memoria_tags_list
    _memoria_db_query "SELECT t.name, (SELECT COUNT(*) FROM items i WHERE i.tag = t.name AND i.archived_at IS NULL) FROM tags t WHERE t.archived_at IS NULL ORDER BY lower(t.name);"
end

function _memoria_tags_search
    set -l e (_memoria_sql_escape "$argv[1]")
    _memoria_db_query "SELECT t.name, (SELECT COUNT(*) FROM items i WHERE i.tag = t.name AND i.archived_at IS NULL) FROM tags t WHERE t.archived_at IS NULL AND lower(t.name) LIKE '%' || lower('$e') || '%' ORDER BY lower(t.name);"
end

function _memoria_tag_active_id
    set -l e (_memoria_sql_escape "$argv[1]")
    _memoria_db_query "SELECT id FROM tags WHERE name = '$e' AND archived_at IS NULL;"
end

function _memoria_items_by_tag_select
    set -l e (_memoria_sql_escape "$argv[1]")
    echo "SELECT i.id, COALESCE(i.title, ''), i.url, COALESCE(i.tag, ''), COALESCE(f.name, ''), substr(i.created_at, 1, 10) FROM items i LEFT JOIN folders f ON f.id = i.folder_id WHERE i.archived_at IS NULL AND i.tag = '$e' ORDER BY i.created_at DESC, i.id DESC;"
end

function _memoria_url_active_count
    set -l e (_memoria_sql_escape "$argv[1]")
    _memoria_db_query "SELECT COUNT(*) FROM items WHERE url = '$e' AND archived_at IS NULL;"
end

function _memoria_dupes_select
    echo "SELECT i.id, COALESCE(i.title, ''), i.url, COALESCE(i.tag, ''), COALESCE(f.name, ''), substr(i.created_at, 1, 10) FROM items i LEFT JOIN folders f ON f.id = i.folder_id WHERE i.archived_at IS NULL AND i.url IN (SELECT url FROM items WHERE archived_at IS NULL GROUP BY url HAVING COUNT(*) > 1) ORDER BY i.url, i.id;"
end

function _memoria_items_select
    set -l order $argv[1]
    set -l limit $argv[2]
    set -l ws (_memoria_current_workspace_id)
    set -l ord 'i.created_at DESC, i.id DESC'
    if test "$order" = alpha
        set ord "lower(COALESCE(NULLIF(i.title, ''), i.url)) ASC"
    end
    set -l lim ''
    if test -n "$limit"
        set lim " LIMIT $limit"
    end
    echo "SELECT i.id, COALESCE(i.title, ''), i.url, COALESCE(i.tag, ''), COALESCE(f.name, ''), substr(i.created_at, 1, 10) FROM items i LEFT JOIN folders f ON f.id = i.folder_id WHERE i.archived_at IS NULL AND (i.folder_id IS NULL OR (f.archived_at IS NULL AND f.id IN (SELECT folder_id FROM workspace_folders WHERE workspace_id = $ws))) ORDER BY $ord$lim;"
end
