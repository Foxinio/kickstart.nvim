# Neo-tree bindings and behavior

Reference for comparing behaviors with nvim-tree. Based on the **installed upstream defaults**, commit `1a14083`, and their implementations. Local neo-tree options and tree-local mapping overrides are deliberately excluded. Your global neo-tree shortcuts are listed separately because upstream defines no global launch keybindings.

All tree bindings are Normal mode unless selection support is stated. Keys are case-sensitive. “Cursor node” means the entry under the tree cursor. Default enabled sources are **filesystem**, **buffers**, and **git_status**, in that order. Common mappings are inherited by each source, with the source-specific overrides described below.

This describes defaults, not the effective mappings of your configured editor. Your plugin specification currently enables neo-tree only when `vim.g.file_explorer == 'neo-tree'`.

## Global shortcuts from this config

Only this section incorporates local binding definitions and their helper behavior. `<leader>` is currently two backslashes. Upstream itself supplies the `:Neotree` command but no default global key sequence for these actions.

| Keys | Behavior |
|---|---|
| `<leader>tt` | Execute `:Neotree toggle`: close an open target tree or open/focus it when closed, using the default source and position resolution. |
| `<leader>tf` | Execute `:Neotree focus`: open/focus the target tree; never toggle it closed. |
| `<leader>tx` | Reveal the current buffer's readable file in the filesystem source, opening/focusing the tree and expanding ancestors to select it. Uses `reveal_force_cwd=true` so the root may change to make an outside file visible. An unnamed or unreadable/nonexistent file triggers an informational notification and no reveal. |
| `<leader>tr` | Request a refresh of the filesystem source through its manager. This refreshes filesystem state, not just syntax highlighting. |
| `<leader>t/` | Open a Telescope `find_files` dropdown rooted at the filesystem tree's current root, falling back to Neovim cwd if no tree path exists. No preview pane. Enter in Insert or Normal mode closes Telescope and reveals the chosen file in the focused filesystem tree, with root changes allowed; it does not open the file for editing. File inclusion follows Telescope's finder settings. |

## Selection: common defaults

Persistent selection tags, a Visual selection, and copy/cut marks are separate mechanisms. Commands supporting selection have a dedicated implementation for a set of nodes. In Normal mode, when persistent tags exist, that set also includes the cursor node. Commands without selection support operate only on the cursor node.

| Keys | Command | Behavior |
|---|---|---|
| Tab | `select` | Toggle the cursor node's persistent selection tag. In Visual mode, tag the whole selection unless all targeted nodes are already tagged, in which case untag them all. Does not preview or open files. |
| Ctrl-Shift-I | `invert_selection` | In Normal mode, invert tags on all visible nodes. In Visual mode, invert each targeted node's tag independently. |
| Ctrl-; | `clear_selection` | Remove all persistent selection tags; leave files and copy/cut marks alone. |

Terminal key encoding may prevent Ctrl-Shift-I or Ctrl-; from arriving distinctly; the table gives the upstream key notation, not a guarantee of terminal support.

## Opening and preview: common defaults

