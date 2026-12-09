# Zerogravity 0.3.1

Bản nền tảng G0–G1 cho Delta trên LDPlayer. Script phân phối là `../zerogravity-ui.lua`. Mã nguồn nằm trong thư mục project của gói ZIP.

## Những phần đã triển khai

- UI graphite/mint với năm tab, vùng chạm, kéo cửa sổ, thu gọn và mở lại.
- Diagnostics đọc phiên bản hub, mã game/place/build, executor nếu có API, nhân vật, vùng hiển thị và FPS ước tính.
- Bảng nguồn đối chiếu Sea và các đường dẫn cấp độ ứng viên. Giá trị chưa có phép thử thực tế được ghi rõ là ứng viên.
- Quét tối đa 3000 đối tượng theo từng đợt, giới hạn 80 kết quả tên/đường dẫn ứng viên rương, trái và NPC.
- Xuất báo cáo JSON qua clipboard khi API có sẵn, kèm hộp văn bản có thể chọn để chép thủ công.
- Bộ quản lý tác vụ có chống chạy trùng, ngừng tác vụ, xử lý lỗi, cleanup và Stop All.
- Cấu hình được kiểm tra kiểu/giới hạn, có schema và bản dự phòng, tự lưu sau thay đổi khi API đọc/ghi khả dụng.
- Đóng hoặc execute lại sẽ dọn kết nối Heartbeat, sự kiện nhân vật và phiên UI cũ.

Các mục Auto Farm, Auto Quest, Kill Aura và ESP hiện hiển thị trạng thái chờ kiểm chứng dữ liệu build. Giai đoạn tiếp theo cần báo cáo từ phiên Blox Fruits thực tế để nối logic và thử hành vi.

## Khi script test chạy được nhưng hub và console đều trống

1. Mở tab Delta mới, dán nội dung `zerogravity-diagnostic.lua` và execute. Đóng menu Delta để thấy bảng Diagnostic.
2. Chép toàn bộ mã từ `zerogravity-ui.lua`, dán vào ô mã của bảng Diagnostic. Có thể dùng nút Đọc clipboard nếu runtime cung cấp getclipboard.
3. Bấm Kiểm tra và chạy, rồi ghi lại kết quả trên bảng.

Bảng kiểm tra đối chiếu số byte và Adler-32 sau khi chuẩn hóa BOM, xuống dòng và khoảng trắng cuối tệp. Nó dùng đúng bundle được đóng gói cùng phiên bản. Thiếu mã, chép nhầm phiên bản hoặc lẫn hàng rào Markdown sẽ được báo trước khi chạy. Adler-32 ở đây dùng phát hiện lỗi sao chép thông thường.

Sau khi mã khớp, loadstring được gọi trong pcall để lấy lỗi biên dịch, sau đó hàm hub được gọi trong pcall khác để lấy lỗi thực thi. Bảng cũng đọc thông báo Boot khi hub bắt lỗi nội bộ và kết thúc. RUN OK cho biết đã nhận session từ hub. Đóng bảng Diagnostic và menu Delta để nhìn UI.

Đã kiểm tra 12 tình huống tương tác chẩn đoán cùng 3 tình huống lỗi biên dịch, runtime và hub kết thúc sớm. Đây là kiểm tra với Roblox services mô phỏng. Chưa có kết quả thực thi bảng Diagnostic trên Delta thực tế.

## Khi Execute không hiện gì

Mở tab script mới và thử tệp `zerogravity-smoke.lua` trước. Sau Execute, đóng menu Delta để nhìn vùng game. Bảng xanh có chữ EXECUTE OK chứng minh script test đã tạo được UI. Có thể chạm bảng để đóng.

Nếu script test hiện bảng, thử bản hub 0.3.1. Bản này hiện tiến trình trước khi đọc cấu hình và đánh dấu các bước LOAD_CORE, LOAD_PROFILE, LOAD_RUNTIME, CONFIG_LOAD, ENVIRONMENT_READ, UI_CREATE và UI_LAYOUT. READY cho biết phần dựng UI đã kết thúc. ERROR kèm tên bước và thông báo giúp định vị lỗi. Nếu một bước chờ lâu, bảng sẽ giữ lại tên bước đó.

Nếu cả script test cũng không hiện bảng, kiểm tra Roblox Console/Delta Console và dòng ZG_EXECUTE_REACHED hoặc ZG_SMOKE_ERROR. Cần biết chính xác mã có được thực thi và lỗi nào được trả về trước khi kết luận nguyên nhân.

