# HP CAD BIM Studio — GIAI ĐOẠN 1: Phân tích & Thiết kế

> Phiên bản tài liệu: 0.1 (bản nháp chờ phê duyệt) · Ngày: 2026-12-06
> Phạm vi: chỉ Giai đoạn 1. Chưa có mã nguồn sản phẩm. File `schema.sql` đi kèm đã chạy thử trên SQLite 3.53.

**Quy ước độ tin cậy:** thông tin về license/tính năng thư viện là dữ kiện công khai; mọi con số **ước lượng** (công sức, cấu hình máy, hiệu năng) được ghi rõ là *ước lượng* và sẽ được đo lại bằng benchmark ở các giai đoạn sau.

---

## 0. Phản biện trước khi vào thiết kế (cần anh/chị đọc trước)

| # | Vấn đề trong yêu cầu | Rủi ro | Đề xuất |
|---|---|---|---|
| 1 | Mục tiêu "tương đương AutoCAD 2020 + Revit 2020" | Hai sản phẩm này là kết quả hàng chục năm, hàng trăm người. Không thể đạt độ phủ tương đương trong một dự án nhỏ. | Định nghĩa **MVP** rõ (mục 2 & 10). Ưu tiên độ đúng kỹ thuật của ~20% lệnh dùng 80% thời gian. |
| 2 | Shared Project Database đặt ở **GĐ5** | Nếu GĐ2–4 xây trên mô hình dữ liệu riêng rồi mới "tích hợp", gần như chắc chắn phải viết lại. | **Thiết kế và dùng Shared DB ngay từ GĐ2.** GĐ5 chỉ còn là công cụ chuyển đổi/liên kết/đồng bộ. |
| 3 | IFC đặt ở **GĐ6** | IFC là "xương sống" trao đổi BIM; nếu mô hình BIM không ánh xạ được sang IFC thì phải sửa lại GĐ4. | Đưa **IFC Export cơ bản vào cuối GĐ4** để kiểm chứng mô hình BIM sớm. |
| 4 | DWG / RVT / RFA | Định dạng độc quyền, không có đặc tả công khai. Thư viện mở cho DWG là GPL (ép cả phần mềm thành GPL); RVT/RFA chỉ có SDK thương mại. | Xem mục 3. Cần anh/chị **quyết định mô hình license** (đóng hay mở mã nguồn). |
| 5 | Repo hiện tại `ban-hang` là app bán hàng (PWA) | Trộn hai dự án không liên quan trong một repo; repo này có vẻ đang public (GitHub Pages). | Tạo **repo riêng (private)** cho HP CAD BIM. Tài liệu GĐ1 tạm đặt ở thư mục `hp-cad-bim/` trên branch này. |
| 6 | Môi trường phát triển | Container của tôi chạy Linux; sản phẩm đích là Windows. | Code đa nền tảng (C++/Qt), build & test Windows tự động bằng **GitHub Actions (windows runner)**; nghiệm thu cuối trên máy Windows thật của anh/chị. |
| 7 | "Giao diện tương tự AutoCAD/Revit" | Rủi ro nhãn hiệu/trade dress nếu sao chép icon, tên, bố cục y hệt. | Học **quy trình làm việc** (ribbon, command line, project browser — là khái niệm chung), nhưng **icon, tên sản phẩm, đồ họa tự thiết kế**. Tên lệnh dạng `LINE`, `TRIM` là thuật ngữ chung, dùng được. |

---

## 1. Đánh giá khả năng xây dựng

**Kết luận: Khả thi về mặt kỹ thuật, với điều kiện thu hẹp phạm vi phiên bản đầu và chấp nhận giới hạn ở định dạng độc quyền.**

Lý do khả thi: các phần khó nhất (hình học B-rep 3D, đọc/ghi STEP/IGES, IFC) đã có thư viện mã nguồn mở, trưởng thành, license cho phép dùng trong phần mềm đóng:

- **Open CASCADE Technology (OCCT)** — LGPL 2.1 + exception: B-rep solid, Boolean, fillet, extrude/revolve/sweep/loft, STEP/IGES/STL/glTF/OBJ, hidden-line removal.
- **IfcOpenShell** — LGPL 3.0: đọc/ghi IFC2x3, IFC4, IFC4x3, sinh hình học từ IFC.
- **Qt 6** — LGPL 3.0 (với các module cần dùng): UI desktop, in ấn, xuất PDF vector.
- **SQLite** — public domain: file dự án.

Phần **không** có sẵn, phải tự xây (chiếm phần lớn công sức):
1. Lõi CAD 2D (trim/extend/offset/fillet chính xác, snap, polar tracking, command line).
2. Mô hình BIM tham số (tường tự nối góc, cửa cắt tường, sàn theo biên, mái theo độ dốc...).
3. **Sinh bản vẽ từ mô hình 3D** (mặt bằng cắt, mặt đứng, mặt cắt có nét khuất, hatch vật liệu) — đây là phần khó nhất của BIM.
4. Cơ chế liên kết CAD ↔ BIM, Undo/Redo, lịch sử thay đổi.
5. Trình đọc/ghi DXF (khuyến nghị tự viết — xem mục 5).

### So sánh 3 hướng tiếp cận

| Tiêu chí | A. Tự xây lõi, dùng lại thư viện (OCCT, IfcOpenShell, Qt) | B. Fork FreeCAD (LGPL, đã có OCCT + IFC + BIM Workbench) | C. C#/WPF + thư viện .NET |
|---|---|---|---|
| Thời gian ra bản chạy được đầu tiên | Chậm hơn | **Nhanh nhất** (đã có 3D, IFC, tường/cửa) | Trung bình |
| Kiểm soát kiến trúc dữ liệu Shared DB | **Toàn quyền** | Thấp — phải theo mô hình `App::Document` của FreeCAD | Toàn quyền |
| Trải nghiệm vẽ 2D kiểu AutoCAD | Thiết kế từ đầu, tối ưu được | Yếu (Draft/Sketcher không theo tư duy command-line AutoCAD), sửa sâu rất tốn | Thiết kế từ đầu |
| Hiệu năng bản vẽ 2D lớn | Tối ưu riêng được | Hạn chế (mỗi đối tượng là một object Python/C++ nặng) | Tốt nếu tự viết renderer |
| Kernel 3D | OCCT gốc (C++) | OCCT gốc | OCCT qua wrapper C# (không đầy đủ, phải tự bọc) hoặc kernel thương mại |
| IFC | IfcOpenShell | IfcOpenShell | xBIM Toolkit (CDDL) |
| Bảo trì về sau | Code của mình, hiểu toàn bộ | Phải theo kịp upstream FreeCAD (rất lớn, đổi nhanh) | Code của mình |
| Chỉ chạy Windows? | Đa nền tảng | Đa nền tảng | Chủ yếu Windows |

