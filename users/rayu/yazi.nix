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

    if [ $# -eq 0 ]; then
      "$NOTIFY" -u critical "Merge PDFs" "No files selected."
      exit 1
    fi

    for f in "$@"; do
      lower=''${f,,}
      if [[ "$lower" != *.pdf ]]; then
        "$NOTIFY" -u critical "Merge PDFs" "Not a PDF: $(basename "$f")"
        exit 1
      fi
    done

    dir="$(dirname "$1")"
    base="merged"
    outfile="$dir/$base.pdf"
    i=1
    while [ -e "$outfile" ]; do
      outfile="$dir/$base-$i.pdf"
      i=$((i + 1))
    done

    "$NOTIFY" "Merge PDFs" "Merging $# files..."

    # qpdf handles encrypted pdfs way better than pdfunite
    if "$QPDF" --empty --pages "$@" -- "$outfile" > /tmp/merge-pdfs.log 2>&1; then
      "$NOTIFY" "Merge PDFs" "Created $(basename "$outfile")"
    else
      "$NOTIFY" -u critical "Merge PDFs" "Failed to merge PDFs. See /tmp/merge-pdfs.log"
      exit 1
    fi
  '';

  # sync folder is in a different place on each host
  nextcloudDir =
    lib.findFirst (d: osConfig.fileSystems ? ${d}) "${config.home.homeDirectory}/Nextcloud" [
      "/mnt/storage2/Nextcloud" # NixHome
      "/mnt/storage/Nextcloud" # NixThinkpad
    ];

  # d (trash) fails inside the trash, so delete permanently there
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
    shellWrapperName = "y"; # y = yazi that cd's to where you left off

    settings.mgr = {
      show_hidden = false;
      sort_by = "natural";
      sort_dir_first = true;
    };

    # open/reveal aren't orphaned by default on linux, so apps died when yazi closed
    settings.opener = {
      open = [
        { run = "xdg-open %s1"; desc = "Open"; orphan = true; }
      ];
      reveal = [
        { run = "xdg-open %d1"; desc = "Reveal"; orphan = true; }
        { run = "clear; exiftool %s1; echo 'Press enter to exit'; read _"; desc = "Show EXIF"; block = true; }
      ];
    };

    # catppuccin mocha, the default mode text was unreadable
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
      # Favorites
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
        on = [ "T" ];
        run = "shell --orphan -- alacritty --working-directory \"$PWD\"";
        desc = "Open terminal here";
      }
      {
        on = [ "M" "p" ];
        run = "shell -- ${mergePdfsScript} \"$@\"";
        desc = "Merge selected PDFs";
      }
    ];
  };

  # kitty for yazi since alacritty can't show images
  programs.kitty = {
    enable = true;
    themeFile = "Catppuccin-Mocha";
    font = {
      name = "MesloLGS Nerd Font";
      size = 12;
    };
    settings.confirm_os_window_close = 0;
  };

  # so opening a folder from other apps uses yazi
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