| Keys | Command | Behavior |
|---|---|---|
| Enter / double left-click | `open` | For a file, open for editing and focus the destination window. Ordinary opening uses the last editing window by default, rather than asking with a window picker; unsuitable terminal/Trouble/quickfix/edgy windows are avoided. For a directory, toggle expansion. |
| Space | `toggle_node` | Expand/collapse an expandable node in place, including directories or nested-file groups. A regular leaf file is not opened. |
| `S` | `open_split` | Open the file in a new horizontal split; for an expandable directory, toggle it instead. No picker by default. |
| `s` | `open_vsplit` | Open in a new vertical split; directory behavior as above. No picker by default. This is not opening with an external application. |
| `t` | `open_tabnew` | Open the file in a new tab; directory behavior as above. |
| `w` | `open_with_window_picker` | Ask the external `s1n7ax/nvim-window-picker` plugin for a destination window, then edit the file there. Directories toggle instead. Neo-tree does not bundle/configure the picker; if it is unavailable this command reports that requirement and does not open the file. |
| `P` | `toggle_preview` | Toggle preview mode. By default this shows a floating preview of the cursor file, keeps focus in the tree, and follows cursor movement. Image integrations are enabled for use if supported dependencies are available; this is not a custom goto-preview float. |
| `l` | `focus_preview` | Focus the active preview window. With no preview active, fall back to the original `l` key behavior. |
| Ctrl-F | `scroll_preview` | Scroll the preview downward by 10 lines without moving focus out of the tree. Does not open a file or create another float. |
| Ctrl-B | `scroll_preview` | Scroll the preview upward by 10 lines without moving focus out of the tree. |
| Esc | `cancel` | If preview is active, end it and close/revert its display. Otherwise, when neo-tree itself is floating, close floating tree windows. Does not close an ordinary sidebar just because Esc was pressed. |
| Ctrl-S | `quick_jump` | Temporarily replace node icons with jump labels. Type a label to jump to that node and immediately open its file or toggle its expansion. Other input exits jump mode. Default label priority: `jfkdlsahgnuvrbytmiceoxwpqz`. |

The tree stays open after ordinary file opening by default. Default preview is a float, so ordinary editing windows are not replaced by preview contents. There is no default Tab preview binding, Ctrl-T tab-open binding, or Ctrl-V/Ctrl-X split-open pair; the defaults are `P`, `t`, and `s`/`S` respectively. Filesystem Ctrl-X has a different action below.

## Tree structure, window, and source controls: common defaults

| Keys | Command | Behavior |
|---|---|---|
| `C` | `close_node` | Collapse the cursor node if expanded; otherwise close its parent and focus that parent. The root node is not collapsed. This changes expansion state, not the tree root. |
| `z` | `close_all_nodes` | Collapse nodes throughout the tree. Does not close file buffers or change root. |
| `R` | `refresh` | Refresh the active source and redraw its tree: rescan filesystem, reload buffer list, or refresh Git status according to source. |
| `e` | `toggle_auto_expand_width` | Toggle automatic sidebar-width expansion for long names. Initially off; default fixed sidebar width is 40 columns. Does not rename a basename. |
| `q` | `close_window` | Close the current neo-tree window, leaving editing windows/files open. |
| `?` | `show_help` | Open help for current mappings. Pressing a mapped key from help closes help and runs that action in the originating tree. Enter is handled as its own mapping; it does not execute whichever help row is under the cursor. |
| `<` / `>` | `prev_source` / `next_source` | Switch to the previous/next enabled source, wrapping between filesystem, buffers, and Git status. Keep the tree's current window position. These keys do not navigate sibling files. |

Recursive expansion commands exist, but **no default key** binds `expand_all_nodes`, `expand_all_subnodes`, or `close_all_subnodes`. Commented-out examples in upstream defaults are not active bindings.

## Filesystem operations: inherited common defaults

These actions generally affect disk even when invoked from another source that exposes filesystem paths. The buffers source overrides `d`, and the Git-status source overrides `A`; see below.

