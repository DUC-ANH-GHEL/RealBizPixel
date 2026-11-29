# GAME SPECIFICATION: REALBIZ PIXEL (SANDBOX BUSINESS SIMULATOR)

## 1. TỔNG QUAN & NỀN TẢNG
- **Engine:** Godot 4.3+ (GDScript chuẩn, có khai báo kiểu dữ liệu tĩnh - Static Typing).
- **Nền tảng mục tiêu:** Mobile-first (xuất bản đồng thời Android `.aab` và iOS `.ipa`).
- **Đồ họa:** 2D Top-Down Pixel Art (phong cách Stardew Valley).
  - Độ phân giải gốc (Viewport): `640x360` (Ngang - Landscape), Stretch Mode: `canvas_items`, Aspect: `expand`.
  - Bắt buộc đặt `default_texture_filter = Nearest` để ảnh pixel sắc nét, không bị mờ.
- **Nguyên tắc Asset cho bản MVP:** KHÔNG tham chiếu đến các file `.png` chưa tồn tại gây lỗi crash. Hãy viết script `PlaceholderArt.gd` tạo sẵn các `ImageTexture` pixel art 16x16 / 32x32 sắc nét bằng code (nhân vật, bàn làm việc, khách hàng, tường, sàn) để chạy được ngay lập tức. Cấu trúc code phải tách biệt để sau này thay thế bằng SpriteSheet thật từ itch.io chỉ trong 1 phút.

## 2. TRIẾT LÝ GAMEPLAY (THỊ TRƯỜNG THẬT, KHÔNG PHẢI GAME BẤM NÚT RA TIỀN)
- Người chơi bắt đầu từ hai bàn tay trắng (vốn ít, phòng trọ nhỏ), tự chọn cách kiếm tiền: đi làm thuê -> tự doanh -> mở công ty -> thuê nhân sự -> mở rộng đế chế.
- **Không có công thức cố định cứ làm là lãi.** Mọi hoạt động đều có rủi ro lỗ vốn, cháy quảng cáo, nhân sự phá hoại, đối thủ phá giá.
- Người chơi phải tự đọc Báo cáo cuối ngày (Daily Report) để "bắt bệnh" doanh nghiệp và tự điều chỉnh (đổi giá, đổi nội dung Ads, sa thải nhân viên, cắt giảm chi phí).

## 3. CÁC HỆ THỐNG CỐT LÕI (CORE SYSTEMS)
### A. Phễu Bán Hàng & Quảng Cáo (Ad Funnel)
- Không tính doanh thu trực tiếp từ tiền Ads. Phải đi qua phễu 4 tầng:
  1. `Impressions` = Ngân sách Ads / CPM (CPM biến động ngẫu nhiên mỗi ngày theo đấu thầu thị trường + độ bão hòa).
  2. `Ad Fatigue (Bão hòa)`: Chạy cùng 1 mẫu Creative quá 3-5 ngày sẽ làm CTR tụt thảm hại, buộc người chơi phải tự đổi Creative hoặc đổi kênh.
  3. `Visits` = Impressions * CTR (phụ thuộc chất lượng Creative và kỹ năng nhân sự Marketing).
  4. `Orders` = Visits * Conversion Rate (phụ thuộc: Giá bán so với giá thị trường, Chất lượng sản phẩm, Uy tín thương hiệu).
  5. `Return/Cancel Rate (Tỷ lệ hoàn/bom hàng)`: Nếu chất lượng kém hoặc giao chậm, tỷ lệ hoàn đơn tăng cao gây lỗ phí vận hành.

### B. Dòng Tiền & Phá Sản (Cashflow & Burn Rate)
- Tách biệt rõ **Tiền mặt (Cash)** và **Giá trị hàng tồn kho (Inventory)**.
- Chi phí cố định (Tiền thuê mặt bằng, lương nhân viên, lãi vay) trừ tự động vào cuối ngày/tuần.
- Hết tiền mặt trả chi phí cố định -> Cảnh báo vỡ nợ -> Buộc phải bán tháo tồn kho cắt lỗ hoặc vay nóng lãi suất cao.

### C. Nhân Sự Là Biến Số Con Người (HR System)
- Mỗi nhân viên có 5 chỉ số ẩn/hiện: `Skill (Kỹ năng)`, `Creativity (Sáng tạo)`, `Morale (Tinh thần)`, `Honesty (Trung thực)`, `Salary (Lương)`.
- Nhân viên Marketing yếu `Creativity` hoặc `Morale` thấp -> đốt ngân sách Ads mà không ra khách.
- Nhân viên Thu ngân/Kho có `Honesty` thấp -> tự động phát sinh thất thoát tiền/hàng mỗi ngày nếu người chơi không kiểm kê hoặc sa thải.
- Lương thấp + ép việc -> tụt `Morale` -> làm ẩu -> tụt uy tín công ty -> tự ý nghỉ việc.

### D. Đối Thủ Cạnh Tranh (Dynamic Market)
- Thị trường có chỉ số `MarketDemand` biến động theo ngày/tuần.
- Khi người chơi có lãi liên tục, đối thủ AI sẽ phản ứng: giảm giá cạnh tranh (Price War) hoặc tăng đấu thầu quảng cáo làm CPM của người chơi tăng vọt.

## 4. KIẾN TRÚC THƯ MỤC CHUẨN
```text
res://
├── project.godot
├── autoload/
│   ├── EventBus.gd          # Quản lý toàn bộ Signals giao tiếp giữa các hệ thống
│   ├── GameManager.gd       # Quản lý thời gian (Ngày/Giờ), Save/Load (user://save.json)
│   ├── EconomyEngine.gd     # Lõi tính toán Phễu Ads, Dòng tiền, Tồn kho, Đối thủ
│   ├── HRManager.gd         # Quản lý tuyển dụng, lương, tâm lý, thất thoát nhân sự
│   └── PlaceholderArt.gd    # Tự sinh texture pixel 16x16 để chạy mượt không cần file ảnh ngoài
├── scenes/
│   ├── world/
│   │   ├── MainWorld.tscn   # Bản đồ khu phố + Văn phòng/Cửa hàng (dùng TileMapLayer)
│   │   ├── Player.tscn      # Nhân vật người chơi (hỗ trợ Touch/Tap-to-move & Keyboard)
│   │   ├── NPC.tscn         # Khách hàng & Nhân viên đi lại (có biểu cảm trên đầu)
│   └── ui/
│       ├── HUD.tscn         # Thanh tiền mặt, ngày, nút mở Laptop/Điện thoại điều hành
│       ├── Dashboard.tscn   # Bảng quản trị (Tổng quan, Marketing/Ads, Kho & Giá, Nhân sự)
│       └── DailyReport.tscn # Bảng báo cáo cuối ngày hiển thị phễu để người chơi "bắt bệnh"
└── scripts/
```
