# Đặc tả Yêu cầu Bài toán: Game 2048 Kiểu Xếp Hình (Falling 2048 / Drop & Merge)

Tài liệu này mô tả chi tiết tri thức, luật chơi, cơ chế khối rơi & gộp liên hoàn, hệ thống hỗ trợ, bảng giá trị/màu sắc và kiến trúc vẽ 2D cho bài toán **Game 2048 kết hợp Xếp hình (Tetris-style 2048)**.

---

## 1. Tổng quan & Mục tiêu

- **Thể loại:** Puzzle 2D kết hợp giữa **Xếp hình khối rơi (Tetris)** và **Gộp số lũy thừa 2 (2048)**.
- **Kích thước bàn cờ chuẩn:** Lưới dọc hình chữ nhật **5 cột × 8 hàng** (hoặc cấu hình **4 × 8** / **5 × 7**). Chiều cao đủ lớn để khối rơi tự do và tạo chuỗi phản ứng dây chuyền (cascade).
- **Mục tiêu chính:** Điều khiển các khối số tự động rơi xuống đúng cột hợp lý để gộp thành khối **2048** (và tiếp tục lên `4096`, `8192`, ...), đồng thời **không để cột khối chồng cao chạm trần**.

---

## 2. Cách hoạt động & Luật chơi cốt lõi

### 2.1. Khởi tạo & Sinh khối rơi (Spawn & Next Preview)
- Khi bắt đầu ván mới, lưới $5 \times 8$ trống hoàn toàn, `Score = 0`, `Level = 1`.
- **Khối đang rơi (Active Block):** Sinh ra tại hàng trên cùng (thường ở cột giữa, ví dụ cột `2` trong lưới 5 cột) và bắt đầu **tự động rơi xuống** từng bước theo nhịp trọng lực (Gravity Tick).
- **Dự báo khối kế tiếp (Next Tile Preview):** Hiển thị trước giá trị của khối tiếp theo sắp rơi để người chơi chủ động tính toán vị trí.
- **Giá trị khối sinh ra (Spawn Pool):**
  - Giai đoạn đầu: Sinh các giá trị nhỏ (`2`, `4`, và tỷ lệ nhỏ `8`).
  - Giai đoạn sau: Danh sách giá trị sinh ra tự động dịch chuyển lên (loại bỏ các số quá nhỏ khi đạt mốc lớn theo mục **2.5**, đồng thời mở khóa thêm `16`, `32`...) để giữ nhịp độ game phù hợp ở giai đoạn cao.

### 2.2. Điều khiển như game xếp hình
Trong lúc khối đang rơi từ trên xuống, người chơi có thể thực hiện các thao tác:
- **Di chuyển ngang (Trái / Phải):**
  - Phím `←` / `→` hoặc `A` / `D` (Desktop), chạm cột hoặc vuốt trái/phải (Mobile).
  - Khối chỉ dịch sang cột bên cạnh nếu ô ở hàng hiện tại của cột đó đang trống (không đi xuyên qua khối đã xếp sẵn).
- **Rơi nhanh (Soft Drop):**
  - Giữ phím `↓` / `S` hoặc vuốt xuống nhẹ để tăng tốc độ rơi của khối.
- **Thả rơi tức thì (Hard Drop):**
  - Nhấn `Space` (hoặc vuốt nhanh xuống) để khối rơi thẳng ngay lập tức xuống vị trí thấp nhất còn trống trong cột hiện tại.
- **Bóng định vị (Ghost Piece):** *(Khuyến nghị UX)*
  - Hiển thị một khung viền mờ tại đáy cột hiện tại để người chơi thấy trước chính xác vị trí khối sẽ đáp xuống.

### 2.3. Cơ chế đáp đất & Gộp khối (Landing & Contact Merge)
Khối đang rơi sẽ dừng lại (khóa vào lưới) khi chạm đáy bàn cờ hoặc chạm nóc một khối khác ngay bên dưới nó. Ngay tại thời điểm đáp đất:

