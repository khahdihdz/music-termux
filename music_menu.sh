#!/usr/bin/env bash
# nhac - Menu Termux tải nhạc MP3 từ YouTube, Zing MP3, NhacCuaTui, SoundCloud
# Repo: khahdihdz/music-termux
# Chạy bằng lệnh ngắn: nhac (sau khi cài bằng install.sh)
# Không root. Chỉ cần yt-dlp + ffmpeg + python3.
set -o pipefail

APP_NAME="nhac"
APP_VERSION="1.0.0"
REPO="khahdihdz/music-termux"
RAW_BASE="https://raw.githubusercontent.com/khahdihdz/music-termux/main"

# Thư mục nhạc: ưu tiên ~/storage/music (cần termux-setup-storage), fallback ~/music
if [ -d "$HOME/storage" ]; then
  MUSIC_DIR="$HOME/storage/music"
else
  MUSIC_DIR="$HOME/music"
fi
CONFIG_DIR="$HOME/.config/nhac"
CONFIG_FILE="$CONFIG_DIR/config"
DEFAULT_QUALITY="320K"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log_ok()   { printf "${GREEN}[✓] %s${NC}\n" "$*"; }
log_err()  { printf "${RED}[✗] %s${NC}\n" "$*"; }
log_info() { printf "${CYAN}[i] %s${NC}\n" "$*"; }
log_warn() { printf "${YELLOW}[!] %s${NC}\n" "$*"; }

pause() {
  echo ""
  read -r -p "Nhấn Enter để quay lại menu..." _dummy
}

ensure_dirs() {
  mkdir -p "$MUSIC_DIR" "$CONFIG_DIR" 2>/dev/null
  if [ ! -f "$CONFIG_FILE" ]; then
    printf "QUALITY=%s\n" "$DEFAULT_QUALITY" > "$CONFIG_FILE"
  fi
}

get_quality() {
  local q=""
  if [ -f "$CONFIG_FILE" ]; then
    q="$(grep -E '^QUALITY=' "$CONFIG_FILE" 2>/dev/null | cut -d= -f2 | head -n1)"
  fi
  if [ -z "$q" ]; then q="$DEFAULT_QUALITY"; fi
  printf "%s" "$q"
}

set_quality() {
  local q="$1"
  printf "QUALITY=%s\n" "$q" > "$CONFIG_FILE"
  log_ok "Đã đặt chất lượng mặc định: $q"
}

check_deps() {
  local missing=0
  for cmd in yt-dlp ffmpeg python3 curl; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
      log_err "Thiếu: $cmd"
      missing=1
    fi
  done
  if [ "$missing" -eq 1 ]; then
    return 1
  fi
  return 0
}

install_deps() {
  log_info "Đang cài đặt phụ thuộc: python, ffmpeg, yt-dlp..."
  if command -v pkg >/dev/null 2>&1; then
    pkg update -y
    pkg install -y python ffmpeg curl
  else
    log_warn "Không tìm thấy pkg (không phải Termux). Hãy tự cài python3, ffmpeg, curl."
  fi
  if command -v pip >/dev/null 2>&1; then
    pip install -U yt-dlp
  elif command -v pip3 >/dev/null 2>&1; then
    pip3 install -U yt-dlp
  else
    log_err "Không tìm thấy pip. Cài python rồi chạy lại."
    return 1
  fi
  if check_deps; then
    log_ok "Đã đủ phụ thuộc."
  else
    log_err "Vẫn thiếu phụ thuộc. Chạy lại mục 8 để xem thiếu gì."
    return 1
  fi
}

# Lệnh yt-dlp chung: chỉ lấy audio, chuyển sang MP3, không giữ video
download_audio() {
  local url="$1"
  local quality
  quality="$(get_quality)"
  ensure_dirs
  yt-dlp \
    -f bestaudio \
    --extract-audio --audio-format mp3 --audio-quality "$quality" \
    --embed-metadata --embed-thumbnail --add-metadata \
    --force-ipv4 --socket-timeout 30 --retries 3 --no-warnings \
    --no-keep-video \
    --output "$MUSIC_DIR/%(title).100B [%(id)s].%(ext)s" \
    "$url"
}

download_playlist() {
  local url="$1"
  local quality
  quality="$(get_quality)"
  ensure_dirs
  yt-dlp \
    -f bestaudio \
    --extract-audio --audio-format mp3 --audio-quality "$quality" \
    --embed-metadata --embed-thumbnail --add-metadata \
    --force-ipv4 --socket-timeout 30 --retries 3 --no-warnings \
    --no-keep-video --yes-playlist --ignore-errors \
    --output "$MUSIC_DIR/%(playlist_title).80B/%(title).100B [%(id)s].%(ext)s" \
    "$url"
}

