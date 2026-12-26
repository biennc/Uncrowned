# Mùa gặt

Mở `index.html` bằng trình duyệt hỗ trợ WebGL 2. Bản xem chạy trực tiếp từ ổ đĩa, không cần cài đặt hoặc kết nối mạng.

- Kéo để xoay, cuộn hoặc chụm hai ngón để thu phóng. Dùng nút chuột phải để dịch khung nhìn ngoài chế độ bám theo.
- Các phím 1, 2, 3, 4 chọn toàn cảnh, ruộng, kho và góc bám theo người gùi. Bấm lại nút góc nhìn để đặt lại camera. Góc **Dân làng** đưa thời gian về đoạn đang mang lúa.
- Nút phát và tạm dừng điều khiển chuyển động. Nút tốc độ chuyển giữa 1×, 2× và 0,5×.

## Dùng mô hình trong Godot

Bản xem WebGL và game Godot dùng chung mã dựng mô hình. `models/` chứa bản chi tiết để xem gần. Game nạp trực tiếp các tệp trong [assets/harvest](../../assets/harvest/). Bản này giảm số lá lúa, hạt và nan gùi để giữ hình dáng rõ ở góc chơi. Các mô hình dùng màu đỉnh và trục Y hướng lên.

| Tệp | Nội dung |
| --- | --- |
| `rice-field.glb` | Luống lúa, bờ đất và một góc đã gặt. Gió được tính trong bản xem WebGL. |
| `granary.glb` | Kho gỗ, ngói, bậc đá, đèn và bao lương thực. Cửa hướng về +Z. |
| `villager.glb` | Người đeo gùi, các khớp phân cấp và hai hoạt ảnh tại chỗ `Walk_Loaded` và `Walk_Empty`. Nhân vật nhìn về +Z. |
| `settler.glb` | Một lưới dùng chung cho các hộ. UV đánh dấu trang phục, tay chân, cuốc, rìu và khúc gỗ. |
| `mayor-marta.glb` | Marta đội khăn trắng và mang sổ quản lý kho. |
| `mayor-tobin.glb` | Tobin đội mũ rộng vành có lông chim và đeo túi da. |
| `mayor-rurik.glb` | Rurik mặc giáp vai và đội mũ sắt có mào đỏ. |

Mỗi chu kỳ bước đi dài 0,96 m. Để bước chân khớp với tốc độ trong bản xem, đặt hoạt ảnh lặp và di chuyển nút gốc với tốc độ 0,77 m/s khi mang lúa, 1,1 m/s khi quay về. Clip điều khiển trực tiếp các bộ phận cứng của mô hình. Đường đi, đổi hướng và động tác giao nhận do bản xem điều khiển.

## Tạo lại và kiểm tra

Từ thư mục này, dùng Node.js 22 và chạy lần lượt `npm ci`, `npm run build`, `npm run build:game`, `npm test`. Lệnh `build` tạo lại `harvest.bundle.js` và ba tệp GLB chi tiết. Lệnh `build:game` tạo bảy tệp GLB cho Godot. Sau đó mở lại dự án để Godot nhập các tệp đã thay đổi và chạy [kiểm thử trong game](../../README.md#optional-quick-checks).

- `character.js` dựng người gùi và giải động học chân tay. `settler.js` dựng người đại diện từng hộ. `field.js` dựng ruộng, bó lúa và gió. `barn.js` dựng kho.
- `work-tools.js` dựng dụng cụ và khúc gỗ. Trong Godot, `settler_presentation.gd` chỉ hiện dụng cụ khi người lao động đã dừng ở nơi làm việc. Lưỡi cuốc hạ xuống mặt ruộng, còn lưỡi rìu bổ vào khúc gỗ đứng yên. Khi xem riêng tệp GLB, bạn sẽ thấy cả hai dụng cụ vì trình xem không có bộ đổ bóng của game.
- `mayor.js` dựng ba ứng viên với áo choàng tím và huy hiệu vàng. Mỗi người dùng một lưới. Godot nạp mô hình tương ứng khi bổ nhiệm và dùng chung bộ đổ bóng chuyển động tay chân với dân làng.
- `geo.js`, `landscape.js`, `ground.js` và `world.js` tạo hình học, cây cối, nền đất và bố trí cảnh.
- `state.js` tính quãng đường, hướng và tải của gùi. `cameras.js`, `lighting.js`, `ui.js` và `main.js` điều khiển góc nhìn, ánh sáng, giao diện và vòng lặp.
- `build.js` đóng gói Three.js cùng thông báo cấp phép MIT và xuất GLB. `checks.test.js` kiểm tra chu kỳ vận chuyển, chân chạm đất, định dạng, cấu trúc và hoạt ảnh sau khi nạp lại.

Trong game, lượng lúa được ghi sổ khi cập nhật ngày. Người gùi minh họa một chuyến từ ruộng đầu tiên giao được lúa trong ngày và trở về với gùi trống. Khi kho không nhận được lúa, các bó lúa vẫn ở ruộng. Đến cửa kho không làm tăng kho lần hai.

So sánh ngày 15 trong game ở cùng góc nhìn và độ phân giải 1280 × 720 bằng [ảnh trước](compare/day15-before.png) và [ảnh sau](compare/day15-after.png) khi tích hợp mô hình.