1. **Kiểm tra trùng giá trị liền kề:**
   - Kiểm tra các ô tiếp xúc trực tiếp với khối vừa đáp xuống theo **4 hướng** (chủ yếu là **Dưới**, **Trái**, **Phải**).
   - Nếu có khối liền kề có **cùng giá trị $v$**, chúng sẽ **gộp lại** thành 1 khối mới có giá trị gấp đôi ($2v$).
2. **Xử lý khi chạm nhiều khối giống nhau cùng lúc:**
   - *Phương án chuẩn (khuyến nghị):* Gộp từng cặp theo thứ tự ưu tiên **Dưới $\rightarrow$ Trái $\rightarrow$ Phải** (hoặc tất cả các ô cùng giá trị chạm trực tiếp đều bị hút vào ô vừa đáp để tạo khối mới; nếu chạm 2 ô cùng lúc có thể gộp thành $4v$, chạm 3 ô thành $8v$ tùy chế độ chơi). Cần thống nhất 1 quy tắc ngay từ đầu — quy tắc **hút các ô cùng giá trị liền kề vào vị trí khối đáp** (hoặc ưu tiên gộp xuống dưới trước) mang lại cảm giác chơi mượt và dễ đoán nhất.

### 2.4. Trọng lực sau gộp & Chuỗi phản ứng dây chuyền (Cascade & Combo)
Đây là điểm hấp dẫn cốt lõi của dòng game 2048 xếp hình:
1. Sau khi 2 (hoặc nhiều) khối gộp lại và để lại ô trống, **trọng lực** lập tức kéo toàn bộ các khối nằm lơ lửng phía trên rơi xuống lấp đầy các ô trống.
2. Khi các khối vừa rơi xuống vị trí mới, hệ thống **tự động kiểm tra lại điều kiện gộp** một lần nữa.
3. Nếu tiếp tục có cặp trùng giá trị chạm nhau, quá trình **Gộp $\rightarrow$ Rơi $\rightarrow$ Gộp** lặp lại tạo thành **Chuỗi Combo (Chain Reaction)** cho đến khi toàn bộ bàn cờ ổn định, sau đó mới sinh khối rơi tiếp theo.

### 2.5. Tự động xóa khối nhỏ nhất theo mốc giá trị (Milestone Min-Tile Elimination)
Khi người chơi gộp khối đạt đến một **mốc giá trị cố định** (mỗi mốc chỉ kích hoạt **1 lần** trong ván):
1. **Xóa toàn bộ khối nhỏ nhất trên bàn cờ:** Tất cả các khối đang có giá trị bằng mức nhỏ nhất hiện tại trên lưới bị xóa bỏ khỏi bàn cờ.
2. **Loại khỏi Spawn Pool & Cập nhật `Next`:** Giá trị đó bị loại khỏi danh sách sinh khối mới (nếu khối đang chờ trong ô `Next` có giá trị bị loại, tự động nâng lên giá trị nhỏ nhất mới).
3. **Trọng lực & Cascade:** Ngay sau khi các khối nhỏ bị xóa, trọng lực kéo các khối bên trên rơi xuống lấp chỗ trống và tự động kiểm tra chuỗi gộp liên hoàn (Cascade).

*Bảng mốc tham khảo (có thể cấu hình):*
| Mốc khối đạt được (lần đầu) | Giá trị bị xóa & ngừng sinh | Tập sinh khối mới (ví dụ) |
| :---: | :---: | :--- |
| **512** | `2` | `4, 8, 16` |
| **1024** | `4` | `8, 16, 32` |
| **2048** | `8` | `16, 32, 64` |
| **4096** | `16` | `32, 64, 128` |

