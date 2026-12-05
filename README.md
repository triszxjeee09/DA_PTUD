# Chạy đồ án An Tâm Pharma bằng Android Studio

## 1. Mở project

Mở Android Studio và chọn **Open**, sau đó chọn thư mục gốc `Da_LTTD` có chứa file `pubspec.yaml` (không chọn riêng thư mục `android`). Nếu Android Studio hỏi SDK, chọn Android SDK đã cài trên máy. Cài plugin **Flutter** và **Dart** nếu Android Studio yêu cầu.

Mở Terminal tại thư mục gốc và tải các package:

```powershell
flutter pub get
```

## 2. Khởi động backend

Backend cần chạy để ứng dụng tải dữ liệu và đăng nhập. Trong Terminal của Android Studio, chạy:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
.\backend\run.ps1
```

Giữ Terminal này mở. Mở `http://localhost:8082/api/v1/health`; nếu thấy trạng thái `UP` là backend đã sẵn sàng. Nếu cổng 8082 đang được dùng, dừng backend cũ bằng **Ctrl+C** rồi khởi động lại. Không chạy đồng thời `run.ps1` và `python app.py`.

## 3. Chạy ứng dụng Android

1. Trong Android Studio, mở **Tools → Device Manager** và khởi động máy ảo Android. Nếu chưa có máy ảo, tạo một thiết bị mới và cài system image Android.
2. Chờ Android Studio hoàn tất Gradle Sync.
3. Chọn máy ảo ở thanh thiết bị phía trên.
4. Chọn cấu hình chạy `main.dart` rồi nhấn nút **Run ▶**.

Máy ảo Android đã được cấu hình gọi backend qua `10.0.2.2:8082`. Để chạy lại sau khi sửa code, nhấn **Hot Reload ⚡** hoặc **Hot Restart ⟳** trên thanh công cụ.

### Tài khoản demo

Mật khẩu chung: `12345678`.

| Vai trò | Email | Tên đăng nhập |
| --- | --- | --- |
| Quản trị viên | `ductri@antam.local` | `ductri` |
| Dược sĩ | `ngoctien@antam.local` | `ngoctien` |
| Khách hàng | `khachhang@antam.local` | `khachhang` |

### Nếu PowerShell không cho chạy `run.ps1`

Chạy lệnh dưới đây trong đúng Terminal đang dùng, sau đó chạy lại script:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
.\backend\run.ps1
```

Lệnh này chỉ áp dụng cho phiên Terminal hiện tại.
