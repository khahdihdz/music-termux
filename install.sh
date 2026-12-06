#!/usr/bin/env bash
# install.sh - Cài lệnh ngắn `mp3` cho Termux, dùng được ở bất kỳ đâu
# Giấy phép / License: MIT — Copyright (c) 2026 khahdihdz, xem file LICENSE trong repo / see the LICENSE file in the repo.
# SPDX-License-Identifier: MIT
# Install the short `mp3` command for Termux, usable from anywhere
# Cách dùng / Usage:
#   curl -fsSL https://raw.githubusercontent.com/khahdihdz/music-termux/main/install.sh | bash
#   bash install.sh
#   bash install.sh --uninstall   (gỡ lệnh mp3 / uninstall the mp3 command)
# Lệnh cũ `nhac` đã đổi thành `mp3` từ v1.1.0. Script này tự xóa lệnh cũ nhac / go-nhac.
# The old `nhac` command was renamed to `mp3` in v1.1.0. This script removes the old nhac / go-nhac commands.
set -e

REPO="khahdihdz/music-termux"
RAW_BASE="https://raw.githubusercontent.com/khahdihdz/music-termux/main"
# Lệnh mp3 được cài trong $HOME, không sinh file ngoài $HOME: cập nhật không
# còn ghi vào $PREFIX/bin nữa. Bản cũ ở $PREFIX/bin sẽ bị xóa ở dưới.
# The mp3 command lives inside $HOME, no files are created outside $HOME:
# updates no longer write to $PREFIX/bin. Old copies there are removed below.
BIN_DIR="$HOME/.local/bin"
LEGACY_BIN_DIR="${PREFIX:-/data/data/com.termux/files/usr}/bin"
# File tạm cũng nằm trong $HOME (mktemp mặc định dùng /tmp, ngoài $HOME)
# Temporary files also stay inside $HOME (mktemp defaults to /tmp, outside $HOME)
mkdir -p "$HOME/.cache/mp3" 2>/dev/null || true
export TMPDIR="$HOME/.cache/mp3"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'
log_ok()   { printf "${GREEN}[✓] %s${NC}\n" "$*"; }
log_err()  { printf "${RED}[✗] %s${NC}\n" "$*" >&2; }
log_info() { printf "${CYAN}[i] %s${NC}\n" "$*"; }
log_warn() { printf "${YELLOW}[!] %s${NC}\n" "$*"; }

# Tải URL với cache-buster: GitHub raw cache CDN vài phút sau khi push,
# không có ?cb=... và header no-cache thì có thể nhận lại bản cũ.
# Fetch a URL bypassing the cache: GitHub raw caches on its CDN for minutes
# after a push, so without ?cb=... and no-cache headers you can get the old copy.
fetch_nocache() {
  # fetch_nocache <url> [output_file]
  local url="$1" out="${2:-}"
  local cb
  cb="$(date +%s 2>/dev/null || echo 0)"
  if [ -n "$out" ]; then
    curl -fsSL -H "Cache-Control: no-cache" -H "Pragma: no-cache" --max-time 30 "${url}?cb=${cb}" -o "$out" 2>/dev/null
  else
    curl -fsSL -H "Cache-Control: no-cache" -H "Pragma: no-cache" --max-time 10 "${url}?cb=${cb}" 2>/dev/null
  fi
}

# Nếu gọi --uninstall thì chuyển sang uninstall.sh / go-mp3
if [ "${1:-}" = "--uninstall" ]; then
  if [ -x "$BIN_DIR/go-mp3" ]; then
    exec "$BIN_DIR/go-mp3"
  fi
  tmp="$(mktemp)"
  if fetch_nocache "$RAW_BASE/uninstall.sh" "$tmp"; then
    bash "$tmp"
    rm -f "$tmp"
    exit $?
  fi
  log_err "Không tìm thấy lệnh gỡ go-mp3 và không tải được uninstall.sh từ GitHub. / go-mp3 not found and uninstall.sh could not be downloaded from GitHub."
  exit 1
fi