**Khuyến nghị: Hướng A.** Hướng B đáng cân nhắc nếu ưu tiên số 1 là có BIM 3D sớm và chấp nhận UI 2D khác AutoCAD; nhưng yêu cầu cốt lõi của anh/chị là *một DB dùng chung + trải nghiệm CAD kiểu AutoCAD*, mà cả hai đều đi ngược kiến trúc FreeCAD. Hướng C bị nghẽn ở kernel 3D (không có kernel B-rep .NET mở nào ngang OCCT).

---

## 2. Những chức năng có thể triển khai đầy đủ (bằng công nghệ mở, hợp pháp)

| Nhóm | Chức năng | Ghi chú kỹ thuật |
|---|---|---|
| Vẽ 2D | Line, Polyline (có bulge), Circle, Arc, Rectangle, Polygon, Ellipse, Spline (NURBS), Hatch, Boundary | Spline/Ellipse dùng `Geom2d` của OCCT; Hatch/Boundary dùng Clipper2 (Boost License) + tự viết nhận diện vùng kín |
| Sửa 2D | Move, Copy, Rotate, Mirror, Scale, Stretch, Offset, Trim, Extend, Fillet, Chamfer, Array (rect/polar/path), Explode, Join, Align | Tự viết trên hình học giải tích; Offset spline dùng OCCT |
| Kỹ thuật | Dimension (linear/aligned/angular/radial/diameter/ordinate), Leader, Text, MText, Centerline, XLine/Ray, Block, Group, Layer, Properties | Dimension liên kết (associative) với hình học qua bảng `relation` |
| Hỗ trợ vẽ | Grid, Snap, OSNAP (end/mid/cen/int/perp/tan/nea/qua/ext), Ortho, Polar, Dynamic Input, UCS, Zoom, Pan | |
| 3D | Box, Sphere, Cylinder, Cone, Extrude, Revolve, Sweep, Loft, Union/Subtract/Intersect, Fillet/Chamfer cạnh 3D, Mesh, Surface | OCCT `BRepPrimAPI`, `BRepOffsetAPI`, `BRepAlgoAPI`, `BRepFilletAPI` |
| Hiển thị 3D | Wireframe, Hidden Line, Shaded, Conceptual, Realistic (mức PBR cơ bản), Orbit, Ortho/Persp, 6 hướng chuẩn, Section Box | OCCT TKOpenGl hỗ trợ clipping plane, PBR |
| BIM kiến trúc | Level, Grid, Wall (nhiều lớp), Floor, Roof (theo cạnh dốc), Ceiling, Door, Window, Stair (thẳng, chữ L, chữ U), Railing, Room, Area, Curtain Wall (lưới + tấm + đố) | Tự xây, sinh hình học bằng OCCT |
| BIM kết cấu | Column, Beam, Foundation (đơn, băng, bè), Structural Wall/Floor | Mức hình học + thông số; **không** có phân tích kết cấu |
| Quản lý | Material, Family/Type/Instance, Parameters, Schedules, bóc khối lượng (dài, diện tích, thể tích, khối lượng theo vật liệu) | Khối lượng tính từ solid B-rep (`BRepGProp`) — chính xác hình học |
| Định dạng mở | DXF, SVG, PDF (xuất), STEP, IGES, STL, OBJ, glTF/GLB, PLY, IFC2x3/IFC4 | |
| In | Print / Preview / nhiều sheet / PDF vector / máy in vật lý / A0–A5 + tùy chỉnh / tỷ lệ 1:1–1:500 / lineweight / màu–đen trắng / plot style | Qt `QPrinter` + `QPdfWriter` |
| Hệ thống | Undo/Redo nhiều bước, autosave, khôi phục sau crash, đa ngôn ngữ EN/VI, Unicode | |

**Giới hạn cần nói thẳng ngay cả với nhóm "đầy đủ":**
- **Family Editor** (tự vẽ family tham số có ràng buộc như Revit) cần bộ giải ràng buộc 2D/3D. Phiên bản đầu: family định nghĩa bằng template tham số (cửa, cửa sổ, cột... có sẵn, chỉnh kích thước/vật liệu). Family Editor đồ họa đầy đủ đề xuất làm sau MVP (dùng PlaneGCS – LGPL 2.1, bộ giải của FreeCAD Sketcher).
- **Rebar**: chỉ mức hình học + thống kê (đường kính, chiều dài, khối lượng). Không sinh thép tự động theo tiêu chuẩn.
- **Fillet/Chamfer 3D, Boolean** của OCCT đôi khi thất bại với hình học suy biến — phải có thông báo lỗi rõ và không làm hỏng mô hình (rollback giao dịch).
- **Realistic render**: mức OpenGL realtime, không phải ray-tracing kiểu V-Ray/Enscape.

---

## 3. Những chức năng bị giới hạn do định dạng độc quyền

| Định dạng | Tình trạng pháp lý / kỹ thuật | Phương án mở (miễn phí) | Phương án thương mại | Đề xuất phiên bản 1 |
|---|---|---|---|---|
| **DWG** | Độc quyền Autodesk, không có đặc tả chính thức | LibreDWG (**GPLv3** — ép toàn bộ phần mềm thành GPLv3; đọc khá, ghi hạn chế). libdxfrw (**GPLv2**, đọc DWG một phần) | ODA Drawings SDK (phí thành viên ODA hằng năm — cần liên hệ báo giá); Autodesk RealDWG (license thương mại) | **Chưa hỗ trợ trực tiếp.** Dùng DXF. Tùy chọn: nếu người dùng **tự cài** ODA File Converter (công cụ miễn phí của ODA), phần mềm gọi nó để chuyển DWG↔DXF. Không đóng gói kèm; cần rà soát EULA trước khi làm. |
| **DGN** | V7: định dạng cũ, đã có trình đọc mở. V8: độc quyền Bentley | GDAL/OGR (MIT) — đọc/ghi DGN **V7** | ODA Drawings SDK (V8) | Hỗ trợ DGN V7 qua GDAL; V8 → **không** hỗ trợ |
| **RVT / RFA** | Độc quyền Autodesk, đóng hoàn toàn | Không có | ODA BimRv SDK (thương mại); Revit API (bắt buộc có Revit có license chạy trên máy) | **Không hỗ trợ.** Trao đổi với Revit qua **IFC** (Revit nhập/xuất IFC) |
| **FBX** | Độc quyền Autodesk | Assimp (BSD-3): nhập tốt, xuất ở mức cơ bản | Autodesk FBX SDK (miễn phí dùng nhưng license riêng, không phải mã nguồn mở) | Nhập qua Assimp; xuất ở mức thử nghiệm |
| **3DS** | Định dạng cũ, đã được giải mã công khai | Assimp nhập/xuất | — | Hỗ trợ (chỉ mesh) |
| **AI (Illustrator)** | Độc quyền Adobe; file từ bản CS trở lên thường lưu kèm lớp PDF | Đọc qua PDF nếu file có "PDF compatible" | — | Nhập hạn chế qua đường PDF |
| **PDF nhập** | Đặc tả mở, nhưng PDF là "bản in" — mất layer ngữ nghĩa, block, kích thước liên kết | PDFium (BSD-3) đọc path vector | — | Nhập **vector thuần** (line/curve/text) có cảnh báo; không phục hồi được đối tượng gốc |

