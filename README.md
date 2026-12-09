# Zerogravity

Hub prototype cho Blox Fruits, hướng tới Delta trên Android/LDPlayer. Phiên bản 0.3.1 triển khai nền tảng G0–G1 với UI graphite/mint, chẩn đoán runtime, cấu hình và quản lý vòng đời tác vụ.

## Khởi chạy

Dán dòng sau vào Delta rồi Execute. Đóng menu Delta để xem cửa sổ Zerogravity.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/jerrysieudang/Zerogravity/main/zerogravity-ui.lua"))()
```

Loader tải toàn bộ script từ GitHub Raw, phù hợp khi clipboard chỉ chép được 2.100 byte. Cần kết nối mạng tới GitHub Raw.

## Trạng thái hiện tại

- Đã triển khai Diagnostics, quét đối tượng có giới hạn, xuất báo cáo, cấu hình có schema/bản dự phòng, Stop All và cleanup khi đóng hoặc execute lại.
- Auto Farm, Auto Quest, chiến đấu và ESP đang ở trạng thái chờ kiểm chứng dữ liệu build và triển khai gameplay.
- Dữ liệu Sea/level ứng viên được gom trong profile.lua và cần đối chiếu trong phiên game.
- Đã kiểm tra cục bộ bằng Lua 5.1 và Roblox services mô phỏng. Khả năng tương thích Delta và hiển thị UI thực tế vẫn cần nghiệm thu.

## Mã nguồn và build

Mã nguồn nằm trong project/. Python 3.10 trở lên, chỉ dùng thư viện chuẩn.

```powershell
python .\project\build.py
```

Build tạo zerogravity-ui.lua, zerogravity-diagnostic.lua và manifest SHA-256 ở thư mục gốc. Đầu ra dùng LF để byte phân phối khớp manifest trên các hệ điều hành.

## Kiểm thử

Trên máy có Lua 5.1 DLL đi kèm OBS Studio, có thể chạy bộ kiểm thử bằng lệnh sau. Nếu DLL ở nơi khác, thay đường dẫn thực tế.

```powershell
python .\project\tests\run.py --lua-dll "C:\Program Files\obs-studio\bin\64bit\lua51.dll"
```

Bộ kiểm thử bao phủ cấu hình hỏng, ghi thất bại, khôi phục dự phòng, tác vụ trùng, Stop All, cleanup, điểm khởi chạy và chẩn đoán lỗi. Đây là các kiểm tra cục bộ với Roblox services mô phỏng.

## Chẩn đoán

Script hiển thị bước khởi động và lỗi nếu có. Diagnostics có nút làm mới thông tin, quét ứng viên và tạo báo cáo. Tệp zerogravity-smoke.lua kiểm tra khả năng execute và tạo UI tối thiểu. Tệp zerogravity-diagnostic.lua hỗ trợ xác minh mã dán và báo lỗi biên dịch/thực thi.

Chi tiết phát triển nằm trong project/README.md. Lộ trình dài hạn hướng tới tiến trình First Sea, chuyển Sea, Second Sea, Third Sea và các mục tiêu endgame được kiểm thử theo từng build.