Trong lần hỗ trợ này đã quan sát được Blox Fruits trên LDPlayer và tái hiện thao tác Execute. Việc chụp console sau đó bị hệ thống xét duyệt tự động dừng vì hết hạn mức, nên chưa có ảnh lỗi sau Execute để kết luận nguyên nhân gốc.

## Chạy bản thử trên Delta

1. Mở Blox Fruits trong LDPlayer và chờ nhân vật xuất hiện.
2. Mở tệp `zerogravity-ui.lua`, chép toàn bộ nội dung vào trình soạn thảo của Delta rồi execute.
3. Trong Diagnostics, xem thông tin phiên rồi chọn Bắt đầu quét.
4. Khi quét xong, chọn Tạo và chép báo cáo. Nếu clipboard không có API, dùng hộp văn bản báo cáo bên dưới.
5. Thử Stop All, thu gọn/mở lại, execute lại và hồi sinh. Ghi lại lỗi đầy đủ nếu có.

Số phiên bản Delta chính xác sẽ được đưa vào báo cáo khi API nhận diện trả về. Đã quan sát màn hình khởi động LDPlayer 9.1.52 trên máy phát triển. Đang chờ người dùng hoàn tất cài Delta để thử trực tiếp.

Tệp cấu hình trong vùng tệp của executor gồm `Zerogravity/config.json`, `.bak` và `.pending`. Khi thiếu API đọc/ghi, các tùy chọn giữ trong phiên. Cấu hình lỗi chưa khôi phục được hoặc khác schema sẽ chặn tự ghi cho tới khi bấm Đặt lại.

## Build

Python 3.10 trở lên, chỉ dùng thư viện chuẩn. Chạy từ thư mục project của gói nguồn.

```powershell
python .\build.py
```

Build đọc `bootstrap.lua`, `core.lua`, `profile.lua`, `runtime.lua`, `client.lua`, sau đó tạo script phân phối ở thư mục cha cùng manifest SHA-256. Đầu ra gồm các module được ghép trực tiếp và không cần tải thư viện UI bên ngoài.

## Kiểm thử cục bộ

Bộ kiểm thử dùng Lua 5.1 DLL sẵn có qua ctypes. Trên máy phát triển hiện tại dùng DLL đi kèm OBS Studio. Gói không chứa DLL này.

```powershell
python .\tests\run.py --lua-dll "C:\Program Files\obs-studio\bin\64bit\lua51.dll"
```

Kết quả lần chạy hiện tại gồm 46 kiểm tra phần lõi, 3 kiểm tra script test nhỏ, 15 kiểm tra bộ chẩn đoán và 79 kiểm tra điểm khởi chạy với Roblox services giả lập. Kiểm tra bao phủ execute lại 10 lần, đóng UI, cleanup, dừng tác vụ, cấu hình lỗi, schema mới, lỗi ghi, khôi phục dự phòng và xuất báo cáo khi thiếu clipboard.

Đây là kiểm tra logic và cú pháp bằng Lua 5.1. Khả năng thực thi Luau trên Delta, hiển thị Roblox và API lưu tệp của bản Delta cài trên máy vẫn chờ kiểm chứng. Tệp `zerogravity-test-results.json` ghi checksum bundle đã thử cùng các giới hạn này.

## Loader một dòng

Loader dùng được cần URL thật trỏ đến script đã phát hành. Gói hiện có script độc lập để thử trực tiếp. Chưa có kho/phía hosting được chọn cho Zerogravity nên chưa phát hành URL loader.

## Các quy ước cần giữ khi phát triển

- `profile.lua` chứa mọi ID, đường dẫn ứng viên và giả định phụ thuộc game. Đối chiếu dữ liệu trước khi kích hoạt logic gameplay.
- Hàm step của tác vụ chạy ngắn và không yield. Công việc dài được chia thành nhiều step, có giới hạn và ngừng được.
- Mỗi tính năng sở hữu một tên tác vụ duy nhất. Kết nối sự kiện được dọn khi đóng hoặc thay phiên.
- Khi bổ sung hành vi gameplay, UI phải hiện trạng thái thực tế và điều kiện chưa đáp ứng.
- Bảng cấp độ, điều kiện chuyển Sea và mục tiêu endgame sẽ được kiểm thử theo roadmap trước khi công bố độ bao phủ.
