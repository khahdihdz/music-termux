#!/usr/bin/env bash
# install.sh - Cài lệnh ngắn `nhac` cho Termux, dùng được ở bất kỳ đâu
# Cách dùng:
#   curl -fsSL https://raw.githubusercontent.com/khahdihdz/music-termux/main/install.sh | bash
#   bash install.sh
#   bash install.sh --uninstall   (gỡ lệnh nhac)
set -e

REPO="khahdihdz/music-termux"
RAW_BASE="https://raw.githubusercontent.com/khahdihdz/music-termux/main"
BIN_DIR="${PREFIX:-/data/data/com.termux/files/usr}/bin"
# Fallback nếu PREFIX không có (chạy thử ngoài Termux)
if [ -z "$PREFIX" ] && [ -d "$HOME/.local/bin" ]; then
  BIN_DIR="$HOME/.local/bin"
fi

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'
log_ok()   { printf "${GREEN}[✓] %s${NC}\n" "$*"; }
log_err()  { printf "${RED}[✗] %s${NC}\n" "$*" >&2; }
log_info() { printf "${CYAN}[i] %s${NC}\n" "$*"; }
log_warn() { printf "${YELLOW}[!] %s${NC}\n" "$*"; }

# Nếu gọi --uninstall thì chuyển sang uninstall.sh
if [ "${1:-}" = "--uninstall" ]; then
  if [ -x "$BIN_DIR/go-nhac" ]; then
    exec "$BIN_DIR/go-nhac"
  fi
  # Tải uninstall.sh từ GitHub rồi chạy
  tmp="$(mktemp)"
  if curl -fsSL "$RAW_BASE/uninstall.sh" -o "$tmp" 2>/dev/null; then
    bash "$tmp"
    rm -f "$tmp"
    exit $?
  fi
  log_err "Không tìm thấy lệnh gỡ go-nhac và không tải được uninstall.sh từ GitHub."
  exit 1
fi

echo "=============================="
echo "  Cài đặt nhac - Termux"
echo "  Repo: $REPO"
echo "=============================="

# 1. Thư mục bin
mkdir -p "$BIN_DIR" "$HOME/.local/bin" 2>/dev/null || true

# 2. Cài phụ thuộc (chỉ khi có pkg - Termux)
if command -v pkg >/dev/null 2>&1; then
  log_info "Đang cập nhật pkg và cài python, ffmpeg, curl..."
  pkg update -y || log_warn "pkg update lỗi, vẫn tiếp tục."
  pkg install -y python ffmpeg curl || log_warn "Cài pkg lỗi một phần, vẫn tiếp tục."
else
  log_warn "Không thấy pkg (không phải Termux). Bỏ qua bước pkg, cần tự có python3, ffmpeg, curl."
fi

# 3. Cài / cập nhật yt-dlp
if command -v pip >/dev/null 2>&1; then
  log_info "Đang cài / cập nhật yt-dlp bằng pip..."
  pip install -U yt-dlp || log_warn "pip install yt-dlp lỗi, kiểm tra lại mạng."
elif command -v pip3 >/dev/null 2>&1; then
  log_info "Đang cài / cập nhật yt-dlp bằng pip3..."
  pip3 install -U yt-dlp || log_warn "pip3 install yt-dlp lỗi, kiểm tra lại mạng."
else
  log_err "Không tìm thấy pip / pip3. Cài python rồi chạy lại install.sh."
  exit 1
fi

# 4. Lấy music_menu.sh: ưu tiên file cùng thư mục (khi chạy local), fallback tải từ GitHub
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd)"
INSTALLED=0
if [ -f "$SCRIPT_DIR/music_menu.sh" ] && [ "$SCRIPT_DIR" != "$BIN_DIR" ]; then
  log_info "Dùng music_menu.sh local ở: $SCRIPT_DIR/music_menu.sh"
  cp "$SCRIPT_DIR/music_menu.sh" "$BIN_DIR/music_menu.sh"
  INSTALLED=1
