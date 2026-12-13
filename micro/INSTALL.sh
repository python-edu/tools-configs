#!/bin/sh
set -eu

src=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
shell=${SHELL:-}
case ${shell##*/} in
    bash) rc="$HOME/.bashrc" ;;
    zsh) rc="$HOME/.zshrc" ;;
    *) echo 'This installer supports Bash and Zsh.' >&2; exit 1 ;;
esac

for file in settings.json bindings.json colorschemes/onedark-science.micro syntax/python3.yaml; do
    [ -f "$src/$file" ] || { echo "Missing file: $file" >&2; exit 1; }
done

micro_path=$(command -v micro || true)
if [ ! -f "$micro_path" ] || [ ! -x "$micro_path" ]; then
    printf 'Enter the absolute directory containing the installed micro executable: '
    IFS= read -r bin_dir
else
    bin_dir=$(dirname "$micro_path")
fi
case $bin_dir in /*) ;; *) echo 'An absolute directory is required.' >&2; exit 1;; esac
bin_dir=$(CDPATH= cd -- "$bin_dir" && pwd -P)
[ -f "$bin_dir/micro" ] && [ -x "$bin_dir/micro" ] || { echo 'Install Micro first.' >&2; exit 1; }
"$bin_dir/micro" -version

# Quote the directory as literal shell text.
quoted=$(printf '%s' "$bin_dir" | sed "s/'/'\\\\''/g")
# Avoid changing files if the shell startup file is a symbolic link.
[ ! -L "$rc" ] || { echo "Please resolve the symbolic link: $rc" >&2; exit 1; }
if [ -e "$rc" ] && [ ! -f "$rc" ]; then echo "Not a regular file: $rc" >&2; exit 1; fi

cfg=${MICRO_CONFIG_HOME:-${XDG_CONFIG_HOME:-$HOME/.config}/micro}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
cp "$src/settings.json" "$work/settings.json"
if command -v jedi-language-server >/dev/null && [ -z "${MICRO_LSP:-}" ]; then
    sed 's/"lsp": false/"lsp": true/' "$work/settings.json" > "$work/adjusted"
    mv "$work/adjusted" "$work/settings.json"
fi
if [ "$(uname -s)" = Linux ]; then
    if ! { [ -n "${DISPLAY:-}" ] && { command -v xclip >/dev/null || command -v xsel >/dev/null; }; } && ! { [ -n "${WAYLAND_DISPLAY:-}" ] && command -v wl-copy >/dev/null && command -v wl-paste >/dev/null; } && ! command -v micro-clip >/dev/null; then
        sed 's/"clipboard": "external"/"clipboard": "internal"/' "$work/settings.json" > "$work/adjusted"
        mv "$work/adjusted" "$work/settings.json"
    fi
fi
plugin=''
if [ ! -f "$cfg/plug/lsp/main.lua" ]; then
    [ ! -e "$cfg/plug/lsp" ] || { echo 'Existing incomplete LSP plugin; move it aside and rerun.' >&2; exit 1; }
    curl -fL --retry 2 'https://github.com/AndCake/micro-plugin-lsp/archive/refs/tags/v0.6.2.tar.gz' -o "$work/lsp.tar.gz"
    tar xzf "$work/lsp.tar.gz" -C "$work"
    plugin="$work/micro-plugin-lsp-0.6.2"
    [ -f "$plugin/main.lua" ] && [ -f "$plugin/LICENSE" ] || { echo 'Invalid LSP plugin archive.' >&2; exit 1; }
fi
mkdir -p "$cfg/colorschemes" "$cfg/syntax"
backup=$(mktemp -d "$cfg/science-backup.XXXXXXXX")
for file in settings.json bindings.json colorschemes/onedark-science.micro syntax/python3.yaml; do
    if [ -e "$cfg/$file" ] || [ -L "$cfg/$file" ]; then
        mkdir -p "$backup/$(dirname "$file")"
        cp -pP "$cfg/$file" "$backup/$file"
    fi
done
if [ -f "$rc" ]; then cp -p "$rc" "$backup/$(basename "$rc")"; fi
for file in settings.json bindings.json colorschemes/onedark-science.micro syntax/python3.yaml; do
    if [ -L "$cfg/$file" ]; then rm "$cfg/$file"; fi
    if [ "$file" = settings.json ]; then
        cp "$work/settings.json" "$cfg/$file"
    else
        cp "$src/$file" "$cfg/$file"
    fi
done

if [ -n "$plugin" ]; then
    mkdir -p "$cfg/plug"
    cp -R "$plugin" "$cfg/plug/lsp"
fi
# Replace only this installer's managed block; preserve other settings.
tmp=$(mktemp "$HOME/.micro-science.XXXXXXXX")
trap 'rm -rf "$work"; rm -f "$tmp"' EXIT
if [ -f "$rc" ]; then
    awk '/^# BEGIN Micro Science$/ { skip=1; next } /^# END Micro Science$/ { skip=0; next } !skip' "$rc" > "$tmp"
fi
cat >> "$tmp" <<BLOCK
# BEGIN Micro Science
case ":\$PATH:" in
    *:'$quoted':*) ;;
    *) export PATH='$quoted':"\$PATH" ;;
esac
export EDITOR=micro
# END Micro Science
BLOCK
cat "$tmp" > "$rc"
printf 'Installation complete\nConfiguration: %s\nBackup: %s\nOpen a new terminal.\n' "$cfg" "$backup"
