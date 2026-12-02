Your config enables nvim-tree and installs its default bindings, then adds three tree-local overrides. All bindings below are **Normal mode**, unless stated otherwise.

This document is a behavior reference for finding neo-tree equivalents. `<any>` means the behavior matters but its future key is unrestricted. Other keys preserve the choices in this export, rather than asserting that all are current bindings. In particular, `.` below is your chosen root-change key: current nvim-tree uses Ctrl-] for that action and `.` to run a command. `<leader>` currently means two backslashes.

“Selected node” means the entry under the tree cursor unless Visual selection, copy/cut marks, or bookmarks are explicitly mentioned. Those are three separate selection mechanisms. The detailed semantics below are part of each table's behavior description.

**Global shortcuts**

| Keys | Behavior |
|---|---|
| `<leader>tt` | Toggle the tree; focus it when opening |
| `<leader>tf` | Open/focus the tree |
| `<leader>tx` | Reveal the current file, opening/focusing the tree and updating its root as needed |
| `<leader>tr` | Refresh the tree |
| `<leader>t/` | Telescope file search from the tree root; Enter reveals the selection in the tree |

**Opening and previews — inside the tree**

| Keys | Behavior |
|---|---|
| Enter / `o` / double left-click | Open file or expand/collapse directory |
| Ctrl-V / Ctrl-X | Open in vertical / horizontal split |
| Ctrl-T | Open in a new tab |
| Tab | Preview file in an editing window (with a picker), keeping focus in the tree |
| **Ctrl-F** | **Custom:** open the selected readable file in a goto-preview float |
| **`P`** | **Custom:** start floating preview that follows cursor movement |
| **Esc** | **Custom:** stop watching and close that preview |
| Ctrl-K | Show node information |
| `s` | Open using the system application |
| `q` | Close the tree |

**Navigation and tree structure**

| Keys | Behavior |
|---|---|
| Backspace | Close directory; navigate to parent as appropriate |
| . / double right-click | Make selected directory the root |
| `-` | Move root up one directory |
| `<any>` / `<any>` | Expand/collapse all |
| `[c` / `]c` | Previous/next Git-status node |
| `[e` / `]e` | Previous/next diagnostic node |
| `<any>` | Refresh |
| `g?` | Show mapping help |

**File operations**

| Keys | Behavior |
|---|---|
| `a` | Create file/directory |
| `r` | Rename |
| `e` | Rename basename, preserving extension |
| `<any>` | Rename using full absolute path |
| Ctrl-R | Rename with the directory path prefilled and filename omitted |
| `gp` | Move |
| `c` / `x` / `p` | Copy / cut / paste using nvim-tree’s clipboard |
| `d` / Delete | Delete |
| `D` | Move to trash |
| `y` | Copy filename to system clipboard |
| `Y` | Copy relative path |
| `<any>` | Copy absolute path |

`c`, `x`, `d`, Delete, `D`, and absolute-path copy also support Visual selections. The current absolute-path-copy key is `gy`; its future key is unrestricted here.

**Search, filters, and bookmarks**

| Keys | Behavior |
|---|---|
| `f` / `F` | Start/clear live filtering |
| `/` | Use Neovim search to highlight matches in the displayed tree; `n`/`N` navigate matches. Do not filter the tree or open files. |
| `S` | Open tree search dialog |
| `H` | Toggle hiding dotfiles — **hidden initially** |
| `I` | Toggle hiding Git-ignored files |
| `<any>` | Toggle hiding Git-clean entries |
| `B` | Toggle hiding entries without an open buffer |
| `<any>` | Toggle hiding entries without bookmarks |
| `<any>` | Toggle custom exclusion filter |
| `<any>` | Toggle bookmark; also supports Visual selections |
| `<any>` / `<any>` / `<any>` | Delete / trash / move bookmarked nodes |

Two details matter: **`P` replaces the default “go to parent” binding**, and root-changing actions also change Neovim’s global working directory in your configuration.

**Detailed semantics for comparison**

**Global actions and root handling**

