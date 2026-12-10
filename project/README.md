# Mã nguồn Zerogravity 0.3.2

- `bootstrap.lua`: bảng tiến trình và lỗi khởi chạy.
- `core.lua`: cấu hình schema 1, bộ quản lý tác vụ, lưu tệp có kiểm tra và bản dự phòng.
- `profile.lua`: mọi ID, đường dẫn và giới hạn phụ thuộc game; môi trường đã được người dùng quan sát được tách khỏi giá trị nhập từ nguồn công khai.
- `world.lua`: tìm điểm neo trong model có giới hạn, đọc mô tả đối tượng, quản lý nhãn ESP và cleanup.
- `runtime.lua`: adapter Roblox/executor, lấy dữ liệu phiên, khảo sát phạm vi mục tiêu, xuất báo cáo.
- `client.lua`: giao diện và điều khiển thật cho Chest ESP; các tính năng chưa triển khai giữ nhãn chờ.
- `diagnostic.lua`: kiểm tra mã dán đủ byte/checksum và lỗi biên dịch/thực thi.
- `build.py`, `build_diagnostic.py`: ghép bundle tự chứa, tạo manifest và diagnostic khớp bundle.
- `tests/`: core regression, mô phỏng Roblox, kiểm tra hành vi world/ESP và bộ chạy Lua 5.1 qua ctypes.

Chạy build/test từ thư mục repo bằng các lệnh trong README gốc. `world.lua` được chèn sau Profile và trước Runtime; không dùng require hoặc HTTP cho từng module.

Không đặt remote, offset hay giả định build rải rác trong UI. Step tác vụ phải ngắn và không yield. Mọi giới hạn bị chạm phải hiện trong diagnostics. Không đánh dấu targetVerified=true chỉ vì giao diện dựng được.

Cấu hình cũ cùng schema tự lấy chestESP=false khi thiếu khóa. Thiết lập bật/tắt có thể lưu; đóng UI vẫn giải phóng đối tượng và tác vụ. Stop All đặt chestESP=false. Báo cáo kết quả kiểm thử là dữ liệu cục bộ, không đưa vào commit.
