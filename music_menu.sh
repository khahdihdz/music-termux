#!/usr/bin/env bash
# mp3 - Menu Termux tải nhạc MP3 từ YouTube, SoundCloud
# MP3 - Termux menu to download MP3 from YouTube, SoundCloud
# Repo: khahdihdz/music-termux
# Chạy bằng lệnh ngắn: mp3 (sau khi cài bằng install.sh)
# Run with the short command: mp3 (after installing with install.sh)
# Không root. Chỉ cần yt-dlp + ffmpeg + python3. / No root. Only yt-dlp + ffmpeg + python3.
# Giấy phép / License: MIT — Copyright (c) 2026 khahdihdz, xem file LICENSE trong repo / see the LICENSE file in the repo.
# SPDX-License-Identifier: MIT
set -o pipefail

APP_NAME="mp3"
APP_VERSION="1.3.0"
REPO="khahdihdz/music-termux"
RAW_BASE="https://raw.githubusercontent.com/khahdihdz/music-termux/main"
VERSION_URL="$RAW_BASE/VERSION"
# Tự động kiểm tra cập nhật tối đa 1 lần/ngày khi mở menu
# Auto-check for updates at most once a day when opening the menu
AUTO_CHECK_INTERVAL=86400

# Thư mục nhạc: ưu tiên ~/storage/music (cần termux-setup-storage), fallback ~/music
# Music folder: prefer ~/storage/music (needs termux-setup-storage), fallback ~/music
if [ -d "$HOME/storage" ]; then
  MUSIC_DIR="$HOME/storage/music"
else
  MUSIC_DIR="$HOME/music"
fi
CONFIG_DIR="$HOME/.config/mp3"
CONFIG_FILE="$CONFIG_DIR/config"
QUEUE_FILE="$CONFIG_DIR/queue.txt"
# Mọi file tạm của script đều nằm trong $HOME: mktemp mặc định dùng /tmp
# (nằm ngoài $HOME trên Termux), nên đặt TMPDIR vào $HOME/.cache/mp3.
# All temporary files stay inside $HOME: mktemp defaults to /tmp (outside
# $HOME on Termux), so point TMPDIR at $HOME/.cache/mp3.
CACHE_DIR="$HOME/.cache/mp3"
mkdir -p "$CACHE_DIR" 2>/dev/null || true
export TMPDIR="$CACHE_DIR"
OLD_CONFIG_DIR="$HOME/.config/nhac"
OLD_CONFIG_FILE="$OLD_CONFIG_DIR/config"
DEFAULT_QUALITY="320K"

# Ngôn ngữ / Language: vi (mặc định) hoặc en. Hỏi lần đầu chạy.
LANG="vi"
QUALITY="$DEFAULT_QUALITY"
LAST_CHECK=0

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log_ok()   { printf "${GREEN}[✓] %s${NC}\n" "$*"; }
log_err()  { printf "${RED}[✗] %s${NC}\n" "$*"; }
log_info() { printf "${CYAN}[i] %s${NC}\n" "$*"; }
log_warn() { printf "${YELLOW}[!] %s${NC}\n" "$*"; }

# _ "Tiếng Việt" "English" — in đúng ngôn ngữ đã chọn
# _ "Vietnamese" "English" — print in the selected language
_() {
  if [ "$LANG" = "en" ]; then printf "%s" "$2"; else printf "%s" "$1"; fi
}

# Logo menu: chữ MP3 khối + nốt nhạc, hiện mỗi lần mở menu, lần đầu chạy và --help
# Menu logo: block-letter MP3 + music notes, shown on every menu open, first run and --help
show_logo() {
  # Chữ số 3 đúng: hàng 4 là ╚═══██╗ (cạnh phải), hàng 5 là ██████╔╝ (đáy cong phải).
  # Bản 1.2.1 dùng ██╔═══╝ + ███████╗ ở 2 hàng này, đó chính là chữ số 2, nên logo hiện MP2.
  # Correct digit 3: row 4 is ╚═══██╗ (right side), row 5 is ██████╔╝ (bottom curve).
  # v1.2.1 used ██╔═══╝ + ███████╗ there, which is exactly digit 2, so the logo read MP2.
  printf "${GREEN}%s${NC}\n" "  ███╗   ███╗██████╗ ██████╗ "
  printf "${GREEN}%s${NC}\n" "  ████╗ ████║██╔══██╗╚════██╗"
  printf "${GREEN}%s${NC}\n" "  ██╔████╔██║██████╔╝ █████╔╝"
  printf "${GREEN}%s${NC}\n" "  ██║╚██╔╝██║██╔═══╝ ╚═══██╗ "
  printf "${GREEN}%s${NC}\n" "  ██║ ╚═╝ ██║██║     ██████╔╝"
  printf "${GREEN}%s${NC}\n" "  ╚═╝     ╚═╝╚═╝     ╚═════╝ "
  printf "${CYAN}%s${NC}\n" "  ♪ MP3 TERMUX ♫ — $(_ "Tải nhạc MP3 trên Termux" "Download MP3 on Termux")"
  printf "%s\n" "  v$APP_VERSION | $REPO | $LANG"
}

pause() {
  echo ""
  read -r -p "$(_ "Nhấn Enter để quay lại menu..." "Press Enter to return to the menu...") " _dummy
}

save_config() {
  mkdir -p "$CONFIG_DIR" 2>/dev/null
  printf "LANG=%s\nQUALITY=%s\nLAST_CHECK=%s\n" "$LANG" "$QUALITY" "$LAST_CHECK" > "$CONFIG_FILE"
}

load_config() {
  mkdir -p "$CONFIG_DIR" "$MUSIC_DIR" 2>/dev/null
  # Migrate từ lệnh cũ nhac / Migrate from the old nhac command
  if [ ! -f "$CONFIG_FILE" ] && [ -f "$OLD_CONFIG_FILE" ]; then
    cp "$OLD_CONFIG_FILE" "$CONFIG_FILE" 2>/dev/null || true
  fi
  if [ -f "$CONFIG_FILE" ]; then
    local v
    v="$(grep -E '^LANG=' "$CONFIG_FILE" 2>/dev/null | cut -d= -f2 | head -n1)"
    case "$v" in
      vi|en) LANG="$v" ;;
    esac
    v="$(grep -E '^QUALITY=' "$CONFIG_FILE" 2>/dev/null | cut -d= -f2 | head -n1)"
    [ -n "$v" ] && QUALITY="$v"
    v="$(grep -E '^LAST_CHECK=' "$CONFIG_FILE" 2>/dev/null | cut -d= -f2 | head -n1)"
    case "$v" in
      ''|*[!0-9]*) LAST_CHECK=0 ;;
      *) LAST_CHECK="$v" ;;
    esac
  fi
}

# --- Tự động kiểm tra & cập nhật / Auto-check & update ---
# Tải URL với cache-buster: GitHub raw cache CDN vài phút sau khi push, không có
# ?cb=... và header no-cache thì có thể nhận lại bản cũ dù đã push bản mới.
# Fetch a URL bypassing the cache: GitHub raw caches on its CDN for minutes after
# a push, so without ?cb=... and no-cache headers you can get the old copy again.
fetch_nocache() {
  # fetch_nocache <url> [output_file] — không có output_file thì in ra stdout
  local url="$1" out="${2:-}"
  local cb
  cb="$(date +%s 2>/dev/null || echo 0)"
  if [ -n "$out" ]; then
    curl -fsSL -H "Cache-Control: no-cache" -H "Pragma: no-cache" --max-time 30 "${url}?cb=${cb}" -o "$out" 2>/dev/null
  else
    curl -fsSL -H "Cache-Control: no-cache" -H "Pragma: no-cache" --max-time 10 "${url}?cb=${cb}" 2>/dev/null
  fi
}