| Keys | Command | Behavior |
|---|---|---|
| `a` | `add` | Prompt for a new file/directory name. Insert inside the cursor directory, or beside a cursor file. A trailing `/` means directory; otherwise create a file. The default prompt does not prefill a parent path (`show_path='none'`). Supports nested paths and Bash-style brace expansion, such as `file.txt{,.bak}` for two files. |
| `A` | `add_directory` | Create a directory with a name prompt; trailing `/` is unnecessary. Same insertion location and brace expansion as `a`. Overridden in Git status. |
| `r` | `rename` | Prompt with the whole existing filename, including extension, and resolve the replacement relative to its existing parent. Renames the cursor node, rather than a selection set. Refuses an existing conflicting destination and updates affected buffer names after success. |
| `y` | `copy_to_clipboard` | Toggle a copy mark on the cursor node, or mark/unmark a selection set. This queues filesystem copying; it does not copy filename text to the system clipboard and does not copy files on disk yet. |
| `x` | `cut_to_clipboard` | Toggle a cut mark on the cursor node, or mark/unmark a selection set. Files stay in place until pasted. |
| `p` | `paste_from_clipboard` | Copy/move every marked item into the cursor directory, or a cursor file's parent. Each item retains its own copy/cut action. Directory copying is recursive. Clipboard marks are consumed/cleared when pasting; destination conflicts are handled by prompts rather than silently overwritten. |
| Ctrl-R | `clear_clipboard` | Clear neo-tree's queued copy/cut marks, without changing files on disk. Does not prompt for a rename or clear persistent selection tags. |
| `c` | `copy` | Immediately initiate copying the cursor node with a text prompt for its destination, rather than just adding a copy mark. Directory copies include contents. Default path display is `none`; relative destinations resolve from the selected insertion folder. |
| `m` | `move` | Initiate moving the cursor node with a destination text prompt. This is distinct from marking it with `x` and later pasting. |
| `d` | `delete` | Confirm, then permanently delete cursor/selected nodes from disk, recursively for directories. Not a trash operation. In the buffers source this key closes buffers instead. |
| `T` | `trash` | Confirm, then move cursor/selected nodes to system trash. On Linux defaults try `gio trash`, then neo-tree's native FreeDesktop implementation. Undo/restore availability depends on the platform/backend. |
| `u` | `undo` | Pop and run the latest action on neo-tree's undo stack. Supports undoable trash and selection-tag changes in this installed version. It is not a general filesystem undo: do not expect it to reverse permanent deletion, every rename, or every move/copy. |
| `U` | `restore_from_trash` | Restore cursor/selected entries when browsing supported trash-bin locations. This is not an arbitrary-file history picker or permanent-deletion recovery. |

Copy/cut, delete, trash, and restore have selection variants. Rename, direct copy, and direct move use the cursor node. Clipboard synchronization defaults to `none`, so it is not automatically shared across all trees/Neovim processes or with the system text clipboard.

## Filesystem source: additional defaults

| Keys | Command | Behavior |
|---|---|---|
| Backspace | `navigate_up` | Change the tree root to its parent, preserving/revealing context where possible and clearing an active search. This is **not** close-parent navigation. |
| `.` | `set_root` | Change root to the cursor directory, or the nearest containing directory for a cursor file. Clear an active search. |
| `H` | `toggle_hidden` | Toggle visibility of filtered items as a group. Initially dotfiles, Git-ignored paths, `.neotreeignore`/`.ignore` matches, Windows hidden entries, `.DS_Store`, and `thumbs.db` are hidden. Showing them renders them with filtered styling; this is not an independent dotfile-only toggle. Explicit `never_show` rules would remain hidden, but defaults define none. |
| `/` | `fuzzy_finder` | Open a recursive filesystem search input and update results while typing; arrow/Ctrl-N/Ctrl-P navigation moves the tree cursor while input retains focus. Enter opens the chosen file (or navigates to the chosen directory) and clears the filter. Ordinary closing also clears it. Matching normally searches the tail of the path for the term; this command name does not mean fzy-ranked matching. |
| `D` | `fuzzy_finder_directory` | Like `/`, but only return directories. Enter clears the search and focuses the selected directory. This key is not trash. |
| `#` | `fuzzy_sorter` | Recursively find candidates and rank/filter them with the fzy algorithm. Space-separated keywords narrow the results with AND semantics. Uses the same popup navigation/submission model as `/`. |
| `f` | `filter_on_submit` | Prompt for a recursive filesystem filter but wait until Enter before searching. Keep the resulting filtered tree after submission; useful for a persistent narrowed view. It is not an incremental filter of only already loaded nodes. |
| Ctrl-X | `clear_filter` | Remove the current search/filter and restore the ordinary tree view. Does not open a horizontal split. |
| `[g` / `]g` | `prev_git_modified` / `next_git_modified` | Reveal/focus the previous/next existing file with relevant Git status beneath the current tree root, expanding/navigating as necessary. Wrap at either end. Ignore directory entries and ignored/untracked-only statuses excluded by the implementation. Navigate files, not diff hunks, without opening them. |
| `i` | `show_file_details` | Popup with filesystem metadata, including size and timestamps. Default timestamp format is `%Y-%m-%d %I:%M %p`. |
| `b` | `rename_basename` | Rename the cursor filename without changing its final extension. Example: `report.tar.gz` prompts with `report.tar`; `archive` becomes `archive.gz`. |
| `o` | `show_help` (order menu) | Show only ordering choices prefixed by `o`. This key opens a menu, not the file. |
| `oc` | `order_by_created` | Sort by creation time. |
| `od` | `order_by_diagnostics` | Sort by diagnostic severity. |
| `og` | `order_by_git_status` | Sort by Git status. |
| `om` | `order_by_modified` | Sort by last-modified time. |
| `on` | `order_by_name` | Restore name ordering, the default. Default comparison is case-sensitive. |
| `os` | `order_by_size` | Sort by filesystem size. |
| `ot` | `order_by_type` | Sort by filename extension, falling back to node type. |

