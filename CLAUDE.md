# MazdaConnect - quy tắc của project

Gói USB thêm menu "Cài đặt mở rộng" cho Mazda CX-5 (CMU150, firmware 74.00.324 4A N). Bản đang dùng: `4-HUD-menu-ban-2/`.

## Bắt buộc sau mỗi lần thêm tính năng hoặc sửa lỗi

**Kiểm tra xung đột với hệ thống xe. Có xung đột thì sửa luôn, chưa sạch thì chưa giao bản mới.**

1. Rà phần vừa đổi theo danh sách:
   - File: chỉ ghi vào `/data_persist/hud-menu` và `/tmp/hud-menu`. Đụng file khác thì phải có sao lưu và gỡ được.
   - Cổng mạng: chỉ `127.0.0.1:8767`. Cổng bị chiếm thì chờ, không tắt chương trình khác.
   - Tiến trình: chạy nền với `nice`, mỗi lệnh đọc xe phải có `timeout`.
   - Màn hình: không che camera lùi, cuộc gọi, CarPlay. Hộp thoại tự bật chỉ hiện khi xe đứng yên hẳn và tự đóng khi xe chạy.
   - Giao diện: menu đóng thì không chạy gì; hàm gốc của xe phải được gọi lại nguyên vẹn; chỉ dùng ES5.
   - Bộ nhớ flash: không ghi liên tục.
   - Bluetooth, dịch vụ khởi động (`sm.conf`): giữ như nguyên bản.
   - Các gói khác đang cài trên xe (`0-goi-goc-da-cai/`) vẫn chạy và gỡ được.
2. Chạy đủ bài kiểm tra trong `4-HUD-menu-ban-2/ma-nguon/test/`: `all.sh`, và trong `xe-gia/`: `scenario.sh`, `x_xungdot.sh`, `x_notice.sh`, `x_clean.sh`, `x_back.sh`, `x_tpms.sh`, `perfrun.sh` (hiệu năng).
   - `svc`, `web`, `fuzz`, `perf`, `render` dùng chung cổng 8767, không chạy cùng lúc.
   - `diff` của BusyBox xuất dạng `+`/`-`, không phải `<`/`>`. Bài kiểm tra xung đột phải chứng minh được là nó phát hiện ra thay đổi.
3. File trong zip phải trùng với file đã kiểm tra; cập nhật `ma-nguon/`, `hinh/`, `HUONG-DAN.txt`, `README.md`.
4. Báo rõ phần nào mới thử trên môi trường giả lập, chưa thử trên xe thật.
5. Gói gỡ `6-Go-tat-ca/` lấy bộ gỡ từ zip của các gói. Đổi `run.sh` của bản menu hoặc thêm file ngoài `/data_persist/hud-menu` thì chạy lại `6-Go-tat-ca/ma-nguon/dong-goi.py` và ba bài `test/g_doi.sh`, `g_loi.sh`, `g_matdien.sh`.