**Giới hạn bản chất (không phải do license) khi chuyển định dạng:**
- STL/OBJ/PLY/3DS/glTF là **lưới tam giác** → nhập vào là Mesh, **không** tự trở thành solid B-rep hay cấu kiện BIM.
- STEP/IGES là hình học thuần → nhập vào là Solid/Surface CAD; muốn thành cấu kiện BIM phải qua công cụ "Gán loại cấu kiện".
- IFC → mức bảo toàn phụ thuộc phần mềm xuất (Revit, ArchiCAD xuất IFC khác nhau). Cấu kiện ngoài danh mục hỗ trợ sẽ nhập dưới dạng "Generic Model" có giữ Property Set.

**Quyết định cần anh/chị chốt:** phần mềm sẽ **đóng mã nguồn** (bán/phân phối nội bộ) hay **mở mã nguồn GPL**? Nếu chấp nhận GPLv3, có thể tích hợp LibreDWG để đọc DWG trực tiếp ngay. Nếu đóng mã nguồn, chỉ được dùng thư viện LGPL/MIT/BSD (như thiết kế dưới đây) và DWG phải đi qua ODA (thương mại) hoặc ODA File Converter do người dùng tự cài.

---

## 4. Kiến trúc phần mềm đề xuất

Nguyên tắc:
1. **Tách lõi khỏi UI**: toàn bộ engine là thư viện C++ không phụ thuộc Qt Widgets → test tự động được không cần giao diện.
2. **Một mô hình dữ liệu duy nhất** (Shared Project Model) — CAD Mode và BIM Mode chỉ là hai *bộ công cụ + bố cục UI* khác nhau thao tác trên cùng mô hình.
3. **Mọi thay đổi đi qua Transaction** → Undo/Redo, lịch sử, phát hiện thay đổi, autosave đều dựa trên một cơ chế.
4. **Hình học BIM là dữ liệu dẫn xuất**: lưu tham số (đường định vị, chiều cao, loại) → tái sinh solid khi cần; solid chỉ là cache.
5. **Plugin hóa Import/Export**: mỗi định dạng là một module độc lập, đăng ký qua interface chung.

### 4.1 Các tầng

```mermaid
flowchart TB
  subgraph UI["Tầng giao diện (Qt Widgets)"]
    CADUI["CAD Mode UI<br/>Ribbon CAD · Command Line · Layer Manager"]
    BIMUI["BIM Mode UI<br/>Ribbon BIM · Project Browser · Type Selector"]
    SHARED_UI["Thành phần chung<br/>Properties · Status Bar · View Cube · Dialogs · i18n"]
  end

  subgraph APP["Tầng ứng dụng"]
    CMD["Command Framework<br/>(lệnh, nhập tọa độ, jig/preview)"]
    TXN["Transaction Manager<br/>Undo/Redo · Change Log · Autosave"]
    SYNC["CAD↔BIM Sync Service<br/>nhận diện · liên kết · xung đột"]
    VIEWS["View & Sheet Manager"]
  end

  subgraph ENGINES["Tầng engine (C++ thuần, không phụ thuộc UI)"]
    GEOM["Geometry Engine<br/>2D giải tích + OCCT 3D"]
    CAD["CAD Engine<br/>entity, block, dimension, hatch"]
    BIM["BIM Engine<br/>element tham số, join, host, quantity"]
    DRAW["Drawing Generator<br/>cắt/chiếu 3D→2D, hidden line"]
    REND["Rendering Engine<br/>OpenGL 2D batch + OCCT V3d 3D"]
    IO["Import/Export Engine<br/>plugin theo định dạng"]
    PRINT["Print Engine<br/>QPrinter / PDF vector"]
  end

  subgraph DATA["Tầng dữ liệu"]
    MODEL["Project Model (in-memory)"]
    DB[("Project Database<br/>SQLite *.hpcb")]
  end

  CADUI --> CMD
  BIMUI --> CMD
  SHARED_UI --> APP
  CMD --> TXN
  CMD --> CAD
  CMD --> BIM
  SYNC --> CAD
  SYNC --> BIM
  VIEWS --> DRAW
  CAD --> GEOM
  BIM --> GEOM
  DRAW --> GEOM
  TXN --> MODEL
  CAD --> MODEL
  BIM --> MODEL
  MODEL <--> DB
  REND --> MODEL
  IO --> MODEL
  PRINT --> REND
```

### 4.2 Luồng một thao tác (ví dụ lệnh `WALL`)

```mermaid
sequenceDiagram
  participant U as Người dùng
  participant C as Command (WALL)
  participant T as TransactionManager
  participant B as BIM Engine
  participant G as Geometry (OCCT)
  participant M as Project Model
  participant R as Renderer
  U->>C: Click điểm đầu / điểm cuối
  C->>R: Preview (jig) – không ghi DB
  U->>C: Xác nhận
  C->>T: begin("WALL")
  T->>M: tạo element Wall (tham số)
  M->>B: element changed
  B->>B: tính join với tường lân cận
  B->>G: tái sinh solid (wall + join + lỗ cửa)
  G-->>M: cache BREP + bbox (R*Tree)
  C->>T: commit()
  T->>M: ghi change_log, tăng revision
  M-->>R: invalidate vùng thay đổi
```

### 4.3 Cơ chế chuyển đổi CAD ↔ BIM (yêu cầu quan trọng nhất)

**Nguyên tắc: không tự động biến mọi nét CAD thành BIM.** Luôn qua 3 bước: *Nhận diện → Xem trước & sửa → Xác nhận*.

| Chiều | Công cụ | Thuật toán / quy tắc | Kết quả liên kết |
|---|---|---|---|
| CAD → BIM | **Wall from Lines** | Chọn các line/polyline; tìm cặp đường song song có khoảng cách khớp chiều dày một Wall Type (dung sai cấu hình, vd ±2 mm); đường tim = trung bình; xử lý chữ L/T/+ | `cad_bim_link` (rule `WALL_FROM_PARALLEL_LINES`) |
| CAD → BIM | **Wall from Single Line** | 1 line = đường định vị; người dùng chọn Wall Type và vị trí định vị (tim/mép trong/mép ngoài) | như trên |
| CAD → BIM | **Door/Window from Block** | Bảng ánh xạ tên block → Family Type (người dùng cấu hình), vị trí + góc quay từ block insert, tìm tường host gần nhất | rule `DOOR_FROM_BLOCK` |
| CAD → BIM | **Column from Shape** | Hình chữ nhật/tròn kín trên layer chỉ định → cột tiết diện tương ứng | rule `COLUMN_FROM_SHAPE` |
| CAD → BIM | **Floor/Room from Boundary** | Vùng kín (dùng thuật toán Boundary) → Floor/Room | rule `FLOOR_FROM_BOUNDARY` |
| CAD → BIM | **Grid from Lines** | Line trên layer trục → Grid có tên | |
| BIM → CAD | **Export View to CAD** | Lấy kết quả Drawing Generator của 1 view (mặt bằng/mặt đứng/mặt cắt) → tạo entity CAD 2D trên layer theo category (A-WALL, A-DOOR...) | rule `PLAN_EXPORT`, chiều `BIM_TO_CAD` |