echo "  ███╗   ███╗██████╗ ██████╗ "
echo "  ████╗ ████║██╔══██╗╚════██╗"
echo "  ██╔████╔██║██████╔╝ █████╔╝"
echo "  ██║╚██╔╝██║██╔═══╝ ╚═══██╗ "
echo "  ██║ ╚═╝ ██║██║     ██████╔╝"
echo "  ╚═╝     ╚═╝╚═╝     ╚═════╝ "
echo "  ♪ MP3 TERMUX ♫"
echo "=============================="
echo "  Cài đặt mp3 - Termux"
echo "  Install mp3 - Termux"
echo "  Repo: $REPO"
echo "=============================="

mkdir -p "$BIN_DIR" 2>/dev/null || true

# Xóa lệnh cũ nhac / go-nhac và bản cũ ở $PREFIX/bin (ngoài $HOME) để tránh
# chạy nhầm bản cũ sau khi cập nhật
# Remove the old nhac / go-nhac commands and old copies in $PREFIX/bin
# (outside $HOME) so the old version is not run by mistake after updating
rm -f "$BIN_DIR/nhac" "$BIN_DIR/go-nhac" 2>/dev/null || true
if [ "$LEGACY_BIN_DIR" != "$BIN_DIR" ]; then
  rm -f "$LEGACY_BIN_DIR/mp3" "$LEGACY_BIN_DIR/nhac" "$LEGACY_BIN_DIR/music_menu.sh" "$LEGACY_BIN_DIR/go-mp3" "$LEGACY_BIN_DIR/go-nhac" "$LEGACY_BIN_DIR/uninstall-mp3" 2>/dev/null || true
fi

if command -v pkg >/dev/null 2>&1; then
  log_info "Đang cập nhật pkg và cài python, ffmpeg, curl... / Updating pkg and installing python, ffmpeg, curl..."
  pkg update -y || log_warn "pkg update lỗi, vẫn tiếp tục. / pkg update failed, continuing."
  pkg install -y python ffmpeg curl || log_warn "Cài pkg lỗi một phần, vẫn tiếp tục. / pkg install partly failed, continuing."
else
  log_warn "Không thấy pkg (không phải Termux). Bỏ qua bước pkg, cần tự có python3, ffmpeg, curl. / pkg not found (not Termux). Please install python3, ffmpeg, curl yourself."
fi

if command -v pip >/dev/null 2>&1; then
  log_info "Đang cài / cập nhật yt-dlp bằng pip --user (vào $HOME/.local, không ra ngoài $HOME)... / Installing / updating yt-dlp with pip --user (into $HOME/.local, staying inside $HOME)..."
  pip install --user -U yt-dlp 2>/dev/null || pip install -U yt-dlp || log_warn "pip install yt-dlp lỗi, kiểm tra lại mạng. / pip install yt-dlp failed, check your network."
elif command -v pip3 >/dev/null 2>&1; then
  log_info "Đang cài / cập nhật yt-dlp bằng pip3 --user (vào $HOME/.local, không ra ngoài $HOME)... / Installing / updating yt-dlp with pip3 --user (into $HOME/.local, staying inside $HOME)..."
  pip3 install --user -U yt-dlp 2>/dev/null || pip3 install -U yt-dlp || log_warn "pip3 install yt-dlp lỗi, kiểm tra lại mạng. / pip3 install yt-dlp failed, check your network."
else
  log_err "Không tìm thấy pip / pip3. Cài python rồi chạy lại install.sh. / pip / pip3 not found. Install python and run install.sh again."
  exit 1
fi

# Chỉ dùng file local khi chạy từ một thư mục source thật (có install.sh bên cạnh).
# Khi chạy bằng curl | bash, BASH_SOURCE[0] rỗng và thư mục hiện tại là $HOME,
# mà $HOME/music_menu.sh lại là bản copy cũ do chính install.sh tạo ra trước đây,
# nên dùng nó sẽ cài lại bản cũ dù GitHub đã có bản mới — đó là lý do cài lại
# vẫn hiện 1.2.2. Vì vậy không bao giờ dùng $HOME/music_menu.sh làm nguồn.
# Only use local files when running from a real source directory (with
# install.sh next to it). Under curl | bash, BASH_SOURCE[0] is empty and the
# current directory is $HOME, and $HOME/music_menu.sh is an old copy created
# by install.sh itself, so using it would reinstall the old version even
# though GitHub has a newer one — that is why reinstalling still showed 1.2.2.
# So never use $HOME/music_menu.sh as a source.
SCRIPT_SRC=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
  _sd="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)"
  if [ -f "$_sd/install.sh" ]; then SCRIPT_SRC="$_sd"; fi
