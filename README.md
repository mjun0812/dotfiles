<p align="center">
  <img src="doc/banner-path.svg" alt="dotfiles" width="720">
</p>

<p align="center">My Linux / macOS dotfiles.</p>

<p align="center">
  <!-- CI / Repository -->
  <img alt="badge" src="https://shieldcn.dev/github/commits/mjun0812/dotfiles.svg?variant=secondary&size=xs">
  <img alt="badge" src="https://shieldcn.dev/github/last-commit/mjun0812/dotfiles.svg?variant=secondary&size=xs">
  <img alt="badge" src="https://shieldcn.dev/github/ci/mjun0812/dotfiles.svg?workflow=ci-ubuntu.yml&branch=main&variant=secondary&size=xs&label=CI+Ubuntu">
  <img alt="badge" src="https://shieldcn.dev/github/ci/mjun0812/dotfiles.svg?workflow=ci-rocky.yml&branch=main&variant=secondary&size=xs&label=CI+Rocky+Linux">
  <img alt="badge" src="https://shieldcn.dev/github/ci/mjun0812/dotfiles.svg?workflow=ci-macos.yml&branch=main&variant=secondary&size=xs&label=CI+macOS">
  <br>
  <!-- OS -->
  <img src="https://shieldcn.dev/badge/macOS-000000.svg?size=xs&logo=apple&logoColor=white" alt="macOS">
  <img src="https://shieldcn.dev/badge/Linux-E95420.svg?size=xs&logo=linux&logoColor=white&valueColor=white" alt="Linux">
  <br>
  <!-- Shell -->
  <img src="https://shieldcn.dev/badge/Zsh-F15A24.svg?size=xs&logo=zsh&logoColor=white" alt="Zsh">
  <img src="https://shieldcn.dev/badge/Powerlevel10k-38BDF8.svg?size=xs&logo=zsh&logoColor=white&valueColor=white" alt="Powerlevel10k">
  <img src="https://shieldcn.dev/badge/sheldon-20609F.svg?size=xs&logo=ri:RiPlugFill&logoColor=white" alt="sheldon">
  <img src="https://shieldcn.dev/badge/tmux-1BB91F.svg?size=xs&logo=tmux&logoColor=white" alt="tmux">
  <img src="https://shieldcn.dev/badge/herdr-17171A.svg?size=xs&logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCI%2BPHBhdGggZD0ibSAxMC4zLDEuMSBjLTAuOCwwLjItMS44LDAuOC0yLjEsMS4zIGMtMC4xLDAuMi0wLjIsMC4yLTAuMSwwLjQgYyAwLjEsMC4yIDAuOSwxIDEuMiwxLjEgYyAwLjIsMC4xIDAuMiwwLjEgMC42LC0wLjEgYyAxLC0wLjUgMi4xLC0wLjQgMi44LDAuMyBjIDAuOSwwLjggMC45LDIuMiAwLDMgYy0wLjYsMC42LTEuNiwwLjYtMi4zLC0wIGwtMC4zLC0wLjIgbC0wLjEsMC4yIGMtMC4xLDAuMi0wLjEsMC43IDAsMSBjIDAuNCwwLjggMS42LDEuMyAyLjcsMSBjIDIuMSwtMC41IDMuMywtMi45IDIuNSwtNS4xIGMtMC4yLC0wLjYtMC41LC0xLTEsLTEuNiBjLTAuNCwtMC40LTAuNiwtMC41LTEuMSwtMC44IGMtMC4zLC0wLjItMC43LC0wLjMtMSwtMC40IGMtMC42LC0wLjEtMS40LC0wLjEtMS45LDAgeiBtLTMuNiwwLjEgYy0wLjcsMC4yLTEuMywwLjYtMS42LDEuMiBjLTAuMSwwLjItMC4yLDAuMy0wLjIsMC4zIGMgMCwwIDAuMSwtMCAwLjMsLTAuMSBjIDAuNCwtMC4yIDEuMywtMC40IDEuNywtMC40IGMgMC40LC0wIDAuNCwtMCAwLjgsLTAuNSBjIDAuMiwtMC4yIDAuNCwtMC41IDAuNCwtMC41IGMtMCwtMC0wLjEsLTAtMC4yLC0wLjEgYy0wLjMsLTAuMS0wLjgsLTAuMS0xLjIsMCB6IG0gMC4yLDEuOCBjLTAuOSwwLjEtMi4zLDAuNy0zLjMsMS40IGMtMS44LDEuMi0zLjQsMy41LTMuNiw0LjkgYy0wLjEsMC43IDAuMiwxLjUgMC43LDEuOSBjIDAuNiwwLjQgMSwwLjYgMi41LDAuNyBjIDAuNiwwIDEuMywwLjEgMS41LDAuMiBjIDAuNywwLjIgMS40LDAuNyAxLjYsMS4yIGMgMC4xLDAuMSAwLjEsMC41IDAuMiwwLjcgYyAwLjEsMSAwLjQsMS42IDEsMi4yIGMgMC4yLDAuMiAwLjQsMC40IDAuNCwwLjQgYyAwLDAtMC4xLDAuMi0wLjEsMC4zIGMtMC4yLDAuNC0wLjIsMS41LTAuMSwyLjEgYyAwLjIsMSAwLjksMS45IDEuOCwyLjMgYyAwLjMsMC4xIDAuNiwwLjMgMC43LDAuMyBjIDAuMSwwIDAuMywwLjEgMC4zLDAuMSBjIDAsMCAwLjEsMC4zIDAuMSwwLjYgYyAwLDAuMyAwLjEsMC41IDAuMSwwLjYgYyAwLDAgMi40LDAuMSA2LjcsMC4xIGwgNi42LDAgbCAwLC05LjMgbCAwLC05LjMgbC0wLjMsMC4xIGMtMC41LDAuMi0wLjgsMC40LTEuNCwwLjkgbC0wLjUsMC41IGwtMC4zLC0wLjMgYy0wLjcsLTAuNi0xLjQsLTAuOS0yLjMsLTAuOSBjLTAuNywtMC0xLjIsMC4xLTEuOCwwLjMgbC0wLjQsMC4yIGwtMC4yLC0wLjIgYy0wLjIsLTAuMy0wLjcsLTAuOC0wLjcsLTAuOCBjLTAsMCAwLDAuMiAwLDAuNCBjIDAuMSwwLjUgMCwxLjYtMC4xLDIuMSBjLTAuNiwxLjktMi4yLDMuMi00LDMuMiBjLTAuOSwwLTEuNiwtMC4yLTIuMiwtMC44IGMtMC4yLC0wLjItMC40LC0wLjQtMC41LC0wLjcgYy0wLjUsLTEtMCwtMi40IDAuNywtMi40IGMgMC4zLDAgMC40LDAuMSAwLjcsMC40IGMgMC40LDAuNSAxLDAuNSAxLjQsMC4xIGMgMC40LC0wLjQgMC40LC0wLjkgMC4yLC0xLjQgYy0wLjIsLTAuNS0wLjcsLTAuOC0xLjQsLTAuNyBjLTAuMywwLTAuNSwwLjEtMC44LDAuMiBjLTAuNSwwLjMtMC43LDAuMy0xLDAuMiBjLTAuNSwtMC4xLTEuNSwtMS0xLjgsLTEuNSBjLTAuMSwtMC4xLTAuMSwtMC4zLTAuMSwtMC4zIGMtMCwwLTAuMiwwLTAuNCwwLjEgeiBtLTEuNSwzIGMgMC43LDAuNSAwLjgsMC42IDAuOCwwLjggYyAwLDAuMS0wLDAuMi0wLjEsMC4zIGMtMCwwLTAuNCwwLjMtMC44LDAuNiBjLTAuNiwwLjQtMC44LDAuNS0wLjksMC41IGMtMC4yLC0wLTAuMywtMC4yLTAuMywtMC40IGMgMCwtMC4yIDAuMSwtMC4yIDAuNSwtMC41IGMgMC4zLC0wLjIgMC41LC0wLjQgMC41LC0wLjQgYyAwLC0wLTAuMiwtMC4yLTAuNCwtMC4zIGMtMC4yLC0wLjItMC41LC0wLjMtMC41LC0wLjQgYy0wLjEsLTAuMS0wLjEsLTAuNCAwLC0wLjYgYyAwLjIsLTAuMiAwLjQsLTAuMSAxLjIsMC41IHogbSAzLjEsMC41IGMgMC4xLDAuMSAwLjIsMC4zIDAuMSwwLjUgbC0wLjEsMC4yIGwtMC44LDAgYy0wLjgsMC0wLjgsMC0wLjksLTAuMSBjLTAuMSwtMC4yLTAuMSwtMC40LTAsLTAuNSBjIDAuMSwtMC4xIDAuMiwtMC4xIDAuOSwtMC4xIGMgMC42LDAgMC44LDAgMC45LDAuMSB6Ii8%2BPC9zdmc%2B&logoColor=white" alt="herdr">
  <img src="https://shieldcn.dev/badge/Rex-27272A.svg?size=xs&logo=ri:RiTerminalWindowFill&logoColor=white" alt="Rex">
  <img src="https://shieldcn.dev/badge/mise-258577.svg?size=xs&logo=ri:RiTerminalBoxFill&logoColor=white" alt="mise">
  <br>
  <!-- Languages / Package Managers -->
  <img src="https://shieldcn.dev/badge/Python-3776AB.svg?size=xs&logo=python&logoColor=white" alt="Python">
  <img src="https://shieldcn.dev/badge/uv-DE5FE9.svg?size=xs&logo=uv&logoColor=white" alt="uv">
  <img src="https://shieldcn.dev/badge/Go-00ADD8.svg?size=xs&logo=go&logoColor=white" alt="Go">
  <img src="https://shieldcn.dev/badge/Rust-000000.svg?size=xs&logo=rust&logoColor=white" alt="Rust">
  <img src="https://shieldcn.dev/badge/Ruby-CC342D.svg?size=xs&logo=ruby&logoColor=white" alt="Ruby">
  <img src="https://shieldcn.dev/badge/Node.js-5FA04E.svg?size=xs&logo=nodedotjs&logoColor=white" alt="Node.js">
  <img src="https://shieldcn.dev/badge/Bun-000000.svg?size=xs&logo=bun&logoColor=white" alt="Bun">
  <img src="https://shieldcn.dev/badge/Vite%20Plus-646CFF.svg?size=xs&logo=vite&logoColor=white" alt="Vite Plus">
  <img src="https://shieldcn.dev/badge/pnpm-F69220.svg?size=xs&logo=pnpm&logoColor=white&valueColor=white" alt="pnpm">
  <br>
  <!-- Editor -->
  <img src="https://shieldcn.dev/badge/Neovim-57A143.svg?size=xs&logo=neovim&logoColor=white" alt="Neovim">
  <img src="https://shieldcn.dev/badge/VS%20Code-0078d7.svg?size=xs&logo=vscodium&logoColor=white" alt="VS Code">
  <br>
  <!-- Terminal -->
  <img src="https://shieldcn.dev/badge/Ghostty-1D2021.svg?size=xs&logo=ghostty&logoColor=white" alt="Ghostty">
  <img src="https://shieldcn.dev/badge/WezTerm-4E49EE.svg?size=xs&logo=wezterm&logoColor=white" alt="WezTerm">
  <img src="https://shieldcn.dev/badge/iTerm2-000000.svg?size=xs&logo=iterm2&logoColor=white" alt="iTerm2">
  <br>
  <!-- AI Agents -->
  <img src="https://shieldcn.dev/badge/Claude%20Code-D97757.svg?size=xs&logo=claude&logoColor=white" alt="Claude Code">
  <img src="https://shieldcn.dev/badge/Codex-000000.svg?size=xs&logo=ri:RiOpenaiFill&logoColor=white" alt="Codex">
  <img src="https://shieldcn.dev/badge/OpenCode-211E1E.svg?size=xs&logo=opencode&logoColor=white" alt="OpenCode">
  <img src="https://shieldcn.dev/badge/Antigravity-3087FB.svg?size=xs&logo=google&logoColor=white" alt="Antigravity">
  <br>
  <!-- macOS Apps -->
  <img src="https://shieldcn.dev/badge/Raycast-FF6363.svg?size=xs&logo=raycast&logoColor=white" alt="Raycast">
  <img src="https://shieldcn.dev/badge/Hammerspoon-FFB100.svg?size=xs&logo=ri:RiHammerFill&logoColor=white&valueColor=white" alt="Hammerspoon">
  <img src="https://shieldcn.dev/badge/Rift-3D59A1.svg?size=xs&logo=ri:RiLayoutGridFill&logoColor=white" alt="Rift">
  <img src="https://shieldcn.dev/badge/Karabiner--Elements-4B5563.svg?size=xs&logo=ri:RiKeyboardBoxFill&logoColor=white" alt="Karabiner-Elements">
  <img src="https://shieldcn.dev/badge/BetterTouchTool-1E88E5.svg?size=xs&logo=ri:RiCursorFill&logoColor=white" alt="BetterTouchTool">
  <img src="https://shieldcn.dev/badge/OrbStack-7C3AED.svg?size=xs&logo=ri:RiBox3Fill&logoColor=white" alt="OrbStack">
  <br>
  <!-- Design -->
  <img src="https://shieldcn.dev/badge/Tokyo%20Night-1A1B26.svg?size=xs&logo=ri:RiMoonFill&logoColor=white" alt="Tokyo Night">