**Phát hiện thay đổi & xung đột** (đã hiện thực bằng trigger trong `schema.sql` và đã test):
- Mỗi element có `revision` tăng mỗi lần sửa.
- Liên kết lưu `cad_rev_at_sync` và `bim_rev_at_sync`.
- Chỉ phía CAD đổi → `CAD_CHANGED` → nút "Cập nhật BIM từ CAD" (xem trước trước khi áp dụng).
- Chỉ phía BIM đổi → `BIM_CHANGED` → nút "Cập nhật CAD từ BIM".
- Cả hai đổi → `CONFLICT` → hộp thoại so sánh song song, người dùng chọn giữ bên nào; **không bao giờ tự ghi đè**.
- Một phía bị xóa → `BROKEN` → cảnh báo, cho phép tháo liên kết hoặc khôi phục.

Vì hai chế độ cùng dùng một DB và cùng hệ tọa độ nội bộ (mm), **chuyển tab không chuyển đổi dữ liệu** → không có rủi ro mất tọa độ/tỷ lệ khi chuyển chế độ.

### 4.4 Đơn vị & độ chính xác

| Hạng mục | Thiết kế | Lý do |
|---|---|---|
| Đơn vị lưu nội bộ | **mm** (độ dài), rad (góc), kg (khối lượng), kiểu `double` | Bản vẽ kỹ thuật hệ mét ở VN chủ yếu vẽ bằng mm; một chuẩn duy nhất tránh lỗi quy đổi |
| Đơn vị hiển thị | Cấu hình theo dự án: mm/cm/m, m², m³, kg/tấn, độ; số chữ số thập phân 0–8 | Chỉ ở tầng UI, không đổi dữ liệu |
| Dung sai hình học | 1e-6 mm cho so sánh điểm (cấu hình được); OCCT `Precision::Confusion()` = 1e-7 đơn vị mô hình | |
| Tọa độ lớn (VN-2000, Y ≈ 2.3×10⁶ m = 2.3×10⁹ mm) | Lưu `double` (≈15–16 chữ số có nghĩa → vẫn còn độ phân giải ~10⁻⁶ mm). **Renderer dùng float 32-bit chỉ ~7 chữ số** → bắt buộc render tương đối với **Project Base Point** | Tránh hiện tượng hình rung/méo khi zoom gần ở tọa độ lớn — lỗi phổ biến của phần mềm CAD tự viết |
| Import/Export | Đọc đơn vị khai báo trong file (DXF `$INSUNITS`, IFC `IfcUnitAssignment`, STEP `SI_UNIT`). Nếu thiếu/mơ hồ → **hỏi người dùng**, không tự đoán. Báo cáo bounding box trước khi nhập để người dùng phát hiện sai tỷ lệ | Đáp ứng "không tự ý thay đổi tỷ lệ" + "công cụ kiểm tra đơn vị đầu vào" |

---

## 5. Công nghệ và thư viện đề xuất

### 5.1 So sánh lựa chọn ngôn ngữ / UI

| Tiêu chí | **C++20 + Qt 6 (Widgets)** | C# + WPF | C++ + WPF (qua C++/CLI) |
|---|---|---|---|
| Tích hợp OCCT, IfcOpenShell (C++) | **Trực tiếp** | Qua wrapper, phải tự bọc nhiều API | Có, nhưng hai thế giới, debug phức tạp |
| Hiệu năng xử lý hình học | Cao nhất | Tốt, tốn chi phí marshaling khi gọi kernel | Cao |
| Tốc độ làm UI | Trung bình | **Nhanh** | Chậm (2 ngôn ngữ) |
| Ribbon / Docking | SARibbon (MIT), Qt Advanced Docking System (LGPL-2.1) | Có sẵn nhiều (Fluent.Ribbon - MIT, AvalonDock) | như WPF |
| In ấn & PDF vector | `QPrinter`, `QPdfWriter` có sẵn | `PrintDialog`, PDF cần thư viện thêm | |
| i18n (EN/VI, Unicode) | Qt Linguist (`.ts`), Unicode đầy đủ | `.resx` | |
| Đa nền tảng | Có (dễ CI trên Linux) | Không | Không |
| License | LGPL v3 — phải **link động**, cho phép người dùng thay DLL Qt | MIT (.NET) | |

**Chọn: C++20 + Qt 6 LTS (Widgets).** Lý do quyết định: kernel 3D và IFC đều là C++; tránh lớp wrapper là tránh một nguồn lỗi và chi phí bảo trì lớn.

### 5.2 Danh sách thư viện

| Thành phần | Thư viện | License | Dùng cho | Ghi chú tuân thủ |
|---|---|---|---|---|
| Ngôn ngữ / build | C++20, CMake, MSVC 2022, vcpkg | — | | |
| UI | Qt 6 LTS (Core, Gui, Widgets, OpenGLWidgets, PrintSupport, Svg, Sql không cần) | LGPL v3 | toàn bộ UI, in, PDF | link động, kèm thông báo license; **không** dùng module chỉ có GPL/thương mại (Qt Charts, Qt Quick 3D...) |
| Ribbon | SARibbon | MIT | Ribbon Toolbar | |
| Docking | Qt Advanced Docking System | LGPL 2.1 | Panel kéo thả, nhiều cửa sổ | |
| Kernel 3D | Open CASCADE Technology | LGPL 2.1 + exception | B-rep, Boolean, fillet, HLR, STEP/IGES/STL/OBJ/glTF/PLY | Phiên bản cụ thể chốt khi khởi tạo repo (dòng 7.9.x hoặc mới hơn) |
| Hiển thị 3D | OCCT Visualization (V3d/AIS, OpenGL) | như trên | 3D view, chọn, section | |
| Hiển thị 2D | Tự viết renderer OpenGL 3.3 (batch VBO) | — | Bản vẽ 2D lớn | AIS mỗi entity một object → quá nặng cho bản vẽ hàng trăm nghìn nét |
| Đa giác 2D | Clipper2 | Boost 1.0 | Hatch, boundary, offset vùng | |
| Ràng buộc (sau MVP) | PlaneGCS (từ FreeCAD) | LGPL 2.1 | Family Editor | |
| IFC | IfcOpenShell (C++ core) | LGPL 3.0 | IFC2x3 / IFC4 đọc/ghi | build từ source (dùng chung OCCT) |
| Mesh formats | Assimp | BSD-3 | OBJ, 3DS, FBX (nhập), PLY, glTF | |
| DXF | **Tự viết** (DXF là định dạng văn bản có tài liệu công khai của Autodesk) | của dự án | DXF R12 → 2018 đọc; ghi AC1015 (2000) & AC1032 (2018) | Tránh libdxfrw (GPL). Kiểm chứng chéo bằng **ezdxf** (Python, MIT) trong bộ test |
| DGN V7 | GDAL/OGR | MIT | DGN V7 | chỉ bật module cần thiết để giảm dung lượng |
| SVG | Tự viết xuất; nhập bằng nanosvg | zlib | | |
| PDF xuất | Qt `QPdfWriter` | LGPL v3 | PDF vector nhiều trang | |
| PDF nhập | PDFium | BSD-3 | vector path, text | |
| Cơ sở dữ liệu | SQLite (bật R*Tree) | Public domain | File dự án | |
| Tuần tự hóa | nlohmann/json (MIT), zstd (BSD) | | tham số, nén change log | |
| Crash dump | `MiniDumpWriteDump` (Windows API) — **chỉ lưu cục bộ** | — | chẩn đoán lỗi | Không gửi gì lên Internet |
| Test | GoogleTest (BSD-3), pytest + ezdxf + ifcopenshell (Python) cho test chéo | | | |
| Bộ cài | Inno Setup | miễn phí (license riêng, cho phép thương mại) | GĐ8 | |