# Xóa cache phiên bản: reset mốc kiểm tra 1 lần/ngày và hash lệnh của bash,
# để lần kiểm tra sau không dùng lại kết quả cũ.
# Clear the version cache: reset the once-a-day check timestamp and bash's
# command hash, so the next check does not reuse the old result.
clear_version_cache() {
  LAST_CHECK=0
  save_config
  hash -r 2>/dev/null || true
  log_ok "$(_ "Đã xóa cache phiên bản. Phiên bản file trên đĩa: " "Version cache cleared. Version of the file on disk: ")$(_disk_version)"
}

_disk_version() {
  local f=""
  if [ -x "$HOME/.local/bin/mp3" ]; then f="$HOME/.local/bin/mp3";
  elif command -v mp3 >/dev/null 2>&1; then f="$(command -v mp3)";
  elif [ -x "${PREFIX:-/data/data/com.termux/files/usr}/bin/mp3" ]; then f="${PREFIX:-/data/data/com.termux/files/usr}/bin/mp3"; fi
  if [ -n "$f" ]; then grep -E '^APP_VERSION=' "$f" 2>/dev/null | head -n1 | cut -d'"' -f2; fi
}

# Lấy phiên bản mới nhất từ GitHub: thử file VERSION trước, fallback sang APP_VERSION trong music_menu.sh
# Get the latest version from GitHub: try the VERSION file first, fall back to APP_VERSION in music_menu.sh
get_remote_version() {
  local v=""
  if command -v curl >/dev/null 2>&1; then
    v="$(fetch_nocache "$VERSION_URL" | tr -d ' \r\n' | head -n1)"
    case "$v" in
      [0-9]*.[0-9]*.[0-9]*) printf "%s" "$v"; return 0 ;;
    esac
    v="$(fetch_nocache "$RAW_BASE/music_menu.sh" | grep -E '^APP_VERSION=' | head -n1 | cut -d'"' -f2)"
    case "$v" in
      [0-9]*.[0-9]*.[0-9]*) printf "%s" "$v"; return 0 ;;
    esac
  fi
  return 1
}

# So sánh phiên bản: trả về 0 nếu $2 mới hơn $1
# Compare versions: return 0 if $2 is newer than $1
version_is_newer() {
  local cur="$1" new="$2"
  [ "$cur" = "$new" ] && return 1
  local newest
  newest="$(printf "%s\n%s\n" "$cur" "$new" | sort -V | tail -n1)"
  [ "$newest" = "$new" ]
}

mark_checked_now() {
  LAST_CHECK="$(date +%s 2>/dev/null || echo 0)"
  save_config
}

# Sau khi cập nhật xong, tiến trình đang chạy vẫn giữ APP_VERSION cũ trong bộ nhớ,
# nên nếu quay lại menu cũ nó sẽ vẫn hiện số cũ dù file trên đĩa đã mới.
# Vì vậy cập nhật xong phải mở lại bằng bản mới (exec), không quay lại menu cũ.
# After a successful update, the running process still holds the old APP_VERSION
# in memory, so returning to the old menu would still show the old number
# even though the file on disk is new. Restart with the new version instead.
restart_with_new_version() {
  local new_mp3=""
  hash -r 2>/dev/null || true
  if [ -x "$HOME/.local/bin/mp3" ]; then
    new_mp3="$HOME/.local/bin/mp3"
  elif command -v mp3 >/dev/null 2>&1; then
    new_mp3="$(command -v mp3)"
  elif [ -x "${PREFIX:-/data/data/com.termux/files/usr}/bin/mp3" ]; then
    new_mp3="${PREFIX:-/data/data/com.termux/files/usr}/bin/mp3"
  fi
  if [ -n "$new_mp3" ]; then
    log_info "$(_ "Đang mở lại mp3 với bản mới..." "Reopening mp3 with the new version...")"
    exec "$new_mp3"
  fi
  # Không tìm thấy lệnh mp3 (chạy bằng ./music_menu.sh): thoát để người dùng mở lại
  # mp3 command not found (running via ./music_menu.sh): exit so the user can reopen it
  log_ok "$(_ "Đã cập nhật xong. Thoát để mở lại bằng bản mới." "Update finished. Exiting so you can reopen the new version.")"
  exit 0
}

do_update() {
  local new_ver="$1"
  log_info "$(_ "Đang cập nhật lên " "Updating to ")$new_ver..."
  # Xóa cache phiên bản trước khi tải, để không dùng lại mốc kiểm tra cũ
  # Clear the version cache before downloading, so the old check timestamp is not reused
  LAST_CHECK=0
  save_config
  hash -r 2>/dev/null || true
  local attempt=1 disk_ver="" rc=1 tmp=""
  while [ "$attempt" -le 2 ]; do
    tmp="$(mktemp)"
    if ! fetch_nocache "$RAW_BASE/install.sh" "$tmp"; then
      log_err "$(_ "Không tải được bản cập nhật. Kiểm tra mạng rồi thử lại." "Could not download the update. Check your network and try again.")"
      rm -f "$tmp"
      return 1
    fi
    bash "$tmp"
    rc=$?
    rm -f "$tmp"
    if [ "$rc" -ne 0 ]; then
      log_err "$(_ "Cập nhật lỗi. Chạy lại: mp3 rồi chọn mục kiểm tra cập nhật." "Update failed. Run mp3 again and choose the check-for-updates item.")"
      return "$rc"
    fi
    # Kiểm tra file trên đĩa thực sự đã mới chưa, trước khi mở lại
    # Verify the file on disk is actually new before reopening
    hash -r 2>/dev/null || true
    disk_ver="$(_disk_version)"
    if [ -z "$disk_ver" ] || [ "$disk_ver" = "$new_ver" ]; then
      log_ok "$(_ "Đã cập nhật lên " "Updated to ")$new_ver"
      # Lệnh mp3 đã chuyển từ $PREFIX/bin sang $HOME/.local/bin ở v1.2.7.
      # Cửa sổ Termux đang mở còn nhớ đường dẫn cũ trong bảng hash của bash,
      # nên sau khi thoát, gõ mp3 có thể báo "No such file or directory" dù
      # file mới đã có. hash -r trong script chỉ xóa hash của chính script,
      # không xóa được hash của shell cha, nên phải dặn người dùng tự chạy.
      # The mp3 command moved from $PREFIX/bin to $HOME/.local/bin in v1.2.7.
      # The open Termux window still remembers the old path in bash's hash
      # table, so after exiting, typing mp3 may say "No such file or
      # directory" even though the new file exists. hash -r in this script
      # only clears this script's own hash, not the parent shell's.
      log_info "$(_ "Lưu ý: nếu sau khi thoát mà gõ mp3 báo 'No such file or directory', chạy: hash -r  rồi gõ lại mp3 (hoặc đóng mở lại Termux). Bash còn nhớ đường dẫn cũ ở \$PREFIX/bin, đã xóa ở v1.2.7." "Note: if typing mp3 after exiting says 'No such file or directory', run: hash -r  then type mp3 again (or close and reopen Termux). Bash still remembers the old path in \$PREFIX/bin, removed in v1.2.7.")"
      restart_with_new_version
      return 0
    fi
    # File trên đĩa vẫn cũ: GitHub raw đang trả bản cũ do cache. Tải lại 1 lần
    # với cache-buster mới sau 10 giây, không im lặng coi như cập nhật xong.
    # File on disk is still old: GitHub raw is serving a cached old copy.
    # Retry once with a fresh cache-buster after 10 seconds, do not silently
    # report success.
    log_warn "$(_ "File trên đĩa vẫn là " "The file on disk is still ")$disk_ver$(_ ", chưa phải " ", not ")$new_ver$(_ ". GitHub raw đang trả bản cũ do cache, tải lại sau 10 giây..." ". GitHub raw is serving a cached old copy, retrying in 10 seconds...")"
    sleep 10
    attempt=$((attempt + 1))
  done
  log_err "$(_ "Cập nhật vẫn chưa lên được " "Update still did not reach ")$new_ver$(_ ". File trên đĩa vẫn là " ". The file on disk is still ")$disk_ver$(_ ". Đợi vài phút rồi chạy: mp3 --clear-cache, sau đó mp3 --update" ". Wait a few minutes, then run: mp3 --clear-cache, then mp3 --update")"
  return 1
}