- `<leader>tt`: close an open tree, or open and focus a closed one. The callback disables automatic current-file reveal and root updating. One implementation caveat: it passes the literal string `"<args>"` as `path`; Lua does not substitute command arguments there. Treat toggling as the desired behavior and resolve this path argument when implementing an equivalent.
- `<leader>tf`: open if closed; otherwise focus the existing tree. Do not toggle it closed.
- `<leader>tx`: require a named, readable current file; otherwise notify and stop. Open/focus the tree, expand ancestors, select the file, and allow re-rooting. Root selection uses the working directory if it contains the file, keeps a suitable existing tree root, then considers startup/configured roots before falling back to the file's parent.
- Both refresh actions reload filesystem/Git state and redraw; they do not mean collapse everything or change root.
- `<leader>t/`: Telescope `find_files` dropdown rooted at the tree root, without a preview pane. Enter in Insert or Normal mode closes the picker and reveals the chosen file in the focused tree; it does not open the file for editing. File inclusion follows Telescope's configured finder settings.
- The tree is a left sidebar, initially 30 columns wide. Root and working directory are synchronized. Explicit root changes affect Neovim's global working directory, rather than just changing a displayed subtree.

**Opening files and selecting windows**

- Enter, `o`, and double left-click: open a file for editing and focus its editing window. If that file is already displayed, focus its existing window instead. Otherwise use nvim-tree's built-in window picker when multiple eligible windows exist; use the sole eligible window automatically. Unsuitable panel/terminal windows are excluded; create an editing window if necessary. Keep the tree open.
- Ctrl-V/Ctrl-X: choose the target with the same window-selection logic, then open a vertical/horizontal split and focus it. An already displayed file is focused rather than duplicated.
- Ctrl-T: open the file in a new tab and focus that tab.
- For all of the above, a directory toggles expansion instead of opening a file. Activating the root/`..` entry moves the root up. Single-child directory chains are grouped into one displayed entry by this config.
- Tab: preview in an ordinary editing window, using the picker where necessary, then return focus to the tree. This is not a float. Newly loaded preview buffers have `bufhidden=delete`, so they are deleted when hidden; editing removes that temporary lifetime. Already loaded buffers keep their existing lifetime. An already displayed file is left alone. Directories/root entries expand/collapse/go up as with Enter.
- Ctrl-F: a separate goto-preview floating window for the selected readable file, opened at line 1, column 0. Directories and unreadable files do nothing. Its focus/lifetime follow the installed goto-preview configuration; Esc in the tree is not wired to close this float.
- `P`: start nvim-tree-preview watch mode, showing a floating preview that updates on each tree cursor movement. This does not open each file in an editing split. Esc stops watching and closes this plugin's preview. Image preview is disabled by the plugin's defaults.
- Inside the `P` preview window, default controls are Tab to switch focus between preview/tree; Esc to close and stop watching; Enter to open for editing; Ctrl-T/Ctrl-V/Ctrl-X to open in a tab/vertical split/horizontal split; Ctrl-N/Ctrl-P to select the next/previous tree node. These controls belong to nvim-tree-preview, not the Ctrl-F float.
- Ctrl-K shows filesystem-node information in a popup, rather than file contents. `s` launches the path with the operating system's default application. `q` closes only the tree sidebar, leaving editing windows and files open.

**Navigation**

- Backspace: collapse the selected directory if it is expanded and stay on it. Otherwise move to its parent and collapse that parent. At the top level, move to the root header. Do not change root or working directory.
- `.` / double right-click: re-root at the selected directory; for a file, use its containing directory. Update global working directory. This is distinct from expanding a folder in place.
- `-`: re-root at the current root's parent and update global working directory.
- Expand all and collapse all are two separate recursive actions under the current root. Expansion has a default discovery limit of 300 folders and no configured exclusions. Neither action re-roots the tree.
- `[c` / `]c`: previous/next visible tree node carrying Git status, including directory status entries. This navigates nodes, not diff hunks, without opening files. Wrapping follows `wrapscan`.
- `[e` / `]e`: previous/next visible node carrying nvim-tree diagnostic status, without opening it. Diagnostics integration is disabled by default and this config does not enable it, so there are currently no diagnostic targets for these actions.
- `g?`: toggle a help view of the tree mappings.

