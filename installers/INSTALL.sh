#!/bin/sh
# Flow Edu user installer
set -eu
src=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
prefix="$HOME/.local/share/flow-edu"
bin="$HOME/.local/bin"
marker="$prefix/.flow-edu-managed"
fail() { printf '%s\n' "$*" >&2; exit 1; }
case "$(uname -s)" in Linux|Darwin) ;; *) fail 'Linux/macOS only.';; esac
[ "$(id -u)" != 0 ] || fail 'Run as a normal user.'
[ -f "$src/flow" ] || fail 'Missing flow executable next to installer.'
[ ! -L "$prefix" ] || fail "Unexpected symlink: $prefix"
if [ -e "$prefix" ]; then [ -f "$marker" ] || fail "Unrecognized installation: $prefix"; fi
for name in flow fe; do
    target="$bin/$name"
    if [ -e "$target" ] || [ -L "$target" ]; then
        [ -L "$target" ] && [ "$(readlink "$target")" = "$prefix/flow" ] && [ -f "$marker" ] || fail "Existing command: $target"
    else
        existing=$(command -v "$name" || true)
        [ -z "$existing" ] || fail "Existing command: $existing"
    fi
done
mkdir -p "$prefix" "$bin"
tmp=$(mktemp "$prefix/.flow.XXXXXX")
trap 'rm -f "$tmp"' EXIT
trap 'exit 1' HUP INT TERM
cp "$src/flow" "$tmp"
chmod 755 "$tmp"
if command -v sha256sum >/dev/null 2>&1; then
    actual=$(sha256sum "$tmp" | cut -d " " -f 1)
else
    actual=$(shasum -a 256 "$tmp" | cut -d " " -f 1)
fi
[ "$actual" = "@SHA256@" ] || fail "Executable checksum mismatch."
"$tmp" --version
# Replace only the executable; configuration is outside this directory.
mv -f "$tmp" "$prefix/flow"
printf '%s\n' 'Flow Edu user installation' > "$marker"
for name in flow fe; do
    [ -L "$bin/$name" ] || ln -s "$prefix/flow" "$bin/$name"
done
# Keep the environment block idempotent and avoid modifying system settings.
configure() {
    file=$1
    if [ -f "$file" ] && grep -Fqx '# Flow Edu environment' "$file"; then
        # A previous uninstall may have retained the shared PATH block.
        if ! grep -Fqx 'export EDITOR=fe' "$file"; then
            printf '\n%s\n' '# Flow Edu editor' 'export EDITOR=fe' >> "$file"
        fi
        return
    fi
    printf '\n%s\n' '# Flow Edu environment' 'case ":$PATH:" in' '    *":$HOME/.local/bin:"*) ;;' '    *) export PATH="$HOME/.local/bin:$PATH" ;;' 'esac' 'export EDITOR=fe' >> "$file"
}
case "${SHELL##*/}" in
    bash) configure "$HOME/.bashrc"; if [ -f "$HOME/.bash_profile" ]; then configure "$HOME/.bash_profile"; elif [ -f "$HOME/.bash_login" ]; then configure "$HOME/.bash_login"; else configure "$HOME/.profile"; fi ;;
    zsh) configure "${ZDOTDIR:-$HOME}/.zshrc" ;;
    *) printf '%s\n' 'Configure PATH and EDITOR=fe in your shell manually.' ;;
esac
sed -n '/^# BEGIN FLOW EDU NOTICES$/,$p' "$0" | sed 's/^# //' > "$prefix/THIRD-PARTY-NOTICES.txt"
printf '\n%s\n' 'Installation complete. Open a new terminal and run: fe --version'
