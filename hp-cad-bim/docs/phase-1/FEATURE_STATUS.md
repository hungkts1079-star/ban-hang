# Bảng trạng thái chức năng — HP CAD BIM Studio

Trạng thái: `Chưa triển khai` · `Đang triển khai` · `Đã triển khai` · `Đã kiểm thử` · `Chưa đạt yêu cầu`
Quy tắc: chỉ ghi **Đã kiểm thử** khi có test tự động pass trên CI Windows (hoặc biên bản nghiệm thu thủ công). Giao diện/nút chưa có chức năng thật = `Chưa triển khai`.

Cập nhật lần cuối: 2026-12-06 (kết thúc GĐ1 — chưa có mã nguồn sản phẩm)

| Nhóm | Chức năng | GĐ | Trạng thái | Bằng chứng test |
|---|---|---|---|---|
| Dữ liệu | Schema Project DB (`schema.sql`) | 1 | Đã triển khai (bản nháp) | Chạy thử SQLite 3.53: ràng buộc BIM-type, trigger CAD_CHANGED/CONFLICT, R*Tree |
| Dữ liệu | Lưu/mở `.hpcb`, autosave, khôi phục | 2 | Chưa triển khai | |
| Dữ liệu | Transaction, Undo/Redo, change log | 2 | Chưa triển khai | |
| CAD 2D | Line, Polyline, Circle, Arc, Rectangle, Polygon, Ellipse, Spline | 2 | Chưa triển khai | |
| CAD 2D | Hatch, Boundary | 2 | Chưa triển khai | |
| CAD 2D | Move, Copy, Rotate, Mirror, Scale, Stretch | 2 | Chưa triển khai | |
| CAD 2D | Offset, Trim, Extend, Fillet, Chamfer, Array, Explode, Join, Align | 2 | Chưa triển khai | |
| CAD 2D | Dimension, Leader, Text, MText, Centerline, XLine | 2 | Chưa triển khai | |
| CAD 2D | Block, Group, Layer Manager, Properties | 2 | Chưa triển khai | |
| CAD 2D | Grid, Snap, OSNAP, Ortho, Polar, Dynamic Input, UCS, Zoom, Pan | 2 | Chưa triển khai | |
| CAD 2D | Command Line | 2 | Chưa triển khai | |
| IO | DXF Import / Export | 2 | Chưa triển khai | |
| 3D | Box, Sphere, Cylinder, Cone, Extrude, Revolve, Sweep, Loft | 3 | Chưa triển khai | |
| 3D | Boolean Union/Subtract/Intersect, Fillet/Chamfer 3D | 3 | Chưa triển khai | |
| 3D | Surface, Mesh | 3 | Chưa triển khai | |
| 3D | Visual styles, Orbit, Persp/Ortho, 6 hướng, Section Box | 3 | Chưa triển khai | |
| IO | STEP, IGES, STL, OBJ, glTF/GLB, PLY | 3 | Chưa triển khai | |
| BIM | Level, Grid | 4 | Chưa triển khai | |
| BIM | Wall, Floor, Roof, Ceiling, Curtain Wall | 4 | Chưa triển khai | |
| BIM | Door, Window, Stair, Railing | 4 | Chưa triển khai | |
| BIM | Column, Beam, Foundation, Structural Wall/Floor | 4 | Chưa triển khai | |
| BIM | Room, Area | 4 | Chưa triển khai | |
| BIM | Material, Family/Type/Instance, Parameters | 4 | Chưa triển khai | |
| BIM | Schedules, bóc khối lượng | 4 | Chưa triển khai | |
| BIM | Rebar (cơ bản) | sau MVP | Chưa triển khai | |
| IO | IFC4 Export cơ bản | 4 | Chưa triển khai | |
| Bản vẽ | Floor plan / Ceiling plan / Elevation / Section từ mô hình | 4b | Chưa triển khai | |
| Tích hợp | CAD→BIM (Wall/Door/Window/Column/Floor/Grid from CAD) | 5 | Chưa triển khai | |
| Tích hợp | BIM→CAD (Export View to CAD) | 5 | Chưa triển khai | |
| Tích hợp | Phát hiện thay đổi, cảnh báo xung đột | 5 | Chưa triển khai | |
| IO | IFC2x3/IFC4 Import | 6 | Chưa triển khai | |
| IO | SVG, PDF (nhập vector), DGN V7, 3DS, FBX (nhập) | 6 | Chưa triển khai | |
| IO | DWG | 6 | Chưa triển khai — chờ quyết định license | |
| IO | DGN V8, RVT, RFA | — | Không hỗ trợ (định dạng độc quyền) | |
| In | Print Manager, Preview, Page Setup, A0–A5/tùy chỉnh, tỷ lệ, lineweight, plot style | 7 | Chưa triển khai | |
| In | PDF nhiều trang, máy in vật lý | 7 | Chưa triển khai | |
| UI | Ribbon, QAT, Project Browser, Object Explorer, Status Bar | 2–4 | Chưa triển khai | |
| UI | Song ngữ EN/VI | 2–7 | Chưa triển khai | |
| Đóng gói | Bộ cài offline, gỡ cài đặt, hướng dẫn tiếng Việt | 8 | Chưa triển khai | |
