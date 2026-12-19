# macOS

## Apps

`mise bootstrap packages apply` installs these apps from the `[bootstrap.packages]` declarations in `config/dot_config/mise/config.macos.toml`.

| Name               | Description                       |
| ------------------ | --------------------------------- |
| Alt-Tab            | Windows-style window switcher     |
| azooKey            | Japanese input method             |
| balenaEtcher       | USB flash tool                    |
| BetterDisplay      | Display management                |
| BetterTouchTool    | Input device customization        |
| ChatGPT            | OpenAI desktop client             |
| Claude             | Anthropic desktop client          |
| Clipy              | Clipboard manager                 |
| CodexBar           | Menu bar usage monitor for agents |
| Discord            | Chat                              |
| draw.io            | Diagram editor                    |
| Ghostty            | Terminal emulator                 |
| Hammerspoon        | macOS automation                  |
| Homerow            | Keyboard-driven mouse replacement |
| Inkscape           | Vector graphics editor            |
| iTerm2             | Terminal emulator                 |
| Karabiner-Elements | Keyboard customization            |
| KeyCastr           | Keystroke visualizer              |
| MacTeX (no GUI)    | LaTeX distribution                |
| Notion             | Notes and knowledge base          |
| Obsidian           | Markdown knowledge base           |
| Ollama             | Local LLM runtime                 |
| OrbStack           | Docker containers and Linux VMs   |
| Raycast            | Launcher                          |
| Rift               | Tiling window manager             |
| Visual Studio Code | Code editor                       |
| WezTerm            | Terminal emulator                 |
| XQuartz            | X11 for macOS                     |

## App Settings

GUI app settings are managed as linked or copied config files when the app reads one, and as mise defaults otherwise. Nothing is kept as a `defaults` plist dump.

