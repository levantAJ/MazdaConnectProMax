# Cài đặt mở rộng cho Mazda Connect

Thêm mục **Cài đặt mở rộng** vào Applications trên màn hình Mazda Connect: chỉnh HUD khi dùng CarPlay, nhật ký chuyến đi, sức khỏe xe, chạm khi xe chạy, ẩn cảnh báo khởi động.

- **Dành cho:** Mazda CX-5 Premium Exclusive (9/2023), Mazda Connect `74.00.324 4A N`, có HUD kính lái, dùng CarPlay. Xe hoặc phiên bản khác thì chưa kiểm tra.
- **Tình trạng (27/12/2026):** đạt mọi bài kiểm tra trên máy tính, **chưa chạy trên xe thật**.
- Đây là bản tự làm, không phải của Mazda. Cài lúc đỗ xe và tự chịu rủi ro.

## Cài đặt

1. USB định dạng FAT32 (MS-DOS). Xóa các gói cũ trên USB.
2. Giải nén [Mazda-HUD-menu-2.zip](4-HUD-menu-ban-2/Mazda-HUD-menu-2.zip) ra **gốc** USB. Phải thấy `run.sh`, `hud`, `hud-menu`, `jci-autoupdate` và một file tên dài đuôi `.up`.
3. Đỗ xe, để máy nổ, cắm USB, chọn **Cai**. Không rút USB cho tới khi màn hình tự khởi động lại.
4. Chờ khoảng 1 phút, vào **Applications > Cài đặt mở rộng**.

Không cần gỡ các gói đang có trên xe. Cài đè bản mới thì cài đặt và nhật ký vẫn giữ. Hướng dẫn đầy đủ: [HUONG-DAN.txt](4-HUD-menu-ban-2/HUONG-DAN.txt).

## Tính năng

Hình dưới đây là **mô phỏng**, không phải ảnh chụp trên xe. Số liệu là ví dụ.

<table>
<tr>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-0-ngoai.png" alt="Cài đặt mở rộng, mở từ Applications"><br>Cài đặt mở rộng, mở từ Applications</td>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-7-khoi-dong-lai.png" alt="Đổi &quot;Cho phép chạm&quot; xong thì dòng khởi động lại sáng lên"><br>Đổi &quot;Cho phép chạm&quot; xong thì dòng khởi động lại sáng lên</td>
</tr>
</table>

### Cài đặt HUD

- **Chế độ:** Auto, Đô thị hoặc Cao tốc. Auto chuyển sang Cao tốc khi chạy từ 80 km/h khoảng 20 giây, về Đô thị khi chạy dưới 50 km/h trong 3 phút.
- Mỗi chế độ có cài đặt riêng: tên đường, rút gọn tên đường, khoảng cách bắt đầu hiện chỉ đường. Mặc định: Đô thị luôn hiện, Cao tốc hiện khi còn dưới 5 km.
- **Luôn hiện đủ chỉ đường:** mũi tên, khoảng cách và tên đường luôn hiện ở cả hai chế độ, không giới hạn khoảng cách. Mặc định tắt. Khi tắt, các lựa chọn riêng của từng chế độ được dùng lại.
- **Tắt toàn bộ mod HUD:** tắt tạm mà không cần gỡ.
- Không có biển giới hạn tốc độ.

<table>
<tr>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-1-chinh.png" alt="Cài đặt HUD"><br>Cài đặt HUD</td>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-2-che-do.png" alt="Chọn chế độ"><br>Chọn chế độ</td>
</tr>
<tr>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-3-trong-pho.png" alt="Chế độ đô thị"><br>Chế độ đô thị</td>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-4-cao-toc.png" alt="Chế độ cao tốc"><br>Chế độ cao tốc</td>
</tr>
<tr>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-5-khoang-cach.png" alt="Khoảng cách bắt đầu hiện chỉ đường"><br>Khoảng cách bắt đầu hiện chỉ đường</td>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-6-tat-het.png" alt="Khi tắt toàn bộ mod HUD"><br>Khi tắt toàn bộ mod HUD</td>
</tr>
<tr>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-13-luon-hien.png" alt="Bật &quot;Luôn hiện đủ chỉ đường&quot;"><br>Bật &quot;Luôn hiện đủ chỉ đường&quot;</td>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-14-cao-toc-luon-hien.png" alt="Chế độ cao tốc khi đang bật &quot;Luôn hiện&quot;"><br>Chế độ cao tốc khi đang bật &quot;Luôn hiện&quot;</td>
</tr>
</table>

### Nhật ký chuyến đi

- Tự ghi quãng đường, thời gian, tốc độ của từng chuyến; có tổng 7 và 30 ngày. Không lưu vị trí.
- Mức tiêu thụ và số lít xăng là ước tính theo máy tính của xe. Tự ẩn nếu xe không trả về số liệu hoặc số liệu không khớp.

<table>
<tr>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-8-nhat-ky.png" alt="Danh sách chuyến"><br>Danh sách chuyến</td>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-9-chuyen-di.png" alt="Chi tiết một chuyến"><br>Chi tiết một chuyến</td>
</tr>
<tr>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-12-30-ngay.png" alt="Tổng 30 ngày"><br>Tổng 30 ngày</td>
</tr>
</table>

