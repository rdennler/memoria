# Memoria — メモリア

![Memoria — a lone runner jacks into the memory vault](assets/banner.png)

A 90s-OVA-cyberpunk link archive for fish. Store URLs in a local SQLite database, organize them into folders and
workspaces, and search them with an fzf-powered dashboard — so you can stop hoarding tabs in Arc.

Everything is local. No accounts, no sync, no network calls — just fish functions wrapping a SQLite file on your own
disk.

## Requirements

- [fish](https://fishshell.com) 3.4+
- `sqlite3` (ships with macOS)
- `fzf` (`brew install fzf`)
- macOS for the browser-integration features (`m grab`, `m browser`) — see [Limitations](#limitations)

## Install

Clone into your fish config:

```fish
git clone https://github.com/YOURNAME/memoria ~/.config/fish/memoria
```

Then create `~/.config/fish/conf.d/memoria.fish` so every shell loads it:

```fish
set -g MEMORIA_ROOT $HOME/.config/fish/memoria

if test -d $MEMORIA_ROOT
    for __memoria_file in $MEMORIA_ROOT/lib/theme.fish $MEMORIA_ROOT/lib/db.fish $MEMORIA_ROOT/lib/browser.fish $MEMORIA_ROOT/lib/ui.fish $MEMORIA_ROOT/m.fish $MEMORIA_ROOT/completions/m.fish
        if test -r $__memoria_file
            source $__memoria_file
        end
    end
    set -e __memoria_file
end
```

Open a new shell and run `m help`.

The database lives at `~/.local/share/memoria/memoria.db` (respects `$XDG_DATA_HOME`) and is created automatically on
first use. It is never stored inside this repository.

## Usage

```fish
m add https://fishshell.com -t "Fish Docs" -g shell -f Reference
m grab -g shell -f Reference
m dupe scan
m tag list
m tag filter shell
m tag new ideas
m tag rename shell terminal
m tag archive ideas
m find shell
m recent 10
m dash
m list folders
m list items Reference
m list items --archived
m folder new Testing
m folder share Testing Work
m workspace new Work
m workspace use Work
m archive 3
m restore 3
m browser arc
m help
```

### Concepts

- **MemoryItem** — a URL with optional title, description, and tag. Lives in at most one folder.
- **Tag** — a first-class label (in its own `tags` table). A tag is auto-registered whenever you tag a link, can be
  created empty with `m tag new`, and can be archived (which strips it off every memory while leaving the memories
  themselves intact).
- **MemoryFolder** — a named collection of items. Can be shared into multiple workspaces
  (`m folder share <folder> <workspace>`); `m list folders` shows each folder with the workspaces it belongs to.
- **Workspace** — like an Arc profile. `m workspace use <name>` scopes `find`, `recent`, `dash`, and item listings to
  that workspace's folders (unfiled items always show).
- **Archiving** — soft delete. Archived items and folders disappear from listings but stay in the database; restore them
  with `m restore <id>` or `m folder restore <name>`.
- **Duplicates** — matched by URL across the whole deck. `m add` warns and asks before storing a URL you already have;
  `m grab` silently refuses (since there's no prompt to answer from a Raycast hotkey). `m dupe scan` finds and cleans up
  the rest.

### Avoiding duplicates

Memoria keys duplicates off the URL of active (non-archived) items:

- `m add <url>` — if the URL is already in your deck, it prints the existing link and asks `add it anyway? [Y/n]`. Enter
  (or `y`) stores it; `n` aborts. Pass `-y`/`--yes` to skip the prompt entirely (handy for scripts).
- `m grab` — if the URL already exists it stops with `already in your memory deck` and adds nothing, because a Raycast
  hotkey has no way to answer a confirmation.
- `m dupe scan` — opens a picker listing every item that shares a URL with another, grouped together. Keys below.

### Duplicate scan keys (`m dupe scan`)

| Key      | Action                                                                   |
|----------|--------------------------------------------------------------------------|
| `enter`  | open the selected link in the browser                                    |
| `ctrl-a` | archive just the selected item                                           |
| `ctrl-x` | purge all duplicates — archives every dupe except the oldest of each URL |
| `esc`    | quit                                                                     |

### Dashboard keys (`m dash`)

| Key      | Action                                     |
|----------|--------------------------------------------|
| `enter`  | open in the configured browser             |
| `ctrl-t` | set or clear the tag                       |
| `ctrl-a` | archive the item                           |
| `ctrl-f` | move to a folder (pick or type a new name) |
| `ctrl-r` | toggle recent-first / alphabetical sort    |
| `esc`    | quit                                       |

### Tags

Tags are managed under `m tag <action>` and span all workspaces (a tag is a cross-cutting label, not bound to one
workspace):

| Command                    | What it does                                                                                         |
|----------------------------|------------------------------------------------------------------------------------------------------|
| `m tag list`               | list every active tag with its item count                                                            |
| `m tag search [query]`     | list tags whose name matches `query` (the "find a tag" view)                                         |
| `m tag filter [tag]`       | with a tag, opens an item picker of its links; without one, fzf-pick a tag first, then browse        |
| `m tag new <name>`         | mint a tag with no items yet                                                                         |
| `m tag rename <old> <new>` | rename a tag (re-tags its items; merges if `new` already exists)                                     |
| `m tag archive <name>`     | strip the tag from every memory and archive the tag row — items stay (with their folder, or unfiled) |

Tags are auto-registered when you use `-g` on `m add`/`m grab` or set one via `ctrl-t` in the dashboard, so the registry
never drifts from what's actually in use. Re-using an archived tag name revives it.

### Browser routing

`m browser` with no argument scans `/Applications` for Arc, Google Chrome, Firefox, and Safari and shows which are
installed plus the active uplink. `m browser arc` routes all link-opening through Arc (`open -a Arc <url>`). With no
browser configured, links open with the system default.

### Grabbing the active tab

`m grab` reads the URL and title of the active tab from the configured browser via AppleScript and stores it — no
copy-paste needed. The title comes from the browser automatically; override it with `-t`, and add `-d`, `-g`, or `-f`
like with `m add`. Works with Arc, Chrome, and Safari (Firefox has no AppleScript support). The first run prompts macOS
to allow your terminal to control the browser — approve it once and it sticks.

## Raycast hotkey (grab an Arc tab from anywhere)

A ready-made Raycast script command lives at `extras/memoria-grab.sh`, so you can grab the current Arc tab from anywhere
without touching the terminal. Raycast only detects script commands with extensions like `.sh`, so it's a thin bash
wrapper that locates fish and runs `m grab` through it.

1. Set your browser once: `m browser arc` (or `chrome` / `safari`).
2. Make the script executable: `chmod +x ~/.config/fish/memoria/extras/memoria-grab.sh`.
3. Copy or symlink it into your Raycast script directory, e.g.
   `ln -s ~/.config/fish/memoria/extras/memoria-grab.sh ~/raycast-scripts/`.
4. In Raycast: **Settings → Extensions → Script Commands** — add the directory if it isn't registered, then bind a
   hotkey to **"Grab Tab into Memoria"**.
5. On first use, approve the macOS prompt asking to let Raycast control Arc. This is separate from the permission you
   granted your terminal — each app that drives the browser via AppleScript gets its own prompt.

The script takes two optional arguments — folder and tag — typed inline in Raycast before hitting enter. Folders are
created on the fly, so typing a new name just works. Because fish sources `conf.d/` for every shell, `fish -c 'm grab'`
gets the `m` function with no extra setup, and the wrapper strips ANSI colors so the Raycast toast stays readable.

If the toast says `already in your memory deck`, the tab was grabbed before — `m grab` never double-stores a URL.

## Limitations

- **Browser features are macOS-only.** `m grab` uses AppleScript and `m browser` scans `/Applications` and opens links
  with `open -a`. The core archive (`add`, `find`, `dash`, tags, folders, workspaces) is plain fish + sqlite3 + fzf and
  should work anywhere those run, but only the macOS path is tested.
- **Firefox can't be grabbed.** No AppleScript interface — `m grab` supports Arc, Chrome, and Safari. Firefox still
  works as a routing target for opening links.
- **One tag per item.** The schema stores a single tag column; retagging replaces the old tag.
- **One folder per item.** An item lives in at most one folder (folders can be shared across workspaces instead).
- **Duplicate detection is exact-match.** URLs are compared as strings — `example.com/x` and `example.com/x/` (or the
  same page with tracking params) count as different links.
- **Single-user, single-machine.** One local SQLite file; no sync, no import/export commands. Back up or sync
  `~/.local/share/memoria/memoria.db` yourself if you need it elsewhere.
- **fish-only.** The whole tool is fish functions; there's no bash/zsh port (the Raycast wrapper is bash only to satisfy
  Raycast's script detection).

## Privacy

Everything stays on your machine: links go into a local SQLite file, and no command makes a network request. The only
outside interaction is AppleScript asking your browser for the active tab's URL and title when you run `m grab`.

## Layout

```
memoria/
├── m.fish              dispatcher and subcommands
├── lib/
│   ├── theme.fish      90s OVA cyberpunk palette and output helpers
│   ├── db.fish         sqlite wrapper, escaping, query builders
│   ├── browser.fish    browser detection and URL opening
│   └── ui.fish         themed fzf pickers and row formatting
├── sql/schema.sql      idempotent schema, applied on first run
├── completions/m.fish  tab completions
├── extras/
│   └── memoria-grab.sh    Raycast script command for hotkey grabbing
├── assets/banner.png   banner 
└── README.md
```
