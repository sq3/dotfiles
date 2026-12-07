# My Dotfiles

macOS setup managed with [nix-darwin](https://github.com/nix-darwin/nix-darwin) and [home-manager](https://github.com/nix-community/home-manager). Apps still come from Homebrew, driven by the `Brewfile` through nix-darwin.

## Layout

| Path | What it does |
| --- | --- |
| `flake.nix` | Inputs (nixpkgs, nix-darwin, home-manager, skill repos) and the `mbp` host |
| `darwin.nix` | macOS system settings (Dock, Finder, keyboard, trackpad, …), Nix settings, Homebrew |
| `menubar.nix` | Control Center menu bar items and Bartender layout/style (allowlisted keys only) |
| `home.nix` | Symlinks `home/` into `$HOME`; clones oh-my-zsh, powerlevel10k, zsh-autosuggestions, tpm on first run |
| `skills.nix` | Agent skills linked into `~/.agents/skills` and `~/.claude/skills` |
| `Brewfile` | Taps, formulae and casks |
| `home/` | The actual config files, laid out like `$HOME` |

Configs in `home/` are linked out of the Nix store, so editing them in `~/dotfiles` takes effect immediately without a rebuild.

## Fresh machine

```sh
# 1. Install Nix (https://nixos.org/download) and Homebrew (https://brew.sh)
# 2. Clone into ~/dotfiles (home.nix expects this path)
git clone https://github.com/sq3/dotfiles ~/dotfiles
# 3. nix-darwin refuses to overwrite files the Nix installer created
sudo mv /etc/zshrc /etc/zshrc.before-nix-darwin
sudo mv /etc/bashrc /etc/bashrc.before-nix-darwin
sudo mv /etc/nix/nix.conf /etc/nix/nix.conf.before-nix-darwin
# 4. First activation
sudo nix --extra-experimental-features 'nix-command flakes' run nix-darwin -- switch --flake ~/dotfiles#mbp
```

Existing files in `$HOME` that home-manager would replace are renamed to `*.before-hm`.

### Privacy permissions

macOS lets no config grant these ahead of time, so click them on in System Settings → Privacy & Security right after setup instead of mid-meeting:

| Permission | Apps |
| --- | --- |
| Screen & System Audio Recording | Zoom, Microsoft Teams, Slack, ClickShare |
| Camera, Microphone | Zoom, Microsoft Teams, Slack |
| Microphone | VoiceInk, MacWhisper |
| Accessibility | AeroSpace, Raycast, Bartender, Magnet, Paste |
| Notifications | terminal-notifier (daily-check reminders) |
| Location Services (only these) | Maps, Find My, Calendar, iStat Menus, Bartender, Arq (the last three read the Wi-Fi name) |

Leave Full Disk Access off for terminals and editors by default. `tcc-report` lists every grant (needs Full Disk Access to run); `tcc-reset-agents` revokes folder and Automation access from WezTerm, T3 Code, Claude and VS Code after an agent session.

## Day to day

```sh
rebuild  # apply changes; alias for sudo /run/current-system/sw/bin/darwin-rebuild switch --flake ~/dotfiles#mbp
nixup    # update nixpkgs, modules and skills (nix flake update)
brewup   # brew update && brew upgrade
brew bundle dump --file=~/dotfiles/Brewfile --force # after installing apps by hand
```

Secrets come from 1Password (`op`) at runtime.

## Checks

[pre-commit](https://pre-commit.com) hooks are installed by `home.nix` on every switch (config in `.pre-commit-config.yaml`):

| Hook | When | What |
| --- | --- | --- |
| gitleaks | commit and push | Scans for secrets; the repo is public |
| nix build | push, if `*.nix` or `flake.lock` changed | Builds `darwinConfigurations.mbp.system` without activating it, so a broken config never reaches `main` |

Build it by hand: `darwin-rebuild build --flake ~/dotfiles#mbp`. A passing build does not mean the config activates cleanly; run the switch for that.

## Screenshot
![screenshot](Screenshot.png)