---

## 6. Sơ đồ cấu trúc module (thư mục mã nguồn)

```
hp-cad-bim/
├─ CMakeLists.txt, vcpkg.json
├─ libs/                         # engine – không phụ thuộc Qt Widgets
│  ├─ hp_core/        Units, UUID, Math (Vec/Mat/Transform), Tolerance, Logging, i18n keys
│  ├─ hp_geom/        Geom2D giải tích (line/arc/ellipse/spline/polyline+bulge), giao cắt,
│  │                  offset/trim/extend/fillet; Geom3D = adapter OCCT
│  ├─ hp_model/       Element, Layer, Level, Grid, Material, Family/Type, View, Sheet,
│  │                  TransactionManager, ChangeLog, Undo/Redo, Event bus
│  ├─ hp_db/          Lưu/đọc SQLite, migration schema, autosave, backup, recovery
│  ├─ hp_cad/         Entity 2D/3D, Block, Hatch, Dimension, Text, Snap engine
│  ├─ hp_bim/         Wall/Floor/Roof/Door/Window/Stair/Column/Beam/... ; join; host; quantity
│  ├─ hp_drawing/     Sinh bản vẽ: cắt, chiếu, hidden line, hatch vật liệu, tag
│  ├─ hp_sync/        CAD↔BIM: nhận diện, liên kết, phát hiện thay đổi, xung đột
│  ├─ hp_render/      Renderer 2D (OpenGL) + adapter 3D (OCCT V3d)
│  ├─ hp_print/       Page setup, plot style, PDF, máy in
│  └─ hp_io/          Interface IImporter/IExporter + plugins:
│      ├─ io_dxf/  io_svg/  io_pdf/  io_dgn7/
│      ├─ io_step/ io_iges/ io_stl/ io_obj/ io_gltf/ io_ply/ io_3ds/ io_fbx/
│      └─ io_ifc/
├─ app/                          # Qt Widgets
│  ├─ shell/          MainWindow, Ribbon, QAT, Status bar, Docking, chuyển CAD/BIM Mode
│  ├─ cad_mode/       Command line, Layer Manager, OSNAP UI, Dynamic input
│  ├─ bim_mode/       Project Browser, Type Selector, Schedules UI, Family browser
│  ├─ common/         Properties panel, Object Explorer, View cube, dialogs Import/Export
│  └─ i18n/           hp_en.ts, hp_vi.ts
├─ tests/
│  ├─ unit/           GoogleTest cho từng lib
│  ├─ golden/         file mẫu DXF/IFC/STEP + kết quả kỳ vọng
│  └─ crosscheck/     Python: ezdxf, ifcopenshell kiểm chứng file do app xuất
├─ docs/
└─ installer/
```

**Quy tắc phụ thuộc** (kiểm tra tự động bằng CMake): `hp_core ← hp_geom ← hp_model ← (hp_cad, hp_bim) ← (hp_drawing, hp_sync, hp_io) ← app`. Không lib nào được phụ thuộc ngược lên `app`.

---

## 7. Thiết kế cơ sở dữ liệu

File dự án: **`*.hpcb` = 1 file SQLite** (cùng mô hình với GeoPackage). Ưu điểm: một file duy nhất dễ sao chép/sao lưu; ghi theo giao dịch ACID → mất điện không làm hỏng file; truy vấn được bằng SQL (Schedules, bóc khối lượng); có R*Tree cho truy vấn không gian.

DDL đầy đủ: [`schema.sql`](./schema.sql) (23 bảng gồm 1 bảng R*Tree, đã chạy thử: ràng buộc, trigger phát hiện xung đột, truy vấn không gian).

### 7.1 Mô hình quan hệ chính

```mermaid
erDiagram
  ELEMENT ||--o{ GEOMETRY : "có biểu diễn"
  ELEMENT }o--|| LAYER : "thuộc"
  ELEMENT }o--o| LEVEL : "thuộc tầng"
  ELEMENT }o--o| ELEMENT_TYPE : "là instance của"
  ELEMENT_TYPE }o--|| FAMILY : "thuộc"
  ELEMENT_TYPE ||--o{ TYPE_LAYER : "cấu tạo lớp"
  TYPE_LAYER }o--o| MATERIAL : "vật liệu"
  ELEMENT }o--o| ELEMENT : "host (cửa→tường)"
  ELEMENT ||--o{ RELATION : "join/bounds/attach"
  ELEMENT ||--o{ CAD_BIM_LINK : "cad_id / bim_id"
  ELEMENT }o--o| VIEW : "view-specific (chú thích)"
  SHEET ||--o{ VIEWPORT : ""
  VIEWPORT }o--|| VIEW : ""
  TXN ||--o{ CHANGE_LOG : ""
  ELEMENT }o--|| TXN : "created/modified"
```

### 7.2 Các quyết định thiết kế quan trọng

| Quyết định | Lựa chọn | Phương án đã loại & lý do |
|---|---|---|
| Một bảng `element` chung cho CAD & BIM | Có, phân biệt bằng `domain` (CAD/BIM/ANNO/DATUM) | Hai bảng riêng → chính là "hai dự án độc lập" mà yêu cầu cấm; khó chọn/hiển thị chung |
| Tham số | `params_json` (JSON) + cột cho thuộc tính hay truy vấn | Mô hình EAV (mỗi tham số một hàng) → chậm và phức tạp; SQLite có hàm JSON để Schedules truy vấn |
| Hình học BIM | Lưu tham số (DEF), solid là `CACHE_BREP` kèm `source_hash` | Lưu solid làm gốc → mất tính tham số, sửa chiều dày tường không cập nhật được |
| Hình học CAD 3D | `occt.brep.bin` (BinTools) | |
| Xóa | Xóa mềm (`is_deleted`) + change_log | Xóa cứng → không Undo được sau khi mở lại file |
| Undo/Redo | Stack trong bộ nhớ (nhanh) + `change_log` trong DB (bền vững, lịch sử) | |
| ID | UUID v4 bất biến | ID tự tăng → xung đột khi copy/paste giữa dự án, khi merge |
| Liên kết CAD↔BIM | Bảng `cad_bim_link` tường minh + trigger cập nhật trạng thái | Suy luận ngầm theo vị trí → không đáng tin cậy |
| Chỉ mục không gian | SQLite R*Tree | |

