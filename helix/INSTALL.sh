#!/bin/sh
set -eu

src=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
case ${SHELL##*/} in
    bash) rc="$HOME/.bashrc" ;;
    zsh) rc="$HOME/.zshrc" ;;
    *) echo 'This installer supports Bash and Zsh.' >&2; exit 1 ;;
esac

for file in config.toml languages.toml themes/onedark-science.toml; do
    [ -f "$src/$file" ] || { echo "Missing file: $file" >&2; exit 1; }
done

hx_path=$(command -v hx || true)
if [ ! -f "$hx_path" ] || [ ! -x "$hx_path" ]; then
    printf 'Enter the absolute directory containing the installed hx executable: '
    IFS= read -r bin_dir
else
    bin_dir=$(dirname "$hx_path")
fi
case $bin_dir in /*) ;; *) echo 'An absolute directory is required.' >&2; exit 1;; esac
bin_dir=$(CDPATH= cd -- "$bin_dir" && pwd -P)
[ -f "$bin_dir/hx" ] && [ -x "$bin_dir/hx" ] || { echo 'Install Helix first.' >&2; exit 1; }
"$bin_dir/hx" --version

# Quote the directory as literal shell text.
quoted=$(printf '%s' "$bin_dir" | sed "s/'/'\\\\''/g")
# Avoid changing files if the shell startup file is a symbolic link.
[ ! -L "$rc" ] || { echo "Please resolve the symbolic link: $rc" >&2; exit 1; }
if [ -e "$rc" ] && [ ! -f "$rc" ]; then echo "Not a regular file: $rc" >&2; exit 1; fi

cfg=${XDG_CONFIG_HOME:-$HOME/.config}/helix
mkdir -p "$cfg/themes"
backup=$(mktemp -d "$cfg/science-backup.XXXXXXXX")
for file in config.toml languages.toml themes/onedark-science.toml; do
    if [ -e "$cfg/$file" ] || [ -L "$cfg/$file" ]; then
        mkdir -p "$backup/$(dirname "$file")"
        cp -pP "$cfg/$file" "$backup/$file"
    fi
done
if [ -f "$rc" ]; then cp -p "$rc" "$backup/$(basename "$rc")"; fi
for file in config.toml languages.toml themes/onedark-science.toml; do
    if [ -L "$cfg/$file" ]; then rm "$cfg/$file"; fi
    cp "$src/$file" "$cfg/$file"
done

# Replace only this installer's managed block; preserve other settings.
tmp=$(mktemp "$HOME/.helix-science.XXXXXXXX")
trap 'rm -f "$tmp"' EXIT HUP INT TERM
if [ -f "$rc" ]; then
    awk '/^# BEGIN Helix Science$/ { skip=1; next } /^# END Helix Science$/ { skip=0; next } !skip' "$rc" > "$tmp"
fi
cat >> "$tmp" <<BLOCK
# BEGIN Helix Science
case ":\$PATH:" in
    *:'$quoted':*) ;;
    *) export PATH='$quoted':"\$PATH" ;;
esac
export EDITOR=hx
# END Helix Science
BLOCK
cat "$tmp" > "$rc"
printf 'Installation complete\nConfiguration: %s\nBackup: %s\nOpen a new terminal.\n' "$cfg" "$backup"
