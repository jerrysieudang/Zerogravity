# Kiểm chứng Zerogravity 0.3.2

## Quan sát do kindmops cung cấp

Báo cáo 0.3.1 lúc `2026-12-09T18:35:51Z`, qua Delta `1.1.748.1527` trên LDPlayer:

| Mục | Quan sát |
| --- | --- |
| GameId | 994732206 |
| PlaceId / PlaceVersion | 2753915549 / 4633 |
| Roblox | 2.748.1527 |
| UI và loader | Người dùng xác nhận UI đã hiện |
| Data.Level | Một giá trị số, 1, tại Data.Level |
| Các container | Workspace.ChestModels, Workspace.Enemies, Workspace.NPCs, Workspace._WorldOrigin.FruitSpawns |
| Rương trong ChestModels | Hai Model cùng tên SilverChest |
| Khảo sát cũ | 3.000 đối tượng, 77 ứng viên, đã chạm giới hạn; nhiều mesh trang trí lẫn vào kết quả |
| API được báo có | loadstring, clipboard, readfile, writefile, makefolder |

Đây là bằng chứng môi trường và đọc dữ liệu; chưa chứng minh thao tác rương, quest hoặc chiến đấu. Chưa có thông tin PrimaryPart/cấu trúc bên trong SilverChest, vì vậy bộ tìm điểm neo kiểm tra kiểu BasePart và quan hệ cha con lúc chạy, giới hạn 64 đối tượng/model, báo thiếu điểm neo nếu không tìm được.

## Kiểm tra cục bộ

190 kiểm tra: 49 core, 79 entry point, 44 world/ESP, 3 smoke, 15 diagnostic. Bộ chạy dùng DLL Lua 5.1 đi kèm OBS; cú pháp Luau chưa được kiểm tra bằng compiler riêng.

Hành vi ESP được kiểm tra với service mô phỏng: công tắc UI, khoảng cách camera và ranh giới phạm vi, mất/thay camera, PrimaryPart bị tách, model bị chuyển container, hai model trùng tên, stream ra/vào, lỗi tạo BillboardGui, khởi động lại sau lỗi, giới hạn container/nhãn, từ chối game khác và cleanup khi tắt/Stop All/đóng.

## Nghiệm thu trên Delta còn lại

1. Execute lại loader; footer phải hiện v0.3.2.
2. Visuals → bật Chest ESP. Nếu chưa thấy, tăng khoảng cách lên 2.000 và xem số tìm thấy/hiện/thiếu điểm neo.
3. Đối chiếu nhãn với rương trên bản đồ; di chuyển qua giới hạn khoảng cách và kiểm tra nhãn biến mất/xuất hiện đúng.
4. Thử tắt/bật, Stop All, đóng hub và execute lại; không để nhãn hoặc tác vụ của phiên cũ sót lại.
5. Diagnostics → Bắt đầu quét → Tạo và chép báo cáo. Kết quả phải có scope=targeted, danh sách missingRoots và visuals.

Không mở rộng chestNames hoặc gắn nhãn các Part Chest1 chỉ từ tên. Auto Quest/Auto Farm còn cần bằng chứng cơ chế nhận nhiệm vụ và chiến đấu trong build đang chạy.

## Cập nhật từ người dùng sau 0.3.2

Kindmops đã xác nhận thấy rương bạc trên đảo tân thủ và nhãn tự xóa sau khi nhặt. Nhận quest/farm chưa có kết quả target; xem STARTER_FARM.md cho bản 0.4.0.