</p>

## Install

require git, zsh, curl, unzip (and libatomic on Rocky Linux for Node.js 26)

On Linux, terminal-browser also needs these libraries to start:

- Ubuntu: `libnss3 libgtk-3-0 libasound2t64 libgbm1` (`libasound2` on 22.04)
- Rocky Linux: `nss gtk3 alsa-lib mesa-libgbm`

```bash
git clone https://github.com/mjun0812/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
./install.sh
```

## Documentation

| Document                                                   | Description                                                              |
| ---------------------------------------------------------- | ------------------------------------------------------------------------ |
| [macOS](doc/macOS.md)                                      | macOS apps, app and system settings, Raycast scripts, and launchd agents |
| [Rift](doc/window_manager.md)                              | Rift configuration and keyboard shortcuts                                |
| [Hammerspoon](doc/hammerspoon.md)                          | Hammerspoon configuration, workspace HUD, and URL schemes                |
| [WezTerm](doc/wezterm.md)                                  | WezTerm configuration and keyboard shortcuts                             |
| [Neovim](doc/nvim.md)                                      | Neovim plugins and keyboard shortcuts                                    |
| [Agent Skills](doc/skills.md) ([日本語](doc/skills_ja.md)) | AI agent skills shared across Claude Code, Codex, Gemini, and others     |

