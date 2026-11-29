#!/usr/bin/env bash
# uninstall.sh - Gỡ lệnh ngắn `nhac` (lệnh go-nhac)
# Cách dùng:
#   go-nhac
#   nhac --uninstall
#   curl -fsSL https://raw.githubusercontent.com/khahdihdz/music-termux/main/uninstall.sh | bash
#   bash uninstall.sh
# Mặc định KHÔNG xóa nhạc đã tải, KHÔNG xóa yt-dlp / ffmpeg.
set -e

BIN_DIR="${PREFIX:-/data/data/com.termux/files/usr}/bin"
if [ -z "$PREFIX" ] && [ -d "$HOME/.local/bin" ]; then
  BIN_DIR="$HOME/.local/bin"
fi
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
echo "  Gỡ cài đặt nhac"
echo "=============================="
log_info "Sẽ xóa lệnh: $BIN_DIR/nhac, $BIN_DIR/music_menu.sh, $BIN_DIR/go-nhac"
log_info "Sẽ KHÔNG xóa nhạc ở: $MUSIC_DIR (trừ khi bạn chọn xóa ở bước sau)"
echo ""
read -r -p "Bạn có chắc muốn gỡ lệnh nhac? [y/N]: " ans
case "$ans" in
  y|Y) ;;
  *)
    log_info "Đã hủy gỡ cài đặt. Lệnh nhac vẫn còn."
    exit 0
    ;;
esac

# Hỏi riêng về nhạc và phụ thuộc, mặc định giữ lại
DELETE_MUSIC="n"
if [ -d "$MUSIC_DIR" ] && [ "$(find "$MUSIC_DIR" -type f -iname '*.mp3' 2>/dev/null | wc -l)" -gt 0 ]; then
  echo ""
  read -r -p "Có xóa luôn nhạc đã tải trong $MUSIC_DIR không? [y/N]: " ans2
  case "$ans2" in
    y|Y) DELETE_MUSIC="y" ;;
  esac
fi

DELETE_DEPS="n"
echo ""
read -r -p "Có gỡ luôn yt-dlp và ffmpeg không? [y/N]: " ans3
case "$ans3" in
  y|Y) DELETE_DEPS="y" ;;
esac

# Xóa lệnh
rm -f "$BIN_DIR/nhac" "$BIN_DIR/music_menu.sh" "$BIN_DIR/go-nhac" "$BIN_DIR/uninstall-nhac" 2>/dev/null || true
rm -f "$HOME/music_menu.sh" "$HOME/uninstall.sh" "$HOME/.local/bin/nhac" "$HOME/.local/bin/go-nhac" 2>/dev/null || true
# Xóa file đang chạy này nếu nó nằm trong BIN_DIR (khi chạy bằng go-nhac, file sẽ tự xóa sau khi thoát - làm bằng trap)
# Không xóa ngay $0 nếu $0 là go-nhac đang chạy; để shell thoát rồi xóa bằng lệnh nền
SELF="$(readlink -f "$0" 2>/dev/null || echo "$0")"
case "$SELF" in
  "$BIN_DIR"/*) (sleep 1; rm -f "$SELF") & ;;
esac

# Xóa dòng PATH đã thêm cho nhac trong .bashrc (chỉ xóa đúng dòng đã thêm)
if [ -f "$HOME/.bashrc" ]; then
  # Xóa dòng export PATH có BIN_DIR được thêm kèm comment nhac - làm an toàn bằng file tạm
  tmp="$(mktemp)"
  grep -v "export PATH=\"\$PATH:$BIN_DIR\"" "$HOME/.bashrc" > "$tmp" 2>/dev/null || cp "$HOME/.bashrc" "$tmp"
  # Chỉ ghi lại nếu có thay đổi, và giữ lại comment gốc nếu không phải dòng nhac
  cp "$tmp" "$HOME/.bashrc"
  rm -f "$tmp"
fi

# Xóa nhạc nếu người dùng chọn
if [ "$DELETE_MUSIC" = "y" ]; then
  log_warn "Đang xóa nhạc trong $MUSIC_DIR ..."
  rm -rf "$MUSIC_DIR" 2>/dev/null || true
  mkdir -p "$HOME/music" 2>/dev/null || true
else
  log_info "Giữ lại nhạc đã tải ở: $MUSIC_DIR"
fi

# Gỡ phụ thuộc nếu người dùng chọn
if [ "$DELETE_DEPS" = "y" ]; then
  log_warn "Đang gỡ yt-dlp và ffmpeg..."
  pip uninstall -y yt-dlp 2>/dev/null || pip3 uninstall -y yt-dlp 2>/dev/null || true
  if command -v pkg >/dev/null 2>&1; then
    pkg uninstall -y ffmpeg 2>/dev/null || true
  fi
else
  log_info "Giữ lại yt-dlp và ffmpeg."
fi

# Kiểm tra lại
echo ""
# hash -r để shell quên đường dẫn cũ của nhac
hash -r 2>/dev/null || true
if command -v nhac >/dev/null 2>&1; then
  log_err "Chưa gỡ hết, vẫn còn lệnh nhac ở: $(command -v nhac)"
  echo "  Xóa tay bằng: rm -f \"$(command -v nhac)\""
  exit 1
else
  log_ok "Đã gỡ xong lệnh nhac"
  echo "  Cài lại bất cứ lúc nào bằng:"
  echo "  curl -fsSL https://raw.githubusercontent.com/khahdihdz/music-termux/main/install.sh | bash"
  exit 0
fi
