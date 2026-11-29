# nhac — Tải nhạc MP3 trên Termux

Menu Termux tải nhạc MP3 về máy từ **YouTube, Zing MP3, NhacCuaTui, SoundCloud**.
Video YouTube tự chuyển sang MP3, không lưu file video.

## Cài đặt 1 dòng

Chạy trong Termux:

```bash
curl -fsSL https://raw.githubusercontent.com/khahdihdz/music-termux/main/install.sh | bash
```

Sau đó gõ ở bất kỳ thư mục nào:

```bash
nhac
```

Lệnh `nhac` vẫn dùng được sau khi đóng mở lại Termux.

Yêu cầu: Termux trên Android, không root. Chạy lần đầu:

```bash
termux-setup-storage
```

Nhạc lưu ở `~/storage/music` (chưa cấp quyền thì lưu ở `~/music`).

## Gỡ cài đặt

Có cài thì phải có gỡ. Gõ 1 trong 3 cách, cả 3 làm cùng 1 việc:

```bash
go-nhac
```

```bash
nhac --uninstall
```

```bash
curl -fsSL https://raw.githubusercontent.com/khahdihdz/music-termux/main/uninstall.sh | bash
```

Gỡ sẽ hỏi xác nhận trước. Mặc định **không xóa nhạc đã tải**, **không xóa yt-dlp và ffmpeg**. Chỉ xóa nhạc / phụ thuộc khi bạn chọn `y` ở câu hỏi riêng.

Cài lại bất cứ lúc nào bằng lệnh cài 1 dòng ở trên.

## Cách dùng

```bash
nhac                  # Mở menu
nhac --help           # Trợ giúp
nhac --version        # Phiên bản
nhac --uninstall      # Gỡ lệnh nhac
nhac <link>           # Tải ngay 1 link, không mở menu
```

Menu:

1. Tải nhạc theo link (Zing MP3 / NhacCuaTui / SoundCloud)
2. Tải nhạc từ YouTube theo link video / Shorts
3. Tìm kiếm nhạc trên YouTube và tải (hiện 10 kết quả để chọn)
4. Tải playlist YouTube / album theo link
5. Chọn chất lượng MP3 mặc định: 128K / 192K / 320K / tốt nhất
6. Xem danh sách nhạc đã tải
7. Mở thư mục nhạc đã tải
8. Kiểm tra / cài đặt / cập nhật yt-dlp và ffmpeg
9. Gỡ cài đặt lệnh nhac
10. Thoát

## Tính năng

- Chỉ tải audio, chuyển sang MP3 bằng yt-dlp + ffmpeg, không giữ file video, không để lại file `.webm` / `.part` thừa.
- Hỗ trợ link `youtube.com/watch?v=`, `youtu.be/`, `youtube.com/shorts/`, `youtube.com/playlist?list=`, `music.youtube.com`.
- Tìm kiếm YouTube: `ytsearch10:<tên bài + ca sĩ>`, chọn 1, nhiều số, hoặc `all`.
- Nhúng metadata và thumbnail làm ảnh bìa MP3.
- Zing MP3 / NhacCuaTui chặn tải trực tiếp: tự động fallback tìm trên YouTube bằng tên bài, hỏi xác nhận trước khi tải.
- Playlist: bài lỗi bị bỏ qua, tiếp tục bài sau, cuối cùng báo số thành công / thất bại.
- Tên file cắt tối đa 100 byte, loại ký tự cấm, giới hạn dưới 255 byte để không lỗi trên Android.
- Chất lượng lưu ở `~/.config/nhac/config`, mặc định 320K.

## File trong repo

- `music_menu.sh` — script menu chính, cũng là lệnh `nhac`
- `install.sh` — cài đặt, tạo lệnh ngắn `nhac` và `go-nhac`
- `uninstall.sh` — gỡ cài đặt, cũng là lệnh `go-nhac`
- `README.md` — file này

## Deploy lên GitHub chỉ bằng web

Không dùng git, không dùng token, không dùng lệnh `gh`.

1. Vào [github.com/new](https://github.com/new), tạo repo public mới tên `music-termux`, để trống, không tick README, .gitignore, license, bấm **Create repository**.
2. Trong repo mới, bấm **Add file > Upload files**, kéo thả 4 file `music_menu.sh`, `install.sh`, `uninstall.sh`, `README.md` lên, bấm **Commit changes** trực tiếp vào nhánh `main`.
3. Kiểm tra 4 file đã có trên `main`, bấm vào `install.sh` > **Raw** để lấy đúng link raw, test trên Termux:
   ```bash
   curl -fsSL https://raw.githubusercontent.com/khahdihdz/music-termux/main/install.sh | bash
   nhac
   go-nhac
   ```
4. Sửa code sau này: chỉ cần upload lại file đã sửa qua web, đè lên file cũ, commit, không cần git pull / push.

## Test nhanh

1. `nhac` → chọn 2, dán 1 link video YouTube → kiểm tra có file MP3 trong `~/storage/music`, không còn file video.
2. `nhac` → chọn 3, nhập tên bài + ca sĩ → chọn 1 số → kiểm tra file MP3.
3. `nhac` → chọn 1, dán 1 link Zing MP3 → nếu link gốc lỗi, kiểm tra có hỏi fallback YouTube không.
4. `go-nhac` → gõ `y` → kiểm tra `which nhac` không còn, nhạc trong `~/storage/music` vẫn còn. Cài lại bằng lệnh 1 dòng.
