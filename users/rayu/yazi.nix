{ config, pkgs, ... }:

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

    keymap.mgr.prepend_keymap = [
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

  # GUI launcher so `xdg-open <dir>`, browsers' "show in folder", etc. open yazi in a terminal
  xdg.desktopEntries.yazi = {
    name = "Yazi";
    genericName = "File Manager";
    icon = "system-file-manager";
    exec = "alacritty --class yazi -e yazi %u";
    terminal = false;
    categories = [ "System" "FileTools" "FileManager" ];
    mimeType = [ "inode/directory" ];
  };
}
