{
  config,
  pkgs,
  flakeDir,
  ...
}:

{
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    oh-my-zsh = {
      enable = true;
      plugins = [
        "git"
        "sudo"
        "docker"
      ];
    };

    plugins = [
      {
        name = "powerlevel10k";
        src = pkgs.zsh-powerlevel10k;
        file = "share/zsh-powerlevel10k/powerlevel10k.zsh-theme";
      }
    ];

    initContent = ''
      [[ -f "$HOME/.config/secrets/api-keys.sh" ]] && source "$HOME/.config/secrets/api-keys.sh"
      # Sourcing the p10k configuration file
      source ${./dotfiles/p10k.zsh}

      # Nix commands
      alias nrs='nh os switch'
      alias nrb='nh os boot'
      alias nfu='nix flake update --flake ${flakeDir}'

      # Git commands
      alias gs='git status'
      alias ga='git add'
      alias gc='git commit -m'
      alias gp='git push'
      alias gpl='git pull'
      alias gf='git fetch'
      alias gcl='git clone'
      alias gl='git log'

      # Unknown command -> try `nix run nixpkgs#<cmd> -- <args>`
      command_not_found_handler() {
        local cmd="$1"
        shift
        if [[ "$cmd" =~ '^[A-Za-z_][A-Za-z0-9_+-]*$' ]] \
          && nix eval --raw "nixpkgs#$cmd.name" &>/dev/null; then
          print -u2 "zsh: $cmd not installed, running from nixpkgs#$cmd"
          nix run "nixpkgs#$cmd" -- "$@"
          return $?
        fi
        print -u2 "zsh: command not found: $cmd (and not in nixpkgs)"
        return 127
      }

      # Distrobox
      pybox() {
        if [[ -z "$1" ]]; then
            echo "Error: No target directory provided."
            echo "Usage: pybox <path-to-project-folder>"
            return 1
        fi
        local target_dir="$1"
        distrobox enter python312-box -- bash -c "cd $target_dir && source .venv/bin/activate && exec bash"
      }
    '';
  };
}