## Tools

| Name   | Description     |
| ------ | --------------- |
| zsh    | Shell           |
| mise   | Package manager |
| Neovim | Editor          |

### AI Agents

| Name            | Description                           |
| --------------- | ------------------------------------- |
| Claude Code     | AI agent for daily use                |
| Codex           | AI agent for daily use                |
| Antigravity-cli | AI agent for generate commit messages |
| OpenCode        | AI agent for code                     |

The [skill catalog](doc/skills.md) lists shared skills and their deployment targets.

### CLI

| Name                    | Description                                                           |
| ----------------------- | --------------------------------------------------------------------- |
| agent-browser           | Browser automation CLI for AI agents                                  |
| agent-desktop           | Desktop automation CLI for AI agents (Linux)                          |
| agentsview              | Session browser and usage analytics for AI agents                     |
| apm                     | Agent package manager                                                 |
| arbitre                 | GitHub Actions workflow linter                                        |
| ast-grep                | Structural code search and lint                                       |
| aws-cli                 | AWS command-line interface                                            |
| bat                     | Modern `cat` with syntax highlighting                                 |
| bun                     | JavaScript runtime and package manager                                |
| ccusage                 | Token usage and cost report for coding agents                         |
| CLIProxyAPI             | OpenAI/Gemini/Claude compatible API proxy for AI CLIs                 |
| cmake                   | Build system generator                                                |
| copier                  | Project template generator                                            |
| copilot-language-server | GitHub Copilot language server                                        |
| cua-driver              | Desktop automation driver for AI agents (macOS)                       |
| delta                   | Git diff pager                                                        |
| duckdb                  | In-process analytical SQL database                                    |
| dust                    | Modern `du`                                                           |
| eza                     | Modern `ls`                                                           |
| fd                      | Modern `find`                                                         |
| fzf                     | Fuzzy finder                                                          |
| gh                      | GitHub CLI                                                            |
| git-lfs                 | Git Large File Storage                                                |
| gitleaks                | Secret scanner                                                        |
| glances                 | System monitor                                                        |
| headroom                | Token-compressing proxy for coding agents                             |
| herdr                   | Terminal multiplexer for coding agents                                |
| huggingface_hub         | Hugging Face Hub CLI (`hf`)                                           |
| hunk                    | Review-first terminal diff viewer                                     |
| hyperfine               | Command-line benchmarking tool                                        |
| imagemagick             | Image processing                                                      |
| ink                     | Terminal Markdown reader                                              |
| jafix                   | Japanese text proofreader                                             |
| jq                      | JSON processor                                                        |
| kubectl                 | Kubernetes CLI                                                        |
| leaf                    | Terminal reader for documents, diffs and pull requests (macOS)        |
| lua-language-server     | Lua language server                                                   |
| mactop                  | Apple Silicon monitor (macOS)                                         |
| mermaid-cli             | Mermaid diagram renderer (`mmdc`)                                     |
| nb-cli                  | Jupyter notebook CLI (`nb`)                                           |
| ninja                   | Build system                                                          |
| nvitop                  | NVIDIA GPU process viewer                                             |
| oxfmt                   | JS/TS/Markdown/JSON/YAML formatter                                    |
| playwriter              | Browser automation via an extension in your Chrome                    |
| pnpm                    | Node.js package manager                                               |
| prek                    | pre-commit runner in Rust                                             |
| resvg                   | SVG renderer (macOS)                                                  |
| rex                     | Terminal multiplexer (server and CLI on Linux, app settings on macOS) |
| rift                    | Tiling window manager, runs as a mise service (macOS)                 |
| ripgrep                 | Modern `grep`                                                         |
| rtk                     | Token-reducing CLI proxy for LLMs                                     |
| ruff                    | Python linter and formatter                                           |
| runpodctl               | RunPod CLI                                                            |
| sheldon                 | Zsh plugin manager                                                    |
| shellcheck              | Shell script linter                                                   |
| shfmt                   | Shell script formatter                                                |
| starship                | Cross-shell prompt                                                    |
| stylua                  | Lua formatter                                                         |
| swiftlint               | Swift linter (macOS)                                                  |
| taplo                   | TOML formatter                                                        |
| terminal-browser        | Chromium browser drawn inside the terminal                            |
| tex-fmt                 | LaTeX formatter                                                       |
| tmux                    | Terminal multiplexer                                                  |
| tree-sitter             | Parser generator tool                                                 |
| ty                      | Python type checker                                                   |
| usage                   | CLI specification tool                                                |
| uv                      | Python package and tool manager                                       |
| vp                      | Vite Plus CLI                                                         |
| xurl                    | CLI for authenticated X API requests                                  |
| yobirin                 | Interactive notification CLI (macOS)                                  |
| yq                      | YAML processor                                                        |
| zoxide                  | Smart `cd` command                                                    |