is_zing_nct() {
  case "$1" in
    *zingmp3*|*zing.mp3*|*nhaccuatui*|*nct*) return 0 ;;
    *) return 1 ;;
  esac
}

# Tải theo link, có fallback sang YouTube nếu Zing MP3 / NhacCuaTui chặn
download_link_with_fallback() {
  local url="$1"
  local is_playlist=0
  case "$url" in
    *list=*|*playlist*|*album*) is_playlist=1 ;;
  esac

  if [ "$is_playlist" -eq 1 ]; then
    log_info "Đang tải playlist / album..."
    if download_playlist "$url"; then
      log_ok "Tải playlist xong. File lưu ở: $MUSIC_DIR"
    else
      log_err "Tải playlist lỗi một phần hoặc toàn bộ. Các bài lỗi đã bị bỏ qua, bài thành công vẫn ở trong $MUSIC_DIR"
    fi
    return 0
  fi

  log_info "Đang tải..."
  if download_audio "$url"; then
    log_ok "Tải xong. File lưu ở: $MUSIC_DIR"
    return 0
  fi

  log_err "Tải link gốc thất bại."
  if is_zing_nct "$url"; then
    local title=""
    title="$(yt-dlp --no-warnings --get-title "$url" 2>/dev/null | head -n1)"
    if [ -z "$title" ]; then
      log_err "Không lấy được tên bài từ link Zing MP3 / NhacCuaTui nên không fallback được."
      return 1
    fi
    echo ""
    log_warn "Tìm thấy tên bài: $title"
    log_info "Muốn tìm bản này trên YouTube để tải thay không?"
    read -r -p "Tìm trên YouTube và tải? [y/N]: " ans
    case "$ans" in
      y|Y)
        log_info "Đang tìm trên YouTube: $title"
        if download_audio "ytsearch1:$title"; then
          log_ok "Tải bản YouTube xong. File lưu ở: $MUSIC_DIR"
          return 0
        else
          log_err "Tải bản YouTube cũng thất bại."
          return 1
        fi
        ;;
      *)
        log_info "Đã hủy fallback."
        return 1
        ;;
    esac
  fi
  return 1
}

menu_download_link() {
  echo ""
  log_info "Tải nhạc theo link (Zing MP3 / NhacCuaTui / SoundCloud / YouTube)"
  read -r -p "Dán link vào đây: " url
  if [ -z "$url" ]; then
    log_err "Link rỗng."
    return 0
  fi
  download_link_with_fallback "$url"
}

menu_download_youtube() {
  echo ""
  log_info "Tải nhạc từ YouTube theo link video / Shorts (tự chuyển sang MP3, không lưu video)"
  read -r -p "Dán link YouTube vào đây: " url
  if [ -z "$url" ]; then
    log_err "Link rỗng."
    return 0
  fi
  case "$url" in
    *youtube.com*|*youtu.be*|*music.youtube.com*) ;;
    *)
      log_warn "Link này không giống link YouTube, vẫn thử tải."
      ;;
  esac
  log_info "Đang tải audio từ YouTube..."
  if download_audio "$url"; then
    log_ok "Tải xong. File MP3 lưu ở: $MUSIC_DIR"
  else
    log_err "Tải thất bại. Kiểm tra lại link, video có đang live không, hoặc mạng có ổn không."
  fi
}

menu_search_youtube() {
  echo ""
  log_info "Tìm kiếm nhạc trên YouTube và tải"
  read -r -p "Nhập tên bài + ca sĩ (VD: See Tình Hoàng Thùy Linh): " query
  if [ -z "$query" ]; then
    log_err "Tên bài rỗng."
    return 0
  fi
  if ! command -v yt-dlp >/dev/null 2>&1; then
    log_err "Chưa có yt-dlp. Vào mục 8 để cài đặt."
    return 0
  fi
  log_info "Đang tìm trên YouTube: $query"
  local tmp
  tmp="$(mktemp)"
  # Một lần gọi duy nhất, mỗi dòng: id|title|duration|channel
  yt-dlp --flat-playlist --no-warnings \
    --print "%(id)s|%(title)s|%(duration_string)s|%(channel)s" \
    "ytsearch10:$query" > "$tmp" 2>/dev/null
  if [ ! -s "$tmp" ]; then
    log_err "Không tìm thấy kết quả. Thử tên khác hoặc kiểm tra mạng."
    rm -f "$tmp"
    return 0
  fi
  echo ""
  echo "Kết quả tìm kiếm:"
  local i=0
  local ids=()
  while IFS='|' read -r vid vtitle vdur vchan; do
    [ -z "$vid" ] && continue
    i=$((i + 1))
    ids+=("$vid")
    printf "%2d. %s\n    Kênh: %s | Thời lượng: %s | ID: %s\n" "$i" "$vtitle" "$vchan" "$vdur" "$vid"
  done < "$tmp"
  rm -f "$tmp"
  if [ "$i" -eq 0 ]; then
    log_err "Không có kết quả hợp lệ."
    return 0
  fi
  echo ""
  read -r -p "Chọn số để tải (VD: 1 3, hoặc all để tải hết, 0 để hủy): " choice
  if [ "$choice" = "0" ] || [ -z "$choice" ]; then
    log_info "Đã hủy."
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
        ''|*[!0-9]*) log_warn "Bỏ qua lựa chọn không hợp lệ: $n"; continue ;;
      esac
      if [ "$n" -lt 1 ] || [ "$n" -gt "${#ids[@]}" ]; then
        log_warn "Bỏ qua số ngoài danh sách: $n"
        continue
      fi
      local vid="${ids[$((n - 1))]}"
      if download_audio "https://www.youtube.com/watch?v=$vid"; then ok=$((ok + 1)); else fail=$((fail + 1)); fi
    done
  fi
  echo ""
  log_ok "Tải xong: thành công $ok, thất bại $fail. File lưu ở: $MUSIC_DIR"
}

