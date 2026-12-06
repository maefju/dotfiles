#!/usr/bin/env bash
# Switch this machine's file manager to Luciole and remove Nautilus.
# Safe to run more than once.
#
#   ./install-luciole.sh
#
# What it does:
#   1. Updates the system and installs Luciole (repo package, else luciole-git from the AUR)
#      plus optional thumbnail/preview helpers.
#   2. Links ~/.config/xdg-desktop-portal to the dotfiles (Luciole as Open/Save dialog).
#   3. Sets Luciole as the default app for folders.
#   4. Removes Nautilus, unless another package still requires it.
#   5. Restarts the portal and reloads Hyprland.
set -euo pipefail

DOTFILES_CONFIG="$HOME/.dotfiles/files/.config"
PORTAL_SRC="$DOTFILES_CONFIG/xdg-desktop-portal"
PORTAL_DST="$HOME/.config/xdg-desktop-portal"
DESKTOP_ID="dev.noctalia.luciole.desktop"
OPTIONAL_PACKAGES=(ffmpegthumbnailer poppler gvfs gvfs-smb 7zip xdg-terminal-exec)

step() { printf '\n\033[1;34m==>\033[0m \033[1m%s\033[0m\n' "$*"; }
info() { printf '    %s\n' "$*"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

[[ $EUID -ne 0 ]] || die "Run as your normal user, not root (sudo is used where needed)."
command -v pacman >/dev/null || die "pacman not found: this script is for Arch-based systems."
[[ -d $PORTAL_SRC ]] || die "Missing $PORTAL_SRC. Run 'git pull' in ~/.dotfiles first."

# 1. Install Luciole -------------------------------------------------------------
step "Updating the system"
sudo pacman -Syu

step "Installing Luciole"
if pacman -Q luciole >/dev/null 2>&1 || pacman -Q luciole-git >/dev/null 2>&1; then
  info "Already installed: $(pacman -Q luciole 2>/dev/null || pacman -Q luciole-git)"
elif pacman -Si luciole >/dev/null 2>&1; then
  sudo pacman -S --needed luciole
else
  info "luciole is not in your repos; using luciole-git from the AUR."
  if command -v paru >/dev/null; then
    paru -S --needed luciole-git
  elif command -v yay >/dev/null; then
    yay -S --needed luciole-git
  else
    die "No AUR helper (paru or yay) found. Install one, or build Luciole from source."
  fi
fi

step "Installing optional helpers (thumbnails, PDF, network shares, archives)"
sudo pacman -S --needed "${OPTIONAL_PACKAGES[@]}"

# 2. Open/Save dialog -------------------------------------------------------------
step "Using Luciole for Open/Save dialogs"
if [[ -L $PORTAL_DST && $(readlink -f "$PORTAL_DST") == "$(readlink -f "$PORTAL_SRC")" ]]; then
  info "Already linked."
else
  if [[ -e $PORTAL_DST || -L $PORTAL_DST ]]; then
    backup="$PORTAL_DST.bak.$(date +%Y%m%d%H%M%S)"
    mv "$PORTAL_DST" "$backup"
    info "Backed up the old config to $backup"
  fi
  ln -s "$PORTAL_SRC/" "$PORTAL_DST"
  info "Linked $PORTAL_DST -> $PORTAL_SRC/"
fi

# 3. Default folder app ------------------------------------------------------------
step "Making Luciole the default app for folders"
xdg-mime default "$DESKTOP_ID" inode/directory
current=$(xdg-mime query default inode/directory)
[[ $current == "$DESKTOP_ID" ]] || warn "Default for folders is still '$current'."
info "Default for folders: $current"

# 4. Remove Nautilus ---------------------------------------------------------------
step "Removing Nautilus"
if ! pacman -Q nautilus >/dev/null 2>&1; then
  info "Not installed."
else
  required_by=$(pacman -Qi nautilus | sed -n 's/^Required By *: *//p')
  if [[ $required_by != None ]]; then
    warn "Keeping Nautilus: required by $required_by"
  else
    sudo pacman -Rns nautilus
  fi
fi

# Another per-user "Open file location" provider would take priority over Luciole's.
for service in "$HOME"/.local/share/dbus-1/services/*.service; do
  [[ -e $service ]] || continue
  if grep -q '^Name=org\.freedesktop\.FileManager1$' "$service"; then
    warn "$service also provides 'Open file location' and overrides Luciole. Remove it if unwanted."
  fi
done

# 5. Apply ---------------------------------------------------------------------------
step "Restarting the desktop portal"
systemctl --user restart xdg-desktop-portal.service
info "xdg-desktop-portal: $(systemctl --user is-active xdg-desktop-portal.service)"

if command -v hyprctl >/dev/null && [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
  step "Reloading Hyprland"
  hyprctl reload >/dev/null
  errors=$(hyprctl configerrors 2>&1 || true)
  if [[ -n ${errors//[[:space:]]/} ]]; then
    warn "Hyprland reports config errors:"; printf '%s\n' "$errors" >&2
  else
    info "No config errors."
  fi
fi

step "Done"
info "Super+E opens Luciole. Restart open apps to get the new Open/Save dialog,"
info "and log out and back in once so 'Open file location' uses Luciole."