# check_update [auto|manual]
# auto: chỉ kiểm tra nếu đã quá 1 ngày kể từ lần kiểm tra trước, không mạng thì lặng lẽ bỏ qua
# manual: luôn kiểm tra, báo rõ kết quả dù không có bản mới hay không có mạng
check_update() {
  local mode="${1:-manual}"
  local now remote_ver
  now="$(date +%s 2>/dev/null || echo 0)"
  if [ "$mode" = "auto" ]; then
    if [ "$((now - LAST_CHECK))" -lt "$AUTO_CHECK_INTERVAL" ]; then
      return 0
    fi
  fi
  if ! command -v curl >/dev/null 2>&1; then
    [ "$mode" = "manual" ] && log_err "$(_ "Chưa có curl nên không kiểm tra được cập nhật." "curl is not installed, so updates cannot be checked.")"
    return 1
  fi
  # Kiểm tra tay luôn xóa cache phiên bản trước, để không dùng lại kết quả cũ
  # A manual check always clears the version cache first, so it never reuses an old result
  if [ "$mode" = "manual" ]; then LAST_CHECK=0; save_config; hash -r 2>/dev/null || true; fi
  remote_ver="$(get_remote_version)" || {
    [ "$mode" = "manual" ] && log_err "$(_ "Không kiểm tra được cập nhật (không có mạng hoặc GitHub chưa phản hồi). Thử lại sau." "Could not check for updates (no network or GitHub did not respond). Try again later.")"
    return 1
  }
  mark_checked_now
  if version_is_newer "$APP_VERSION" "$remote_ver"; then
    echo ""
    log_warn "$(_ "Có phiên bản mới: " "A new version is available: ")$remote_ver $(_ "(bạn đang dùng " "(you are using ")$APP_VERSION)"
    read -r -p "$(_ "Cập nhật ngay? [y/N]: " "Update now? [y/N]: ")" ans
    case "$ans" in
      y|Y) do_update "$remote_ver"; return $? ;;
      *) log_info "$(_ "Đã bỏ qua cập nhật. Kiểm tra lại ở mục kiểm tra cập nhật." "Update skipped. Check again in the check-for-updates item.")"; return 0 ;;
    esac
  else
    if [ "$mode" = "manual" ]; then
      log_ok "$(_ "Bạn đang dùng bản mới nhất: " "You are using the latest version: ")$APP_VERSION"
    fi
    return 0
  fi
}

menu_check_update() {
  echo ""
  log_info "$(_ "Đang kiểm tra cập nhật..." "Checking for updates...")"
  check_update manual
}

ask_language() {
  echo ""
  show_logo
  echo ""
  echo "Chọn ngôn ngữ / Choose language:"
  echo "1. Tiếng Việt"
  echo "2. English"
  local c=""
  while true; do
    read -r -p "Chọn [1-2] / Choose [1-2]: " c
    case "$c" in
      1|vi) LANG="vi"; break ;;
      2|en) LANG="en"; break ;;
      "") LANG="vi"; break ;;
      *) echo "1 = Tiếng Việt, 2 = English" ;;
    esac
  done
  save_config
  log_ok "$(_ "Đã đặt ngôn ngữ: Tiếng Việt" "Language set: English")"
}

ensure_language() {
  load_config
  if [ ! -f "$CONFIG_FILE" ] || ! grep -qE '^LANG=(vi|en)$' "$CONFIG_FILE" 2>/dev/null; then
    ask_language
  fi
}

ensure_dirs() {
  mkdir -p "$MUSIC_DIR" "$CONFIG_DIR" 2>/dev/null
}

get_quality() { printf "%s" "$QUALITY"; }

set_quality() {
  QUALITY="$1"
  save_config
  log_ok "$(_ "Đã đặt chất lượng mặc định: " "Default quality set: ")$QUALITY"
}

check_deps() {
  local missing=0
  for cmd in yt-dlp ffmpeg python3 curl; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
      log_err "$(_ "Thiếu: " "Missing: ")$cmd"
      missing=1
    fi
  done
  [ "$missing" -eq 1 ] && return 1
  return 0
}

install_deps() {
  log_info "$(_ "Đang cài đặt phụ thuộc: python, ffmpeg, yt-dlp..." "Installing dependencies: python, ffmpeg, yt-dlp...")"
  if command -v pkg >/dev/null 2>&1; then
    pkg update -y
    pkg install -y python ffmpeg curl
  else
    log_warn "$(_ "Không tìm thấy pkg (không phải Termux). Hãy tự cài python3, ffmpeg, curl." "pkg not found (not Termux). Please install python3, ffmpeg, curl yourself.")"
  fi
  if command -v pip >/dev/null 2>&1; then
    pip install -U yt-dlp
  elif command -v pip3 >/dev/null 2>&1; then
    pip3 install -U yt-dlp
  else
    log_err "$(_ "Không tìm thấy pip. Cài python rồi chạy lại." "pip not found. Install python and try again.")"
    return 1
  fi
  if check_deps; then
    log_ok "$(_ "Đã đủ phụ thuộc." "All dependencies are installed.")"
  else
    log_err "$(_ "Vẫn thiếu phụ thuộc. Chạy lại mục 8 để xem thiếu gì." "Some dependencies are still missing. Open item 8 to see what is missing.")"
    return 1
  fi
}

# Lệnh yt-dlp chung: chỉ lấy audio, chuyển sang MP3, không giữ video
# Shared yt-dlp command: audio only, convert to MP3, do not keep video
download_audio() {
  local url="$1"
  ensure_dirs
  yt-dlp \
    -f bestaudio \
    --extract-audio --audio-format mp3 --audio-quality "$QUALITY" \
    --embed-metadata --embed-thumbnail --add-metadata \
    --force-ipv4 --socket-timeout 30 --retries 3 --no-warnings \
    --no-keep-video \
    --output "$MUSIC_DIR/%(title).100B [%(id)s].%(ext)s" \
    "$url"
}

download_playlist() {
  local url="$1"
  ensure_dirs
  yt-dlp \
    -f bestaudio \
    --extract-audio --audio-format mp3 --audio-quality "$QUALITY" \
    --embed-metadata --embed-thumbnail --add-metadata \
    --force-ipv4 --socket-timeout 30 --retries 3 --no-warnings \
    --no-keep-video --yes-playlist --ignore-errors \
    --output "$MUSIC_DIR/%(playlist_title).80B/%(title).100B [%(id)s].%(ext)s" \
    "$url"
}