menu_download_playlist() {
  echo ""
  log_info "Tải playlist YouTube / album Zing MP3 / NhacCuaTui theo link"
  read -r -p "Dán link playlist / album vào đây: " url
  if [ -z "$url" ]; then
    log_err "Link rỗng."
    return 0
  fi
  log_info "Đang tải playlist, bài lỗi sẽ bị bỏ qua và tiếp tục bài sau..."
  if download_playlist "$url"; then
    log_ok "Tải playlist xong. File lưu ở: $MUSIC_DIR"
  else
    log_warn "Tải playlist xong một phần (có bài lỗi đã bị bỏ qua). Bài thành công vẫn ở trong $MUSIC_DIR"
  fi
}

menu_quality() {
  echo ""
  echo "Chất lượng MP3 hiện tại: $(get_quality)"
  echo "1. 128K (nhẹ, tiết kiệm dung lượng)"
  echo "2. 192K"
  echo "3. 320K (mặc định, chất lượng cao)"
  echo "4. 0 - tốt nhất có thể"
  echo "0. Quay lại"
  read -r -p "Chọn [0-4]: " c
  case "$c" in
    1) set_quality "128K" ;;
    2) set_quality "192K" ;;
    3) set_quality "320K" ;;
    4) set_quality "0" ;;
    0) return 0 ;;
    *) log_err "Lựa chọn không hợp lệ." ;;
  esac
}

menu_list_music() {
  echo ""
  ensure_dirs
  local count
  count="$(find "$MUSIC_DIR" -type f -iname '*.mp3' 2>/dev/null | wc -l)"
  echo "Thư mục nhạc: $MUSIC_DIR"
  echo "Số file MP3: $count"
  if [ "$count" -gt 0 ]; then
    du -sh "$MUSIC_DIR" 2>/dev/null
    echo ""
    find "$MUSIC_DIR" -type f -iname '*.mp3' -printf '%s\t%p\n' 2>/dev/null | sort -nr | head -n 50 | while IFS="$(printf '\t')" read -r size path; do
      printf "%8s  %s\n" "$(numfmt --to=iec "$size" 2>/dev/null || echo "${size}B")" "$(basename "$path")"
    done
    if [ "$count" -gt 50 ]; then
      echo "... và $((count - 50)) file khác"
    fi
  else
    log_info "Chưa có file MP3 nào. Tải nhạc ở mục 1, 2 hoặc 3."
  fi
}

menu_open_dir() {
  ensure_dirs
  log_info "Thư mục nhạc: $MUSIC_DIR"
  if command -v termux-open >/dev/null 2>&1; then
    termux-open "$MUSIC_DIR" 2>/dev/null && log_ok "Đã mở thư mục nhạc."
  else
    echo "Mở bằng trình quản lý file của máy, tới đường dẫn trên."
    echo "Hoặc trong Termux gõ: cd \"$MUSIC_DIR\" && ls -lh"
  fi
}

menu_deps() {
  echo ""
  echo "1. Kiểm tra phụ thuộc"
  echo "2. Cài đặt / cập nhật yt-dlp và ffmpeg"
  echo "0. Quay lại"
  read -r -p "Chọn [0-2]: " c
  case "$c" in
    1)
      if check_deps; then
        log_ok "Đã đủ: yt-dlp, ffmpeg, python3, curl."
        yt-dlp --version 2>/dev/null
        ffmpeg -version 2>/dev/null | head -n1
      else
        log_warn "Thiếu phụ thuộc, chọn 2 để cài."
      fi
      ;;
    2) install_deps ;;
    0) return 0 ;;
    *) log_err "Lựa chọn không hợp lệ." ;;
  esac
}