### 2.6. Tốc độ rơi & Cấp độ (Gravity Scaling)
- **Nguyên tắc cân bằng nhịp độ (Pacing):** Ở dòng game kết hợp tư duy chiến thuật như 2048 rơi tự do, giai đoạn mở màn cần nhịp rơi đủ chậm để người chơi quan sát lưới `5 × 8`, đọc ô `NEXT` và tính toán chuỗi gộp (cascade), đồng thời vẫn cho phép dùng **Hard Drop** (chạm cột / vuốt xuống / `Space`) để thả nhanh theo ý muốn.
- **Tăng tốc theo 2 yếu tố (`Level` hoặc `Số lớn nhất - Max Tile`):**
  - **Khởi điểm (Level 1, Max Tile ≤ 8):** Nhịp rơi tự động là **`1350 ms / ô`** (~10.8 giây cho toàn bộ chiều cao 8 hàng).
  - **Lên Level:** Mỗi `2000` điểm tăng 1 Level (`level = 1 + score ~/ 2000`), tăng tốc độ rơi.
  - **Đạt số Max mới (`highestTile`):** Mỗi lần tạo được mốc khối lớn nhất mới từ `16` trở lên (`16, 32, 64, 128, 256, 512, 1024, 2048, ...`) cũng làm tăng bậc tốc độ (`tileTier`).
  - **Đường cong suy giảm mượt (Exponential Decay Curve):**
    $$\text{effectiveTier} = (\text{level} - 1) + \text{tileTier}(\text{highestTile})$$
    $$\text{intervalMs} = \text{clamp}\left(360 + (1350 - 360) \times 0.915^{\text{effectiveTier}},\; 360,\; 1350\right)$$
  - Nhờ đường cong tiệm cận này, tốc độ tăng rõ rệt mỗi khi lên Level hoặc phá kỷ lục khối lớn nhất mới nhưng không gây "sốc tốc độ" ở giai đoạn cao (`360 ms / ô` là ngưỡng tối đa).

### 2.7. Điều kiện Thắng & Thua
- **Thắng (Win):** Tạo được khối có giá trị **`2048`** lần đầu tiên. Hiển thị thông báo chúc mừng và cho phép chọn **"Chơi tiếp" (Endless Mode)** để chinh phục `4096`, `8192`...
- **Thua (Game Over):** Khi một cột xếp đầy lên tới hàng trên cùng khiến vị trí sinh khối mới bị chặn (không thể đặt khối mới vào và cũng không thể gộp ngay với ô bên dưới nó).
  - *Lưu ý:* Nếu khối mới sinh ra chạm ngay vào khối cùng giá trị ở đỉnh cột, nên ưu tiên cho phép gộp để cứu bàn cờ trước khi xét thua.

---

## 3. Cách tính điểm & Combo

### 3.1. Công thức lên điểm
- **Điểm gộp khối:** Mỗi lần tạo ra khối mới có giá trị $v_{\text{mới}}$, cộng **$+v_{\text{mới}}$** điểm:
  - `2 + 2 → 4`: **+4 điểm**
  - `64 + 64 → 128`: **+128 điểm**
  - `512 + 512 → 1024`: **+1024 điểm**
- **Hệ số thưởng Combo (Chain Multiplier):**
  - Trong cùng 1 lượt thả, nếu xảy ra chuỗi gộp liên hoàn $k$ bước ($k \ge 1$):
    $$\text{Điểm bước } k = v_{\text{mới}} \times k$$
    *(Ví dụ: bước 1 gộp ra `8` được `+8`; trọng lực kéo xuống gây gộp bước 2 ra `16` được `16 × 2 = +32` điểm).*
- **Điểm rơi nhanh (tùy chọn):** Cộng `+1` điểm cho mỗi hàng đi qua khi dùng Hard Drop / Soft Drop.

### 3.2. Lưu trữ Kỷ lục
- Lưu `Best Score` (và `Highest Tile`) vào bộ nhớ cục bộ (`localStorage` hoặc file) để giữ lại sau khi đóng/mở lại game.

---

## 4. Các hỗ trợ trong game (Power-ups / Supports)

