#!/usr/bin/env bash
# install these dotfiles on an arch-based system.
# usage: ./install.sh
#        curl -fsSL <url>/install.sh | bash
set -euo pipefail

REPO_URL="https://github.com/vague2k/dotfiles.git"

# yes/no prompt that works under curl | bash. no tty means no.
ask() {
    local answer=""
    printf '%s [y/N] ' "$1"
    read -r answer < /dev/tty 2>/dev/null || true
    [[ "$answer" == [yY]* ]]
}

[ "$(id -u)" -ne 0 ] || { echo "run as a regular user, not root" >&2; exit 1; }
command -v pacman >/dev/null || { echo "pacman not found, this targets arch-based systems" >&2; exit 1; }

is_wsl=""
if [ -n "${WSL_DISTRO_NAME:-}" ] || grep -qiE 'microsoft|wsl' /proc/version 2>/dev/null; then
    is_wsl=1
fi

# use this checkout if run from one, otherwise clone to $DOTFILES (default ~/dotfiles)
src="${BASH_SOURCE[0]:-}"
if [ -f "$src" ] && [ -f "$(dirname "$src")/mklinks" ]; then
    DOTDIR="$(cd "$(dirname "$src")" && pwd)"
else
    DOTDIR="${DOTFILES:-$HOME/dotfiles}"
    [ -d "$DOTDIR/.git" ] || git clone "$REPO_URL" "$DOTDIR"
fi

pkgs=(
    git github-cli zsh unzip tmux neovim tree-sitter-cli fzf ripgrep lazygit
    eza zoxide glow jq opencode nodejs npm python python-pynvim go lua rust
)
if [ -n "$is_wsl" ]; then
    pkgs+=(wslu)
else
    pkgs+=(
        ttf-iosevka-nerd zathura hyprland quickshell ghostty matugen awww cava
        grim slurp wl-clipboard blueman pipewire wireplumber pipewire-pulse
        libnotify glib2 cachy-update brave-bin nautilus texlive-binextra nvidia-utils
    )
    if grep -q '^\[multilib\]' /etc/pacman.conf; then
        pkgs+=(steam)
    else
        echo "note: [multilib] is not enabled, skipping steam"
    fi
fi

echo "==> packages"
sudo -v
sudo pacman -Syu --needed --noconfirm base-devel git
if ! command -v yay >/dev/null; then
    tmp="$(mktemp -d)"
    git clone --depth=1 https://aur.archlinux.org/yay.git "$tmp"
    (cd "$tmp" && makepkg -si --noconfirm)
    rm -rf "$tmp"
fi
yay -S --needed --noconfirm "${pkgs[@]}"

echo "==> symlinks"
"$DOTDIR/mklinks"

echo "==> shell and tmux"
[ -d ~/.config/tmux/plugins/tpm ] ||
    git clone --depth=1 https://github.com/tmux-plugins/tpm ~/.config/tmux/plugins/tpm
[ -d ~/.config/zsh/ohmyzsh ] ||
    git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git ~/.config/zsh/ohmyzsh
sudo cp ~/.config/zsh/.zshenv /etc/zsh/zshenv

echo "==> optional"
if [ "${SHELL:-}" != /bin/zsh ] && ask "make zsh your default shell?"; then
    chsh -s /bin/zsh < /dev/tty
fi
for key in name email; do
    if [ -z "$(git config --global "user.$key" || true)" ] && ask "set git user.$key?"; then
        printf 'git user.%s: ' "$key"
        read -r value < /dev/tty
        git config --global "user.$key" "$value"
    fi
done
ask "log in to the github cli?" && gh auth login || true
ask "log in to opencode?" && opencode auth login || true

echo
echo "done. next steps:"
echo "  - open a new shell, zsh clones its plugins on first run"
echo "  - in tmux, press prefix + I to install the tmux plugins"
echo "  - in nvim, plugins and mason tools install on first launch"