Repeating an ordering command for the active sort field reverses its direction; choosing a different field starts that field's default direction. Thus `on` is not an unconditional reset to ascending name order. Timestamp/size/type sort fields use filesystem metadata/extension; diagnostic ordering uses severity rather than diagnostic count.

Default cwd binding is two-way. Re-rooting a left/right sidebar changes **tab-local cwd**, while a tree in `position='current'` changes **window-local cwd**. Neither uses global cwd by default. The filesystem source does not automatically follow the active file; diagnostic and Git indicators are enabled. Empty-directory grouping is off.

Recursive search uses an available external finder, such as `fd` or `find`, rather than searching only expanded entries. Default `search_limit` is 50. Finder availability and hidden/ignore settings affect returned candidates. Full-path-word searching is disabled by default.

## Search-popup defaults

The following are the explicitly configured fuzzy-finder popup mappings, separate from tree mappings. The first group applies in Insert mode; the defaults also specify matching Normal-mode controls listed below.

| Keys | Mode | Behavior |
|---|---|---|
| Down / Ctrl-N | Insert | Move the result cursor down without leaving the input. |
| Up / Ctrl-P | Insert | Move the result cursor up without leaving the input. |
| Esc | Insert | Close the search input; normally clear a fuzzy-finder filter. |
| Shift-Enter | Insert / Normal | Close input but keep the filter/results. |
| Ctrl-Enter | Insert / Normal | Close input and clear the filter. |
| Ctrl-W | Insert | Send Ctrl-Shift-W as a raw editing key, retaining word-deletion behavior instead of window commands. |
| `j` / `k` | Normal | Move the result cursor down/up. |
| Esc | Normal | Close the input. |
| Enter | Input submission | Submit according to the active search action: open/reveal the chosen result in finder mode, or apply and keep a submitted filter for `f`. |

## Buffers source: overrides and additions

This source lists loaded buffers by default, rather than every file on disk. It follows the active buffer automatically and groups empty directory chains. Common mappings still apply unless overridden here.

| Keys | Command | Behavior |
|---|---|---|
| Backspace | `navigate_up` | Move the buffer tree's root up one directory; not close-parent navigation. |
| `.` | `set_root` | Root the buffer tree at the cursor directory or a cursor file's containing directory. |
| `d` / `bd` | `buffer_delete` | Delete the cursor node's buffer with `force=false`; refuse to force away unsaved changes. This removes a buffer, **not its file on disk**. |
| `i` | `show_file_details` | Show filesystem metadata for the cursor node. |
| `b` | `rename_basename` | Rename the underlying filesystem node while preserving its final extension; not merely change a displayed label. |
| `o`, `oc`, `od`, `om`, `on`, `os`, `ot` | Ordering menu/commands | Same ordering behavior as filesystem, excluding `og` (no default Git-status ordering binding here). |

Filesystem-only `/`, `D`, `#`, `f`, Ctrl-X, `H`, `[g`, `]g`, and `og` are not inherited from the filesystem source. `A` keeps the common create-directory action here.

## Git-status source: overrides and additions