| Hỗ trợ | Chức năng | Cơ chế hoạt động chi tiết |
| :--- | :--- | :--- |
| **Hold / Swap Next** | Giữ hoặc đổi khối đang rơi | Hoán đổi khối đang rơi hiện tại với khối trong ô `Next` (hoặc ô `Hold` riêng), chỉ dùng được 1 lần cho mỗi lượt rơi. |
| **Hammer (Búa phá khối)** | Xóa 1 khối bất kỳ | Người chơi tạm dừng rơi, chọn 1 khối đang nằm trên lưới để phá hủy. Các khối phía trên lập tức rơi xuống theo trọng lực (có thể kích hoạt combo). |
| **Swap Board (Đổi chỗ 2 khối)** | Hoán đổi 2 khối đã xếp | Chọn 2 khối bất kỳ trên lưới để đổi chỗ cho nhau, sau đó kiểm tra gộp khối nếu có cặp trùng nhau mới tạo thành. |
| **Undo (Hoàn tác)** | Quay lại lượt trước | Khôi phục trạng thái lưới và điểm số trước lượt thả gần nhất. |
| **Pause (Tạm dừng)** | Tạm dừng trọng lực | Đóng băng khối đang rơi và làm mờ nhẹ bàn cờ để người chơi nghỉ tay. |

- **Cơ chế nạp lượt:** Cấp sẵn một số lượt ban đầu (ví dụ `2 Hammer`, `2 Swap`, `3 Undo`) và thưởng thêm lượt khi người chơi đạt các mốc khối mới (`256`, `512`, `1024`...).

---

## 5. Giá trị khối & Bảng màu chuẩn

Giữ nguyên hệ màu ấm đặc trưng của 2048 để người chơi nhận diện giá trị tức thì bằng mắt:

| Giá trị khối | Màu nền (Background) | Màu chữ (Text) | Cỡ chữ gợi ý |
| :---: | :---: | :---: | :--- |
| **Ô trống** | `#cdc1b4` | — | — |
| **2** | `#eee4da` | `#776e65` | Lớn |
| **4** | `#ede0c8` | `#776e65` | Lớn |
| **8** | `#f2b179` | `#f9f6f2` | Lớn |
| **16** | `#f59563` | `#f9f6f2` | Lớn |
| **32** | `#f67c5f` | `#f9f6f2` | Lớn |
| **64** | `#f65e3b` | `#f9f6f2` | Lớn |
| **128** | `#edcf72` | `#f9f6f2` | Trung bình |
| **256** | `#edcc61` | `#f9f6f2` | Trung bình |
| **512** | `#edc850` | `#f9f6f2` | Trung bình |
| **1024** | `#edc53f` | `#f9f6f2` | Nhỏ |
| **2048** | `#edc22e` | `#f9f6f2` | Nhỏ |
| **4096+** | `#3c3a32` | `#f9f6f2` | Rất nhỏ (tự co theo số chữ số) |

- **Khung bàn cờ:** `#bbada0` | **Nền trang:** `#faf8ef` | **Ghost Piece:** Viền nét đứt hoặc nền cùng màu khối nhưng độ trong suốt `opacity: 0.25`.

---

## 6. Cách vẽ & Vòng lặp Game 2D (Rendering & Game Loop)

### 6.1. Vòng lặp Game (Game Loop)
Tuân theo kiến trúc chuẩn của game 2D:
```text
INPUT   → Đọc phím (Trái/Phải/Xuống/Space) hoặc thao tác vuốt/chạm cột
UPDATE  → Cập nhật vị trí rơi theo delta time (hoặc gravity tick), xử lý va chạm, gộp & cascade
RENDER  → Vẽ lại các lớp (Nền → Ghost → Khối tĩnh → Khối đang rơi → Hiệu ứng)
```

