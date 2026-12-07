{ config, lib, pkgs, ... }:
let
  # Out-of-store links: edits in ~/dotfiles take effect immediately, and apps
  # that write their config (lazy-lock.json, gh) write back into the repo
  repo = "${config.home.homeDirectory}/dotfiles/home";
  link = path: { source = config.lib.file.mkOutOfStoreSymlink "${repo}/${path}"; };

  homeFiles = [
    ".zshrc"
    ".p10k.zsh"
    ".gitconfig"
    ".gitignore"
    ".tmux.conf"
    ".vimrc"
    ".vim"
    ".claude/statusline-command.sh"
    ".claude/output-styles"
    "bin/daily-check"
    "bin/tcc-report"
    "bin/tcc-reset-agents"
  ];

  configFiles = [
    "aerospace"
    "wezterm"
    "nvim"
    "git/ignore"
    "gh/config.yml"
    "opencode/opencode.jsonc"
    "herdr/config.toml"
  ];

  # Cloned on first activation only; they update themselves afterwards
  clones = {
    ".oh-my-zsh" = "https://github.com/ohmyzsh/ohmyzsh.git";
    ".oh-my-zsh/custom/themes/powerlevel10k" = "https://github.com/romkatv/powerlevel10k.git";
    ".oh-my-zsh/custom/plugins/zsh-autosuggestions" = "https://github.com/zsh-users/zsh-autosuggestions.git";
    ".tmux/plugins/tpm" = "https://github.com/tmux-plugins/tpm.git";
  };

  # Repos I develop in place: full clone over SSH on first activation only.
  # Private, so a missing SSH key only warns instead of failing the switch.
  devClones = {
    ".agents/skills/requesty-sync" = "git@gitlab.codecentric.de:marc.schnitzius/requesty-sync.git";
  };
in
{
  imports = [ ./skills.nix ];

  home.username = "ms";
  home.homeDirectory = "/Users/ms";
  home.stateVersion = "25.11";

  # CLI tools no longer available in Homebrew
  home.packages = [ pkgs.tflint ];

  home.file = lib.genAttrs homeFiles link;
  xdg.configFile = lib.genAttrs configFiles (p: link ".config/${p}") // {
    # Repos daily-check watches: ~/dotfiles plus every devClones repo
    "daily-check/repos".text =
      lib.concatMapStrings (dir: "${config.home.homeDirectory}/${dir}\n") ([ "dotfiles" ] ++ lib.attrNames devClones);
  };

  home.activation.cloneShellPlugins = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    lib.concatStrings (lib.mapAttrsToList (dir: url: ''
      if [ ! -e "$HOME/${dir}" ]; then
        run ${pkgs.git}/bin/git clone --depth 1 ${url} "$HOME/${dir}"
      fi
    '') clones)
  );

  home.activation.cloneDevRepos = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    lib.concatStrings (lib.mapAttrsToList (dir: url: ''
      if [ ! -e "$HOME/${dir}" ]; then
        run ${pkgs.git}/bin/git clone ${url} "$HOME/${dir}" \
          || warnEcho "Could not clone ${url}; clone it by hand into ~/${dir}"
      fi
    '') devClones)
  );

  # Daily reminders (git state, Homebrew, flake.lock) as notifications; see home/bin/daily-check.
  # Missed runs (Mac asleep at 09:00) run on wake.
  launchd.agents.daily-check = {
    enable = true;
    config = {
      ProgramArguments = [ "${config.home.homeDirectory}/bin/daily-check" ];
      StartCalendarInterval = [{ Hour = 9; Minute = 0; }];
      StandardOutPath = "${config.home.homeDirectory}/Library/Logs/daily-check.log";
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/daily-check.log";
    };
  };

  # The repo is public: keep the gitleaks hooks from .pre-commit-config.yaml installed
  home.activation.installDotfilesHooks = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ -d "$HOME/dotfiles/.git" ] && [ -x /opt/homebrew/bin/pre-commit ]; then
      (cd "$HOME/dotfiles" && PATH="/opt/homebrew/bin:/usr/bin:$PATH" run /opt/homebrew/bin/pre-commit install)
    fi
  '';
}
