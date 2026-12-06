# INT4211 - LẬP TRÌNH TRÊN CÁC THIẾT BỊ DI ĐỘNG
## BÁO CÁO THỰC HÀNH LAB F7: LƯU TRỮ CỤC BỘ TRONG FLUTTER (SQFLITE & SHARED_PREFERENCES)

---

### THÔNG TIN SINH VIÊN
* **Họ và tên:** Đỗ Lê Tuấn Đạt
* **Mã số sinh viên (MSSV):** 231A290089
* **Lớp học phần:** Lập trình thiết bị di động (INT4211)
* **Môi trường thực thi:** Flutter 3.35+ (Material 3) trên macOS (Apple Silicon)
* **Thiết bị thử nghiệm:** Máy ảo Pixel 8 (Android 17, API 37.1)
* **Repository GitHub:** `https://github.com/tuandatdl/F7_231A290089` (Private, đã mời giảng viên làm Collaborator)

---

### CÁC MỤC ĐÃ HOÀN THÀNH

#### 1. Lớp mô hình bất biến `GhiChu` (`lib/models/ghi_chu.dart`)
* Ánh xạ hai chiều giữa đối tượng Dart và `Map<String, Object?>` của `sqflite` qua `toMap()` và `fromMap()`.
* Quy đổi kiểu dữ liệu chuẩn SQLite: `bool` $\leftrightarrow$ `1/0`, `DateTime` $\leftrightarrow$ `millisecondsSinceEpoch` giúp phép sắp xếp `ORDER BY` luôn chính xác; sử dụng cú pháp *collection-if* (`if (id != null) 'id': id`) để SQLite tự cấp khóa chính `AUTOINCREMENT`.

#### 2. Singleton truy cập dữ liệu `Csdl` (`lib/data/csdl.dart`)
* Áp dụng mẫu Singleton (`Csdl._tao()`) duy trì một kết nối duy nhất tới `ghi_chu.db`, ngăn chặn lỗi `database is locked`.
* Bật `PRAGMA foreign_keys = ON` trong `onConfigure`; nâng cấp lược đồ `_phienBan = 2` bằng `ALTER TABLE` trong `_nangCap` để bảo toàn dữ liệu cũ; chèn dữ liệu mẫu tối ưu qua `db.batch()`; xóa hàng loạt trong `db.transaction()`.
* Tìm kiếm `LIKE ?` với dấu `%` đặt trong `whereArgs` chống SQL Injection và sắp xếp qua danh sách trắng (`ghim DESC` luôn ưu tiên ghi chú được ghim lên đầu).

#### 3. Quản lý thiết lập nhẹ `CaiDat` (`lib/data/cai_dat.dart`)
* Bọc `shared_preferences` lưu trữ bền vững trạng thái Chế độ tối (`cheDoToi`), kiểu sắp xếp (`KieuSapXep`) và bộ đếm số lần mở ứng dụng (`soLanMo`).

#### 4. Giao diện phản ứng bất đồng bộ & Bài nâng cao xuất tệp `.txt` (`lib/main.dart`)
* Lưu biến `Future<List<GhiChu>> _tuongLai` trong State và xử lý đủ 4 trạng thái của `FutureBuilder` (đang chờ, lỗi, rỗng, có dữ liệu).
* Vuốt xóa qua `Dismissible` với `ValueKey(gc.id)` ổn định kèm `SnackBarAction('Hoàn tác')` dựng đối tượng mới không mang `id` cũ.
* **Bài nâng cao:** Tích hợp xuất toàn bộ danh sách ghi chú ra tệp `ghi_chu_231A290089.txt` chuẩn mã hóa UTF-8 thông qua `path_provider`.
