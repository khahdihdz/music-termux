#!/usr/bin/env bash
# uninstall.sh - Gỡ lệnh ngắn `mp3` (lệnh go-mp3)
# Giấy phép / License: MIT — Copyright (c) 2026 khahdihdz, xem file LICENSE trong repo / see the LICENSE file in the repo.
# SPDX-License-Identifier: MIT
# Uninstall the short `mp3` command (the go-mp3 command)
# Cách dùng / Usage:
#   go-mp3
#   mp3 --uninstall
#   curl -fsSL https://raw.githubusercontent.com/khahdihdz/music-termux/main/uninstall.sh | bash
#   bash uninstall.sh
# Mặc định KHÔNG xóa nhạc đã tải, KHÔNG xóa yt-dlp / ffmpeg.
# By default it does NOT delete downloaded music, and does NOT remove yt-dlp / ffmpeg.
# Lệnh cũ `nhac` / `go-nhac` cũng được xóa luôn nếu còn.
# The old `nhac` / `go-nhac` commands are also removed if they still exist.
set -e

BIN_DIR="$HOME/.local/bin"
LEGACY_BIN_DIR="${PREFIX:-/data/data/com.termux/files/usr}/bin"
mkdir -p "$HOME/.cache/mp3" 2>/dev/null || true
export TMPDIR="$HOME/.cache/mp3"
MUSIC_DIR="$HOME/storage/music"
[ -d "$MUSIC_DIR" ] || MUSIC_DIR="$HOME/music"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'
log_ok()   { printf "${GREEN}[✓] %s${NC}\n" "$*"; }
log_err()  { printf "${RED}[✗] %s${NC}\n" "$*" >&2; }
log_info() { printf "${CYAN}[i] %s${NC}\n" "$*"; }
log_warn() { printf "${YELLOW}[!] %s${NC}\n" "$*"; }

echo "=============================="
echo "  Gỡ cài đặt mp3 / Uninstall mp3"
echo "=============================="
log_info "Sẽ xóa lệnh: $BIN_DIR/mp3, $BIN_DIR/music_menu.sh, $BIN_DIR/go-mp3 (và lệnh cũ nhac / go-nhac nếu còn)"
log_info "Will remove: $BIN_DIR/mp3, $BIN_DIR/music_menu.sh, $BIN_DIR/go-mp3 (and the old nhac / go-nhac commands if present)"
log_info "Sẽ KHÔNG xóa nhạc ở: $MUSIC_DIR (trừ khi bạn chọn xóa ở bước sau) / Will NOT delete music in: $MUSIC_DIR (unless you choose to delete it below)"
echo ""
read -r -p "Bạn có chắc muốn gỡ lệnh mp3? / Are you sure you want to uninstall the mp3 command? [y/N]: " ans
case "$ans" in
  y|Y) ;;
  *)
    log_info "Đã hủy gỡ cài đặt. Lệnh mp3 vẫn còn. / Uninstall cancelled. The mp3 command is still installed."
    exit 0
    ;;
esac

DELETE_MUSIC="n"
if [ -d "$MUSIC_DIR" ] && [ "$(find -L "$MUSIC_DIR" -type f -iname '*.mp3' 2>/dev/null | wc -l)" -gt 0 ]; then
  echo ""
  read -r -p "Có xóa luôn nhạc đã tải trong $MUSIC_DIR không? / Delete the downloaded music in $MUSIC_DIR too? [y/N]: " ans2
  case "$ans2" in
    y|Y) DELETE_MUSIC="y" ;;
  esac
fi

DELETE_DEPS="n"
echo ""
read -r -p "Có gỡ luôn yt-dlp và ffmpeg không? / Uninstall yt-dlp and ffmpeg too? [y/N]: " ans3
case "$ans3" in
  y|Y) DELETE_DEPS="y" ;;
esac

rm -f "$BIN_DIR/mp3" "$BIN_DIR/nhac" "$BIN_DIR/music_menu.sh" "$BIN_DIR/go-mp3" "$BIN_DIR/go-nhac" "$BIN_DIR/uninstall-mp3" 2>/dev/null || true
if [ "$LEGACY_BIN_DIR" != "$BIN_DIR" ]; then
  rm -f "$LEGACY_BIN_DIR/mp3" "$LEGACY_BIN_DIR/nhac" "$LEGACY_BIN_DIR/music_menu.sh" "$LEGACY_BIN_DIR/go-mp3" "$LEGACY_BIN_DIR/go-nhac" "$LEGACY_BIN_DIR/uninstall-mp3" 2>/dev/null || true
fi
rm -f "$HOME/music_menu.sh" "$HOME/uninstall.sh" 2>/dev/null || true
rm -rf "$HOME/.config/mp3" "$HOME/.config/nhac" 2>/dev/null || true
SELF="$(readlink -f "$0" 2>/dev/null || echo "$0")"
case "$SELF" in
  "$BIN_DIR"/*|"$LEGACY_BIN_DIR"/*) (sleep 1; rm -f "$SELF") & ;;
esac

if [ -f "$HOME/.bashrc" ]; then
  tmp="$(mktemp)"
  grep -v "export PATH=\"\$PATH:$BIN_DIR\"" "$HOME/.bashrc" > "$tmp" 2>/dev/null || cp "$HOME/.bashrc" "$tmp"
  grep -v "export PATH=\"\$PATH:$LEGACY_BIN_DIR\"" "$tmp" > "$tmp.new" 2>/dev/null && mv "$tmp.new" "$tmp" || true
  cp "$tmp" "$HOME/.bashrc"
  rm -f "$tmp"
fi

if [ "$DELETE_MUSIC" = "y" ]; then
  log_warn "Đang xóa nhạc trong $MUSIC_DIR ... / Deleting music in $MUSIC_DIR ..."
  rm -rf "$MUSIC_DIR" 2>/dev/null || true
  mkdir -p "$HOME/music" 2>/dev/null || true
else
  log_info "Giữ lại nhạc đã tải ở: $MUSIC_DIR / Keeping downloaded music in: $MUSIC_DIR"
fi

if [ "$DELETE_DEPS" = "y" ]; then
  log_warn "Đang gỡ yt-dlp và ffmpeg... / Uninstalling yt-dlp and ffmpeg..."
  pip uninstall -y yt-dlp 2>/dev/null || pip3 uninstall -y yt-dlp 2>/dev/null || true
  if command -v pkg >/dev/null 2>&1; then
    pkg uninstall -y ffmpeg 2>/dev/null || true
  fi
else
  log_info "Giữ lại yt-dlp và ffmpeg. / Keeping yt-dlp and ffmpeg."
fi

echo ""
hash -r 2>/dev/null || true
if command -v mp3 >/dev/null 2>&1; then
  log_err "Chưa gỡ hết, vẫn còn lệnh mp3 ở: $(command -v mp3) / Not fully uninstalled, mp3 is still at: $(command -v mp3)"
  echo "  Xóa tay bằng / Remove manually with: rm -f \"$(command -v mp3)\""
  exit 1
else
  log_ok "Đã gỡ xong lệnh mp3 / mp3 command uninstalled"
  echo "  Cài lại bất cứ lúc nào bằng / Reinstall anytime with:"
  echo "  curl -fsSL https://raw.githubusercontent.com/khahdihdz/music-termux/main/install.sh | bash"
  exit 0
fi
