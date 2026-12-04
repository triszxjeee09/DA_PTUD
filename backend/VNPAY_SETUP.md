# Thiết lập VNPay Sandbox

Backend đã hỗ trợ tạo URL VNPay 2.1.0, xác minh chữ ký HMAC-SHA512 và cập nhật trạng thái thanh toán qua Return/IPN. Chế độ thanh toán mặc định là sandbox; mã Terminal và Hash Secret phải lấy từ tài khoản sandbox của VNPay.

## Cấu hình local

Thêm các biến sau vào `backend/local.settings.ps1` (file này không được đưa lên Git):

```powershell
$env:PHARMA_VNPAY_TMN_CODE = 'MÃ_TERMINAL_SANDBOX'
$env:PHARMA_VNPAY_HASH_SECRET = 'HASH_SECRET_SANDBOX'
# Tùy chọn; sandbox URL đã được đặt mặc định:
$env:PHARMA_VNPAY_PAY_URL = 'https://sandbox.vnpayment.vn/paymentv2/vpcpay.html'
# Tùy chọn; địa chỉ mặc định dùng Android Studio Emulator:
$env:PHARMA_VNPAY_RETURN_URL = 'http://10.0.2.2:8082/api/v1/payments/vnpay-return'
```

Khởi động backend bằng `backend/run.ps1` sau khi lưu cấu hình. Trạng thái cấu hình xem tại `GET /api/v1/health` qua trường `vnpayEnabled`.

## IPN

Return URL cập nhật giao dịch khi người mua quay lại ứng dụng. Để VNPay có thể gửi kết quả server-to-server khi thiết bị đóng trang hoặc mất kết nối, đăng ký IPN URL HTTPS công khai tại cấu hình merchant:

```text
https://<domain-cong-khai>/api/v1/payments/vnpay-ipn
```

Không dùng `localhost` hoặc `10.0.2.2` cho IPN; VNPay cần truy cập được URL công khai. Khi chạy trên điện thoại thật, cấu hình Return URL thành địa chỉ backend mà điện thoại truy cập được.

Tài liệu: [VNPay Payment Gateway](https://sandbox.vnpayment.vn/apis/docs/thanh-toan-pay/pay.html), [khác nhau giữa Return URL và IPN](https://sandbox.vnpayment.vn/apis/docs/faqs/).
