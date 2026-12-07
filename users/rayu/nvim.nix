{
  config,
  pkgs,
  flakeDir,
  ...
}:

{
  programs.neovim = {
    enable = true;
    withPython3 = false;
    withRuby = false;
    extraPackages = with pkgs; [
      tree-sitter
      gcc
    ];
  };
  # HM writes init.lua itself, so ours gets appended
  programs.neovim.initLua = builtins.readFile ./dotfiles/nvim/init.lua;

  # lua/ is symlinked so edits apply without a rebuild
  xdg.configFile."nvim/lua".source =
    config.lib.file.mkOutOfStoreSymlink "${flakeDir}/users/rayu/dotfiles/nvim/lua";
}
