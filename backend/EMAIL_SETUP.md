# Cấu hình email xác nhận đơn hàng

Backend gửi email xác nhận sau khi đơn đã được lưu. Lỗi SMTP không làm mất đơn hàng; trạng thái gửi được lưu trên đơn và app có nút **Gửi lại email**.

## Cấu hình local (Windows PowerShell)

Thêm vào `backend/local.settings.ps1` (file này đã được Git ignore):

```powershell
$env:PHARMA_SMTP_HOST = 'smtp.gmail.com'
$env:PHARMA_SMTP_PORT = '465'
$env:PHARMA_SMTP_SECURITY = 'ssl'
$env:PHARMA_SMTP_USERNAME = 'email-gui@example.com'
$env:PHARMA_SMTP_PASSWORD = 'MAT_KHAU_UNG_DUNG'
$env:PHARMA_SMTP_FROM_EMAIL = 'email-gui@example.com'
$env:PHARMA_SMTP_FROM_NAME = 'An Tâm Pharma'
```

Với Gmail, bật xác minh 2 bước và tạo **Mật khẩu ứng dụng** trong tài khoản Google; dùng mật khẩu ứng dụng thay mật khẩu đăng nhập. Không ghi mật khẩu thật vào tài liệu được commit hoặc gửi qua chat. SMTP SSL dùng cổng 465; nếu nhà cung cấp yêu cầu STARTTLS, đặt `PHARMA_SMTP_SECURITY = 'starttls'` và cổng 587.

Lưu file rồi khởi động lại `backend/run.ps1`. Kiểm tra `GET /api/v1/health`: `emailEnabled` phải là `true`. Tạo đơn thử bằng tài khoản có email thật; backend lưu `confirmationEmailStatus` là `SENT`, `FAILED`, hoặc `NOT_CONFIGURED`. Nếu thư thất bại, cấu hình SMTP rồi bấm **Gửi lại email** trong trang đặt hàng thành công.