### Sức khỏe xe

- Mức sạc ắc quy, nhiệt độ nước làm mát, nhiệt độ ngoài trời.
- Nhắc khi ắc quy yếu: chỉ hiện khi xe đã đứng yên 30 giây, tự đóng khi xe chạy, tối đa một lần mỗi ngày.

<table>
<tr>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-10-suc-khoe.png" alt="Sức khỏe xe"><br>Sức khỏe xe</td>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-11-nhac-ac-quy.png" alt="Mức nhắc ắc quy"><br>Mức nhắc ắc quy</td>
</tr>
</table>

### HUD trên kính lái

HUD thiếu một số chữ có dấu nên dùng chữ gần giống, ví dụ "Đường Nguyễn" thành "Đương Nguyên".

<table>
<tr>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/hud-1.png" alt="Tắt &quot;Rút gọn tên đường&quot;"><br>Tắt &quot;Rút gọn tên đường&quot;</td>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/hud-2.png" alt="Bật &quot;Rút gọn tên đường&quot;"><br>Bật &quot;Rút gọn tên đường&quot;</td>
</tr>
<tr>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/hud-3.png" alt="Chế độ cao tốc: còn 8 km, chưa hiện chỉ đường"><br>Chế độ cao tốc: còn 8 km, chưa hiện chỉ đường</td>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/hud-4.png" alt="Chế độ cao tốc: còn 2.5 km, hiện chỉ đường"><br>Chế độ cao tốc: còn 2.5 km, hiện chỉ đường</td>
</tr>
<tr>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/hud-5.png" alt="Bật &quot;Luôn hiện đủ chỉ đường&quot;: cao tốc, còn 8 km"><br>Bật &quot;Luôn hiện đủ chỉ đường&quot;: cao tốc, còn 8 km</td>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/hud-6.png" alt="Bật &quot;Tắt toàn bộ mod HUD&quot;"><br>Bật &quot;Tắt toàn bộ mod HUD&quot;</td>
</tr>
</table>

## Gỡ

- **Chỉ gỡ menu:** cắm lại USB cài đặt, chọn **Go bo**. Nhật ký cũng bị xóa.
- **Gỡ sạch cả HUD:** làm theo [5-Go-sach-HUD](5-Go-sach-HUD/HUONG-DAN.txt). Không dùng nút Uninstall của gói HUD gốc, nó sẽ báo lỗi.

## Khi có lỗi

Cắm USB cài đặt, chọn **Huy**, rồi lấy file `hud-menu-log.txt` trên USB. File có số liệu 5 chuyến gần nhất. Nếu lỗi lúc cài HUD, lấy thêm các file `mazda-map-hud-log.*`.

## Các thư mục

| Thư mục | Nội dung |
| --- | --- |
| [0-goi-goc-da-cai](0-goi-goc-da-cai/) | 4 gói gốc đã cài trên xe, kèm link tải |
| [1-HUD-menu](1-HUD-menu/) | Menu bản 1, đã được bản 2 thay thế |
| [2-HUD-chu-gan-giong](2-HUD-chu-gan-giong/) | Gói HUD không có menu, dùng chữ gần giống; để khôi phục khi menu lỗi |
| [3-HUD-ban-goc](3-HUD-ban-goc/) | Gói HUD gốc |
| [**4-HUD-menu-ban-2**](4-HUD-menu-ban-2/) | **Bản đang dùng:** file zip, hướng dẫn, hình, mã nguồn |
| [5-Go-sach-HUD](5-Go-sach-HUD/) | Gói để gỡ sạch HUD |
| [hinh-minh-hoa](hinh-minh-hoa/) | Hình mẫu của MZD Tweaks, dùng để tham khảo |

Mỗi lần chỉ chép **một** gói vào USB, vì gói nào cũng có file `run.sh`.

## Mã nguồn

Nằm trong [4-HUD-menu-ban-2/ma-nguon](4-HUD-menu-ban-2/ma-nguon/):

| Phần | Việc |
| --- | --- |
| `pkg/hud-menu/menu.js` | Menu trên màn hình |
| `pkg/hud-menu/menu.lua` | Đọc và lưu cài đặt, nhật ký, số liệu xe |
| `pkg/hud-menu/auto.sh` | Chế độ Auto, ghi chuyến đi, nhắc ắc quy |
| `native/` | Bộ lọc gắn vào thư viện CarPlay HUD |
| `run.sh` | Bộ cài trên USB |
| `test/` | Các bài kiểm tra; `test/xe-gia` là kịch bản chạy trên BusyBox 1.19.2 |

## Nguồn

- Phần menu dựa trên [mzd-connect-tpms](https://github.com/dangkhoa116/mzd-connect-tpms) của Đăng Khoa, giấy phép MIT.
- Gói HUD, chạm khi chạy, ẩn cảnh báo và CPU Optimizer là của Mazda Connect Pro, link gốc trong [GHI-CHU.txt](0-goi-goc-da-cai/GHI-CHU.txt).