### 7.3 Lưu, sao lưu, khôi phục

| Cơ chế | Cách làm |
|---|---|
| Lưu | Mô hình làm việc trong bộ nhớ; `Save` ghi các element bẩn trong 1 giao dịch SQLite |
| Autosave | Mỗi N phút (mặc định 10, cấu hình được) ghi sang file `*.hpcb.autosave` bằng SQLite Online Backup API trong luồng nền — **không chặn UI**, không ghi đè file chính |
| Khôi phục sau crash | Khi mở app: nếu có autosave mới hơn file chính → hỏi người dùng khôi phục |
| Sao lưu | Giữ K bản `*.hpcb.bak1..K` khi Save (mặc định 3) |
| Kiểm tra toàn vẹn | `PRAGMA integrity_check` khi mở; kiểm tra `BRepCheck_Analyzer` cho hình học; element lỗi được cách ly vào danh sách "cần kiểm tra" thay vì làm hỏng cả file |
| Nâng cấp phiên bản | Bảng `project_info.schema_version` + script migration; luôn sao lưu trước khi migrate |

---

## 8. Thiết kế giao diện

Một cửa sổ chính, **chuyển chế độ bằng 2 tab lớn** ở góc trên trái (hoặc `Ctrl+Tab`). Khi chuyển: Ribbon, panel trái và bộ lệnh đổi; **mô hình, vùng chọn hiện tại và camera giữ nguyên**.

### 8.1 CAD Mode

```
┌─[QAT: New Open Save Undo Redo Print]──── HP CAD BIM Studio — Nha_pho_3_tang.hpcb ───────────┐
│ [■ CAD MODE] [  BIM MODE ]                                                                    │
│ Home │ Insert │ Annotate │ 3D Modeling │ Parametric │ View │ Manage │ Output │ Import/Export  │
│ ┌Draw──────────┐┌Modify───────────────┐┌Annotation──┐┌Layers────────────┐┌Block──┐┌Utilities┐ │
│ │Line Pline Arc││Move Copy Rotate Trim ││Text Dim    ││[A-WALL ▼] ◐ ❄ 🔒 ││Insert ││Measure  │ │
│ │Circle Rect.. ││Mirror Scale Offset.. ││Leader Table││Layer Properties  ││Create ││ID Point │ │
│ └──────────────┘└─────────────────────┘└────────────┘└──────────────────┘└───────┘└─────────┘ │
├──────────────┬─────────────────────────────────────────────────────────────┬──────────────────┤
│ Object       │ [Model] [Layout1] [Layout2] [+]                    [ViewCube]│ Properties       │
│ Explorer     │                                                             │ Line             │
│ ▸ Layers     │                  VÙNG VẼ (Drawing Area)                     │ Layer: A-WALL    │
│ ▸ Blocks     │                                                             │ Color: ByLayer   │
│ ▸ Groups     │                                                             │ Length: 3600 mm  │
│ ▸ Views      │         Y                                                   │ Start X: 0       │
│              │         └─X  (UCS icon)                                     │ ...              │
├──────────────┴─────────────────────────────────────────────────────────────┴──────────────────┤
│ Command: LINE                                                                                 │
│ Specify first point: 0,0                                                                      │
│ Specify next point or [Undo]: @3600<0  ▌                                                      │
├───────────────────────────────────────────────────────────────────────────────────────────────┤
│ 12450.00, 3600.00, 0.00 mm │ GRID SNAP ORTHO POLAR OSNAP DYN LWT │ 1:100 │ Đơn vị: mm │ VI/EN │
└───────────────────────────────────────────────────────────────────────────────────────────────┘
```

Command line hỗ trợ: tọa độ tuyệt đối `x,y[,z]`, tương đối `@dx,dy`, cực `@d<góc`, alias lệnh (`L`, `C`, `TR`, `O`...) cấu hình được, lặp lệnh bằng Enter/Space, tùy chọn trong ngoặc `[...]`, tự hoàn thành tên lệnh. Lệnh có tên tiếng Anh cố định (chuẩn chung), phần nhắc lệnh hiển thị theo ngôn ngữ đã chọn.

### 8.2 BIM Mode

```
┌─[QAT]────────────────────────────── HP CAD BIM Studio — Nha_pho_3_tang.hpcb ─────────────────┐
│ [  CAD MODE ] [■ BIM MODE]                                                                    │
│ Architecture │ Structure │ Insert │ Annotate │ Analyze │ Massing │ Collaborate │ View │ Manage  │
│ ┌Build─────────────────────────────┐┌Circulation──┐┌Room & Area┐┌Datum──────┐┌From CAD─────┐ │
│ │Wall Door Window Column Roof Floor││Stair Railing││Room Area  ││Level Grid ││Wall from    │ │
│ │Ceiling Curtain Wall Component    ││Ramp         ││Tag        ││Ref. Plane ││Lines/Blocks │ │
│ └──────────────────────────────────┘└─────────────┘└───────────┘└───────────┘└─────────────┘ │
├──────────────────┬───────────────────────────────────────────────────────────┬────────────────┤
│ Project Browser  │ [Tầng 1 ×] [3D {3D} ×] [Mặt cắt 1-1 ×] [Sheet A-101 ×]     │ Properties     │
│ ▾ Views          │                                                           │ [Basic Wall ▼] │
│   ▾ Floor Plans  │                                                           │ Tường gạch 220 │
│     Tầng 1       │                     VÙNG MÔ HÌNH                          │ Constraints    │
│     Tầng 2       │                                                           │  Base: Tầng 1  │
│   ▸ Ceiling Plans│                                                           │  Top: Tầng 2   │
│   ▸ Elevations   │                                                           │  Height: 3600  │
│   ▸ Sections     │                                                           │ Dimensions     │
│   ▸ 3D Views     │                                                           │  Length: 7200  │
│ ▸ Sheets         │                                                           │  Area: 25.92 m²│
│ ▸ Schedules      │                                                           │  Volume: 5.70m³│
│ ▸ Families       │                                                           │ Identity Data  │
│ ▸ Materials      │                                                           │ [Edit Type]    │
│ ▸ CAD Layers     │                                                           │                │
│ ▸ Blocks         │                                                           │                │
├──────────────────┴───────────────────────────────────────────────────────────┴────────────────┤
│ 1:100 │ Detail: Medium │ Visual: Shaded │ ⚠ 2 liên kết CAD→BIM đã thay đổi [Xem] │ VI/EN     │
└───────────────────────────────────────────────────────────────────────────────────────────────┘
```

