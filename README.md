# dotfiles

Fish + Tide prompt everywhere. Ghostty, Rex, Zed, Claude Code, Codex, pi, gh, glab,
podman + k3d, Headroom, and a set of stable CLI utilities.

| | packages | configs |
|---|---|---|
| macOS | `Brewfile` (Homebrew) | `config/<app>` symlinked into `~/.config/<app>` |
| Linux (Ubuntu / NixOS) | `nix/packages.nix` via Home Manager (`flake.nix`) | same symlinks |

```
justfile            short menu of recipes (`just` lists them)
install.sh          bootstrap for a fresh machine
Brewfile            macOS packages
flake.nix, nix/     Linux packages (Home Manager)
config/<app>/       config files, symlinked file by file (pi → ~/.pi/agent)
scripts/<name>.sh   one script per component: install | remove | update
```

## New machine

```sh
bash -c "$(curl -fsSL https://raw.githubusercontent.com/kzs0/dotfiles/main/install.sh)"
```

It ends in a setup wizard (arrow keys / `j` `k` to move, space to tick, enter to confirm):

1. **Components**: packages, fish + tide, fish as login shell, Neovim plugins, coding agents,
   Headroom, Rex, podman, macOS defaults.
   **Coding agents**: which of Claude Code, Codex and pi to install (Rex is set up for just these).