fi
if [ -n "$SCRIPT_SRC" ] && [ -f "$SCRIPT_SRC/music_menu.sh" ] && [ "$SCRIPT_SRC" != "$BIN_DIR" ]; then
  log_info "Dùng music_menu.sh local ở: $SCRIPT_SRC/music_menu.sh / Using local music_menu.sh"
  cp "$SCRIPT_SRC/music_menu.sh" "$BIN_DIR/music_menu.sh"
else
  log_info "Đang tải music_menu.sh từ GitHub... / Downloading music_menu.sh from GitHub..."
  if ! fetch_nocache "$RAW_BASE/music_menu.sh" "$BIN_DIR/music_menu.sh"; then
    log_err "Không tải được music_menu.sh từ $RAW_BASE/music_menu.sh - kiểm tra mạng hoặc repo đã deploy chưa. / Could not download music_menu.sh - check your network or whether the repo is deployed."
    exit 1
  fi
  # Kiểm tra bản tải về có đúng bản mới nhất không: GitHub raw có thể trả bản cũ do cache vài phút sau khi push
  # Verify the downloaded file is actually the latest version: GitHub raw can serve a cached old copy for minutes after a push
  downloaded_ver="$(grep -E '^APP_VERSION=' "$BIN_DIR/music_menu.sh" 2>/dev/null | head -n1 | cut -d'"' -f2)"
  expected_ver="$(fetch_nocache "$RAW_BASE/VERSION" | tr -d ' \r\n' | head -n1)"
  if [ -n "$expected_ver" ] && [ -n "$downloaded_ver" ] && [ "$downloaded_ver" != "$expected_ver" ]; then
    log_warn "GitHub raw đang trả bản cũ $downloaded_ver (mới nhất là $expected_ver, do cache). Thử tải lại sau 10 giây với cache-buster mới... / GitHub raw is serving a cached old copy $downloaded_ver (latest is $expected_ver). Retrying in 10 seconds with a fresh cache-buster..."
    sleep 10
    fetch_nocache "$RAW_BASE/music_menu.sh" "$BIN_DIR/music_menu.sh" || true
    downloaded_ver="$(grep -E '^APP_VERSION=' "$BIN_DIR/music_menu.sh" 2>/dev/null | head -n1 | cut -d'"' -f2)"
    if [ "$downloaded_ver" != "$expected_ver" ]; then
      log_err "Vẫn là bản cũ $downloaded_ver, không cài bản cũ để tránh hiện số cũ sau khi cập nhật. Đợi vài phút rồi chạy lại lệnh cài. / Still the old copy $downloaded_ver, refusing to install the old copy so it does not show the old number after updating. Wait a few minutes and run the install command again."
      exit 1
    else
      log_ok "Tải lại được bản mới $downloaded_ver. / Re-downloaded the new version $downloaded_ver."
    fi
  fi
fi

if [ -n "$SCRIPT_SRC" ] && [ -f "$SCRIPT_SRC/uninstall.sh" ]; then
  cp "$SCRIPT_SRC/uninstall.sh" "$BIN_DIR/go-mp3"
else
  log_info "Đang tải uninstall.sh từ GitHub để làm lệnh go-mp3... / Downloading uninstall.sh from GitHub for the go-mp3 command..."
  fetch_nocache "$RAW_BASE/uninstall.sh" "$BIN_DIR/go-mp3" || log_warn "Không tải được uninstall.sh, lệnh go-mp3 sẽ không có. Vẫn có thể gỡ bằng: mp3 --uninstall / uninstall.sh could not be downloaded, go-mp3 will be missing. You can still uninstall with: mp3 --uninstall"
fi

