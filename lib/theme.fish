# 90s OVA cyberpunk palette — CRT phosphor, hazard chrome, neo-tokyo neon
set -g MEMORIA_MAGENTA ff2e88 # hot magenta — title chrome, prompts
set -g MEMORIA_BLUE 00b3f0 # laser blue — folders, structure
set -g MEMORIA_GREEN 00ff9c # phosphor green — titles, OK readouts
set -g MEMORIA_AMBER ffb000 # CRT amber — tags, system notices
set -g MEMORIA_RED ff3f34 # hazard red — errors
set -g MEMORIA_DIM 5f6a8f # steel — metadata, rules

function _memoria_banner
    echo
    set_color $MEMORIA_AMBER
    echo ' ◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤'
    set_color --bold $MEMORIA_MAGENTA
    echo '  ╔╦╗╔═╗╔╦╗╔═╗╦═╗╦╔═╗'
    set_color --bold $MEMORIA_BLUE
    echo '  ║║║║╣ ║║║║ ║╠╦╝║╠═╣'
    set_color --bold $MEMORIA_GREEN
    echo '  ╩ ╩╚═╝╩ ╩╚═╝╩╚═╩╩ ╩'
    set_color $MEMORIA_DIM
    echo '  メモリア :: NEO-TOKYO DATA VAULT :: A.D.2026'
    set_color $MEMORIA_AMBER
    echo ' ◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤'
    set_color normal
    echo
end

function _memoria_ok
    set_color --bold $MEMORIA_GREEN
    echo -n ' [OK] '
    set_color normal
    set_color $MEMORIA_GREEN
    echo $argv
    set_color normal
end

function _memoria_info
    set_color --bold $MEMORIA_AMBER
    echo -n ' [SYS] '
    set_color normal
    set_color $MEMORIA_DIM
    echo $argv
    set_color normal
end

function _memoria_error
    begin
        set_color --bold $MEMORIA_RED
        echo -n ' [ERR] '
        set_color normal
        set_color $MEMORIA_RED
        echo $argv
        set_color normal
    end >&2
end

function _memoria_header
    set_color --bold $MEMORIA_MAGENTA
    echo ' ▓▒░ '(string upper -- "$argv")
    set_color $MEMORIA_BLUE
    echo ' ══════════════════════════════════════════'
    set_color normal
end

function _memoria_print_item_line
    set -l id $argv[1]
    set -l title $argv[2]
    set -l url $argv[3]
    set -l tag $argv[4]
    set -l folder $argv[5]
    set -l date $argv[6]
    set -l off (set_color normal)
    if test -z "$title"
        set title $url
        set url ''
    end
    echo -n ' '(set_color $MEMORIA_DIM)(string pad --width 5 $id)$off' '
    echo -n (set_color --bold $MEMORIA_GREEN)$title$off
    if test -n "$url"
        echo -n ' '(set_color $MEMORIA_DIM)$url$off
    end
    if test -n "$tag"
        echo -n ' '(set_color $MEMORIA_AMBER)'#'$tag$off
    end
    if test -n "$folder"
        echo -n ' '(set_color $MEMORIA_BLUE)'['$folder']'$off
    end
    echo ' '(set_color $MEMORIA_DIM)$date$off
end