# Zing MP3 và NhacCuaTui đã bỏ từ v1.2.12: yt-dlp không tải được link
# NhacCuaTui (không có extractor), bài Zing chỉ dành cho tài khoản VIP.
# Zing MP3 and NhacCuaTui were removed in v1.2.12: yt-dlp cannot download
# NhacCuaTui links (no extractor), and Zing songs are VIP-only.
is_unsupported_source() {
  case "$1" in
    *zingmp3*|*zing.mp3*|*nhaccuatui*|*nct*) return 0 ;;
    *) return 1 ;;
  esac
}

unsupported_source_message() {
  log_err "$(_ "Zing MP3 / NhacCuaTui không còn được hỗ trợ (yt-dlp không tải được link NhacCuaTui, bài Zing chỉ dành cho tài khoản VIP). Tìm bài đó trên YouTube ở mục 3 thay vì dán link này." "Zing MP3 / NhacCuaTui are no longer supported (yt-dlp cannot download NhacCuaTui links, and Zing songs are VIP-only). Search for the track on YouTube in item 3 instead of pasting this link.")"
}

# Tải theo link (YouTube / SoundCloud) — từ v1.3.0 gộp chung mục 1 và mục 2 cũ:
# một mục duy nhất nhận mọi link YouTube (video / Shorts / music.youtube.com),
# SoundCloud và playlist, tự nhận diện loại link.
# Download by link (YouTube / SoundCloud) — since v1.3.0 the old items 1 and 2
# are merged: one item accepts every YouTube link (video / Shorts /
# music.youtube.com), SoundCloud and playlists, auto-detecting the link type.
download_link() {
  local url="$1"
  local is_playlist=0
  case "$url" in
    *list=*|*playlist*|*album*) is_playlist=1 ;;
  esac

  if [ "$is_playlist" -eq 1 ]; then
    log_info "$(_ "Đang tải playlist / album..." "Downloading playlist / album...")"
    if download_playlist "$url"; then
      log_ok "$(_ "Tải playlist xong. File lưu ở: " "Playlist downloaded. Files saved in: ")$MUSIC_DIR"
    else
      log_err "$(_ "Tải playlist lỗi một phần hoặc toàn bộ. Các bài lỗi đã bị bỏ qua, bài thành công vẫn ở trong " "Playlist download partly failed. Failed tracks were skipped, successful tracks are still in ")$MUSIC_DIR"
    fi
    return 0
  fi

  log_info "$(_ "Đang tải..." "Downloading...")"
  if download_audio "$url"; then
    log_ok "$(_ "Tải xong. File lưu ở: " "Downloaded. File saved in: ")$MUSIC_DIR"
    return 0
  fi

  log_err "$(_ "Tải link thất bại." "Download failed.")"
  return 1
}

menu_download_link() {
  echo ""
  log_info "$(_ "Tải nhạc theo link (YouTube / SoundCloud — video, Shorts, playlist đều dán vào đây)" "Download music by link (YouTube / SoundCloud — video, Shorts and playlist links all go here)")"
  read -r -p "$(_ "Dán link vào đây: " "Paste the link here: ")" url
  if [ -z "$url" ]; then
    log_err "$(_ "Link rỗng." "Link is empty.")"
    return 0
  fi
  if is_unsupported_source "$url"; then
    unsupported_source_message
    read -r -p "$(_ "Tìm bài này trên YouTube theo tên? [y/N]: " "Search for this track on YouTube by name? [y/N]: ")" ans
    case "$ans" in
      y|Y) menu_search_youtube ;;
    esac
    return 0
  fi
  download_link "$url"
}

menu_download_youtube() {
  # Đã gộp vào menu_download_link từ v1.3.0, giữ hàm này để tương thích.
  # Merged into menu_download_link since v1.3.0, kept for compatibility.
  menu_download_link
}


# --- Hàng đợi tải về / Download queue (v1.3.0) ---
# Hàng đợi lưu ở $QUEUE_FILE (~/.config/mp3/queue.txt), mỗi link 1 dòng,
# nên thoát mp3 rồi mở lại hàng đợi vẫn còn. Tải tất cả: tải lần lượt từng
# link, link thành công tự xóa khỏi hàng đợi, link lỗi được giữ lại để thử lại.
# The queue is stored in $QUEUE_FILE (~/.config/mp3/queue.txt), one link per
# line, so it survives exiting mp3. Download-all processes links one by one:
# succeeded links are removed, failed links are kept for a retry.
queue_count() {
  # Không dùng grep -c: file rỗng thì grep in "0" nhưng thoát lỗi 1, thêm || echo 0 sẽ thành "0 0".
  # Do not use grep -c: on an empty file grep prints "0" but exits 1, so || echo 0 would print "0 0".
  if [ -f "$QUEUE_FILE" ]; then awk 'END { print NR + 0 }' "$QUEUE_FILE" 2>/dev/null || echo 0; else echo 0; fi
}

queue_add_url() {
  local url="$1"
  [ -z "$url" ] && return 1
  if is_unsupported_source "$url"; then
    unsupported_source_message
    return 1
  fi
  case "$url" in
    http://*|https://*) ;;
    *) log_warn "$(_ "Bỏ qua, không giống link: " "Skipping, not a link: ")$url"; return 1 ;;
  esac
  mkdir -p "$CONFIG_DIR" 2>/dev/null
  if [ -f "$QUEUE_FILE" ] && grep -Fxq "$url" "$QUEUE_FILE" 2>/dev/null; then
    log_warn "$(_ "Link đã có trong hàng đợi, bỏ qua: " "Link already in the queue, skipping: ")$url"
    return 1
  fi
  printf "%s\n" "$url" >> "$QUEUE_FILE"
  log_ok "$(_ "Đã thêm vào hàng đợi: " "Added to the queue: ")$url"
  return 0
}

queue_show() {
  echo ""
  local n
  n="$(queue_count)"
  echo "$(_ "Hàng đợi tải về: " "Download queue: ")$n$(_ " link đang chờ" " link(s) waiting")"
  if [ "$n" -gt 0 ]; then
    local i=0 u
    while IFS= read -r u; do
      [ -z "$u" ] && continue
      i=$((i + 1))
      printf "%2d. %s\n" "$i" "$u"
    done < "$QUEUE_FILE"
  else
    log_info "$(_ "Hàng đợi đang trống. Thêm link ở mục 2 > Thêm link." "The queue is empty. Add links in item 2 > Add links.")"
  fi
}

queue_add_interactive() {
  echo ""
  log_info "$(_ "Dán từng link rồi Enter, mỗi link 1 dòng. Để trống (hoặc gõ q) rồi Enter để dừng." "Paste one link per line, then Enter. Leave empty (or type q) and Enter to stop.")"
  local added=0 url
  while true; do
    read -r -p "$(_ "Link (trống = xong): " "Link (empty = done): ")" url
    case "$url" in
      ""|q|Q) break ;;
    esac
    if queue_add_url "$url"; then added=$((added + 1)); fi
  done
  log_ok "$(_ "Đã thêm " "Added ")$added$(_ " link. Tổng hàng đợi: " " link(s). Queue total: ")$(queue_count)"
}

