function __memoria_db_path
    if set -q XDG_DATA_HOME
        echo $XDG_DATA_HOME/memoria/memoria.db
    else
        echo $HOME/.local/share/memoria/memoria.db
    end
end

function __memoria_complete_query
    command -q sqlite3
    or return
    set -l db (__memoria_db_path)
    test -f $db
    or return
    command sqlite3 -batch -noheader $db $argv[1] 2>/dev/null
end

function __memoria_folders
    __memoria_complete_query "SELECT name FROM folders WHERE archived_at IS NULL ORDER BY lower(name);"
end

function __memoria_workspaces
    __memoria_complete_query "SELECT name FROM workspaces ORDER BY lower(name);"
end

function __memoria_tags
    __memoria_complete_query "SELECT name FROM tags WHERE archived_at IS NULL ORDER BY lower(name);"
end

complete -c m -f

set -l __memoria_cmds add grab dupe tag tags find recent dash list ls folder workspace ws archive restore browser help

complete -c m -n "not __fish_seen_subcommand_from $__memoria_cmds" -a add -d 'store a link'
complete -c m -n "not __fish_seen_subcommand_from $__memoria_cmds" -a grab -d 'capture the active browser tab'
complete -c m -n "not __fish_seen_subcommand_from $__memoria_cmds" -a dupe -d 'find and purge duplicate links'
complete -c m -n "not __fish_seen_subcommand_from $__memoria_cmds" -a tag -d 'manage and browse tags'
complete -c m -n "not __fish_seen_subcommand_from $__memoria_cmds" -a find -d 'fuzzy search and open'
complete -c m -n "not __fish_seen_subcommand_from $__memoria_cmds" -a recent -d 'recently added links'
complete -c m -n "not __fish_seen_subcommand_from $__memoria_cmds" -a dash -d 'interactive dashboard'
complete -c m -n "not __fish_seen_subcommand_from $__memoria_cmds" -a list -d 'list items, folders or workspaces'
complete -c m -n "not __fish_seen_subcommand_from $__memoria_cmds" -a folder -d 'manage folders'
complete -c m -n "not __fish_seen_subcommand_from $__memoria_cmds" -a workspace -d 'manage workspaces'
complete -c m -n "not __fish_seen_subcommand_from $__memoria_cmds" -a archive -d 'soft delete an item'
complete -c m -n "not __fish_seen_subcommand_from $__memoria_cmds" -a restore -d 'restore an archived item'
complete -c m -n "not __fish_seen_subcommand_from $__memoria_cmds" -a browser -d 'set or show the browser'
complete -c m -n "not __fish_seen_subcommand_from $__memoria_cmds" -a help -d 'show help'

complete -c m -n '__fish_seen_subcommand_from dupe' -a scan -d 'scan for duplicate links'
complete -c m -n '__fish_seen_subcommand_from tag tags; and not __fish_seen_subcommand_from list search filter new rename archive' -a 'list search filter new rename archive'
complete -c m -n '__fish_seen_subcommand_from tag tags; and __fish_seen_subcommand_from filter rename archive' -a '(__memoria_tags)'
complete -c m -n '__fish_seen_subcommand_from browser' -a 'arc chrome firefox safari'
complete -c m -n '__fish_seen_subcommand_from list ls' -a 'items folders workspaces'
complete -c m -n '__fish_seen_subcommand_from list ls' -l archived -d 'show archived items'
complete -c m -n '__fish_seen_subcommand_from folder' -a 'new share unshare archive restore list'
complete -c m -n '__fish_seen_subcommand_from folder' -a '(__memoria_folders)'
complete -c m -n '__fish_seen_subcommand_from folder' -a '(__memoria_workspaces)'
complete -c m -n '__fish_seen_subcommand_from workspace ws' -a 'new use list'
complete -c m -n '__fish_seen_subcommand_from workspace ws' -a '(__memoria_workspaces)'
complete -c m -n '__fish_seen_subcommand_from add grab' -s t -l title -r -d 'item title'
complete -c m -n '__fish_seen_subcommand_from add grab' -s d -l desc -r -d 'item description'
complete -c m -n '__fish_seen_subcommand_from add grab' -s g -l tag -r -d 'item tag'
complete -c m -n '__fish_seen_subcommand_from add grab' -s f -l folder -r -a '(__memoria_folders)' -d 'target folder'
complete -c m -n '__fish_seen_subcommand_from add' -s y -l yes -d 'skip the duplicate confirmation'