cp "$BIN_DIR/music_menu.sh" "$BIN_DIR/mp3"
chmod +x "$BIN_DIR/music_menu.sh" "$BIN_DIR/mp3" 2>/dev/null || true
[ -f "$BIN_DIR/go-mp3" ] && chmod +x "$BIN_DIR/go-mp3" 2>/dev/null || true
# Không copy ra $HOME/music_menu.sh nữa: bản copy cũ ở đó từng bị dùng làm nguồn
# và cài lại bản cũ. Xóa bản copy cũ nếu có, để không ai chạy nhầm bản cũ.
# Do not copy to $HOME/music_menu.sh any more: an old copy there was once
# used as a source and reinstalled the old version. Remove any old copy there.
if [ -f "$HOME/music_menu.sh" ]; then
  rm -f "$HOME/music_menu.sh" 2>/dev/null || true
  log_info "Đã xóa bản copy cũ $HOME/music_menu.sh (để tránh chạy nhầm bản cũ). / Removed the old copy $HOME/music_menu.sh (so the old version is not run by mistake)."
fi
hash -r 2>/dev/null || true
log_info "Phiên bản file trên đĩa: $(grep -E '^APP_VERSION=' "$BIN_DIR/mp3" 2>/dev/null | head -n1 | cut -d'"' -f2) / Version of the file on disk: $(grep -E '^APP_VERSION=' "$BIN_DIR/mp3" 2>/dev/null | head -n1 | cut -d'"' -f2)"

if ! echo "$PATH" | tr ':' '\n' | grep -qx "$BIN_DIR"; then
  log_info "Thêm $BIN_DIR vào PATH trong ~/.bashrc / Adding $BIN_DIR to PATH in ~/.bashrc"
  {
    echo ""
    echo "# mp3 - them BIN_DIR vao PATH"
    echo "export PATH=\"\$PATH:$BIN_DIR\""
  } >> "$HOME/.bashrc" 2>/dev/null || true
  export PATH="$PATH:$BIN_DIR"
fi

if [ ! -d "$HOME/storage" ]; then
  log_warn "Chưa cấp quyền storage. Chạy: termux-setup-storage / Storage permission not granted yet. Run: termux-setup-storage"
  log_info "Nhạc sẽ lưu tạm ở ~/music cho tới khi cấp quyền xong. / Music will be saved in ~/music until permission is granted."
fi
mkdir -p "$HOME/storage/music" "$HOME/music" 2>/dev/null || true

echo ""
if command -v mp3 >/dev/null 2>&1; then
  log_ok "Đã cài xong, gõ mp3 để dùng / Installed, type mp3 to use it"
  echo "  Lệnh / Command: $(command -v mp3) (trong $HOME, không còn ở \$PREFIX/bin)"
  mp3 --version 2>/dev/null || true
  echo "  Nếu gõ mp3 ở cửa sổ Termux cũ mà báo không tìm thấy, đóng mở lại Termux (đã thêm $BIN_DIR vào ~/.bashrc). / If mp3 is not found in an old Termux window, close and reopen Termux ($BIN_DIR was added to ~/.bashrc)."
  echo "  Nếu gõ mp3 mà báo 'bash: $LEGACY_BIN_DIR/mp3: No such file or directory', đó là do bash còn nhớ đường dẫn cũ ở $LEGACY_BIN_DIR (đã xóa ở v1.2.7). Chạy: hash -r  rồi gõ lại mp3. / If mp3 says 'bash: $LEGACY_BIN_DIR/mp3: No such file or directory', bash still remembers the old path in $LEGACY_BIN_DIR (removed in v1.2.7). Run: hash -r  then type mp3 again."
  echo "  Lần đầu mở mp3 sẽ hỏi ngôn ngữ: Tiếng Việt / English. / The first time you open mp3 it will ask for your language: Vietnamese / English."
  echo "  Gỡ lệnh / Uninstall: go-mp3  hoặc / or  mp3 --uninstall"
  echo "  Nhạc lưu ở / Music saved in: ${HOME}/storage/music (hoặc / or ~/music nếu chưa cấp quyền / if permission is not granted)"
  echo "  Landing page: https://khahdihdz.github.io/music-termux/"
else
  log_err "Cài xong nhưng chưa tìm thấy lệnh mp3 trong PATH. / Installed, but the mp3 command was not found in PATH."
  echo "  File đã có ở / File is at: $BIN_DIR/mp3"
  echo "  Thử đóng mở lại Termux, rồi gõ: mp3 / Try closing and reopening Termux, then type: mp3"
  echo "  Hoặc chạy tạm / Or run temporarily: $BIN_DIR/mp3"
  exit 1
fi