queue_remove_interactive() {
  queue_show
  [ "$(queue_count)" -eq 0 ] && return 0
  echo ""
  read -r -p "$(_ "Nhập số thứ tự link muốn xóa (0 = hủy): " "Enter the number of the link to remove (0 = cancel): ")" n
  case "$n" in
    ''|*[!0-9]*|0) log_info "$(_ "Đã hủy." "Cancelled.")"; return 0 ;;
  esac
  if [ "$n" -lt 1 ] || [ "$n" -gt "$(queue_count)" ]; then
    log_err "$(_ "Số ngoài danh sách." "Number out of range.")"
    return 0
  fi
  local tmp removed
  tmp="$(mktemp)"
  removed="$(sed -n "${n}p" "$QUEUE_FILE")"
  awk -v n="$n" 'NR != n' "$QUEUE_FILE" > "$tmp" && mv "$tmp" "$QUEUE_FILE"
  log_ok "$(_ "Đã xóa khỏi hàng đợi: " "Removed from the queue: ")$removed"
}

queue_clear() {
  mkdir -p "$CONFIG_DIR" 2>/dev/null
  : > "$QUEUE_FILE"
  log_ok "$(_ "Đã xóa toàn bộ hàng đợi." "Queue cleared.")"
}

queue_clear_interactive() {
  [ "$(queue_count)" -eq 0 ] && { log_info "$(_ "Hàng đợi đang trống." "The queue is already empty.")"; return 0; }
  read -r -p "$(_ "Xóa toàn bộ hàng đợi? [y/N]: " "Clear the whole queue? [y/N]: ")" ans
  case "$ans" in
    y|Y) queue_clear ;;
    *) log_info "$(_ "Đã hủy." "Cancelled.")" ;;
  esac
}

queue_process() {
  local n
  n="$(queue_count)"
  if [ "$n" -eq 0 ]; then
    log_info "$(_ "Hàng đợi đang trống, chưa có gì để tải." "The queue is empty, nothing to download.")"
    return 0
  fi
  if ! check_deps; then
    log_err "$(_ "Thiếu yt-dlp hoặc ffmpeg. Chạy: mp3 rồi chọn mục 8 để cài." "Missing yt-dlp or ffmpeg. Run: mp3, then choose item 8 to install.")"
    return 1
  fi
  echo ""
  log_info "$(_ "Bắt đầu tải hàng đợi: " "Starting the queue: ")$n$(_ " link, tải lần lượt từng link..." " link(s), downloading one by one...")"
  local snapshot failed_tmp ok=0 fail=0 idx=0 url
  snapshot="$(mktemp)"
  failed_tmp="$(mktemp)"
  cp "$QUEUE_FILE" "$snapshot"
  while IFS= read -r url; do
    [ -z "$url" ] && continue
    idx=$((idx + 1))
    echo ""
    log_info "[$idx/$n] $url"
    if download_link "$url"; then
      ok=$((ok + 1))
    else
      fail=$((fail + 1))
      printf "%s\n" "$url" >> "$failed_tmp"
      log_warn "$(_ "Link này lỗi, giữ lại trong hàng đợi để thử lại sau." "This link failed, keeping it in the queue to retry later.")"
    fi
  done < "$snapshot"
  rm -f "$snapshot"
  # Hàng đợi sau khi tải chỉ còn các link lỗi (để thử lại), link xong đã xóa
  # After processing, the queue keeps only the failed links (for a retry)
  mv "$failed_tmp" "$QUEUE_FILE"
  echo ""
  log_ok "$(_ "Tải hàng đợi xong: thành công " "Queue done: succeeded ")$ok$(_ ", thất bại " ", failed ")$fail$(_ ". File lưu ở: " ". Files saved in: ")$MUSIC_DIR"
  if [ "$fail" -gt 0 ]; then
    log_warn "$(_ "Còn " "Still ")$fail$(_ " link lỗi đang giữ trong hàng đợi — mở mục 2 để tải lại." " failed link(s) kept in the queue — open item 2 to retry.")"
  fi
  [ "$fail" -eq 0 ]
}

menu_queue() {
  echo ""
  echo "$(_ "Hàng đợi tải về" "Download queue") ($(queue_count) $(_ "link đang chờ" "link(s) waiting"))"
  echo "1. $(_ "Xem hàng đợi" "View the queue")"
  echo "2. $(_ "Thêm link vào hàng đợi (dán nhiều link, mỗi link 1 dòng)" "Add links to the queue (paste many links, one per line)")"
  echo "3. $(_ "Tải tất cả trong hàng đợi" "Download everything in the queue")"
  echo "4. $(_ "Xóa 1 link khỏi hàng đợi" "Remove 1 link from the queue")"
  echo "5. $(_ "Xóa toàn bộ hàng đợi" "Clear the whole queue")"
  echo "0. $(_ "Quay lại" "Back")"
  read -r -p "$(_ "Chọn [0-5]: " "Choose [0-5]: ")" c
  case "$c" in
    1) queue_show ;;
    2) queue_add_interactive ;;
    3) queue_process ;;
    4) queue_remove_interactive ;;
    5) queue_clear_interactive ;;
    0) return 0 ;;
    *) log_err "$(_ "Lựa chọn không hợp lệ." "Invalid choice.")" ;;
  esac
}

menu_search_youtube() {
  echo ""
  log_info "$(_ "Tìm kiếm nhạc trên YouTube và tải" "Search music on YouTube and download")"
  read -r -p "$(_ "Nhập tên bài + ca sĩ (VD: See Tình Hoàng Thùy Linh): " "Enter track + artist (e.g. See Tinh Hoang Thuy Linh): ")" query
  if [ -z "$query" ]; then
    log_err "$(_ "Tên bài rỗng." "Track name is empty.")"
    return 0
  fi
  if ! command -v yt-dlp >/dev/null 2>&1; then
    log_err "$(_ "Chưa có yt-dlp. Vào mục 8 để cài đặt." "yt-dlp is not installed. Open item 8 to install it.")"
    return 0
  fi
  log_info "$(_ "Đang tìm trên YouTube: " "Searching on YouTube: ")$query"
  local tmp
  tmp="$(mktemp)"
  yt-dlp --flat-playlist --no-warnings \
    --print "%(id)s|%(title)s|%(duration_string)s|%(channel)s" \
    "ytsearch10:$query" > "$tmp" 2>/dev/null
  if [ ! -s "$tmp" ]; then
    log_err "$(_ "Không tìm thấy kết quả. Thử tên khác hoặc kiểm tra mạng." "No results found. Try another name or check your network.")"
    rm -f "$tmp"
    return 0
  fi
  echo ""
  echo "$(_ "Kết quả tìm kiếm:" "Search results:")"
  local i=0
  local ids=()
  while IFS='|' read -r vid vtitle vdur vchan; do
    [ -z "$vid" ] && continue
    i=$((i + 1))
    ids+=("$vid")
    printf "%2d. %s\n    %s: %s | %s: %s | ID: %s\n" "$i" "$vtitle" "$(_ "Kênh" "Channel")" "$vchan" "$(_ "Thời lượng" "Duration")" "$vdur" "$vid"
  done < "$tmp"
  rm -f "$tmp"
  if [ "$i" -eq 0 ]; then
    log_err "$(_ "Không có kết quả hợp lệ." "No valid results.")"
    return 0
  fi
  echo ""
  read -r -p "$(_ "Chọn số để tải (VD: 1 3, hoặc all để tải hết, 0 để hủy): " "Choose numbers to download (e.g. 1 3, or all to download all, 0 to cancel): ")" choice
  if [ "$choice" = "0" ] || [ -z "$choice" ]; then
    log_info "$(_ "Đã hủy." "Cancelled.")"
    return 0
  fi
  local ok=0 fail=0
  if [ "$choice" = "all" ]; then
    for vid in "${ids[@]}"; do
      if download_audio "https://www.youtube.com/watch?v=$vid"; then ok=$((ok + 1)); else fail=$((fail + 1)); fi
    done
  else
    for n in $choice; do
      case "$n" in
        ''|*[!0-9]*) log_warn "$(_ "Bỏ qua lựa chọn không hợp lệ: " "Skipping invalid choice: ")$n"; continue ;;
      esac
      if [ "$n" -lt 1 ] || [ "$n" -gt "${#ids[@]}" ]; then
        log_warn "$(_ "Bỏ qua số ngoài danh sách: " "Skipping out-of-range number: ")$n"
        continue
      fi
      local vid="${ids[$((n - 1))]}"
      if download_audio "https://www.youtube.com/watch?v=$vid"; then ok=$((ok + 1)); else fail=$((fail + 1)); fi
    done
  fi
  echo ""
  log_ok "$(_ "Tải xong: thành công " "Downloaded: succeeded ")$ok$(_ ", thất bại " ", failed ")$fail$(_ ". File lưu ở: " ". Files saved in: ")$MUSIC_DIR"
}

