# Rift

[Rift](https://github.com/acsandmann/rift) manages windows on macOS.

## Overview

| Item           | Value                                                                       |
| -------------- | --------------------------------------------------------------------------- |
| Config         | `config/dot_config/rift/config.toml` → `~/.config/rift`                     |
| Install        | `brew:acsandmann/tap/rift` in `[bootstrap.packages]` of `config.macos.toml` |
| Start at login | The `rift` user service runs `script/services/rift.sh`                      |
| Config reload  | `hot_reload = true`                                                         |

`mise dot apply` links the config directory using the `[dotfiles]` entry in `config/dot_config/mise/conf.d/dotfiles.toml`.

## Window Management

### Workspaces

Rift uses nine workspaces, named 1-9.

- Workspaces 1-5 are on the main (left) display.
- Workspaces 6-9 are on the secondary (right) display. With a single display, they fall back to that display.

Rift numbers workspaces from 0 internally, so its config refers to workspace 1 as `0` and workspace 9 as `8`.

### Floating Apps

The following apps open in floating mode by default:

| App                | Bundle ID                   |
| ------------------ | --------------------------- |
| Finder             | com.apple.finder            |
| LINE               | jp.naver.line.mac           |
| Mattermost         | Mattermost.Desktop          |
| System Preferences | com.apple.systempreferences |

Ghostty (`com.mitchellh.ghostty`) is set to tiling explicitly.

### Gaps

All inner and outer gaps are 0.

### Hammerspoon Workspace HUD

When the focused workspace changes, Rift opens `hammerspoon://workspace-hud?ws=<num>` through its `rift-cli subscribe` command. Hammerspoon shows the workspace number in a HUD. See [doc/hammerspoon.md](hammerspoon.md).

## Keyboard Shortcuts

### Main Mode

| Key                                 | Action                                               |
| ----------------------------------- | ---------------------------------------------------- |
| `Alt + Ctrl + H` / `Alt + Ctrl + ←` | Focus window to the left                             |
| `Alt + Ctrl + J` / `Alt + Ctrl + ↓` | Focus window below                                   |
| `Alt + Ctrl + K` / `Alt + Ctrl + ↑` | Focus window above                                   |
| `Alt + Ctrl + L` / `Alt + Ctrl + →` | Focus window to the right                            |
| `Alt + Shift + H/J/K/L`             | Move window left / down / up / right                 |
| `Alt + /`                           | Toggle the split orientation                         |
| `Alt + ,`                           | Toggle stacking                                      |
| `Alt + -`                           | Shrink the window (smart resize)                     |
| `Alt + =`                           | Grow the window (smart resize)                       |
| `Alt + 1-9`                         | Switch to workspace 1-9                              |
| `Alt + Shift + 1-9`                 | Move window to workspace 1-9 and follow              |
| `Alt + Shift + Tab`                 | Move window to the next display and focus it         |
| `Alt + Ctrl + Shift + ←/↓/↑/→`      | Focus the display in that direction, even if empty   |
| `Alt + Z`                           | Turn management of the current macOS Space on or off |
| `Alt + Shift + ;`                   | Enter service mode                                   |

In Rift, `Alt + Shift + Tab` runs `config/dot_config/rift/move-next-display.sh`, which picks the next display by its position with `next-display.jq`.

### Service Mode

Enter service mode with `Alt + Shift + ;`. Every command returns to main mode after it runs.

| Key                     | Action                                                   |
| ----------------------- | -------------------------------------------------------- |
| `Esc`                   | Reload config and exit                                   |
| `R`                     | Unjoin the selected windows and balance their sizes      |
| `F`                     | Toggle floating/tiling                                   |
| `Alt + Shift + H/J/K/L` | Join with the window to the left / below / above / right |

## Rift Settings

| Setting                                              | Value                                                                     |
| ---------------------------------------------------- | ------------------------------------------------------------------------- |
| Layout mode                                          | `traditional` (new windows go next to the selection, nodes are equalized) |
| Virtual workspaces                                   | Enabled, `global` mode, 9 workspaces                                      |
| Animation                                            | On, 0.15 s at 100 fps                                                     |
| Focus follows mouse                                  | No                                                                        |
| Mouse follows focus                                  | No                                                                        |
| Menu bar                                             | Shows the workspace index, hides empty workspaces                         |
| Mission Control, stack line, gestures, drag and drop | Disabled                                                                  |

Notes:

- Keep `animation_fps` above 0. Rift computes `1.0 / animation_fps` at startup even when `animate = false`, and crashes when it is 0.
- Homebrew re-signs Rift (ad hoc) on every install, so after Rift is upgraded you have to grant it Accessibility permission again.
- The user service writes Rift's output to `/tmp/rift_<user>.out.log` and `/tmp/rift_<user>.err.log`. It restarts Rift only when it fails, so quitting Rift from its menu leaves it stopped.