Thông báo đồng bộ CAD↔BIM luôn hiện ở thanh trạng thái của **cả hai chế độ** để người dùng không bỏ sót xung đột.

### 8.3 Đa ngôn ngữ

- Toàn bộ chuỗi UI qua `tr()` của Qt → file `hp_en.ts`, `hp_vi.ts`; chuyển ngôn ngữ **không cần khởi động lại** (xử lý `QEvent::LanguageChange`).
- Test tự động: (1) không còn chuỗi chưa dịch trong `hp_vi.ts`; (2) chụp màn hình mọi hộp thoại ở cả 2 ngôn ngữ để kiểm tra tràn chữ (tiếng Việt thường dài hơn tiếng Anh 20–40%).
- Thuật ngữ chuyên ngành có bảng thuật ngữ thống nhất (vd Wall = Tường, Level = Cao độ tầng, Family = Họ cấu kiện).

---

## 9. Cấu hình máy tính

> Đây là **mục tiêu thiết kế** dựa trên yêu cầu của các thư viện (OCCT cần OpenGL ≥ 3.3 cho các tính năng hiển thị hiện đại) và kinh nghiệm với ứng dụng cùng loại — **sẽ được đo lại** bằng benchmark ở GĐ7 trước khi công bố chính thức.

| Hạng mục | Tối thiểu | Khuyến nghị (dự án nhà nhiều tầng, bản vẽ lớn) |
|---|---|---|
| Hệ điều hành | Windows 10 64-bit (22H2) | Windows 11 64-bit |
| CPU | 4 nhân, hỗ trợ AVX2 (Intel thế hệ 6 / AMD Ryzen 1000 trở lên) | 6–8 nhân, xung đơn nhân cao (Boolean/regen chủ yếu đơn luồng) |
| RAM | 8 GB | 16–32 GB |
| GPU | Hỗ trợ OpenGL 3.3, driver cập nhật (GPU tích hợp Intel UHD 620 trở lên) | GPU rời hỗ trợ OpenGL 4.5, VRAM ≥ 4 GB |
| Ổ cứng | SSD, trống ≥ 5 GB (bộ cài dự kiến < 1 GB, xác nhận ở GĐ8) | NVMe SSD |
| Màn hình | 1920×1080 | 2560×1440 hoặc 2 màn hình |

---

## 10. Lộ trình triển khai chi tiết

Đã điều chỉnh so với yêu cầu gốc (đánh dấu **[đổi]**).

| GĐ | Nội dung | Tiêu chí hoàn thành (đo được) |
|---|---|---|
| **1** | Phân tích & thiết kế (tài liệu này) | Anh/chị phê duyệt |
| **2** | CAD Core **+ Shared DB [đổi]**: khung app Qt, Ribbon, command line, Transaction/Undo, file `.hpcb`, autosave, renderer 2D, vẽ & sửa 2D, Layer, OSNAP/Ortho/Polar, Dimension, Text, Block, Hatch, **DXF đọc/ghi** | Bộ test 2D ≥ 95% pass; DXF round-trip với ezdxf không lệch tọa độ (> 1e-6 mm); mở bản vẽ 100.000 entity, pan/zoom ≥ 30 fps trên máy khuyến nghị |
| **3** | 3D Engine: solid, surface, mesh, Boolean, extrude/revolve/sweep/loft, fillet 3D, 5 visual style, orbit, section box; STEP/IGES/STL/OBJ/glTF/PLY | Thể tích solid sau xuất-nhập STEP lệch < 1e-6 tương đối; test Boolean trên bộ mẫu |
| **4** | BIM Engine: Level, Grid, Wall (join), Floor, Roof, Ceiling, Door/Window (host), Column, Beam, Foundation, Stair, Railing, Room, Material, Family/Type, Properties, Schedules, bóc khối lượng **+ IFC4 export cơ bản [đổi]** | Mô hình mẫu nhà 3 tầng dựng được; khối lượng khớp tính tay; IFC xuất qua `ifcopenshell.validate` không lỗi schema |
| **4b** | **Drawing Generator [tách riêng]**: mặt bằng cắt, mặt đứng, mặt cắt, hidden line, hatch vật liệu, tag | So sánh với bản vẽ tham chiếu của mô hình mẫu |
| **5** | Tích hợp CAD↔BIM: các công cụ Wall/Door/Column/Floor from CAD, Export View to CAD, đồng bộ & xung đột | Kịch bản 7 bước trong yêu cầu mục 3 chạy được, không mất dữ liệu, test tự động |
| **6** | Import/Export nâng cao: IFC2x3/IFC4 nhập đầy đủ, SVG, PDF nhập, DGN V7, 3DS, FBX nhập; DWG theo quyết định license | Báo cáo đối tượng không hỗ trợ; bộ file mẫu từ nhiều nguồn |
| **7** | Print Manager, Sheet, PDF nhiều trang, i18n hoàn chỉnh, tối ưu hiệu năng, Family Editor cơ bản (nếu còn ngân sách) | In 1:100 đo bằng thước trên giấy A3 sai số ≤ 0.5 mm; 100% chuỗi đã dịch |
| **8** | Bộ cài Inno Setup, cài offline, shortcut, gỡ cài đặt, test trên Windows sạch (VM), hướng dẫn tiếng Việt | Cài/gỡ trên Windows 10 & 11 sạch không cần môi trường lập trình |

---

## 11. Ước tính độ phức tạp & rủi ro kỹ thuật

### 11.1 Công sức (ước lượng, sai số ±50%)

Đơn vị: người-tháng của lập trình viên C++ có kinh nghiệm hình học. Đây là ước lượng theo kinh nghiệm, **không phải** số liệu đo.

| GĐ | Độ phức tạp | Người-tháng |
|---|---|---|
| 2 CAD Core + DB | Cao | 10–16 |
| 3 3D Engine | Trung bình (OCCT gánh phần lớn) | 5–9 |
| 4 BIM Engine | Rất cao | 12–20 |
| 4b Drawing Generator | Rất cao | 6–10 |
| 5 Tích hợp | Trung bình (vì DB đã chung từ GĐ2) | 3–6 |
| 6 IO nâng cao | Trung bình | 5–8 |
| 7 In, i18n, tối ưu | Trung bình | 4–7 |
| 8 Đóng gói, tài liệu | Thấp | 1–3 |
| **Tổng MVP** | | **≈ 46–79** |

Tôi (Claude) có thể viết phần lớn mã nguồn qua các phiên làm việc, nhưng **nút thắt thực tế** là: kiểm thử trên Windows thật, đánh giá UX bởi người dùng nghề (kiến trúc sư/kỹ sư), và chuẩn bị file mẫu thực tế (DXF/IFC từ dự án thật).

### 11.2 Rủi ro

