{
  config,
  lib,
  pkgs,
  osConfig,
  ...
}:

let
  mergePdfsScript = pkgs.writeShellScript "merge-pdfs" ''
    set -euo pipefail

    NOTIFY="${pkgs.libnotify}/bin/notify-send"
    QPDF="${pkgs.qpdf}/bin/qpdf"

    # Require at least one file
    if [ $# -eq 0 ]; then
      "$NOTIFY" -u critical "Merge PDFs" "No files selected."
      exit 1
    fi

    # Validate every selected file is a PDF
    for f in "$@"; do
      lower=''${f,,}
      if [[ "$lower" != *.pdf ]]; then
        "$NOTIFY" -u critical "Merge PDFs" "Not a PDF: $(basename "$f")"
        exit 1
      fi
    done

    # Choose a collision-safe output path next to the first selected file
    dir="$(dirname "$1")"
    base="merged"
    outfile="$dir/$base.pdf"
    i=1
    while [ -e "$outfile" ]; do
      outfile="$dir/$base-$i.pdf"
      i=$((i + 1))
    done

    "$NOTIFY" "Merge PDFs" "Merging $# files..."

    # Use qpdf which handles restricted/encrypted PDFs much better than pdfunite
    if "$QPDF" --empty --pages "$@" -- "$outfile" > /tmp/merge-pdfs.log 2>&1; then
      "$NOTIFY" "Merge PDFs" "Created $(basename "$outfile")"
    else
      "$NOTIFY" -u critical "Merge PDFs" "Failed to merge PDFs. See /tmp/merge-pdfs.log"
      exit 1
    fi
  '';

  # Nextcloud client sync folder differs per host; fall back to the client's default
  nextcloudDir =
    lib.findFirst (d: osConfig.fileSystems ? ${d}) "${config.home.homeDirectory}/Nextcloud" [
      "/mnt/storage2/Nextcloud" # NixHome
      "/mnt/storage/Nextcloud" # NixThinkpad
    ];

  # `d` normally moves to trash, which fails inside the trash view (trash://).
  # There, delete permanently instead.
  smartRemove = pkgs.writeTextDir "main.lua" ''
    --- @sync entry
    return {
      entry = function()
        local cwd = cx.active.current.cwd
        if cwd.spec.scheme == "trash" then
          ya.emit("remove", { permanently = true })
        else
          ya.emit("remove", {})
        end
      end,
    }
  '';

  bookmark = keys: dir: desc: {
    on = [ "g" ] ++ keys;
    run = "cd \"${dir}\"";
    inherit desc;
  };
in
{
  programs.yazi = {
    enable = true;
    enableZshIntegration = true;
    shellWrapperName = "y"; # `y` opens yazi and cd's to its last directory on exit

    settings.mgr = {
      show_hidden = false;
      sort_by = "natural";
      sort_dir_first = true;
    };

    # Catppuccin Mocha colors (matches Alacritty). The preset theme leaves the mode
    # text at the default fg, which is unreadable on the light blue badge.
    theme = {
      mode = {
        normal_main = { fg = "#1e1e2e"; bg = "#89b4fa"; bold = true; };
        normal_alt = { fg = "#89b4fa"; bg = "#313244"; };
        select_main = { fg = "#1e1e2e"; bg = "#a6e3a1"; bold = true; };
        select_alt = { fg = "#a6e3a1"; bg = "#313244"; };
        unset_main = { fg = "#1e1e2e"; bg = "#f2cdcd"; bold = true; };
        unset_alt = { fg = "#f2cdcd"; bg = "#313244"; };
      };
      status = {
        perm_sep = { fg = "#7f849c"; };
        perm_type = { fg = "#89b4fa"; };
        perm_read = { fg = "#f9e2af"; };
        perm_write = { fg = "#f38ba8"; };
        perm_exec = { fg = "#a6e3a1"; };
        progress_label = { fg = "#cdd6f4"; bold = true; };
        progress_normal = { fg = "#a6e3a1"; bg = "#45475a"; };
        progress_error = { fg = "#f38ba8"; bg = "#45475a"; };
      };
    };

    plugins.smart-remove = smartRemove;

    keymap.mgr.prepend_keymap = [
      # Favorites (g + key)
      (bookmark [ "n" ] nextcloudDir "Go to Nextcloud")
      (bookmark [ "r" ] "${nextcloudDir}/Resumes" "Go to Nextcloud/Resumes")
      (bookmark [ "N" ] "${nextcloudDir}/Documents" "Go to Nextcloud/Documents")
      (bookmark [ "o" ] "${config.home.homeDirectory}/Documents" "Go to ~/Documents")
      {
        on = [ "d" ];
        run = "plugin smart-remove";
        desc = "Trash selected files (permanently delete inside trash)";
      }
      {
        # Ported from the old Thunar "Open Terminal Here" action
        on = [ "T" ];
        run = "shell --orphan -- alacritty --working-directory \"$PWD\"";
        desc = "Open terminal here";
      }
      {
        # Ported from the old Thunar "Merge PDFs" action (select files with <Space> first)
        on = [ "M" "p" ];
        run = "shell -- ${mergePdfsScript} \"$@\"";
        desc = "Merge selected PDFs";
      }
    ];
  };

  # Alacritty has no terminal image protocol, so yazi falls back to blocky chafa
  # previews there. Kitty supports the kitty graphics protocol for sharp previews,
  # so the GUI launcher / Mod+E run yazi inside kitty.
  programs.kitty = {
    enable = true;
    themeFile = "Catppuccin-Mocha";
    font = {
      name = "MesloLGS Nerd Font";
      size = 12;
    };
    settings.confirm_os_window_close = 0;
  };

  # GUI launcher so `xdg-open <dir>`, browsers' "show in folder", etc. open yazi in a terminal
  xdg.desktopEntries.yazi = {
    name = "Yazi";
    genericName = "File Manager";
    icon = "system-file-manager";
    exec = "kitty --class yazi yazi %u";
    terminal = false;
    categories = [ "System" "FileTools" "FileManager" ];
    mimeType = [ "inode/directory" ];
  };
}
