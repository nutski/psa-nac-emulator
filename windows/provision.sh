#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Run by nac-emu.ps1 as root in its own Arch Linux distribution of WSL: the packages of docs/REQUIREMENTS.md and
# the user "nac". Safe to run again.
set -euo pipefail
[ -e /etc/arch-release ] || { echo "provision.sh: this is not Arch Linux, nothing changed" >&2; exit 1; }
log=/var/log/nac-emu-packages.log
sed -i 's/^#\?ParallelDownloads.*/ParallelDownloads = 12/' /etc/pacman.conf
if [ ! -s /etc/pacman.d/gnupg/pubring.gpg ]; then
    { pacman-key --init && pacman-key --populate archlinux; } > "$log" 2>&1 || { tail -n 20 "$log" >&2; exit 1; }
fi
# ttf-dejavu: the cluster's typeface when there is no dump yet
pacman -Syu --noconfirm --needed --noprogressbar \
    qemu-user-static bubblewrap gcc make e2fsprogs libarchive rsync git wayland dbus python-dbus python-gobject \
    python-pillow python-pytest pyside6 uv ffmpeg clang lld ttf-dejavu \
    qemu-system-arm qemu-ui-gtk qemu-hw-display-virtio-gpu qemu-hw-display-virtio-gpu-pci dtc kmod \
    >> "$log" 2>&1 || { tail -n 30 "$log" >&2; echo "provision.sh: packages not installed, see $log" >&2; exit 1; }
id nac > /dev/null 2>&1 || useradd -m -s /bin/bash nac
grep -q '^default=nac$' /etc/wsl.conf || printf '\n[user]\ndefault=nac\n' >> /etc/wsl.conf