### 6.2. Cấu trúc phân lớp hiển thị (Layering)
1. **Lớp 1 — Nền lưới tĩnh (Background Grid):** Vẽ khung `#bbada0` và $5 \times 8 = 40$ ô trống `#cdc1b4`.
2. **Lớp 2 — Ghost Piece (Bóng định vị):** Vẽ khung mờ ở hàng thấp nhất mà khối đang rơi sẽ chạm tới trong cột hiện tại.
3. **Lớp 3 — Khối đã cố định (Settled Tiles):** Vẽ toàn bộ ma trận khối đang nằm trên bàn cờ.
4. **Lớp 4 — Khối đang rơi (Active Falling Tile):** Vẽ khối đang di chuyển từ trên xuống (nên nội suy tọa độ $y$ để rơi mượt thay vì giật từng ô, và làm mượt khi chuyển cột $x$).
5. **Lớp 5 — Hiệu ứng (VFX & Floating Text):**
   - **Merge Pop:** Khối mới gộp phóng to `scale(1.0 → 1.2 → 1.0)` trong `~150ms`.
   - **Min-Tile Elimination:** Các khối nhỏ nhất bị xóa theo mốc nháy sáng rồi thu nhỏ (`scale(1.0 → 0)`) trước khi các khối bên trên rơi xuống.
   - **Cascade Drop:** Các khối phía trên rơi xuống ô trống có gia tốc nhẹ.
   - **Combo & Score Pop-up:** Hiện chữ `+score`, `COMBO x2!` bay lên và mờ dần tại vị trí gộp.
   - **Screen Shake nhẹ:** Rung khung bàn cờ `2–4px` trong `80–120ms` khi tạo được khối lớn (`512+`) hoặc Combo $\ge 3$.

### 6.3. Bố cục giao diện (UI Layout)
- **Header:** Tiêu đề game, bảng `SCORE`, `BEST`, `LEVEL`, và ô `NEXT` hiển thị khối sắp rơi.
- **Khu vực trung tâm:** Bàn cờ dọc $5 \times 8$ (tỷ lệ khung 5:8, co giãn responsive theo chiều cao màn hình).
- **Thanh công cụ hỗ trợ:** Các nút `Pause`, `Hold/Swap`, `Hammer`, `Undo`, `New Game`.
- **Điều khiển cảm ứng (Mobile):** Hỗ trợ vuốt trực tiếp trên bàn cờ (trái/phải để đổi cột, vuốt xuống để rơi nhanh) hoặc chạm trực tiếp vào cột muốn thả.

---

## 7. Yêu cầu Kỹ thuật & Trường hợp biên (Edge Cases)

- **State Machine cho lượt chơi:** Chia rõ các trạng thái `FALLING` (đang rơi, nhận input điều khiển) $\rightarrow$ `RESOLVING` (đang chạy animation gộp & cascade, tạm khóa input thả khối mới) $\rightarrow$ `PAUSED` / `WIN` / `GAME_OVER`.
- **Xử lý Input mượt:** Tách biệt logic ma trận và bộ vẽ (Canvas 2D hoặc DOM + CSS Transform); chặn cuộn trang khi nhấn `Space` hoặc các phím mũi tên.
- **Các case test quan trọng:**
  1. Khối đáp xuống gộp cùng lúc với cả ô bên dưới và ô bên cạnh.
  2. Chuỗi phản ứng dây chuyền (Cascade) nhiều tầng liên tiếp sau khi gộp.
  3. Chạm nóc cột nhưng khối sinh ra trùng giá trị với ô đỉnh $\rightarrow$ gộp thành công thay vì báo Game Over sai.
  4. Dùng `Hammer` xóa khối ở đáy cột $\rightarrow$ toàn bộ cột trên rơi xuống và tự kiểm tra gộp tiếp.
  5. Đạt mốc lần đầu (ví dụ `512`) $\rightarrow$ xóa hết các khối `2` trên lưới, cập nhật ô `Next` nếu đang là `2`, sau đó kích hoạt trọng lực và kiểm tra cascade.
