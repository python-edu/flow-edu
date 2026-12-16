#!/bin/sh
# Remove Flow Edu and its personal configuration.
set -eu
prefix="$HOME/.local/share/flow-edu"
bin="$HOME/.local/bin"
marker="$prefix/.flow-edu-managed"
[ "$(id -u)" != 0 ] || { echo 'Run as a normal user.' >&2; exit 1; }
[ ! -L "$prefix" ] && [ ! -L "$marker" ] && [ -f "$marker" ] && grep -Fqx 'Flow Edu user installation' "$marker" || { echo 'No recognized Flow Edu installation.' >&2; exit 1; }
# Never recurse into an explicitly overridden arbitrary directory.
for dir in "${XDG_CONFIG_HOME:-$HOME/.config}/flow-edu" "${XDG_CACHE_HOME:-$HOME/.cache}/flow-edu" "${XDG_STATE_HOME:-$HOME/.local/state}/flow-edu"; do
    case "$dir" in /*/flow-edu) ;; *) echo "Unsafe data path: $dir" >&2; exit 1;; esac
    [ ! -L "$dir" ] || { echo "Unexpected link: $dir" >&2; exit 1; }
done
printf '%s' 'Remove Flow Edu, including all personal configuration and session data? [y/N] '
read -r answer
case "$answer" in y|Y|yes|YES) ;; *) echo 'Cancelled.'; exit 0;; esac
# Keep the shared user-local PATH block; remove only its Flow Edu EDITOR assignment.
clean_shell() {
    file=$1
    [ -f "$file" ] && [ ! -L "$file" ] || return 0
    temp=$(mktemp "${file}.flow-remove.XXXXXX")
    awk '
    BEGIN { expected[1]="# Flow Edu environment"; expected[2]="case \":$PATH:\" in"; expected[3]="    *\":$HOME/.local/bin:\"*) ;;"; expected[4]="    *) export PATH=\"$HOME/.local/bin:$PATH\" ;;"; expected[5]="esac"; expected[6]="export EDITOR=fe" }
    function flush( i) { for(i=1;i<=n;i++) print lines[i]; n=0; matched=0 }
    { if (editor) { editor=0; if ($0=="export EDITOR=fe" || $0=="export EDITOR=flow") next; print "# Flow Edu editor" }
      if ($0=="# Flow Edu editor") { editor=1; next }
      if(n || $0==expected[1]) { lines[++n]=$0; if($0=="" && matched>0) next; if($0!=expected[++matched] && !(matched==6 && $0=="export EDITOR=flow")) flush(); else if(matched==6) { n--; flush() } next } print }
    END { flush(); if(editor) print "# Flow Edu editor" }' "$file" > "$temp"
    if ! cmp -s "$file" "$temp"; then cat "$temp" > "$file"; fi
    rm -f "$temp"
}
for file in "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.bash_login" "$HOME/.profile" "${ZDOTDIR:-$HOME}/.zshrc"; do clean_shell "$file"; done
for name in flow fe; do
    target="$bin/$name"
    if [ -L "$target" ] && [ "$(readlink "$target")" = "$prefix/flow" ]; then rm "$target"; fi
done
rm -rf -- "$prefix" "${XDG_CONFIG_HOME:-$HOME/.config}/flow-edu" "${XDG_CACHE_HOME:-$HOME/.cache}/flow-edu" "${XDG_STATE_HOME:-$HOME/.local/state}/flow-edu"
echo 'Uninstallation complete. Downloads preserved. Open a new terminal.'
