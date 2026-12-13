#!/bin/sh
set -eu

src=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
case ${SHELL##*/} in
    bash) rc="$HOME/.bashrc" ;;
    zsh) rc="$HOME/.zshrc" ;;
    *) echo 'This installer supports Bash and Zsh.' >&2; exit 1 ;;
esac

for file in config themes/onedark-science.json keys/flow.json keys/helix.json file_type/python.conf file_type/json.conf file_type/xml.conf; do
    [ -f "$src/$file" ] || { echo "Missing file: $file" >&2; exit 1; }
done

flow_path=$(command -v flow || true)
if [ ! -f "$flow_path" ] || [ ! -x "$flow_path" ]; then
    printf 'Enter the absolute directory containing the installed flow executable: '
    IFS= read -r bin_dir
else
    bin_dir=$(dirname "$flow_path")
fi
case $bin_dir in /*) ;; *) echo 'An absolute directory is required.' >&2; exit 1;; esac
bin_dir=$(CDPATH= cd -- "$bin_dir" && pwd -P)
[ -f "$bin_dir/flow" ] && [ -x "$bin_dir/flow" ] || { echo 'Install Flow first.' >&2; exit 1; }
"$bin_dir/flow" --version

# Quote the directory as literal shell text.
quoted=$(printf '%s' "$bin_dir" | sed "s/'/'\\\\''/g")
# Avoid changing files if the shell startup file is a symbolic link.
[ ! -L "$rc" ] || { echo "Please resolve the symbolic link: $rc" >&2; exit 1; }
if [ -e "$rc" ] && [ ! -f "$rc" ]; then echo "Not a regular file: $rc" >&2; exit 1; fi

cfg=${FLOW_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/flow}
mkdir -p "$cfg"
backup=$(mktemp -d "$cfg/science-backup.XXXXXXXX")
for file in config themes/onedark-science.json keys/flow.json keys/helix.json file_type/python.conf file_type/json.conf file_type/xml.conf; do
    if [ -e "$cfg/$file" ] || [ -L "$cfg/$file" ]; then
        mkdir -p "$backup/$(dirname "$file")"
        cp -pP "$cfg/$file" "$backup/$file"
    fi
done
if [ -f "$rc" ]; then cp -p "$rc" "$backup/$(basename "$rc")"; fi
for file in config themes/onedark-science.json keys/flow.json keys/helix.json file_type/python.conf file_type/json.conf file_type/xml.conf; do
    if [ -L "$cfg/$file" ]; then rm "$cfg/$file"; fi
    mkdir -p "$cfg/$(dirname "$file")"
    cp "$src/$file" "$cfg/$file"
done

# Replace only this installer's managed block; preserve other settings.
tmp=$(mktemp "$HOME/.flow-science.XXXXXXXX")
trap 'rm -f "$tmp"' EXIT HUP INT TERM
if [ -f "$rc" ]; then
    awk '/^# BEGIN Flow Science$/ { skip=1; next } /^# END Flow Science$/ { skip=0; next } !skip' "$rc" > "$tmp"
fi
cat >> "$tmp" <<BLOCK
# BEGIN Flow Science
case ":\$PATH:" in
    *:'$quoted':*) ;;
    *) export PATH='$quoted':"\$PATH" ;;
esac
export EDITOR=flow
# END Flow Science
BLOCK
cat "$tmp" > "$rc"
printf 'Installation complete\nConfiguration: %s\nBackup: %s\nOpen a new terminal.\n' "$cfg" "$backup"