This source displays Git-status paths. Common bindings still apply unless overridden here. Git actions below use the cursor path, not the persistent multi-selection set. Whole-repository actions are not limited to the displayed cursor subtree.

| Keys | Command | Behavior |
|---|---|---|
| `A` | `git_add_all` | Run `git add -A`: stage all changes, including deletions. Overrides create-directory. |
| `ga` | `git_add_file` | Stage the cursor path with `git add -- <path>`; a directory can include its descendants. |
| `gu` | `git_unstage_file` | Unstage the cursor path with `git reset -- <path>`; leave working-tree contents intact. |
| `gt` | `git_toggle_file_stage` | Stage a path with worktree changes; otherwise unstage its staged changes. This is based on Git status, not a tree selection toggle. |
| `gU` | `git_undo_last_commit` | Confirm, then run `git reset --soft HEAD~1`: remove the last commit while keeping its changes staged. |
| `gr` | `git_revert_file` | Confirm, then run `git checkout HEAD -- <path>`. Discard working-tree **and staged** changes for that path by restoring HEAD; this is not a new revert commit. |
| `gc` | `git_commit` | Prompt for a commit message and run `git commit -m <message>`, committing what is already staged. Display command output; does not automatically stage everything. |
| `gp` | `git_push` | Confirm, run `git push`, then show output. |
| `gl` | `git_pull` | Confirm, run `git pull`, then show output. |
| `gg` | `git_commit_and_push` | Prompt for a message, commit staged changes, and push after a successful commit. There is no separate push confirmation in this combined action. |
| `i` | `show_file_details` | Show filesystem metadata for the cursor node. |
| `b` | `rename_basename` | Rename the underlying filesystem node while retaining its final extension. |
| `o`, `oc`, `od`, `om`, `on`, `os`, `ot` | Ordering menu/commands | Same as buffers source; no `og` binding. |

## Optional document-symbol source defaults

`document_symbols` has upstream defaults but is **not enabled in the default sources list**. If enabled, it inherits common mappings with these overrides:

| Keys | Command | Behavior |
|---|---|---|
| Enter / `o` | `jump_to_symbol` | Jump to the selected LSP document symbol's location. |
| `/` | `filter` | Filter document symbols, rather than recursively search filesystem paths. |
| `f` | `filter_on_submit` | Apply symbol filtering after submission. |
| `A`, `d`, `y`, `x`, `p`, `c`, `m`, `a`, `T`, Ctrl-R, `u`, `U` | `noop` | Explicitly disabled; these keys do not perform the common filesystem/clipboard/trash actions in this source. |

The upstream `example` source is demonstration code, not an enabled user source. Its example mappings are Enter to toggle a node, Ctrl-E to run `example_command`, and `d` to show debug information; they do not apply to the sources above.

## Ordinary input and result popups

Default input uses a popup. Enter submits; Esc cancels in Insert or Normal mode; Normal-mode `q` also cancels. Insert-mode Ctrl-W is mapped to Ctrl-Shift-W. Confirmation popups require `y` or `Y` followed by Enter; other input or cancellation declines. Alert/output popups close with Esc or Enter. These controls are separate from tree and fuzzy-finder keys.

## Comparison boundaries

No default key is assigned for copying filename/relative-path/absolute-path **text**, opening with a system application, independently toggling dotfiles versus Git-ignored files, or navigating previous/next diagnostic nodes. This states binding availability, not whether a custom command or configuration could provide an equivalent. Default persistent selection tags supply bulk-operation targeting; they should not be assumed identical to nvim-tree bookmarks.

Sources: installed `~/.local/share/nvim/lazy/neo-tree.nvim/lua/neo-tree/defaults.lua`, `doc/neo-tree.txt`, source-specific `commands.lua`, common commands/preview, filesystem filter/actions, and UI input modules. Global-shortcut sources: `lua/plugins/neo-tree.lua`, `lua/plugin-utils/neo-tree.lua`, `lua/plugin-utils/telescope.lua`, and leader definitions in `init.lua`.

Source inspection only; interactive behavior and external picker/image/Git/trash integrations were not exercised. This records the installed revision rather than claiming to describe every upstream release.