menu_download_playlist() {
  echo ""
  log_info "$(_ "Tải playlist YouTube / album theo link" "Download a YouTube playlist / album by link")"
  read -r -p "$(_ "Dán link playlist / album vào đây: " "Paste the playlist / album link here: ")" url
  if [ -z "$url" ]; then
    log_err "$(_ "Link rỗng." "Link is empty.")"
    return 0
  fi
  log_info "$(_ "Đang tải playlist, bài lỗi sẽ bị bỏ qua và tiếp tục bài sau..." "Downloading playlist, failed tracks will be skipped and the next track will continue...")"
  if download_playlist "$url"; then
    log_ok "$(_ "Tải playlist xong. File lưu ở: " "Playlist downloaded. Files saved in: ")$MUSIC_DIR"
  else
    log_warn "$(_ "Tải playlist xong một phần (có bài lỗi đã bị bỏ qua). Bài thành công vẫn ở trong " "Playlist partly downloaded (failed tracks were skipped). Successful tracks are still in ")$MUSIC_DIR"
  fi
}

menu_quality() {
  echo ""
  echo "$(_ "Chất lượng MP3 hiện tại: " "Current MP3 quality: ")$(get_quality)"
  echo "1. 128K $(_ "(nhẹ, tiết kiệm dung lượng)" "(light, saves space)")"
  echo "2. 192K"
  echo "3. 320K $(_ "(mặc định, chất lượng cao)" "(default, high quality)")"
  echo "4. 0 - $(_ "tốt nhất có thể" "best available")"
  echo "0. $(_ "Quay lại" "Back")"
  read -r -p "$(_ "Chọn [0-4]: " "Choose [0-4]: ")" c
  case "$c" in
    1) set_quality "128K" ;;
    2) set_quality "192K" ;;
    3) set_quality "320K" ;;
    4) set_quality "0" ;;
    0) return 0 ;;
    *) log_err "$(_ "Lựa chọn không hợp lệ." "Invalid choice.")" ;;
  esac
}

# Nhạc có thể nằm ở nhiều chỗ: file tải trước khi cấp quyền storage thì ở
# ~/music, sau khi cấp quyền thì ở ~/storage/music. Vì vậy mục 6/7 phải tìm
# ở tất cả các thư mục nhạc, không chỉ thư mục tải mặc định.
# Music can live in several places: files downloaded before storage permission
# was granted are in ~/music, after granting it they are in ~/storage/music.
# So items 6/7 must search all music folders, not just the default download folder.
# music_dirs: in mỗi thư mục nhạc đang có, mỗi đường dẫn thật chỉ 1 lần
# (~/storage/music là symlink tới /sdcard/Music, nên phải khử trùng).
music_dirs() {
  local d canon seen=""
  for d in "$HOME/storage/music" "$HOME/music" "$HOME/storage/shared/Music"; do
    [ -d "$d" ] || continue
    canon="$(readlink -f "$d" 2>/dev/null || printf "%s" "$d")"
    case " $seen " in
      *" $canon "*) continue ;;
    esac
    seen="$seen $canon"
    printf "%s\n" "$d"
  done
}

# find_mp3_files: in tất cả file MP3 trong mọi thư mục nhạc, mỗi file 1 dòng.
# Dùng find -L vì ~/storage/music là symlink: find thường không đi vào
# thư mục bắt đầu là symlink nên sẽ đếm được 0 file dù nhạc vẫn ở đó.
# find_mp3_files: print every MP3 file in every music folder, one per line.
# Uses find -L because ~/storage/music is a symlink: plain find does not
# descend into a starting point that is a symlink, so it would count 0 files
# even though the music is there.
find_mp3_files() {
  local d
  while IFS= read -r d; do
    find -L "$d" -type f -iname '*.mp3' 2>/dev/null
  done <<EOF
$(music_dirs)
EOF
}

# newest_mp3: file MP3 mới nhất trong mọi thư mục nhạc (so bằng mtime qua stat)
# newest_mp3: the newest MP3 file across all music folders (by mtime via stat)
newest_mp3() {
  local f mt best="" best_mt=0
  while IFS= read -r f; do
    mt="$(stat -c %Y "$f" 2>/dev/null || echo 0)"
    case "$mt" in ''|*[!0-9]*) mt=0 ;; esac
    if [ "$mt" -ge "$best_mt" ]; then best_mt="$mt"; best="$f"; fi
  done <<EOF
$(find_mp3_files)
EOF
  [ -n "$best" ] && printf "%s" "$best"
}

# Đổi byte sang dạng đọc được, không dùng numfmt (không phải máy nào cũng có)
# Format bytes as human-readable, without numfmt (not available everywhere)
human_size() {
  awk -v b="$1" 'BEGIN {
    if (b < 1024) { printf "%dB", b; exit }
    if (b < 1048576) { printf "%.1fK", b/1024; exit }
    if (b < 1073741824) { printf "%.1fM", b/1048576; exit }
    printf "%.2fG", b/1073741824
  }'
}

menu_list_music() {
  echo ""
  ensure_dirs
  local count
  count="$(find_mp3_files | wc -l | tr -d ' ')"
  echo "$(_ "Thư mục tải mặc định: " "Default download folder: ")$MUSIC_DIR"
  local d c
  while IFS= read -r d; do
    c="$(find -L "$d" -type f -iname '*.mp3' 2>/dev/null | wc -l | tr -d ' ')"
    echo "  $d: $c $(_ "file" "files")"
  done <<EOF
$(music_dirs)
EOF
  echo "$(_ "Tổng số file MP3: " "Total MP3 files: ")$count"
  if [ "$count" -gt 0 ]; then
    # du phải theo symlink (~/storage/music là symlink), không thì nó báo 0
    # du must follow the symlink (~/storage/music is a symlink), or it reports 0
    du -shL "$MUSIC_DIR" 2>/dev/null || du -sh "$MUSIC_DIR" 2>/dev/null || true
    echo ""
    # find trên Termux không có -printf (GNU find), nên liệt kê bằng -print
    # rồi lấy dung lượng bằng stat, không dùng -printf hay numfmt.
    # Termux find has no -printf (GNU find), so list with -print and get
    # sizes with stat instead of -printf or numfmt.
    local tmp
    tmp="$(mktemp)"
    find_mp3_files | while IFS= read -r f; do
      local sz
      sz="$(stat -c %s "$f" 2>/dev/null || wc -c < "$f" 2>/dev/null | tr -d ' ')"
      [ -n "$sz" ] && printf "%s\t%s\n" "$sz" "$f"
    done > "$tmp"
    sort -nr "$tmp" | head -n 50 | while IFS="$(printf '\t')" read -r size path; do
      printf "%8s  %s\n" "$(human_size "$size")" "$(basename "$path")"
    done
    rm -f "$tmp"
    if [ "$count" -gt 50 ]; then
      echo "... $(_ "và " "and ")$((count - 50)) $(_ "file khác" "more files")"
    fi
  else
    log_info "$(_ "Chưa có file MP3 nào. Tải nhạc ở mục 1, hàng đợi ở mục 2, hoặc tìm kiếm ở mục 3." "No MP3 files yet. Download music in item 1, the queue in item 2, or search in item 3.")"
  fi
}

