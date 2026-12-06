# mp3 — Tải nhạc MP3 trên Termux / Download MP3 on Termux

[![Version](https://img.shields.io/badge/version-1.3.0-green)](VERSION)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-Termux%20%2F%20Android-blue)](#)

![MP3 Termux thumbnail](thumbnail.jpg)

> **Landing page:** https://khahdihdz.github.io/music-termux/
> **Trang giới thiệu:** https://khahdihdz.github.io/music-termux/

Menu Termux tải nhạc MP3 về máy từ **YouTube, SoundCloud**.
Video YouTube tự chuyển sang MP3, không lưu file video.
Song ngữ **Tiếng Việt / English** — lần đầu mở sẽ hỏi ngôn ngữ.

A Termux menu to download MP3 music from **YouTube and SoundCloud**.
YouTube videos auto-convert to MP3, no video file is saved.
Bilingual **Vietnamese / English** — it asks for your language on first run.

---

## 🇻🇳 Tiếng Việt

### Cài đặt 1 dòng

Chạy trong Termux:

```bash
curl -fsSL https://raw.githubusercontent.com/khahdihdz/music-termux/main/install.sh | bash
```

Sau đó gõ ở bất kỳ thư mục nào:

```bash
mp3
```

Lệnh `mp3` vẫn dùng được sau khi đóng mở lại Termux.
Lần đầu mở `mp3` sẽ hỏi ngôn ngữ: `1. Tiếng Việt` hoặc `2. English`.

Yêu cầu: Termux trên Android, không root. Chạy lần đầu:

```bash
termux-setup-storage
```

Nhạc lưu ở `~/storage/music` (chưa cấp quyền thì lưu ở `~/music`).

> **Đổi tên từ v1.1.0:** lệnh cũ `nhac` đổi thành `mp3`. Cài bản mới sẽ tự xóa lệnh `nhac` và `go-nhac` cũ.

### Gỡ cài đặt

Có cài thì phải có gỡ. Gõ 1 trong 3 cách, cả 3 làm cùng 1 việc:

```bash
go-mp3
```

```bash
mp3 --uninstall
```

```bash
curl -fsSL https://raw.githubusercontent.com/khahdihdz/music-termux/main/uninstall.sh | bash
```

Gỡ sẽ hỏi xác nhận trước. Mặc định **không xóa nhạc đã tải**, **không xóa yt-dlp và ffmpeg**. Chỉ xóa nhạc / phụ thuộc khi bạn chọn `y` ở câu hỏi riêng.

Cài lại bất cứ lúc nào bằng lệnh cài 1 dòng ở trên.

### Cách dùng

```bash
mp3                  # Mở menu
mp3 --help           # Trợ giúp (song ngữ)
mp3 --version        # Phiên bản
mp3 --uninstall      # Gỡ lệnh mp3
mp3 --lang vi        # Đặt ngôn ngữ Tiếng Việt
mp3 --lang en        # Đặt ngôn ngữ English
mp3 --check-update   # Kiểm tra phiên bản mới
mp3 --update         # Cập nhật lên bản mới nhất
mp3 --clear-cache    # Xóa cache phiên bản rồi kiểm tra lại
mp3 <link>           # Tải ngay 1 link, không mở menu
mp3 --queue          # Xem hàng đợi tải về
mp3 --queue-add <link> # Thêm 1 link vào hàng đợi
mp3 --queue-download # Tải tất cả trong hàng đợi
mp3 --queue-clear    # Xóa toàn bộ hàng đợi
```

### Tự động kiểm tra & cập nhật / Auto-check & update

- Mỗi lần mở menu `mp3`, script tự kiểm tra phiên bản mới trên GitHub, tối đa 1 lần/ngày. Không có mạng thì bỏ qua lặng lẽ, không làm phiền.
- Có bản mới sẽ hỏi `Cập nhật ngay? [y/N]` — chỉ cập nhật khi bạn gõ `y`, không tự cập nhật lén.
- Cập nhật xong, script tự mở lại bằng bản mới (không quay lại menu cũ). Bản cũ giữ số phiên bản cũ trong bộ nhớ, nên quay lại menu cũ sẽ vẫn hiện số cũ dù file trên đĩa đã mới — đó là lỗi đã sửa ở v1.2.2.
- **Zing MP3 / NhacCuaTui đã bỏ từ v1.2.12:** yt-dlp không có extractor cho NhacCuaTui, còn bài Zing chỉ dành cho tài khoản VIP nên 2 nguồn này không tải được. Dán link Zing / NCT vào mục 1 sẽ báo rõ "không còn được hỗ trợ" và hỏi có tìm bài đó trên YouTube ở mục 3 không; chạy `mp3 <link>` với link Zing / NCT cũng báo lỗi rõ ràng thay vì lỗi yt-dlp khó hiểu.
- **Lỗi `bash: .../usr/bin/mp3: No such file or directory` sau khi cập nhật lên 1.2.7+:** từ v1.2.7, lệnh `mp3` chuyển từ `$PREFIX/bin` sang `$HOME/.local/bin`. Cửa sổ Termux đang mở còn nhớ đường dẫn cũ trong bảng hash của bash, nên gõ `mp3` sẽ báo lỗi dù file mới đã có. Sửa bằng: `hash -r` rồi gõ lại `mp3` (hoặc đóng mở lại Termux). `hash -r` trong script cài đặt chỉ xóa hash của chính script, không xóa được hash của shell đang mở.
- **Bash `.../usr/bin/mp3: No such file or directory` error after updating to 1.2.7+:** since v1.2.7, the `mp3` command moved from `$PREFIX/bin` to `$HOME/.local/bin`. The open Termux window still remembers the old path in bash's hash table, so typing `mp3` fails even though the new file exists. Fix with: `hash -r` then type `mp3` again (or close and reopen Termux). `hash -r` inside the installer only clears the installer's own hash, not the open shell's.
- Từ v1.2.7, lệnh `mp3` được cài ở `$HOME/.local/bin` (trong `$HOME`), cập nhật không sinh file ngoài `$HOME`: file tạm dùng `$HOME/.cache/mp3`, `yt-dlp` cài bằng `pip --user` vào `$HOME/.local`, bản cũ ở `$PREFIX/bin` được xóa khi cập nhật. Sau khi cập nhật lên 1.2.7 lần đầu, đóng mở lại Termux một lần để `$HOME/.local/bin` vào PATH (đã thêm vào `~/.bashrc`). Ngoại lệ: `ffmpeg` / `python` cài bằng `pkg` là gói hệ thống, vẫn nằm ở `$PREFIX` vì không cài được vào `$HOME`.
- Nếu sau cập nhật menu vẫn hiện số cũ, kiểm tra file trên đĩa (không phải menu đang chạy): `grep APP_VERSION $(which mp3)` và `mp3 --version` trong một phiên Termux mới. Nếu file trên đĩa đã mới, chỉ cần thoát hẳn `mp3` rồi mở lại. Nếu file trên đĩa vẫn cũ, GitHub raw đang trả bản cũ do cache — chạy `mp3 --clear-cache` rồi `mp3 --update`. Từ v1.2.4, mọi lần kiểm tra và tải cập nhật đều dùng cache-buster `?cb=<thời gian>` và header `Cache-Control: no-cache`, kiểm tra tay luôn xóa cache phiên bản trước, cập nhật xong kiểm tra file trên đĩa và tải lại 1 lần sau 10 giây nếu vẫn cũ, không im lặng coi như cập nhật xong.
- Mục 6 (xem danh sách nhạc đã tải) liệt kê tên file + dung lượng, xếp theo dung lượng giảm dần, kể cả file trong thư mục con của playlist. Mục 7 (mở thư mục nhạc) hiện đường dẫn, số file và danh sách `ls -lh`; `termux-open` không mở được thư mục trên Android (nó chỉ mở được file) nên nếu mở thư mục thất bại sẽ báo rõ và hỏi có mở file MP3 mới nhất không.

### Auto-check & update / Tự động kiểm tra & cập nhật (EN)

- After a successful update, the script reopens with the new version (it does not return to the old menu). The old process keeps the old version number in memory, so returning to the old menu would still show the old number even though the file on disk is new — fixed in v1.2.2.
- If the menu still shows the old number after updating, check the file on disk (not the running menu): `grep APP_VERSION $(which mp3)` and `mp3 --version` in a fresh Termux session. If the file on disk is already new, just exit `mp3` completely and reopen it. If the file on disk is still old, GitHub raw is serving a cached old copy — run `mp3 --clear-cache`, then `mp3 --update`.
- Kiểm tra tay bất cứ lúc nào: mục **10. Kiểm tra & cập nhật phiên bản mới** trong menu, hoặc chạy `mp3 --check-update` / `mp3 --update`.
- Cập nhật chạy lại `install.sh` mới nhất: tải lại `music_menu.sh`, `mp3`, `go-mp3`, cập nhật yt-dlp, giữ nguyên nhạc đã tải và ngôn ngữ / chất lượng đã chọn.
- Phiên bản mới nhất luôn ở file `VERSION` trong repo.

Menu:

1. Tải nhạc theo link (YouTube / SoundCloud — video, Shorts, playlist) — gộp chung mục 1 và 2 cũ từ v1.3.0
2. Hàng đợi tải về (mới từ v1.3.0): thêm nhiều link trước, tải lần lượt sau; xem / thêm / xóa 1 link / xóa hết / tải tất cả
3. Tìm kiếm nhạc trên YouTube và tải (hiện 10 kết quả để chọn)
4. Tải playlist YouTube / album theo link
5. Chọn chất lượng MP3 mặc định: 128K / 192K / 320K / tốt nhất
6. Xem danh sách nhạc đã tải
7. Mở thư mục nhạc đã tải
8. Kiểm tra / cài đặt / cập nhật yt-dlp và ffmpeg
9. Đổi ngôn ngữ / Change language
10. Kiểm tra & cập nhật phiên bản mới
11. Gỡ cài đặt lệnh mp3
e. Thoát (gõ e, không cần nhập số)

### Tính năng

- Menu có logo MP3 khối (ASCII art) + nốt nhạc ♪ MP3 TERMUX ♫, hiện mỗi lần mở menu, lần đầu chạy và khi chạy `mp3 --help`.
- Chỉ tải audio, chuyển sang MP3 bằng yt-dlp + ffmpeg, không giữ file video, không để lại file `.webm` / `.part` thừa.
- Hỗ trợ link `youtube.com/watch?v=`, `youtu.be/`, `youtube.com/shorts/`, `youtube.com/playlist?list=`, `music.youtube.com`.
- Tìm kiếm YouTube: `ytsearch10:<tên bài + ca sĩ>`, chọn 1, nhiều số, hoặc `all`.
- Hàng đợi tải về (v1.3.0): dán nhiều link vào hàng đợi ở mục 2 (mỗi link 1 dòng, để trống để dừng), hàng đợi lưu ở `~/.config/mp3/queue.txt` nên thoát `mp3` mở lại vẫn còn; chọn "Tải tất cả" sẽ tải lần lượt từng link, link thành công tự xóa khỏi hàng đợi, link lỗi được giữ lại để thử lại. Link trùng sẽ bị bỏ qua. Cũng dùng được qua lệnh: `mp3 --queue`, `mp3 --queue-add <link>`, `mp3 --queue-download`, `mp3 --queue-clear`.
- Nhúng metadata và thumbnail làm ảnh bìa MP3.
- Zing MP3 / NhacCuaTui không còn được hỗ trợ từ v1.2.12 (yt-dlp không tải được link NCT, bài Zing chỉ dành cho VIP): dán link Zing / NCT sẽ báo rõ và gợi ý tìm bài đó trên YouTube ở mục 3.
- Playlist: bài lỗi bị bỏ qua, tiếp tục bài sau, cuối cùng báo số thành công / thất bại.
- Tên file cắt tối đa 100 byte, loại ký tự cấm, giới hạn dưới 255 byte để không lỗi trên Android.
- Ngôn ngữ lưu ở `~/.config/mp3/config`, mặc định Tiếng Việt, đổi ở mục 9 hoặc bằng `mp3 --lang en`.
- Chất lượng lưu ở cùng file config, mặc định 320K.

---

## 🇬🇧 English

### Install in 1 command

Run in Termux:

```bash
curl -fsSL https://raw.githubusercontent.com/khahdihdz/music-termux/main/install.sh | bash
```

Then type from any folder:

```bash
mp3
```

The `mp3` command still works after closing and reopening Termux.
On first run, `mp3` asks for your language: `1. Vietnamese` or `2. English`.

Requirements: Termux on Android, no root. Run once:

```bash
termux-setup-storage
```

Music is saved in `~/storage/music` (or `~/music` if permission is not granted).

> **Renamed in v1.1.0:** the old `nhac` command is now `mp3`. Installing the new version removes the old `nhac` and `go-nhac` commands.

### Uninstall

If you can install it, you can uninstall it. Any of these 3 does the same thing:

```bash
go-mp3
```

```bash
mp3 --uninstall
```

```bash
curl -fsSL https://raw.githubusercontent.com/khahdihdz/music-termux/main/uninstall.sh | bash
```

Uninstall asks for confirmation first. By default it **does not delete downloaded music** and **does not remove yt-dlp / ffmpeg**. It only deletes them if you choose `y` at the separate prompt.

Reinstall anytime with the 1-line install command above.

### Usage

```bash
mp3                  # Open the menu
mp3 --help           # Help (bilingual)
mp3 --version        # Version
mp3 --uninstall      # Uninstall the mp3 command
mp3 --lang vi        # Set Vietnamese
mp3 --lang en        # Set English
mp3 --check-update   # Check for updates
mp3 --update         # Update to the latest version
mp3 --clear-cache    # Clear the version cache and check again
mp3 <link>           # Download 1 link now, without opening the menu
mp3 --queue          # Show the download queue
mp3 --queue-add <link> # Add 1 link to the queue
mp3 --queue-download # Download everything in the queue
mp3 --queue-clear    # Clear the whole queue
```

### Auto-check & update / Tự động kiểm tra & cập nhật

- Every time you open the `mp3` menu, the script auto-checks GitHub for a new version, at most once a day. Offline, it silently skips the check.
- If a new version is available, it asks `Update now? [y/N]` — it only updates when you type `y`, never silently.
- Check manually anytime: item **10. Check for & install updates** in the menu, or run `mp3 --check-update` / `mp3 --update`.
- Updating re-runs the latest `install.sh`: re-downloads `music_menu.sh`, `mp3`, `go-mp3`, updates yt-dlp, and keeps your downloaded music and your chosen language / quality.
- The latest version is always in the `VERSION` file in the repo.

Menu:

1. Download music by link (YouTube / SoundCloud — video, Shorts, playlist) — old items 1 and 2 merged since v1.3.0
2. Download queue (new in v1.3.0): add many links first, download them one by one later; view / add / remove 1 / clear all / download all
3. Search music on YouTube and download (10 results to choose from)
4. Download a YouTube playlist / album by link
5. Choose default MP3 quality: 128K / 192K / 320K / best
6. View downloaded music
7. Open the downloaded music folder
8. Check / install / update yt-dlp and ffmpeg
9. Change language / Đổi ngôn ngữ
10. Check for & install updates
11. Uninstall the mp3 command
e. Exit (type e, no number needed)

### Features

- The menu shows a block-letter MP3 logo (ASCII art) + music notes ♪ MP3 TERMUX ♫, on every menu open, on first run, and with `mp3 --help`.
- Audio only, converted to MP3 with yt-dlp + ffmpeg, no video kept, no leftover `.webm` / `.part` files.
- Supports `youtube.com/watch?v=`, `youtu.be/`, `youtube.com/shorts/`, `youtube.com/playlist?list=`, `music.youtube.com`.
- YouTube search: `ytsearch10:<track + artist>`, choose one, several, or `all`.
- Download queue (v1.3.0): paste many links into the queue in item 2 (one per line, empty line to stop); the queue is saved in `~/.config/mp3/queue.txt`, so it survives exiting `mp3`. "Download all" downloads one by one, succeeded links are removed from the queue, failed links are kept for a retry, and duplicates are skipped. Also available as commands: `mp3 --queue`, `mp3 --queue-add <link>`, `mp3 --queue-download`, `mp3 --queue-clear`.
- Metadata and thumbnail embedded as MP3 cover art.
- Zing MP3 / NhacCuaTui are no longer supported since v1.2.12 (yt-dlp cannot download NCT links, Zing songs are VIP-only): pasting a Zing / NCT link reports that clearly and suggests searching the track on YouTube in item 3.
- Playlist: failed tracks are skipped, the next track continues, succeeded / failed count at the end.
- Filenames trimmed to 100 bytes, forbidden characters removed, under 255 bytes so they never fail on Android.
- Language saved in `~/.config/mp3/config`, default Vietnamese, change in item 9 or with `mp3 --lang en`.
- Quality saved in the same config file, default 320K.

---

## File trong repo / Files in this repo

- `music_menu.sh` — script menu chính, cũng là lệnh `mp3` / main menu script, also the `mp3` command
- `install.sh` — cài đặt, tạo lệnh ngắn `mp3` và `go-mp3` / install, creates the short `mp3` and `go-mp3` commands
- `uninstall.sh` — gỡ cài đặt, cũng là lệnh `go-mp3` / uninstall, also the `go-mp3` command
- `VERSION` — phiên bản mới nhất, dùng để kiểm tra cập nhật / latest version, used to check for updates
- `index.html` — landing page chuyên nghiệp, song ngữ VI / EN / professional bilingual landing page (VI / EN)
- `README.md` — file này / this file
- `LICENSE` — giấy phép MIT, Copyright (c) 2026 khahdihdz / MIT license, Copyright (c) 2026 khahdihdz

## Landing page / Trang giới thiệu

`index.html` ở gốc repo, dùng cho GitHub Pages:

1. Vào repo **Settings > Pages**.
2. Source: **Deploy from a branch**, Branch: **main**, Folder: **/ (root)**.
3. Lưu lại, mở https://khahdihdz.github.io/music-termux/

Trang có nút chuyển ngôn ngữ VI / EN, nút sao chép lệnh cài, bảng lệnh, FAQ song ngữ.

## Deploy lên GitHub chỉ bằng web / Deploy to GitHub by web only

Không dùng git, không dùng token, không dùng lệnh `gh`.
No git, no token, no `gh` command.

1. Vào [github.com/new](https://github.com/new), tạo repo public mới tên `music-termux`, để trống, không tick README, .gitignore, license, bấm **Create repository**.
2. Trong repo mới, bấm **Add file > Upload files**, kéo thả 7 file `music_menu.sh`, `install.sh`, `uninstall.sh`, `index.html`, `README.md`, `LICENSE`, `VERSION` và 2 ảnh `logo.png`, `thumbnail.jpg` lên, bấm **Commit changes** trực tiếp vào nhánh `main`.
3. Kiểm tra 5 file đã có trên `main`, bấm vào `install.sh` > **Raw** để lấy đúng link raw, test trên Termux:
   ```bash
   curl -fsSL https://raw.githubusercontent.com/khahdihdz/music-termux/main/install.sh | bash
   mp3
   go-mp3
   ```
4. Sửa code sau này: chỉ cần upload lại file đã sửa qua web, đè lên file cũ, commit, không cần git pull / push.

## Test nhanh / Quick test

1. `mp3` → lần đầu chọn `2` (English) rồi chọn `9` đổi lại `1` (Tiếng Việt) → kiểm tra menu đổi ngôn ngữ ngay.
2. `mp3` → chọn 1, dán 1 link video YouTube (hoặc Shorts) → kiểm tra có file MP3 trong `~/storage/music`, không còn file video.
3. `mp3` → chọn 2 (hàng đợi), thêm 2 link → thoát hẳn `mp3` rồi mở lại → kiểm tra hàng đợi vẫn còn 2 link → chọn "Tải tất cả trong hàng đợi" → kiểm tra 2 file MP3 đã tải và hàng đợi trống (link lỗi nếu có sẽ còn lại trong hàng đợi).
4. `mp3` → chọn 3, nhập tên bài + ca sĩ → chọn 1 số → kiểm tra file MP3.
5. `mp3` → chọn 1, dán 1 link Zing MP3 hoặc NhacCuaTui → kiểm tra báo "không còn được hỗ trợ" và hỏi có tìm trên YouTube ở mục 3 không.
6. `go-mp3` → gõ `y` → kiểm tra `which mp3` không còn, nhạc trong `~/storage/music` vẫn còn. Cài lại bằng lệnh 1 dòng.
7. Mở https://khahdihdz.github.io/music-termux/ → bấm English / Tiếng Việt → kiểm tra trang đổi ngôn ngữ, nút sao chép lệnh cài hoạt động.

## Changelog / Nhật ký thay đổi

- **v1.3.0** — Gộp chung mục 1 và mục 2 thành một mục "Tải nhạc theo link (YouTube / SoundCloud — video, Shorts, playlist)" duy nhất, tự nhận diện loại link. Bổ sung hàng đợi tải về ở mục 2: thêm nhiều link (mỗi link 1 dòng, chống trùng), xem / xóa 1 link / xóa toàn bộ, tải tất cả lần lượt — link thành công tự xóa, link lỗi giữ lại để thử lại; hàng đợi lưu bền ở `~/.config/mp3/queue.txt` và có thêm lệnh `mp3 --queue / --queue-add / --queue-download / --queue-clear`. Các mục 3–11 giữ nguyên số. / Merged old items 1 and 2 into one "Download by link (YouTube / SoundCloud — video, Shorts, playlist)" item that auto-detects the link type. Added a download queue in item 2: add many links (one per line, duplicates skipped), view / remove one / clear all, and download all one by one — succeeded links are removed, failed links are kept for a retry; the queue persists in `~/.config/mp3/queue.txt` and is also available via `mp3 --queue / --queue-add / --queue-download / --queue-clear`. Items 3–11 keep their numbers.

- **v1.2.12** — Loại bỏ Zing MP3 / NhacCuaTui vì không hỗ trợ: yt-dlp không có extractor cho NhacCuaTui, bài Zing chỉ dành cho tài khoản VIP. Bỏ toàn bộ fallback lấy tên bài (yt-dlp `--get-title`, đọc HTML trang, suy từ slug, nhập tay). Dán link Zing / NCT vào mục 1 hoặc chạy `mp3 <link>` sẽ báo rõ "không còn được hỗ trợ" và gợi ý tìm bài đó trên YouTube ở mục 3. / Removed Zing MP3 / NhacCuaTui (unsupported: no yt-dlp extractor for NhacCuaTui, Zing songs are VIP-only). Removed the whole title fallback; pasting a Zing / NCT link now reports "no longer supported" and suggests searching the track on YouTube in item 3.
- **v1.2.11** — Link Zing MP3 / NhacCuaTui lỗi vẫn fallback được sang YouTube: lấy tên bài theo 3 lớp (yt-dlp `--get-title`, đọc `og:title`/`<title>` của trang, suy từ slug trong link — ví dụ slug Zing `Thiep-Hong-Sai-Ten` → "Thiep Hong Sai Ten"), nếu vẫn không lấy được thì nhập tên tay để tìm trên YouTube. / Zing MP3 / NhacCuaTui links that fail now still fall back to YouTube: 3-layer title extraction (yt-dlp `--get-title`, page `og:title`/`<title>`, slug inference), with manual name entry as last resort.

## Giấy phép / License

**MIT License** — Copyright (c) 2026 khahdihdz. Toàn văn giấy phép nằm ở file [LICENSE](LICENSE) trong repo này.

Tóm tắt (chỉ để tham khảo nhanh, không thay thế toàn văn trong file `LICENSE`):

- **Được phép:** sử dụng, sao chép, sửa đổi, hợp nhất, xuất bản, phân phối, cấp phép lại và bán các bản sao của phần mềm, kể cả cho mục đích thương mại.
- **Điều kiện duy nhất:** giữ nguyên thông báo bản quyền và nội dung giấy phép MIT trong mọi bản sao hoặc phần đáng kể của phần mềm.
- **Không bảo hành:** phần mềm được cung cấp "nguyên trạng" (AS IS), không kèm bất kỳ bảo hành nào; tác giả không chịu trách nhiệm cho bất kỳ khiếu nại hay thiệt hại nào phát sinh từ việc sử dụng phần mềm.

Phạm vi áp dụng:

- Giấy phép MIT chỉ áp dụng cho **mã nguồn và tài liệu của repo này**. Các công cụ bên thứ ba mà script gọi tới giữ giấy phép riêng của chúng: **yt-dlp** (Unlicense) và **ffmpeg** (LGPL/GPL tùy bản dựng) — giấy phép MIT của repo này không áp dụng cho chúng.
- **Nhạc tải về** thuộc quyền của nghệ sĩ và nền tảng phát hành. Hãy chỉ tải để nghe cá nhân, tôn trọng bản quyền của nghệ sĩ và điều khoản của nền tảng.

_English summary: This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for the full text. Copyright (c) 2026 khahdihdz. You may use, copy, modify, merge, publish, distribute, sublicense and/or sell copies of the software, provided the copyright notice and this permission notice are included in all copies or substantial portions of the software. The software is provided "AS IS", without warranty of any kind. The MIT License covers only this repository's code and documentation: third-party tools it invokes (yt-dlp — Unlicense; ffmpeg — LGPL/GPL depending on the build) keep their own licenses, and downloaded music remains the property of its artists and platforms — download for personal listening only and respect their rights and terms._
