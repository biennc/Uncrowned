# Mùa gặt

Mở `index.html` bằng trình duyệt hỗ trợ WebGL 2. Bản xem chạy trực tiếp từ ổ đĩa, không cần cài đặt hoặc kết nối mạng.

- Kéo để xoay, cuộn hoặc chụm hai ngón để thu phóng. Dùng nút chuột phải để dịch khung nhìn ngoài chế độ bám theo.
- Các phím 1, 2, 3, 4 chọn toàn cảnh, ruộng, kho và góc bám theo người gùi. Bấm lại nút góc nhìn để đặt lại camera. Góc **Dân làng** đưa thời gian về đoạn đang mang lúa.
- Nút phát và tạm dừng điều khiển chuyển động. Nút tốc độ chuyển giữa 1×, 2× và 0,5×.

## Dùng mô hình trong Godot

Thư mục `tools/` được dự án bỏ qua bằng `.gdignore`. Để thử trong một dự án Godot, sao chép các tệp cần dùng từ `models/` vào thư mục tài nguyên mà Godot đang quét, chẳng hạn `res://assets/harvest/`. Các mô hình dùng màu đỉnh, trục Y hướng lên và một đơn vị tương ứng một mét.

| Tệp | Nội dung |
| --- | --- |
| `rice-field.glb` | Luống lúa, bờ đất và một góc đã gặt. Gió được tính trong bản xem WebGL. |
| `granary.glb` | Kho gỗ, ngói, bậc đá, đèn và bao lương thực. Cửa hướng về +Z. |
| `villager.glb` | Người đeo gùi, các khớp phân cấp và hai hoạt ảnh tại chỗ `Walk_Loaded` và `Walk_Empty`. Nhân vật nhìn về +Z. |

Mỗi chu kỳ bước đi dài 0,96 m. Để bước chân khớp với tốc độ trong bản xem, đặt hoạt ảnh lặp và di chuyển nút gốc với tốc độ 0,77 m/s khi mang lúa, 1,1 m/s khi quay về. Clip điều khiển trực tiếp các bộ phận cứng của mô hình. Đường đi, đổi hướng và động tác giao nhận do bản xem điều khiển.

## Tạo lại và kiểm tra

Từ thư mục này, dùng Node.js 22 và chạy lần lượt `npm ci`, `npm run build`, `npm test`. Quá trình build tạo lại `harvest.bundle.js` cho chế độ ngoại tuyến và ba tệp GLB. Phần mã nguồn được chia theo nhiệm vụ.

- `character.js` dựng nhân vật và giải động học chân tay. `field.js` dựng ruộng, bó lúa và gió. `barn.js` dựng kho.
- `geo.js`, `landscape.js`, `ground.js` và `world.js` tạo hình học, cây cối, nền đất và bố trí cảnh.
- `state.js` tính quãng đường, hướng và tải của gùi. `cameras.js`, `lighting.js`, `ui.js` và `main.js` điều khiển góc nhìn, ánh sáng, giao diện và vòng lặp.
- `build.js` đóng gói Three.js cùng thông báo cấp phép MIT và xuất GLB. `checks.test.js` kiểm tra chu kỳ vận chuyển, chân chạm đất, định dạng, cấu trúc và hoạt ảnh sau khi nạp lại.

Đây là mẫu xem cận cảnh phục vụ thiết kế. Cần đo hiệu năng và giảm chi tiết trước khi dùng nhiều nhân vật hoặc nhiều ruộng cùng lúc trên bản đồ lớn.
