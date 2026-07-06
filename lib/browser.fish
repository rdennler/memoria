function _memoria_browser_app
    switch "$argv[1]"
        case arc
            echo Arc
        case chrome
            echo 'Google Chrome'
        case firefox
            echo Firefox
        case safari
            echo Safari
        case '*'
            return 1
    end
end

function _memoria_browser_installed
    set -l app (_memoria_browser_app "$argv[1]")
    or return 1
    for dir in /Applications $HOME/Applications /System/Applications /System/Cryptexes/App/System/Applications
        if test -d "$dir/$app.app"
            return 0
        end
    end
    return 1
end

function _memoria_open_url
    set -l url $argv[1]
    set -l key (_memoria_config_get browser)
    if test -n "$key"; and _memoria_browser_installed $key
        set -l app (_memoria_browser_app $key)
        command open -a $app $url
        _memoria_ok "jacking in :: $url ($app)"
    else
        command open $url
        _memoria_ok "jacking in :: $url (system default)"
    end
end

function _memoria_open_item
    set -l url (_memoria_db_query "SELECT url FROM items WHERE id = $argv[1];")
    if test -z "$url"
        _memoria_error "no item with id $argv[1]"
        return 1
    end
    _memoria_open_url $url
end

function _memoria_active_tab
    set -l key (_memoria_config_get browser)
    if test -z "$key"
        _memoria_error "no browser set — run 'm browser arc' first"
        return 1
    end
    if test "$key" = firefox
        _memoria_error "firefox has no AppleScript support — use 'm add <url>' instead"
        return 1
    end
    set -l url ''
    set -l title ''
    switch $key
        case arc
            set url (command osascript -e 'tell application "Arc" to return URL of active tab of front window' 2>/dev/null)
            set title (command osascript -e 'tell application "Arc" to return title of active tab of front window' 2>/dev/null)
        case chrome
            set url (command osascript -e 'tell application "Google Chrome" to return URL of active tab of front window' 2>/dev/null)
            set title (command osascript -e 'tell application "Google Chrome" to return title of active tab of front window' 2>/dev/null)
        case safari
            set url (command osascript -e 'tell application "Safari" to return URL of front document' 2>/dev/null)
            set title (command osascript -e 'tell application "Safari" to return name of front document' 2>/dev/null)
    end
    if test -z "$url"
        set -l app (_memoria_browser_app $key)
        _memoria_error "could not read the active tab from $app — is it running and automation allowed?"
        return 1
    end
    printf '%s\n%s\n' $url $title
end
