CREATE TABLE IF NOT EXISTS workspaces (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL UNIQUE,
    created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
);

CREATE TABLE IF NOT EXISTS folders (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL UNIQUE,
    created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    archived_at TEXT
);

CREATE TABLE IF NOT EXISTS workspace_folders (
    workspace_id INTEGER NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
    folder_id INTEGER NOT NULL REFERENCES folders(id) ON DELETE CASCADE,
    PRIMARY KEY (workspace_id, folder_id)
);

CREATE TABLE IF NOT EXISTS items (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    url TEXT NOT NULL,
    title TEXT,
    description TEXT,
    tag TEXT,
    folder_id INTEGER REFERENCES folders(id),
    created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    archived_at TEXT
);

CREATE TABLE IF NOT EXISTS tags (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL UNIQUE,
    created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    archived_at TEXT
);

CREATE TABLE IF NOT EXISTS config (
    key TEXT PRIMARY KEY,
    value TEXT
);

CREATE INDEX IF NOT EXISTS idx_items_folder ON items(folder_id);
CREATE INDEX IF NOT EXISTS idx_items_archived ON items(archived_at);
CREATE INDEX IF NOT EXISTS idx_items_tag ON items(tag);

INSERT OR IGNORE INTO workspaces (name) VALUES ('Main');
INSERT OR IGNORE INTO config (key, value) VALUES ('current_workspace', 'Main');
INSERT OR IGNORE INTO tags (name) SELECT DISTINCT tag FROM items WHERE tag IS NOT NULL AND tag != '';