## Design

I prefer [Tokyo Night](https://github.com/tokyo-night) color scheme.

### Terminal color schemes

| Color         | sRGB                                                             | Display-P3                                                       |
| ------------- | ---------------------------------------------------------------- | ---------------------------------------------------------------- |
| Foreground    | ![](https://shieldcn.dev/badge/%20-EAEAEA.svg?size=xs) `#EAEAEA` | ![](https://shieldcn.dev/badge/%20-EAEAEA.svg?size=xs) `#EAEAEA` |
| Background    | ![](https://shieldcn.dev/badge/%20-000000.svg?size=xs) `#000000` | ![](https://shieldcn.dev/badge/%20-000000.svg?size=xs) `#000000` |
| Black         | ![](https://shieldcn.dev/badge/%20-000000.svg?size=xs) `#000000` | ![](https://shieldcn.dev/badge/%20-000000.svg?size=xs) `#000000` |
| Red           | ![](https://shieldcn.dev/badge/%20-FE533E.svg?size=xs) `#FE533E` | ![](https://shieldcn.dev/badge/%20-EB6049.svg?size=xs) `#EB6049` |
| Green         | ![](https://shieldcn.dev/badge/%20-57DC76.svg?size=xs) `#57DC76` | ![](https://shieldcn.dev/badge/%20-7DD981.svg?size=xs) `#7DD981` |
| Yellow        | ![](https://shieldcn.dev/badge/%20-FECB00.svg?size=xs) `#FECB00` | ![](https://shieldcn.dev/badge/%20-F6CD45.svg?size=xs) `#F6CD45` |
| Blue          | ![](https://shieldcn.dev/badge/%20-00A7FF.svg?size=xs) `#00A7FF` | ![](https://shieldcn.dev/badge/%20-4AA5F8.svg?size=xs) `#4AA5F8` |
| Magenta       | ![](https://shieldcn.dev/badge/%20-FF4867.svg?size=xs) `#FF4867` | ![](https://shieldcn.dev/badge/%20-EB576A.svg?size=xs) `#EB576A` |
| Cyan          | ![](https://shieldcn.dev/badge/%20-69D1FA.svg?size=xs) `#69D1FA` | ![](https://shieldcn.dev/badge/%20-84CFF6.svg?size=xs) `#84CFF6` |
| White         | ![](https://shieldcn.dev/badge/%20-EAEAEA.svg?size=xs) `#EAEAEA` | ![](https://shieldcn.dev/badge/%20-EAEAEA.svg?size=xs) `#EAEAEA` |
| Gray          | ![](https://shieldcn.dev/badge/%20-7B7B7B.svg?size=xs) `#7B7B7B` | ![](https://shieldcn.dev/badge/%20-7B7B7B.svg?size=xs) `#7B7B7B` |
| Light Red     | ![](https://shieldcn.dev/badge/%20-FE533E.svg?size=xs) `#FE533E` | ![](https://shieldcn.dev/badge/%20-EB6049.svg?size=xs) `#EB6049` |
| Light Green   | ![](https://shieldcn.dev/badge/%20-57DC76.svg?size=xs) `#57DC76` | ![](https://shieldcn.dev/badge/%20-7DD981.svg?size=xs) `#7DD981` |
| Light Yellow  | ![](https://shieldcn.dev/badge/%20-FECB00.svg?size=xs) `#FECB00` | ![](https://shieldcn.dev/badge/%20-F6CD45.svg?size=xs) `#F6CD45` |
| Light Blue    | ![](https://shieldcn.dev/badge/%20-00A7FF.svg?size=xs) `#00A7FF` | ![](https://shieldcn.dev/badge/%20-4AA5F8.svg?size=xs) `#4AA5F8` |
| Light Magenta | ![](https://shieldcn.dev/badge/%20-FF4867.svg?size=xs) `#FF4867` | ![](https://shieldcn.dev/badge/%20-EB576A.svg?size=xs) `#EB576A` |
| Light Cyan    | ![](https://shieldcn.dev/badge/%20-69D1FA.svg?size=xs) `#69D1FA` | ![](https://shieldcn.dev/badge/%20-84CFF6.svg?size=xs) `#84CFF6` |
| Light White   | ![](https://shieldcn.dev/badge/%20-EAEAEA.svg?size=xs) `#EAEAEA` | ![](https://shieldcn.dev/badge/%20-EAEAEA.svg?size=xs) `#EAEAEA` |
