# bash completion for memoria's `m` — source from ~/.bashrc:
#   source /path/to/memoria/completions/m.bash

_m_db() {
    local db
    if [ -n "$XDG_DATA_HOME" ]; then
        db="$XDG_DATA_HOME/memoria/memoria.db"
    else
        db="$HOME/.local/share/memoria/memoria.db"
    fi
    command -v sqlite3 >/dev/null 2>&1 || return
    [ -f "$db" ] || return
    command sqlite3 -batch -noheader "$db" "$1" 2>/dev/null
}

_m() {
    local cur prev sub cmds
    cur=${COMP_WORDS[COMP_CWORD]}
    prev=${COMP_WORDS[COMP_CWORD-1]}
    sub=${COMP_WORDS[1]}
    cmds="add grab dupe tag find recent dash list ls folder workspace ws archive restore browser help"

    if [ "$COMP_CWORD" -eq 1 ]; then
        COMPREPLY=( $(compgen -W "$cmds" -- "$cur") )
        return
    fi

    case "$sub" in
        browser)
            COMPREPLY=( $(compgen -W "arc chrome firefox safari" -- "$cur") ) ;;
        dupe|dupes|dup)
            COMPREPLY=( $(compgen -W "scan" -- "$cur") ) ;;
        list|ls)
            COMPREPLY=( $(compgen -W "items folders workspaces --archived" -- "$cur") ) ;;
        folder)
            if [ "$COMP_CWORD" -eq 2 ]; then
                COMPREPLY=( $(compgen -W "new share unshare archive restore list" -- "$cur") )
            else
                COMPREPLY=( $(compgen -W "$(_m_db 'SELECT name FROM folders WHERE archived_at IS NULL;') $(_m_db 'SELECT name FROM workspaces;')" -- "$cur") )
            fi ;;
        workspace|ws)
            if [ "$COMP_CWORD" -eq 2 ]; then
                COMPREPLY=( $(compgen -W "new use list" -- "$cur") )
            else
                COMPREPLY=( $(compgen -W "$(_m_db 'SELECT name FROM workspaces;')" -- "$cur") )
            fi ;;
        tag|tags)
            if [ "$COMP_CWORD" -eq 2 ]; then
                COMPREPLY=( $(compgen -W "list search filter new rename archive" -- "$cur") )
            else
                case "${COMP_WORDS[2]}" in
                    filter|rename|archive)
                        COMPREPLY=( $(compgen -W "$(_m_db 'SELECT name FROM tags WHERE archived_at IS NULL;')" -- "$cur") ) ;;
                esac
            fi ;;
        add|grab)
            case "$prev" in
                -f|--folder)
                    COMPREPLY=( $(compgen -W "$(_m_db 'SELECT name FROM folders WHERE archived_at IS NULL;')" -- "$cur") )
                    return ;;
                -t|--title|-d|--desc|-g|--tag)
                    return ;;
            esac
            local opts="-t --title -d --desc -g --tag -f --folder"
            [ "$sub" = add ] && opts="$opts -y --yes"
            COMPREPLY=( $(compgen -W "$opts" -- "$cur") ) ;;
    esac
}

complete -F _m m