menu_uninstall() {
  echo ""
  log_warn "Gỡ lệnh nhac sẽ xóa lệnh khỏi máy, không xóa nhạc đã tải."
  read -r -p "Bạn có chắc muốn gỡ lệnh nhac? [y/N]: " ans
  case "$ans" in
    y|Y) ;;
    *) log_info "Đã hủy gỡ cài đặt."; return 0 ;;
  esac
  if [ -x "$PREFIX/bin/go-nhac" ]; then
    exec "$PREFIX/bin/go-nhac"
  elif [ -x "$HOME/go-nhac" ]; then
    exec "$HOME/go-nhac"
  else
    # Fallback nếu không có file go-nhac: tự xóa lệnh
    rm -f "$PREFIX/bin/nhac" "$PREFIX/bin/music_menu.sh" "$PREFIX/bin/go-nhac" "$HOME/music_menu.sh" 2>/dev/null
    if command -v nhac >/dev/null 2>&1; then
      log_err "Chưa gỡ hết, vẫn còn lệnh nhac ở: $(command -v nhac)"
    else
      log_ok "Đã gỡ xong lệnh nhac."
    fi
  fi
}

show_menu() {
  clear
  echo "=============================="
  echo "  NHAC - Tải nhạc MP3 Termux"
  echo "  v$APP_VERSION | $REPO"
  echo "=============================="
  echo "Nhạc lưu ở: $MUSIC_DIR"
  echo "Chất lượng: $(get_quality)"
  echo ""
  echo "1. Tải nhạc theo link (Zing MP3 / NhacCuaTui / SoundCloud)"
  echo "2. Tải nhạc từ YouTube theo link video / Shorts"
  echo "3. Tìm kiếm nhạc trên YouTube và tải"
  echo "4. Tải playlist YouTube / album theo link"
  echo "5. Chọn chất lượng MP3 mặc định"
  echo "6. Xem danh sách nhạc đã tải"
  echo "7. Mở thư mục nhạc đã tải"
  echo "8. Kiểm tra / cài đặt / cập nhật yt-dlp và ffmpeg"
  echo "9. Gỡ cài đặt lệnh nhac"
  echo "10. Thoát"
  echo ""
}

print_help() {
  echo "nhac v$APP_VERSION - Tải nhạc MP3 trên Termux"
  echo ""
  echo "Cách dùng:"
  echo "  nhac                  Mở menu"
  echo "  nhac --help           Hiện trợ giúp này"
  echo "  nhac --version        Hiện phiên bản"
  echo "  nhac --uninstall      Gỡ lệnh nhac"
  echo "  nhac <link>           Tải ngay 1 link (YouTube / Zing MP3 / NhacCuaTui)"
  echo ""
  echo "Nhạc lưu ở: $MUSIC_DIR"
  echo "Repo: https://github.com/$REPO"
}

main() {
  ensure_dirs

  # Lệnh trực tiếp, không mở menu
  case "${1:-}" in
    --help|-h) print_help; exit 0 ;;
    --version|-v) echo "nhac v$APP_VERSION"; exit 0 ;;
    --uninstall) menu_uninstall; exit 0 ;;
    http*|*youtube.com*|*youtu.be*|*zingmp3*|*nhaccuatui*|*soundcloud.com*)
      if ! check_deps; then
        log_err "Thiếu yt-dlp hoặc ffmpeg. Chạy: nhac rồi chọn mục 8 để cài."
        exit 1
      fi
      download_link_with_fallback "$1"
      exit $?
      ;;
    "") ;;
    *) print_help; exit 1 ;;
  esac

  if ! check_deps; then
    log_warn "Chưa đủ phụ thuộc (yt-dlp / ffmpeg). Vào mục 8 để cài đặt."
    echo ""
  fi

  while true; do
    show_menu
    read -r -p "Chọn [1-10]: " choice
    case "$choice" in
      1) menu_download_link; pause ;;
      2) menu_download_youtube; pause ;;
      3) menu_search_youtube; pause ;;
      4) menu_download_playlist; pause ;;
      5) menu_quality; pause ;;
      6) menu_list_music; pause ;;
      7) menu_open_dir; pause ;;
      8) menu_deps; pause ;;
      9) menu_uninstall; pause ;;
      10) log_info "Tạm biệt VXNQR."; exit 0 ;;
      *) log_err "Lựa chọn không hợp lệ, chọn 1-10."; sleep 1 ;;
    esac
  done
}

main "$@"