| # | Rủi ro | Khả năng | Ảnh hưởng | Giảm thiểu |
|---|---|---|---|---|
| R1 | Phạm vi phình to (cố bằng AutoCAD/Revit) | Rất cao | Rất cao | Chốt MVP từng GĐ; tính năng mới vào backlog |
| R2 | Sinh bản vẽ từ 3D (hidden line, cắt) chậm/sai trên mô hình lớn | Cao | Cao | HLR đa giác (`HLRBRep_PolyAlgo`) cho xem nhanh, HLR chính xác cho in; tính nền, cache theo view |
| R3 | Boolean/Fillet OCCT thất bại với hình học suy biến | Trung bình | Trung bình | Fuzzy Boolean, kiểm tra đầu vào, rollback giao dịch, thông báo rõ |
| R4 | Tường nối góc phức tạp (nhiều tường gặp nhau, tường cong) | Cao | Trung bình | Bắt đầu với L/T/+ thẳng; tường cong sau |
| R5 | DXF từ phần mềm khác có biến thể không chuẩn | Cao | Trung bình | Thư viện file mẫu thật; parser chịu lỗi + báo cáo |
| R6 | Mất chính xác hiển thị ở tọa độ lớn | Trung bình | Cao | Project Base Point + render tương đối (đã thiết kế) |
| R7 | Rò rỉ bộ nhớ / treo UI | Trung bình | Cao | RAII/smart pointer, AddressSanitizer trong CI, tác vụ nặng chạy thread nền có hủy được |
| R8 | Vi phạm license (vô tình link GPL, link tĩnh Qt) | Thấp | Rất cao | Danh sách thư viện được duyệt; CI kiểm tra license (vcpkg SBOM) |
| R9 | Driver OpenGL lỗi trên máy cũ | Trung bình | Trung bình | Phát hiện phiên bản OpenGL khi khởi động; fallback phần mềm (Mesa llvmpipe) chế độ an toàn |
| R10 | DWG là nhu cầu số 1 của người dùng VN nhưng không hỗ trợ trực tiếp | Cao | Cao | Quyết định license sớm (mục 3); hướng dẫn quy trình DXF |

---

## 12. Kế hoạch kiểm thử & nghiệm thu

### 12.1 Các tầng kiểm thử

| Tầng | Công cụ | Chạy khi |
|---|---|---|
| Unit test engine (hình học, model, DB) | GoogleTest | Mỗi commit (CI Linux + Windows) |
| Golden test I/O | So sánh file xuất với kết quả kỳ vọng | Mỗi commit |
| Kiểm chứng chéo | Python: `ezdxf` đọc DXF ta xuất; `ifcopenshell.validate` kiểm IFC; OCCT đọc lại STEP | Mỗi commit |
| Property-based / fuzz | Sinh hình ngẫu nhiên kiểm tra bất biến (vd trim rồi extend trả về gốc; diện tích không đổi khi move/rotate) | Hằng đêm |
| UI test | Qt Test (mô phỏng nhập lệnh command line) | Mỗi PR |
| Hiệu năng | Benchmark mở file / pan-zoom / regen, có ngưỡng | Mỗi PR quan trọng |
| Bộ nhớ | AddressSanitizer, LeakSanitizer (Linux), Visual Studio diagnostics (Windows) | Hằng đêm |
| Nghiệm thu thủ công | Kịch bản do anh/chị thực hiện trên Windows | Cuối mỗi GĐ |

### 12.2 Bộ kiểm thử theo yêu cầu (mục 15) — tiêu chí đạt

| Bộ test | Tiêu chí đạt |
|---|---|
| Vẽ 2D | Mọi lệnh có test tọa độ kết quả với dung sai 1e-6 mm |
| Dựng hình 3D | Thể tích/diện tích (`BRepGProp`) khớp công thức giải tích; solid hợp lệ theo `BRepCheck_Analyzer` |
| CAD → BIM | Tường sinh từ cặp line có đường tim, chiều dày đúng; liên kết được ghi; sửa line → trạng thái `CAD_CHANGED` |
| BIM → CAD | Mặt bằng xuất ra CAD trùng tọa độ mô hình; layer theo category |
| Import/Export DXF | Round-trip: số entity, layer, tọa độ, đơn vị giữ nguyên; ezdxf đọc được không lỗi |
| Import/Export IFC | Validate schema; số lượng cấu kiện theo loại khớp; Property Set giữ nguyên; mở được bằng phần mềm xem IFC miễn phí khác |
| Import/Export STEP | Thể tích, bounding box khớp trước/sau |
| Lưu & mở lại | Hash nội dung mô hình trước khi lưu = sau khi mở; giả lập "kill process" giữa lúc lưu → file không hỏng |
| In PDF | Kích thước trang đúng khổ; đo một đoạn 1000 mm ở tỷ lệ 1:100 = 10 mm trong PDF (sai số ≤ 0.01 mm) |
| In giấy | Nghiệm thu thủ công: in A3 1:100, đo bằng thước |
| Chuyển ngôn ngữ | 100% chuỗi đã dịch; không tràn chữ trên ảnh chụp tự động |
| Đơn vị mét | Đổi đơn vị hiển thị không làm đổi dữ liệu (hash không đổi); nhập DXF khai báo m vs mm cho kích thước đúng |
| Độ chính xác hình học | Tọa độ VN-2000 (vd X = 580000 m, Y = 2300000 m): thao tác move/rotate/trim giữ chính xác ≤ 1e-6 mm |

### 12.3 Bảng trạng thái chức năng

Theo dõi trong [`FEATURE_STATUS.md`](./FEATURE_STATUS.md) với 5 trạng thái bắt buộc: *Chưa triển khai · Đang triển khai · Đã triển khai · Đã kiểm thử · Chưa đạt yêu cầu*. Một chức năng chỉ được chuyển sang **Đã kiểm thử** khi có test tự động tương ứng đang pass trên CI Windows (hoặc biên bản nghiệm thu thủ công với các mục chỉ test được bằng tay như in giấy).

---

## 13. Các quyết định cần anh/chị phê duyệt

1. **Hướng kiến trúc**: A (tự xây lõi + OCCT/IfcOpenShell/Qt) — khuyến nghị — hay B (fork FreeCAD)?
2. **Mô hình license**: đóng mã nguồn (chỉ dùng LGPL/MIT/BSD; DWG qua ODA thương mại hoặc ODA File Converter người dùng tự cài) hay mở mã nguồn GPLv3 (được dùng LibreDWG)?
3. **Repo**: tạo repo private riêng cho HP CAD BIM (khuyến nghị) thay vì dùng repo `ban-hang`?
4. **Điều chỉnh lộ trình**: Shared DB từ GĐ2, IFC export cơ bản ở GĐ4, tách GĐ4b Drawing Generator?
5. **Đơn vị nội bộ mm** và tên đuôi file dự án `.hpcb`?
6. **Phạm vi MVP**: đồng ý Family Editor đồ họa và Rebar nâng cao để sau MVP?