1. **Config files**: the app reads a text file from the repo. `mise dot apply` links them (declared in `[dotfiles]` of `config/dot_config/mise/conf.d/dotfiles.toml`; `install.sh` runs it).
   - **iTerm2 profiles**: `config/mac/iterm2/DynamicProfiles/dotfiles.json` is a [Dynamic Profile](https://iterm2.com/documentation-dynamic-profiles.html), linked into `~/Library/Application Support/iTerm2/DynamicProfiles/`. iTerm2 reloads it when the file changes. Changes made in the Settings UI are not written back: use _Other Actions > Save Profile as JSON_ and copy the keys into the file.
   - **Karabiner-Elements**: `config/mac/karabiner/` is linked to `~/.config/karabiner`, so UI changes land in the repo directly.
2. **mise defaults**: preferences declared in `[bootstrap.settings.macos.defaults]` of `config/dot_config/mise/conf.d/macos-defaults.macos.toml`. It covers AltTab, BetterDisplay, Clipy and Homerow, plus the iTerm2 global settings and the settings of the Rex app. `install.sh` applies them with `mise bootstrap macos defaults apply`; apps read them on their next launch.
   - Only settings are declared. Keys that record app state (update checks, window frames, launch counts, `NoSync*` in iTerm2) and per-device values (BetterDisplay's `key@Display:N`) are left out, so BetterDisplay declares only its menu layout (`menuLevel*`).
   - Values stored as binary data cannot be declared (Clipy's shortcuts, which are not used). Clipy snippets live in a Realm DB and are not covered.
   - Rex's dark theme is the Ghostty theme `config/dot_config/ghostty/themes/mjun`, so both terminals share one palette. Rex stores imported themes as binary data, so import it once per Mac while Rex is running: `rex -C <client label> do client.theme.import path=$HOME/.config/ghostty/themes/mjun` (`rex client ls` shows the label). Import it again after changing the colors.
   - `./update.sh` reports settings that drifted from the declarations (`script/tools/mac_defaults.py`): `[differs]` for declared values changed in the UI, `[undeclared]` for keys set in the UI but not declared. Update the TOML by hand.
3. **Mozkey**: `config/mac/mozkey/config1.db` is a binary settings snapshot, including the custom keymap and live conversion preferences. `install.sh` runs `zsh script/setup/setup_mozkey.sh` to copy it into `~/Library/Application Support/Mozc/config1.db`. A symlink would be replaced when Mozkey saves settings. Input history, learning data, and user dictionaries are not tracked.
   - After changing preferences, click **Apply**, then run `./update.sh` to copy the saved settings back into the repo.
   - To restore the repo's settings, quit Mozkey and its Preferences window, run `zsh script/setup/setup_mozkey.sh`, then start Mozkey again. Unsaved local settings are overwritten. `mise dot apply` does not restore this file.

## System Settings

macOS's own preferences that were changed from the defaults (Dock, Finder, keyboard, trackpad, hot corners, menu bar clock, screenshots, Stage Manager, ...) are declared in `config/dot_config/mise/conf.d/macos-defaults.macos.toml`, with the named sections (`[bootstrap.settings.macos.dock]`, `finder`, `keyboard`, `trackpad`) where they fit and `[bootstrap.settings.macos.defaults]` otherwise. `install.sh` applies them together with the app settings.

- Things that change as the machine is used are not declared: the apps pinned in the Dock, the login items, recent items, and other state that macOS records. Language and region, input sources, and text replacements are left to the macOS setup assistant and iCloud.
- Values that System Settings stores as reals (`KeyRepeat`, `InitialKeyRepeat`, Dock `tilesize`, `largesize`) are declared as raw defaults with float values; the named sections write integers, which would never match.
- mise does not restart Dock, Finder, or the menu bar. Changes show after they relaunch or on the next login.
- `./update.sh` reports only `[differs]` for these domains (`NSGlobalDomain` and `com.apple.*`); they hold too much state for `[undeclared]` to be useful. A declared value changed in System Settings must be copied into the TOML, or the next `install.sh` reverts it.
- To find the keys of a setting you are about to change, take a snapshot of every defaults domain first, change the setting, then list what changed as TOML tables to paste into `conf.d/macos-defaults.macos.toml`:

  ```sh
  python3 script/tools/mac_defaults.py snapshot   # saved to ~/.cache/dotfiles/mac_defaults_snapshot.plist
  # change the setting in System Settings or the app
  python3 script/tools/mac_defaults.py changes
  ```

  `changes` skips date values and app-state keys, and marks values that cannot be declared (binary data, dates inside a value) and removed keys as comments. Keys that macOS or apps changed in the background between the two commands show up too, so keep only the ones that belong to the setting.

## Window Manager

See [doc/window_manager.md](window_manager.md) for Rift's configuration and keyboard shortcuts.

## Hammerspoon

See [doc/hammerspoon.md](hammerspoon.md) for Hammerspoon configuration and URL schemes.

- Workspace HUD for Rift via URL scheme (`hammerspoon://workspace-hud?ws=<num>`)
- Return to the WezTerm window and pane from a coding agent notification (`hammerspoon://wezterm-capture` / `wezterm-focus`)

## Raycast

Custom Raycast scripts are available in `config/mac/raycast/`.

### Script Commands Setup

Add the script directory in Raycast:

1. Open Raycast Settings.
2. Open `Script Commands`.
3. Click `Add Script Directory`.
4. Select `~/.dotfiles/config/mac/raycast`.

Raycast indexes scripts in the directory as commands. Metadata changes in script headers are picked up automatically.

See [Raycast Script Commands](https://manual.raycast.com/script-commands) for the official setup flow and metadata reference.

### Available Scripts

| Script           | Description                             |
| ---------------- | --------------------------------------- |
| `new_chrome.sh`  | Open new Chrome window in current space |
| `new_safari.sh`  | Open new Safari window in current space |
| `new_wezterm.sh` | Open new WezTerm window                 |

## launchd

User-level launchd agents are declared as user services (`[bootstrap.services]`) in `config/dot_config/mise/config.toml` (and `config.macos.toml` for macOS-only ones) and managed by mise. On macOS, mise generates the plist files under `~/Library/LaunchAgents/` and loads them with `launchctl`; on Linux, the same declarations become systemd user services.

### Installation

```sh
mise bootstrap services apply --yes
```

`install.sh` runs this command automatically after installing Headroom.

### Managed Agents

| Label                              | Purpose                                              |
| ---------------------------------- | ---------------------------------------------------- |
| `dev.mise.headroom-proxy`          | Run `headroom proxy` on `127.0.0.1:8787` at login    |
| `dev.mise.cli-proxy-api`           | Run CLIProxyAPI on `127.0.0.1:8317` at login         |
| `dev.mise.codex-app-server-daemon` | Start the Codex app-server daemon at login           |
| `dev.mise.codex-question-proxy`    | Keep synchronous Codex questions open until answered |
| `dev.mise.rift`                    | Run the Rift window manager at login (macOS only)    |

The generated plists are `~/Library/LaunchAgents/<label>.plist`.

### CLIProxyAPI configuration

The template is tracked at `config/dot_config/cli-proxy-api/config.yaml`. `mise dot apply` merges its keys into `~/.config/cli-proxy-api/config.yaml` (declared with `merge = true` in `config/dot_config/mise/conf.d/dotfiles.toml`). The file is not symlinked because the app writes to it: on startup CLIProxyAPI saves a per-machine `server.server-id`, and the management API rewrites the config in place. Keys that only the local file has are left alone, so they never reach the repo.

Keep secrets out of the template: credentials live in `auth-dir` (`~/.cli-proxy-api/`, outside the repo). Every apply resets the keys in the template to the template's values. The template sets `api-keys: []`, so client keys added to the local file are cleared by the next `mise dot apply`; remove `api-keys` from the template first if a machine needs them. A local `remote-management.secret-key` survives, because tables are merged key by key.

The full option reference is `~/.local/share/mise/installs/github-router-for-me-cli-proxy-api/latest/config.example.yaml`.

The agent resolves the config via its `working_directory`, but interactive logins run from your shell's cwd, so pass `-config` explicitly:

```sh
cli-proxy-api -config ~/.config/cli-proxy-api/config.yaml -codex-login
launchctl kickstart -k gui/$(id -u)/dev.mise.cli-proxy-api # reload the agent after logging in
```

Note: the config file must exist before `mise bootstrap services apply`; without a config the binary exits immediately and `KeepAlive` respawns it in a loop. `install.sh` runs the steps in that order.

### Manual Operations

```sh
# Status
mise bootstrap services status
launchctl print gui/$(id -u)/dev.mise.headroom-proxy

# Apply changes
mise bootstrap services apply --yes

# Stop / Start
launchctl bootout gui/$(id -u)/dev.mise.headroom-proxy
mise bootstrap services apply --yes
```

### Viewing Logs

stdout/stderr are routed to the macOS unified logging system (no log files are written, so disk usage stays bounded).

```sh
# Tail logs live
log stream --predicate 'process == "headroom"' --info

# Show the last hour
log show --predicate 'process == "headroom"' --info --last 1h

# CLIProxyAPI
log show --predicate 'process == "cli-proxy-api"' --info --last 1h

# Include debug-level entries
log stream --predicate 'process == "headroom"' --debug --info
```

If a process exits immediately and `process == "headroom"` returns nothing, search by launchd label instead:

```sh
log show --predicate 'subsystem == "com.apple.xpc.launchd" AND eventMessage CONTAINS "dev.mise.headroom-proxy"' --last 1h
```

## Codex Remote Control

Codex is installed by mise through the Aqua backend on macOS and Linux. The Remote Control server runs as the Codex-managed daemon (`codex app-server daemon`), and mise stays the only version authority:

```text
mise/Aqua Codex package
  -> codex app-server daemon update --from-cli   (copy and pin)
  -> ~/.codex/packages/app-server-daemon/current
  -> Codex Remote Control daemon
```

`script/setup/setup_codex_daemon.sh` drives the lifecycle:

| Subcommand | Called from                       | Action                                                                                                  |
| ---------- | --------------------------------- | ------------------------------------------------------------------------------------------------------- |
| `pin`      | Codex postinstall, `install.sh`   | Enable Remote Control, start the daemon, and pin the mise-installed package (restarts a running daemon) |
| `run`      | `codex-app-server-daemon` service | Start the daemon at login, then idle so the service manager does not reap it                            |
| `restart`  | Manual                            | Reload the daemon environment while keeping the pinned Codex version                                    |

The daemon is a pidfile-backed detached process and does not survive a reboot, so the `codex-app-server-daemon` mise user service (LaunchAgent on macOS, systemd user service on Linux) starts it at login. Pinning disables the daemon's own updater; `mise upgrade` runs the postinstall, which pins the new version and restarts the daemon. Run it when no active Codex turn should be interrupted.

Do not run `codex app-server daemon update` without `--from-cli`, `codex app-server daemon bootstrap`, or `codex remote-control start`; they return the daemon to Codex's own update channel and create a second version authority.

```sh
codex app-server daemon version   # status and versions as JSON
~/.dotfiles/script/setup/setup_codex_daemon.sh restart
```

Use the script for manual restarts. It runs the Codex executable selected by mise directly so that hooks and shells resolve tools through mise shims. Starting the daemon through the Codex shim puts version-specific tool directories ahead of the shims in its inherited `PATH`.

Start a new Remote Control session with `codex --remote unix://`. Add `resume` or `fork` to the command to resume or fork a stored session.

### Codex question proxy

The normal zsh `codex` command connects through a local Unix socket when the `codex-question-proxy` service is running. The proxy forwards each connection to the shared daemon and sets `params.isBlocking` to `true` on synchronous `item/tool/requestUserInput` requests. This keeps the question open until you answer or cancel it. The existing hook handles asynchronous questions separately.

`install.sh` builds the Go implementation and mise starts it at login. To install just the proxy, run these commands from the repository and open a new shell.

```sh
script/setup/setup_codex.sh go   # use python to select the Python implementation
mise bootstrap services apply --yes codex-question-proxy
```

After switching implementations, restart the proxy when no sessions are using it. On macOS run `launchctl kickstart -k gui/$(id -u)/dev.mise.codex-question-proxy`. On Linux run `systemctl --user restart dev.mise.codex-question-proxy.service`. Updating Codex alone does not require rebuilding the proxy.

Explicit `--remote`, `--no-daemon`, noninteractive commands, and separate Codex homes such as bare and pstack bypass the proxy. Use `codex --remote unix://` to connect directly to the shared daemon.