menu_open_dir() {
  ensure_dirs
  echo ""
  log_info "$(_ "Thư mục tải mặc định: " "Default download folder: ")$MUSIC_DIR"
  local count
  count="$(find_mp3_files | wc -l | tr -d ' ')"
  local d c
  while IFS= read -r d; do
    c="$(find -L "$d" -type f -iname '*.mp3' 2>/dev/null | wc -l | tr -d ' ')"
    echo "  $d: $c $(_ "file" "files")"
    ls -lh "$d" 2>/dev/null | tail -n +2 | head -n 10
  done <<EOF
$(music_dirs)
EOF
  echo "$(_ "Tổng số file MP3: " "Total MP3 files: ")$count"
  # termux-open chỉ mở được file, không mở được thư mục trên Android,
  # nên gọi termux-open "$MUSIC_DIR" sẽ lặng lẽ thất bại và không làm gì.
  # Vì vậy phải kiểm tra mã trả về, nếu thất bại thì báo rõ và mở file
  # MP3 mới nhất thay thế (file thì termux-open mở được).
  # termux-open can only open files, not folders on Android, so calling it
  # on "$MUSIC_DIR" fails silently and does nothing. Check its exit code,
  # report it clearly, and offer to open the newest MP3 file instead
  # (termux-open can open a file).
  if command -v termux-open >/dev/null 2>&1; then
    if termux-open "$MUSIC_DIR" 2>/dev/null; then
      log_ok "$(_ "Đã mở thư mục nhạc." "Opened the music folder.")"
      return 0
    fi
    log_warn "$(_ "termux-open không mở được thư mục trên Android (nó chỉ mở được file). Mở bằng app Files của máy: Files > Nhạc (Music), hoặc tới đường dẫn trên." "termux-open cannot open a folder on Android (it only opens files). Open it with your Files app: Files > Music, or go to the path above.")"
  else
    echo "$(_ "Chưa có termux-open (cần app Termux:API). Mở bằng trình quản lý file của máy: Files > Nhạc (Music), hoặc tới đường dẫn trên." "termux-open is not available (needs the Termux:API app). Open it with your file manager: Files > Music, or go to the path above.")"
    echo "$(_ "Hoặc trong Termux gõ: " "Or in Termux run: ")cd \"$MUSIC_DIR\" && ls -lh"
    return 0
  fi
  if [ "$count" -gt 0 ]; then
    local newest
    newest="$(newest_mp3)"
    if [ -n "$newest" ]; then
      echo ""
      log_info "$(_ "File mới nhất: " "Newest file: ")$(basename "$newest")"
      read -r -p "$(_ "Mở file này bằng trình phát nhạc? [y/N]: " "Open this file with your music player? [y/N]: ")" ans
      case "$ans" in
        y|Y)
          if termux-open "$newest" 2>/dev/null; then
            log_ok "$(_ "Đã mở file." "Opened the file.")"
          else
            log_err "$(_ "Không mở được file này." "Could not open this file.")"
          fi
          ;;
        *) log_info "$(_ "Đã hủy mở file." "Cancelled opening the file.")" ;;
      esac
    fi
  fi
}

menu_deps() {
  echo ""
  echo "1. $(_ "Kiểm tra phụ thuộc" "Check dependencies")"
  echo "2. $(_ "Cài đặt / cập nhật yt-dlp và ffmpeg" "Install / update yt-dlp and ffmpeg")"
  echo "0. $(_ "Quay lại" "Back")"
  read -r -p "$(_ "Chọn [0-2]: " "Choose [0-2]: ")" c
  case "$c" in
    1)
      if check_deps; then
        log_ok "$(_ "Đã đủ: yt-dlp, ffmpeg, python3, curl." "All set: yt-dlp, ffmpeg, python3, curl.")"
        yt-dlp --version 2>/dev/null
        ffmpeg -version 2>/dev/null | head -n1
      else
        log_warn "$(_ "Thiếu phụ thuộc, chọn 2 để cài." "Some dependencies are missing, choose 2 to install.")"
      fi
      ;;
    2) install_deps ;;
    0) return 0 ;;
    *) log_err "$(_ "Lựa chọn không hợp lệ." "Invalid choice.")" ;;
  esac
}

menu_change_language() {
  echo ""
  echo "$(_ "Ngôn ngữ hiện tại: " "Current language: ")$LANG"
  ask_language
}

menu_uninstall() {
  echo ""
  log_warn "$(_ "Gỡ lệnh mp3 sẽ xóa lệnh khỏi máy, không xóa nhạc đã tải." "Uninstalling the mp3 command will remove the command from your device, not your downloaded music.")"
  read -r -p "$(_ "Bạn có chắc muốn gỡ lệnh mp3? [y/N]: " "Are you sure you want to uninstall the mp3 command? [y/N]: ")" ans
  case "$ans" in
    y|Y) ;;
    *) log_info "$(_ "Đã hủy gỡ cài đặt." "Uninstall cancelled.")"; return 0 ;;
  esac
  if [ -x "$HOME/.local/bin/go-mp3" ]; then
    exec "$HOME/.local/bin/go-mp3"
  elif [ -x "${PREFIX:-/data/data/com.termux/files/usr}/bin/go-mp3" ]; then
    exec "${PREFIX:-/data/data/com.termux/files/usr}/bin/go-mp3"
  elif [ -x "${PREFIX:-/data/data/com.termux/files/usr}/bin/go-nhac" ]; then
    exec "${PREFIX:-/data/data/com.termux/files/usr}/bin/go-nhac"
  elif [ -x "$HOME/go-mp3" ]; then
    exec "$HOME/go-mp3"
  else
    rm -f "$HOME/.local/bin/mp3" "$HOME/.local/bin/nhac" "$HOME/.local/bin/music_menu.sh" "$HOME/.local/bin/go-mp3" "$HOME/.local/bin/go-nhac" "${PREFIX:-/data/data/com.termux/files/usr}/bin/mp3" "${PREFIX:-/data/data/com.termux/files/usr}/bin/nhac" "${PREFIX:-/data/data/com.termux/files/usr}/bin/music_menu.sh" "${PREFIX:-/data/data/com.termux/files/usr}/bin/go-mp3" "${PREFIX:-/data/data/com.termux/files/usr}/bin/go-nhac" "$HOME/music_menu.sh" 2>/dev/null
    if command -v mp3 >/dev/null 2>&1; then
      log_err "$(_ "Chưa gỡ hết, vẫn còn lệnh mp3 ở: " "Not fully uninstalled, mp3 is still at: ")$(command -v mp3)"
    else
      log_ok "$(_ "Đã gỡ xong lệnh mp3." "mp3 command uninstalled.")"
    fi
  fi
}