2. **Languages**: Python, Go, Node.js, Rust via [mise](https://mise.jdx.dev), and the versions of each
   (`3.13 3.12`: several are fine, the first is the default).
3. **Cloud CLIs**: gcloud, aws, az (added to the Brewfile / Home Manager profile).
4. **A command for this repo's recipes** (default `koko`), so they work from any directory while plain
   `just` keeps meaning "the justfile in this folder": `koko update`, `koko doctor`, bare `koko` lists them.
   It's a script in `~/.local/bin`, so it works in any shell.

Choices are saved in `~/.config/dotfiles/install.env` (machine-local), so `koko install` and `koko update`
reuse them. Change them with `koko configure`. `./install.sh --yes` / `just install --yes` skips the questions.

Then, in a new terminal, the interactive bits:

```sh
koko auth                                 # gh + glab login, git credential helpers
koko git-identity "Your Name" you@x.com   # stored in ~/.gitconfig (machine-local)
```

On Linux, `DOTFILES_PROFILE=desktop just install` also installs Ghostty + Zed from
nixpkgs (meant for NixOS; on Ubuntu use their upstream .deb/AppImage builds).

## Day to day

From any directory (`koko` is whatever name you picked; inside the repo, `just <recipe>` works too):

```sh
koko                     # list recipes
koko doctor              # what's linked / installed / missing
koko update              # git pull + update the components you picked
koko configure           # re-run the wizard (components, agents, language versions, cloud CLIs, command)
koko setup <component>   # (re)run one piece: packages fish nvim shell agents langs headroom rex podman shortcut macos
koko remove <component>  # undo one piece, e.g. `koko remove headroom`
koko link zed            # (re)link one config;  koko unlink zed
koko k3d                 # dev cluster on podman;  koko k3d-delete
dotfiles <recipe>        # the same from fish, and bare `dotfiles` cds to the repo
```

Each component is `scripts/<name>.sh install|remove|update`, so it's easy to read or run directly.

## Uninstall

```sh
just uninstall           # menu of what's installed (all ticked); untick what to keep
just uninstall --yes     # remove everything, packages included, without asking
just remove <component>  # just one piece
```

It goes in reverse order (packages last, keeping fish/just/git so the machine still works), restores the
default login shell, removes the language versions it added to mise and the shortcut command, and unlinks configs.

Files that existed before linking are moved to `~/.dotfiles-backup/<timestamp>/`.

## Editor & keys

- **Neovim + LazyVim** (`config/nvim`). `vim`/`vi` are aliased to `nvim` in fish. Plugin versions
  are pinned in `config/nvim/lazy-lock.json`; `just setup nvim` installs them, `just nvim-update` bumps them
  (commit the lockfile). Add languages with `:LazyExtras` or in `lua/plugins/user.lua`.
- **Mac-style keys** work the same in Ghostty, Rex, fish and nvim:

  | keys | does |
  |---|---|
  | ⌥← / ⌥→ | word back / forward |
  | ⌘← / ⌘→ | line start / end |
  | ⌥⌫ / ⌘⌫ | delete word / to line start |
  | ⇧ + any of the above, or ⇧←/→ | select (typing or ⌫ replaces the selection) |

  Ghostty (`config/ghostty/config`) and Rex (`config/rex/init.lua`) send standard key codes;
  `fish_user_key_bindings` and nvim's `lua/config/keymaps.lua` map them.

## Coding agents

- **claude / codex / pi**: the ones you pick in the wizard are installed by `koko setup agents`. pi defaults to the ChatGPT/Codex
  subscription (`/login` once in pi). Its config lives in `config/pi/` (→ `~/.pi/agent/`):
  plan mode (`/plan`), todos, `/handoff`, git checkpoints, a dangerous-command gate,
  protected paths (.env, .git), and desktop notifications.
- **Headroom** (`just setup headroom`) runs a local compression proxy on :8787 and routes
  Claude Code, Codex and pi through it. Usage beacon is off. `headroom dashboard` for savings,
  `set -x HEADROOM_SKIP 1` to bypass in one shell, `just remove headroom` to undo.

## Rex: resume after a server restart

Rex restores sessions, panes and cwds after a server restart, and resumes the agents that report
themselves ([Session Restore](https://www.superlogical.com/rex/docs/features/session-restore)).
`koko setup rex` sets that up for the agents you picked:

- `rex skill setup --agent …` for each one: Rex's skill, plus the hook Claude Code needs to resume.
  Agents you didn't pick get the skill and hook removed.
- `~/.config/rex/agents.lua` (machine-local, loaded by `config/rex/init.lua`) turns off Rex's resume
  rules for every agent you didn't pick, so only yours come back.
- Claude Code resumes in the same conversation (trust the folder so its hook runs). pi resumes from
  versions newer than 1.6.1. Codex gets the skill and hook (approve it with `/hooks`) but doesn't report
  yet, so it comes back as a shell.

`rex block call -b "$REX_BLOCK" program_resume_records` in a pane shows what a restart would resume.

## Adding things

- **CLI tool** → add to both `Brewfile` and `nix/packages.nix`.
- **Language** → mise handles most (`mise registry`); add it to the Languages menu in `scripts/setup.sh`.
- **Cloud CLI** → add to the cloud block in `Brewfile` and `nix/packages.nix`, and to the menu in `scripts/setup.sh`.
- **Component with setup steps** → add `scripts/<name>.sh` (copy an existing one), list it in `components` in the
  justfile and in `ORDER` + the Components menu in `scripts/setup.sh`.
- **Config file** → put it in `config/<app>/…` and run `just link`. New `config/<app>` dirs are picked up
  automatically; to link somewhere other than `~/.config/<app>`, add a `.link-target` file (path relative to `$HOME`).
- **Alias / abbr** → `config/fish/aliases.fish`. **Function** → `config/fish/functions/<name>.fish`.
- **Machine-specific / secrets** → `~/.config/fish/local.fish`, `~/.config/ghostty/local.conf`, `~/.gitconfig` (all untracked).

## Notes

- Prompt: Tide. Run `tide configure`, then `just prompt-save` to store the look in `config/fish/tide-style.fish`; `just setup fish` applies it on every machine. Needs a Nerd Font — Ghostty and Zed use JetBrainsMono Nerd Font.
- Rex: install the app yourself (the setup doesn't download it), open it once, then `just setup rex` adds it to
  Login Items on macOS (so the server comes back after a reboot) plus its terminfo entry and Claude/Codex/pi skills.
- k3d uses a rootful podman machine; `DOCKER_HOST` is exported in fish from the universal var `DOTFILES_PODMAN_SOCK`.
- Podman on Linux comes from the OS (`virtualisation.podman.enable` on NixOS, `apt install podman` on Ubuntu).
- NixOS: set the login shell declaratively (`programs.fish.enable = true; users.users.<you>.shell = pkgs.fish;`).

## Using this yourself

Fork it, then change what's personal:

- `install.sh` clones `kzs0/dotfiles`; set `DOTFILES_REPO=you/dotfiles` (or edit `REPO`) for your fork.
- Your git identity is never stored in the repo: `just git-identity "Name" email` writes `~/.gitconfig`.
- Prompt style (`config/fish/tide-style.fish`), keybindings and the pi defaults (`config/pi/settings.json`,
  which assumes a ChatGPT/Codex subscription) are mine; change or delete them.
- Run `just doctor` after `just install` to see what landed.

## License

[MIT](LICENSE)
