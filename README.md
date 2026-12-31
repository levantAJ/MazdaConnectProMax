# Cài đặt mở rộng cho Mazda Connect

Thêm mục **Cài đặt mở rộng** vào Applications trên màn hình Mazda Connect: chỉnh HUD khi dùng CarPlay, nhật ký chuyến đi, sức khỏe xe, chạm khi xe chạy, ẩn cảnh báo khởi động.

- **Dành cho:** Mazda CX-5 Premium Exclusive (9/2023), Mazda Connect `74.00.324 4A N`, có HUD kính lái, dùng CarPlay. Xe hoặc phiên bản khác thì chưa kiểm tra.
- **Tình trạng (31/12/2026):** bản trước đã cài và chạy trên xe, nhưng khi còn xa chỗ rẽ HUD không hiện mũi tên thẳng dù đã bật. **Bản thử** này đổi cách hiện: còn xa vẫn hiện đủ tên đường, khoảng cách và thanh vạch, chỉ mũi tên luôn là đi thẳng. Bản này cũng thêm "Bỏ chữ Đường", "Tên đường không dấu" và cắt tên đường quá dài. Đạt mọi bài [kiểm tra](#kiểm-tra) trên máy tính và xe giả lập, **chưa chạy trên xe thật**.
- Đây là bản tự làm, không phải của Mazda. Cài lúc đỗ xe và tự chịu rủi ro.

## Cài đặt

1. USB định dạng FAT32 (MS-DOS). Xóa các gói cũ trên USB.
2. Giải nén [Mazda-HUD-menu-2.zip](4-HUD-menu-ban-2/Mazda-HUD-menu-2.zip) ra **gốc** USB. Phải thấy `run.sh`, `hud`, `hud-menu`, `jci-autoupdate` và một file tên dài đuôi `.up`.
3. Đỗ xe, để máy nổ, cắm USB, chọn **Cai**. Không rút USB cho tới khi màn hình tự khởi động lại.
4. Chờ khoảng 1 phút, vào **Applications > Cài đặt mở rộng**.

Không cần gỡ các gói đang có trên xe. Cài đè bản mới thì cài đặt và nhật ký vẫn giữ. Lỡ mất điện giữa lúc cài thì nổ máy lại và cài thêm lần nữa. Hướng dẫn đầy đủ: [HUONG-DAN.txt](4-HUD-menu-ban-2/HUONG-DAN.txt).

## Tính năng

Hình dưới đây là **mô phỏng**, không phải ảnh chụp trên xe. Số liệu là ví dụ.

<table>
<tr>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-0-ngoai.png" alt="Cài đặt mở rộng, mở từ Applications"><br>Cài đặt mở rộng, mở từ Applications</td>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-7-khoi-dong-lai.png" alt="Đổi &quot;Cho phép chạm&quot; xong thì dòng khởi động lại sáng lên"><br>Đổi &quot;Cho phép chạm&quot; xong thì dòng khởi động lại sáng lên</td>
</tr>
</table>

**Chống nháy khi nổ máy** (luôn chạy, không có trong menu): lúc mới nổ máy, màn hình chính của Mazda bị che đen trong lúc chờ CarPlay, tối đa 5 giây. Chạm màn hình hoặc xoay núm là hiện lại ngay. Camera lùi, cuộc gọi và CarPlay không bị che.

### Cài đặt HUD

- **Chế độ:** Auto, Đô thị, Cao tốc hoặc Luôn hiện.
  - **Luôn hiện:** mũi tên, khoảng cách và tên đường luôn hiện, dù còn bao xa. Cài đặt của Đô thị và Cao tốc được giữ nguyên, dùng lại khi chọn chế độ khác. Rút gọn tên đường theo cài đặt của Đô thị.
  - **Auto:** chuyển sang Cao tốc khi chạy từ 80 km/h khoảng 20 giây, về Đô thị khi chạy dưới 50 km/h trong 3 phút.
- Đô thị và Cao tốc có cài đặt riêng: ẩn hoặc hiện mũi tên, khoảng cách, tên đường; rút gọn tên đường; khoảng cách bắt đầu hiện chỉ đường. Mặc định: Đô thị luôn hiện, Cao tốc hiện khi còn dưới 5 km.
- **Còn xa: hiện đủ, mũi tên thẳng:** khi khoảng cách còn lớn hơn mức "Chỉ hiện khi còn dưới", HUD vẫn hiện tên đường, khoảng cách và thanh vạch như bình thường, nhưng mũi tên luôn là đi thẳng; tới gần mới đổi sang mũi tên rẽ. Tên đường là đường sẽ rẽ vào, không phải đường đang chạy. Phần nào đang tắt thì vẫn tắt. Khi thử, để "Khoảng cách và thanh vạch" ở Bật. Mặc định tắt (còn xa thì không hiện gì). Đô thị và Cao tốc chỉnh riêng. Dòng này mờ đi khi khoảng cách là "Luôn hiện" hoặc khi tắt "Mũi tên".
- Thanh vạch do HUD tự vẽ từ khoảng cách, không có lệnh riêng, nên ẩn hoặc hiện cùng khoảng cách.
- **Bỏ chữ "Đường":** "Đường Cách Mạng Tháng Tám" thành "Cách Mạng Tháng Tám". Bỏ "Đường", "đường", "Đ.", "đ." ở đầu và ở giữa tên. Chữ viết tắt như "Đ.T. 743" (đường tỉnh) và tên chỉ có chữ "Đường" thì giữ nguyên. Dùng chung cho mọi chế độ, mặc định bật.
- **Tên đường không dấu:** "Lý Thường Kiệt" thành "Ly Thuong Kiet". Dùng chung cho mọi chế độ, mặc định tắt.
- **Tên dài hơn 21 ký tự:** HUD chỉ hiện được 21 ký tự, nên tên từ 22 ký tự trở lên còn 20 ký tự đầu, ký tự thứ 21 là "…". Đây là phần thử: có thể HUD không vẽ được "…" và để trống chỗ đó, khi ấy đổi sang ba dấu chấm thường. Tên được rút gọn và bỏ dấu trước rồi mới cắt.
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
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-13-luon-hien.png" alt="Chọn chế độ &quot;Luôn hiện&quot;"><br>Chọn chế độ &quot;Luôn hiện&quot;</td>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-15-an-mui-ten.png" alt="Tắt &quot;Mũi tên&quot; ở Chế độ cao tốc"><br>Tắt &quot;Mũi tên&quot; ở Chế độ cao tốc</td>
</tr>
<tr>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-16-mui-ten-thang.png" alt="Bật &quot;Còn xa: hiện đủ, mũi tên thẳng&quot;"><br>Bật &quot;Còn xa: hiện đủ, mũi tên thẳng&quot;</td>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-17-khong-dau.png" alt="Bật &quot;Tên đường không dấu&quot;"><br>Bật &quot;Tên đường không dấu&quot;</td>
</tr>
<tr>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/menu-18-bo-duong.png" alt="Bật &quot;Bỏ chữ Đường&quot;"><br>Bật &quot;Bỏ chữ Đường&quot;</td>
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

Các hình còn chữ "Đường" hoặc "Đ." là khi tắt "Bỏ chữ Đường".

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
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/hud-5.png" alt="Chế độ &quot;Luôn hiện&quot;: còn 8 km vẫn hiện"><br>Chế độ &quot;Luôn hiện&quot;: còn 8 km vẫn hiện</td>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/hud-6.png" alt="Bật &quot;Tắt toàn bộ mod HUD&quot;"><br>Bật &quot;Tắt toàn bộ mod HUD&quot;</td>
</tr>
<tr>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/hud-7.png" alt="Tắt &quot;Mũi tên&quot;"><br>Tắt &quot;Mũi tên&quot;</td>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/hud-8.png" alt="Tắt &quot;Khoảng cách và thanh vạch&quot;"><br>Tắt &quot;Khoảng cách và thanh vạch&quot;</td>
</tr>
<tr>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/hud-9.png" alt="Chế độ cao tốc: còn 8 km, bật &quot;Còn xa: hiện đủ, mũi tên thẳng&quot;"><br>Chế độ cao tốc: còn 8 km, bật &quot;Còn xa: hiện đủ, mũi tên thẳng&quot;</td>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/hud-10.png" alt="Bật &quot;Tên đường không dấu&quot;"><br>Bật &quot;Tên đường không dấu&quot;</td>
</tr>
<tr>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/hud-11.png" alt="Tên dài hơn 21 ký tự được cắt"><br>Tên dài hơn 21 ký tự được cắt</td>
<td width="50%" align="center"><img src="4-HUD-menu-ban-2/hinh/hud-12.png" alt="Bật &quot;Bỏ chữ Đường&quot;"><br>Bật &quot;Bỏ chữ Đường&quot;</td>
</tr>
</table>

## Gỡ

- **Chỉ gỡ menu:** cắm lại USB cài đặt, chọn **Go bo**. Nhật ký cũng bị xóa.
- **Gỡ tất cả:** dùng [6-Go-tat-ca](6-Go-tat-ca/HUONG-DAN.txt), bấm một nút là gỡ cả menu, HUD, CPU Optimizer, ẩn cảnh báo và cho phép chạm khi xe chạy.
- **Chỉ gỡ HUD:** làm theo [5-Go-sach-HUD](5-Go-sach-HUD/HUONG-DAN.txt). Không dùng nút Uninstall của gói HUD gốc, nó sẽ báo lỗi.
- **Lên bản mới:** không cần gỡ, cứ cài đè.

## Khi có lỗi

Menu báo "Chưa kết nối được": chạm vào dòng đó để thử lại.

HUD không hiện chỉ đường dù CarPlay đã kết nối: **đừng tắt máy vội**, làm theo bước dưới để log ghi lại trạng thái HUD, sau đó mới tắt máy và nổ lại.

Cắm USB cài đặt, chọn **Huy**, rồi lấy file `hud-menu-log.txt` trên USB. File có số liệu 5 chuyến gần nhất và trạng thái HUD, không có tên đường. Nếu lỗi lúc cài HUD, lấy thêm các file `mazda-map-hud-log.*`.

## Kiểm tra

Kết quả ngày 31/12/2026, trên máy tính và xe giả lập (BusyBox 1.19.2, cùng phiên bản với xe):

| Bài thử | Kết quả |
| --- | --- |
| Cài mới, chạy, cài lại, gỡ | Gỡ xong, file hệ thống về đúng nguyên bản |
| Cài đè từ 9 bản cũ | Giữ nguyên cài đặt và nhật ký |
| Ngắt điện ở 45 điểm khi cài, 55 điểm khi gỡ | Xe giả lập vẫn khởi động; làm lại lần nữa là xong |
| Xung đột với hệ thống xe và các gói khác | Không có |
| Hiệu năng | Menu phản hồi chậm nhất 1,4 ms; đóng menu thì giao diện không chạy gì |

Chưa thử được trên máy tính: HUD thật trông thế nào khi ẩn mũi tên hoặc khoảng cách, hay khi còn xa chỗ rẽ, và màn hình Home còn chớp lúc nổ máy hay không.

## Các thư mục

| Thư mục | Nội dung |
| --- | --- |
| [0-goi-goc-da-cai](0-goi-goc-da-cai/) | 4 gói gốc đã cài trên xe, kèm link tải |
| [1-HUD-menu](1-HUD-menu/) | Menu bản 1, đã được bản 2 thay thế |
| [2-HUD-chu-gan-giong](2-HUD-chu-gan-giong/) | Gói HUD không có menu, dùng chữ gần giống; để khôi phục khi menu lỗi |
| [3-HUD-ban-goc](3-HUD-ban-goc/) | Gói HUD gốc |
| [**4-HUD-menu-ban-2**](4-HUD-menu-ban-2/) | **Bản đang dùng:** file zip, hướng dẫn, hình, mã nguồn |
| [5-Go-sach-HUD](5-Go-sach-HUD/) | Gói để gỡ sạch HUD |
| [6-Go-tat-ca](6-Go-tat-ca/) | Gói gỡ tất cả trong một lần |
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
| `test/` | Các bài kiểm tra: `all.sh` chạy phần chính, `fuzz.py`, `perf.py`, `render.py` chạy riêng; `test/xe-gia` là kịch bản xe giả lập, gồm cài đè (`x_nang.sh`) và ngắt điện lúc cài (`x_catcai.sh`) |

## Nguồn

- Phần menu dựa trên [mzd-connect-tpms](https://github.com/dangkhoa116/mzd-connect-tpms) của Đăng Khoa, giấy phép MIT.
- Gói HUD, chạm khi chạy, ẩn cảnh báo và CPU Optimizer là của Mazda Connect Pro, link gốc trong [GHI-CHU.txt](0-goi-goc-da-cai/GHI-CHU.txt).