show_menu() {
  clear
  show_logo
  echo "=============================="
  echo "$(_ "Nhạc lưu ở: " "Music saved in: ")$MUSIC_DIR"
  echo "$(_ "Chất lượng: " "Quality: ")$(get_quality)"
  echo ""
  echo "1. $(_ "Tải nhạc theo link (YouTube / SoundCloud — video, Shorts, playlist)" "Download music by link (YouTube / SoundCloud — video, Shorts, playlist)")"
  echo "2. $(_ "Hàng đợi tải về" "Download queue") ($(queue_count) $(_ "link đang chờ" "link(s) waiting"))"
  echo "3. $(_ "Tìm kiếm nhạc trên YouTube và tải" "Search music on YouTube and download")"
  echo "4. $(_ "Tải playlist YouTube / album theo link" "Download a YouTube playlist / album by link")"
  echo "5. $(_ "Chọn chất lượng MP3 mặc định" "Choose default MP3 quality")"
  echo "6. $(_ "Xem danh sách nhạc đã tải" "View downloaded music")"
  echo "7. $(_ "Mở thư mục nhạc đã tải" "Open the downloaded music folder")"
  echo "8. $(_ "Kiểm tra / cài đặt / cập nhật yt-dlp và ffmpeg" "Check / install / update yt-dlp and ffmpeg")"
  echo "9. $(_ "Đổi ngôn ngữ / Change language" "Change language / Đổi ngôn ngữ")"
  echo "10. $(_ "Kiểm tra & cập nhật phiên bản mới" "Check for & install updates")"
  echo "11. $(_ "Gỡ cài đặt lệnh mp3" "Uninstall the mp3 command")"
  echo "e. $(_ "Thoát" "Exit")"
  echo ""
}

print_help() {
  show_logo
  echo ""
  echo "mp3 v$APP_VERSION - Tải nhạc MP3 trên Termux / Download MP3 on Termux"
  echo ""
  echo "Cách dùng / Usage:"
  echo "  mp3                  Mở menu / Open the menu"
  echo "  mp3 --help           Hiện trợ giúp này / Show this help"
  echo "  mp3 --version        Hiện phiên bản / Show version"
  echo "  mp3 --uninstall      Gỡ lệnh mp3 / Uninstall the mp3 command"
  echo "  mp3 --lang vi        Đặt ngôn ngữ Tiếng Việt / Set Vietnamese"
  echo "  mp3 --lang en        Đặt ngôn ngữ English / Set English"
  echo "  mp3 --check-update   Kiểm tra phiên bản mới / Check for updates"
  echo "  mp3 --update         Cập nhật lên bản mới nhất / Update to the latest version"
  echo "  mp3 --clear-cache    Xóa cache phiên bản rồi kiểm tra lại / Clear version cache and check again"
  echo "  mp3 <link>           Tải ngay 1 link (YouTube / SoundCloud) / Download 1 link now"
  echo "  mp3 --queue          Xem hàng đợi tải về / Show the download queue"
  echo "  mp3 --queue-add <link>  Thêm 1 link vào hàng đợi / Add 1 link to the queue"
  echo "  mp3 --queue-download Tải tất cả trong hàng đợi / Download everything in the queue"
  echo "  mp3 --queue-clear    Xóa toàn bộ hàng đợi / Clear the whole queue"
  echo ""
  echo "Nhạc lưu ở / Music saved in: $MUSIC_DIR"
  echo "Repo: https://github.com/$REPO"
  echo "Landing page: https://khahdihdz.github.io/music-termux/"
}

main() {
  # --help / --version: không hỏi ngôn ngữ, hiện song ngữ luôn
  case "${1:-}" in
    --help|-h) print_help; exit 0 ;;
    --version|-v) echo "mp3 v$APP_VERSION"; exit 0 ;;
  esac

  ensure_language
  ensure_dirs

  # Lệnh trực tiếp, không mở menu / Direct commands, no menu
  case "${1:-}" in
    --uninstall) menu_uninstall; exit 0 ;;
    --clear-cache) clear_version_cache; check_update manual; exit $? ;;
    --check-update) check_update manual; exit $? ;;
    --update)
      remote_ver="$(get_remote_version)" || { log_err "$(_ "Không kiểm tra được cập nhật (không có mạng hoặc GitHub chưa phản hồi). Thử lại sau." "Could not check for updates (no network or GitHub did not respond). Try again later.")"; exit 1; }
      if version_is_newer "$APP_VERSION" "$remote_ver"; then do_update "$remote_ver"; exit $?; else log_ok "$(_ "Bạn đang dùng bản mới nhất: " "You are using the latest version: ")$APP_VERSION"; exit 0; fi
      ;;
    --queue) queue_show; exit 0 ;;
    --queue-add)
      if [ -z "${2:-}" ]; then log_err "mp3 --queue-add <link>"; exit 1; fi
      queue_add_url "$2"; exit $?
      ;;
    --queue-download|--queue-run) queue_process; exit $? ;;
    --queue-clear) queue_clear; exit 0 ;;
    --lang)
      case "${2:-}" in
        vi|en) LANG="$2"; save_config; log_ok "$(_ "Đã đặt ngôn ngữ: Tiếng Việt" "Language set: English")"; exit 0 ;;
        *) log_err "mp3 --lang vi | mp3 --lang en"; exit 1 ;;
      esac
      ;;
    *zingmp3*|*zing.mp3*|*nhaccuatui*|*nct*)
      unsupported_source_message
      exit 1
      ;;
    http*|*youtube.com*|*youtu.be*|*soundcloud.com*)
      if ! check_deps; then
        log_err "$(_ "Thiếu yt-dlp hoặc ffmpeg. Chạy: mp3 rồi chọn mục 8 để cài." "Missing yt-dlp or ffmpeg. Run: mp3, then choose item 8 to install.")"
        exit 1
      fi
      download_link "$1"
      exit $?
      ;;
    "") ;;
    *) print_help; exit 1 ;;
  esac

  if ! check_deps; then
    log_warn "$(_ "Chưa đủ phụ thuộc (yt-dlp / ffmpeg). Vào mục 8 để cài đặt." "Some dependencies are missing (yt-dlp / ffmpeg). Open item 8 to install them.")"
    echo ""
  fi

  # Tự động kiểm tra cập nhật khi mở menu (tối đa 1 lần/ngày, không mạng thì bỏ qua lặng lẽ)
  # Auto-check for updates when opening the menu (at most once a day, silently skipped offline)
  check_update auto

  while true; do
    show_menu
    read -r -p "$(_ "Chọn [1-11, e]: " "Choose [1-11, e]: ")" choice
    case "$choice" in
      1) menu_download_link; pause ;;
      2) menu_queue; pause ;;
      3) menu_search_youtube; pause ;;
      4) menu_download_playlist; pause ;;
      5) menu_quality; pause ;;
      6) menu_list_music; pause ;;
      7) menu_open_dir; pause ;;
      8) menu_deps; pause ;;
      9) menu_change_language; pause ;;
      10) menu_check_update; pause ;;
      11) menu_uninstall; pause ;;
      e|E|12) log_info "$(_ "Tạm biệt." "Goodbye.")"; exit 0 ;;
      *) log_err "$(_ "Lựa chọn không hợp lệ, chọn 1-11 hoặc e." "Invalid choice, choose 1-11 or e.")"; sleep 1 ;;
    esac
  done
}

main "$@"