**Filesystem operations and clipboard contents**

- `a`: prompt for a path inside the selected directory, or beside a selected file. A trailing slash creates a directory; otherwise create a file. Nested paths create missing parent directories.
- `r`: prefill just the complete filename, including extension, and resolve input relative to its existing parent. Example: `report.txt` → `notes.md`.
- `e`: prefill the filename without its final extension, then append the original extension automatically. Example: `report.tar.gz` prompts with `report.tar`; entering `archive` produces `archive.gz`.
- Full-path rename: prefill the entire absolute path, including filename. Editing either directories or filename can move and rename in one operation.
- Ctrl-R: prefill only the absolute parent directory plus trailing slash. The input must supply the destination filename too; the original filename is not automatically appended.
- All these renames refuse an existing destination, create missing parent directories, and update loaded buffer paths after success.
- `c` / `x`: mark nodes for copying/moving; do not change disk immediately. Copy/cut marks are separate from bookmarks. `p` pastes into the directory under the cursor, or the selected file's parent. Directories are copied recursively. Cut items take precedence over copied items. Existing destinations trigger conflict handling with overwrite/rename/skip choices.
- `gp`: paste the cut set into the cursor directory (or selected file's parent), forcing the cut action. This is not a destination prompt for moving the cursor node.
- `d` / Delete: confirm, then permanently delete the selected filesystem nodes, recursively for directories. This is not merely closing buffers. Confirmation defaults to No.
- `D`: confirm, then send selected nodes to the system trash via the default external `gio trash` command. Confirmation defaults to No; availability depends on that command.
- `y`: copy the name including extension to the system clipboard. `Y`: copy the path relative to the tree root. Absolute-path copy: copy the full filesystem path. Directory paths have a trailing separator for relative/absolute-path copying. These text-copy actions are distinct from `c`, which queues filesystem copying.
- Visual variants operate on selected tree nodes; directory operations include their descendants. Absolute-path copy supports multiple paths rather than only the cursor node.

**Search, exclusion filters, and bookmarks**

- `f`: open inline input and filter already discovered nodes as you type. Match a Vim regular expression against each basename, not its full path. Directories remain visible by default even if their names do not match. Leaving input retains a nonempty filter; `F` clears it while leaving other exclusion filters in effect. This does not recursively discover every file like Telescope.
- `S`: prompt with file completion beneath the tree root, recursively search the filesystem, then reveal the first match without opening it. Respect tree exclusion filters. The current implementation matches `/<input>$` as a Lua pattern, rather than fuzzy matching or literal substring search.
- `H`: toggle exclusion of names starting with `.`, including directories and their contents. Initially enabled: dotfiles are hidden.
- `I`: toggle exclusion of Git-ignored entries. Initially enabled: ignored files are hidden. Turning this off does not bypass the dotfile filter or other active filters.
- Git-clean filter: hide entries without Git status, retaining changed/untracked entries and their relevant directory paths. Initially off; the independent ignored-file filter still applies.
- `B`: retain files with listed Neovim buffers and directories containing such buffers. A buffer need not be visible in a window. Initially off.
- Bookmark filter: retain bookmarked nodes, ancestors required to reach them, and descendants of bookmarked directories. No bookmarks means an empty tree. Initially off.
- Custom filter toggle: enable/disable configured custom exclusion rules as a group. No rules are currently configured, so toggling has no visible effect until rules are added.
- Bookmark toggle: add/remove the cursor node or Visual selection from a marked set used for filtering and bulk operations. This is separate from copy/cut marks and does not open files. Bookmark persistence is disabled by default.
- Bulk bookmark actions: permanently delete, trash, or move the bookmarked set, rather than the cursor node. Bulk move prompts for a destination directory, prefilled from the cursor directory or a selected file's parent; the destination must be writable.

Sources: local `lua/plugins/nvim-tree.lua`, `lua/plugin-utils/nvim-tree.lua`, `lua/plugin-utils/telescope.lua`, and installed plugin sources under `~/.local/share/nvim/lazy/nvim-tree.lua/` and `nvim-tree-preview.lua/`. These are source-visible semantics; interactive behavior and neo-tree equivalence have not been tested.