elif [ -f "./music_menu.sh" ]; then
  log_info "Dùng music_menu.sh ở thư mục hiện tại."
  cp "./music_menu.sh" "$BIN_DIR/music_menu.sh"
  INSTALLED=1
else
  log_info "Đang tải music_menu.sh từ GitHub..."
  if curl -fsSL "$RAW_BASE/music_menu.sh" -o "$BIN_DIR/music_menu.sh"; then
    INSTALLED=1
  else
    log_err "Không tải được music_menu.sh từ $RAW_BASE/music_menu.sh - kiểm tra mạng hoặc repo đã deploy chưa."
    exit 1
  fi
fi

# 5. Lấy uninstall.sh để làm lệnh go-nhac
if [ -f "$SCRIPT_DIR/uninstall.sh" ]; then
  cp "$SCRIPT_DIR/uninstall.sh" "$BIN_DIR/go-nhac"
elif [ -f "./uninstall.sh" ]; then
  cp "./uninstall.sh" "$BIN_DIR/go-nhac"
else
  log_info "Đang tải uninstall.sh từ GitHub để làm lệnh go-nhac..."
  curl -fsSL "$RAW_BASE/uninstall.sh" -o "$BIN_DIR/go-nhac" || log_warn "Không tải được uninstall.sh, lệnh go-nhac sẽ không có. Vẫn có thể gỡ bằng: nhac --uninstall"
fi

# 6. Tạo lệnh ngắn nhac
cp "$BIN_DIR/music_menu.sh" "$BIN_DIR/nhac"
chmod +x "$BIN_DIR/music_menu.sh" "$BIN_DIR/nhac" 2>/dev/null || true
[ -f "$BIN_DIR/go-nhac" ] && chmod +x "$BIN_DIR/go-nhac" 2>/dev/null || true
# Giữ 1 bản ở HOME để tiện sửa / xem
cp "$BIN_DIR/music_menu.sh" "$HOME/music_menu.sh" 2>/dev/null || true

# 7. Đảm bảo PATH có BIN_DIR, ghi vào .bashrc để đóng mở lại Termux vẫn dùng được
if ! echo "$PATH" | tr ':' '\n' | grep -qx "$BIN_DIR"; then
  log_info "Thêm $BIN_DIR vào PATH trong ~/.bashrc"
  {
    echo ""
    echo "# nhac - them BIN_DIR vao PATH"
    echo "export PATH=\"\$PATH:$BIN_DIR\""
  } >> "$HOME/.bashrc" 2>/dev/null || true
  export PATH="$PATH:$BIN_DIR"
fi

# 8. Nhắc cấp quyền storage
if [ ! -d "$HOME/storage" ]; then
  log_warn "Chưa cấp quyền storage. Chạy: termux-setup-storage"
  log_info "Nhạc sẽ lưu tạm ở ~/music cho tới khi cấp quyền xong."
fi
mkdir -p "$HOME/storage/music" "$HOME/music" 2>/dev/null || true

# 9. Kiểm tra cài đặt xong
echo ""
if command -v nhac >/dev/null 2>&1; then
  log_ok "Đã cài xong, gõ nhac để dùng"
  echo "  Lệnh: $(command -v nhac)"
  nhac --version 2>/dev/null || true
  echo "  Gỡ lệnh: go-nhac  hoặc  nhac --uninstall"
  echo "  Nhạc lưu ở: ${HOME}/storage/music (hoặc ~/music nếu chưa cấp quyền)"
else
  log_err "Cài xong nhưng chưa tìm thấy lệnh nhac trong PATH."
  echo "  File đã có ở: $BIN_DIR/nhac"
  echo "  Thử đóng mở lại Termux, rồi gõ: nhac"
  echo "  Hoặc chạy tạm: $BIN_DIR/nhac"
  exit 1
fi
