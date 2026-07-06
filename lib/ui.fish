function _memoria_fzf
    command fzf --ansi --layout=reverse --height=90% --border=sharp --info=inline \
        --pointer='▌' --marker='■' \
        --bind=esc:abort \
        --prompt='MEMORIA// ' \
        --color='fg:#9fb2c8,bg+:#101828,fg+:#ffb000,hl:#00ff9c,hl+:#00ff9c,prompt:#ff2e88,pointer:#ff2e88,marker:#ffb000,border:#00b3f0,header:#00ff9c,info:#5f6a8f,spinner:#ffb000,query:#ffb000' \
        $argv
end

function _memoria_item_picker
    _memoria_fzf --exact --delimiter='\t' --with-nth=2.. $argv
end

function _memoria_format_item_rows
    set -l off (set_color normal)
    set -l c_title (set_color --bold $MEMORIA_GREEN)
    set -l c_url (set_color $MEMORIA_DIM)
    set -l c_tag (set_color $MEMORIA_AMBER)
    set -l c_folder (set_color $MEMORIA_BLUE)
    set -l c_date (set_color $MEMORIA_DIM)
    while read -l line
        set -l f (string split \t -- $line)
        set -l id $f[1]
        set -l title $f[2]
        set -l url $f[3]
        set -l tag $f[4]
        set -l folder $f[5]
        set -l date $f[6]
        set -l display
        if test -n "$title"
            set display $c_title$title$off' '$c_url$url$off
        else
            set display $c_title$url$off
        end
        if test -n "$tag"
            set display $display' '$c_tag'#'$tag$off
        end
        if test -n "$folder"
            set display $display' '$c_folder'['$folder']'$off
        end
        set display $display' '$c_date$date$off
        printf '%s\t%s\n' $id $display
    end
end
