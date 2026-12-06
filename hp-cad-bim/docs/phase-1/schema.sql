-- HP CAD BIM Studio — Project Database schema (draft v0.1, Phase 1)
-- File dự án *.hpcb = 1 file SQLite. Đơn vị nội bộ: mm (độ dài), rad (góc), kg (khối lượng).
-- Mọi giá trị hiển thị được quy đổi ở tầng UI; DB KHÔNG lưu theo đơn vị hiển thị.
PRAGMA foreign_keys = ON;
PRAGMA journal_mode = WAL;

-- ===== 1. Metadata & đơn vị =====
CREATE TABLE project_info (
  key   TEXT PRIMARY KEY,           -- 'schema_version','project_name','created_at','app_version',...
  value TEXT NOT NULL
);
CREATE TABLE unit_settings (
  quantity      TEXT PRIMARY KEY,   -- 'length','area','volume','angle','mass'
  display_unit  TEXT NOT NULL,      -- 'mm','cm','m','m2','m3','deg','kg','t'
  decimals      INTEGER NOT NULL DEFAULT 2 CHECK (decimals BETWEEN 0 AND 8)
);
-- Điểm gốc dự án: tọa độ thực (vd VN-2000) = tọa độ nội bộ + offset (chống mất chính xác khi render float)
CREATE TABLE coordinate_system (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  base_x_mm REAL NOT NULL DEFAULT 0, base_y_mm REAL NOT NULL DEFAULT 0, base_z_mm REAL NOT NULL DEFAULT 0,
  true_north_rad REAL NOT NULL DEFAULT 0,
  crs_name TEXT                     -- vd 'VN-2000 / KTT 105°45'' múi 3°' (chỉ mô tả, không tự chuyển hệ)
);

-- ===== 2. Lịch sử giao dịch (Undo/Redo bền vững + audit) =====
CREATE TABLE txn (
  id          INTEGER PRIMARY KEY,
  created_at  TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  mode        TEXT NOT NULL CHECK (mode IN ('CAD','BIM','IO','SYSTEM')),
  command     TEXT NOT NULL,        -- 'LINE','WALL','IMPORT_DXF',...
  description TEXT
);

-- ===== 3. Tổ chức: Layer / Level / Grid / Material =====
CREATE TABLE layer (
  id TEXT PRIMARY KEY,              -- UUID
  name TEXT NOT NULL UNIQUE,
  color_aci INTEGER, color_rgb INTEGER,
  linetype TEXT NOT NULL DEFAULT 'Continuous',
  lineweight_mm REAL,               -- NULL = Default
  is_on INTEGER NOT NULL DEFAULT 1, is_frozen INTEGER NOT NULL DEFAULT 0,
  is_locked INTEGER NOT NULL DEFAULT 0, is_plot INTEGER NOT NULL DEFAULT 1
);
CREATE TABLE level (
  id TEXT PRIMARY KEY, name TEXT NOT NULL UNIQUE,
  elevation_mm REAL NOT NULL,
  is_building_story INTEGER NOT NULL DEFAULT 1
);
CREATE TABLE grid (
  id TEXT PRIMARY KEY, name TEXT NOT NULL UNIQUE,     -- 'A','B','1','2'
  curve_kind TEXT NOT NULL CHECK (curve_kind IN ('LINE','ARC')),
  geom_json TEXT NOT NULL                              -- {"p0":[x,y],"p1":[x,y]} | arc
);
CREATE TABLE material (
  id TEXT PRIMARY KEY, name TEXT NOT NULL UNIQUE,
  category TEXT,                    -- 'Concrete','Brick','Steel','Glass',...
  density_kg_m3 REAL,
  color_rgb INTEGER, transparency REAL DEFAULT 0,
  hatch_pattern TEXT,               -- mẫu hatch khi cắt
  props_json TEXT                   -- cường độ, mác, mã định mức...
);

-- ===== 4. Family / Type (BIM) & Block (CAD) =====
CREATE TABLE family (
  id TEXT PRIMARY KEY, name TEXT NOT NULL,
  category TEXT NOT NULL,           -- 'Wall','Door','Window','Column',... (enum ở code)
  kind TEXT NOT NULL CHECK (kind IN ('SYSTEM','LOADABLE')),
  definition BLOB,                  -- định nghĩa tham số (JSON/CBOR) cho loadable family
  UNIQUE (category, name)
);
CREATE TABLE element_type (
  id TEXT PRIMARY KEY, family_id TEXT NOT NULL REFERENCES family(id),
  name TEXT NOT NULL,
  params_json TEXT NOT NULL DEFAULT '{}',   -- type parameters, vd {"width_mm":1000,"height_mm":2200}
  UNIQUE (family_id, name)
);
-- Lớp cấu tạo của tường/sàn/mái (compound structure)
CREATE TABLE type_layer (
  type_id TEXT NOT NULL REFERENCES element_type(id) ON DELETE CASCADE,
  idx INTEGER NOT NULL, function TEXT NOT NULL,   -- 'Structure','Finish1','Finish2','Insulation',...
  thickness_mm REAL NOT NULL CHECK (thickness_mm >= 0),
  material_id TEXT REFERENCES material(id),
  PRIMARY KEY (type_id, idx)
);
CREATE TABLE block_def (
  id TEXT PRIMARY KEY, name TEXT NOT NULL UNIQUE,
  base_x REAL NOT NULL DEFAULT 0, base_y REAL NOT NULL DEFAULT 0, base_z REAL NOT NULL DEFAULT 0,
  is_xref INTEGER NOT NULL DEFAULT 0
);

-- ===== 5. View / Sheet =====
CREATE TABLE view (
  id TEXT PRIMARY KEY, name TEXT NOT NULL,
  kind TEXT NOT NULL CHECK (kind IN ('MODEL_2D','FLOOR_PLAN','CEILING_PLAN','ELEVATION','SECTION','VIEW_3D','DRAFTING','SCHEDULE','LAYOUT')),
  level_id TEXT REFERENCES level(id),
  scale_denominator REAL,           -- 100 = 1:100
  detail_level TEXT CHECK (detail_level IN ('COARSE','MEDIUM','FINE')),
  camera_json TEXT,                 -- eye/target/up/ortho|persp
  view_range_json TEXT,             -- cut plane, top, bottom (mặt bằng)
  crop_json TEXT, section_box_json TEXT,
  visibility_json TEXT,             -- override theo category/layer
  UNIQUE (kind, name)
);
CREATE TABLE sheet (
  id TEXT PRIMARY KEY, number TEXT NOT NULL UNIQUE, name TEXT NOT NULL,
  paper TEXT NOT NULL,              -- 'A0'..'A5' | 'CUSTOM'
  width_mm REAL NOT NULL, height_mm REAL NOT NULL,
  titleblock_block_id TEXT REFERENCES block_def(id)
);
CREATE TABLE viewport (
  id TEXT PRIMARY KEY,
  sheet_id TEXT NOT NULL REFERENCES sheet(id) ON DELETE CASCADE,
  view_id TEXT NOT NULL REFERENCES view(id),
  center_x_mm REAL NOT NULL, center_y_mm REAL NOT NULL,     -- tọa độ giấy
  clip_json TEXT
);
CREATE TABLE schedule_def (
  view_id TEXT PRIMARY KEY REFERENCES view(id) ON DELETE CASCADE,
  category TEXT NOT NULL,
  fields_json TEXT NOT NULL, filter_json TEXT, sort_json TEXT, group_json TEXT
);

-- ===== 6. ELEMENT — bảng trung tâm dùng chung CAD & BIM =====
-- domain: CAD = hình học thuần (không ngữ nghĩa); BIM = cấu kiện có ngữ nghĩa;
--         ANNO = chú thích (dim, text, tag) phụ thuộc view; DATUM = mốc (level/grid ref)
CREATE TABLE element (
  id TEXT PRIMARY KEY,                       -- UUID v4, bất biến
  domain TEXT NOT NULL CHECK (domain IN ('CAD','BIM','ANNO','DATUM')),
  category TEXT NOT NULL,                    -- CAD: 'Line','Arc','Polyline','Solid',...; BIM: 'Wall','Door',...
  name TEXT,
  layer_id TEXT REFERENCES layer(id),
  level_id TEXT REFERENCES level(id),
  type_id TEXT REFERENCES element_type(id),  -- chỉ BIM
  block_def_id TEXT REFERENCES block_def(id),-- entity thuộc định nghĩa block (NULL = model space)
  owner_view_id TEXT REFERENCES view(id),    -- NULL = model element; có giá trị = view-specific (ANNO, drafting)
  host_id TEXT REFERENCES element(id),       -- cửa → tường, ...
  material_id TEXT REFERENCES material(id),
  params_json TEXT NOT NULL DEFAULT '{}',    -- instance parameters (có đơn vị chuẩn trong tên khóa *_mm, *_rad)
  color_rgb INTEGER, linetype TEXT, lineweight_mm REAL,   -- NULL = ByLayer
  revision INTEGER NOT NULL DEFAULT 1,       -- tăng mỗi lần sửa → phát hiện thay đổi
  created_txn INTEGER NOT NULL REFERENCES txn(id),
  modified_txn INTEGER NOT NULL REFERENCES txn(id),
  is_deleted INTEGER NOT NULL DEFAULT 0,     -- xóa mềm để Undo bền vững
  CHECK (domain <> 'BIM' OR type_id IS NOT NULL OR category IN ('Room','Area'))
);
CREATE INDEX ix_element_level ON element(level_id) WHERE is_deleted = 0;
CREATE INDEX ix_element_layer ON element(layer_id) WHERE is_deleted = 0;
CREATE INDEX ix_element_cat   ON element(domain, category) WHERE is_deleted = 0;
CREATE INDEX ix_element_host  ON element(host_id);
CREATE INDEX ix_element_view  ON element(owner_view_id);

-- Hình học: 1 element có thể có nhiều biểu diễn
--  DEF   : định nghĩa gốc (CAD: curve2d/brep; BIM: tham số → tái sinh, có thể rỗng)
--  CACHE_BREP / CACHE_MESH : kết quả tái sinh (xóa được, build lại được)
CREATE TABLE geometry (
  element_id TEXT NOT NULL REFERENCES element(id) ON DELETE CASCADE,
  repr TEXT NOT NULL CHECK (repr IN ('DEF','CACHE_BREP','CACHE_MESH','PLAN_2D')),
  format TEXT NOT NULL,              -- 'hp.curve2d.v1','occt.brep.bin','hp.mesh.v1'
  data BLOB NOT NULL,
  source_hash TEXT,                  -- hash của DEF + params lúc tạo cache → biết cache còn hợp lệ
  PRIMARY KEY (element_id, repr)
);
-- Chỉ mục không gian (SQLite R*Tree) cho chọn vùng, zoom, culling
CREATE VIRTUAL TABLE element_rtree USING rtree(
  rid, min_x, max_x, min_y, max_y, min_z, max_z
);
CREATE TABLE element_rtree_map (
  rid INTEGER PRIMARY KEY, element_id TEXT NOT NULL UNIQUE REFERENCES element(id) ON DELETE CASCADE
);

-- ===== 7. Quan hệ & liên kết CAD ↔ BIM =====
CREATE TABLE relation (
  from_id TEXT NOT NULL REFERENCES element(id) ON DELETE CASCADE,
  to_id   TEXT NOT NULL REFERENCES element(id) ON DELETE CASCADE,
  kind TEXT NOT NULL CHECK (kind IN ('JOIN','HOSTS','BOUNDS','ATTACHED_TOP','ATTACHED_BASE','GROUP_MEMBER','DIM_REF')),
  data_json TEXT,
  PRIMARY KEY (from_id, to_id, kind)
);
-- Liên kết tường minh, do người dùng xác nhận khi chuyển CAD→BIM hoặc xuất BIM→CAD
CREATE TABLE cad_bim_link (
  id TEXT PRIMARY KEY,
  cad_id TEXT NOT NULL REFERENCES element(id) ON DELETE CASCADE,
  bim_id TEXT NOT NULL REFERENCES element(id) ON DELETE CASCADE,
  direction TEXT NOT NULL CHECK (direction IN ('CAD_TO_BIM','BIM_TO_CAD')),
  rule TEXT NOT NULL,                -- 'WALL_FROM_PARALLEL_LINES','DOOR_FROM_BLOCK','PLAN_EXPORT',...
  cad_rev_at_sync INTEGER NOT NULL,  -- element.revision lúc đồng bộ
  bim_rev_at_sync INTEGER NOT NULL,
  state TEXT NOT NULL DEFAULT 'IN_SYNC'
    CHECK (state IN ('IN_SYNC','CAD_CHANGED','BIM_CHANGED','CONFLICT','BROKEN')),
  UNIQUE (cad_id, bim_id)
);

-- ===== 8. Change log (Undo bền vững / khôi phục / lịch sử) =====
CREATE TABLE change_log (
  id INTEGER PRIMARY KEY,
  txn_id INTEGER NOT NULL REFERENCES txn(id),
  table_name TEXT NOT NULL, row_key TEXT NOT NULL,
  op TEXT NOT NULL CHECK (op IN ('INSERT','UPDATE','DELETE')),
  before BLOB, after BLOB            -- snapshot nén của hàng (CBOR/zstd)
);
CREATE INDEX ix_change_txn ON change_log(txn_id);

-- ===== 9. Tự động cập nhật trạng thái liên kết khi revision thay đổi =====
CREATE TRIGGER trg_link_state AFTER UPDATE OF revision ON element
BEGIN
  UPDATE cad_bim_link SET state = CASE
      WHEN state = 'BROKEN' THEN 'BROKEN'
      WHEN (cad_id = NEW.id AND bim_rev_at_sync <> (SELECT revision FROM element WHERE id = bim_id))
        OR (bim_id = NEW.id AND cad_rev_at_sync <> (SELECT revision FROM element WHERE id = cad_id))
        THEN 'CONFLICT'
      WHEN cad_id = NEW.id THEN 'CAD_CHANGED'
      ELSE 'BIM_CHANGED' END
  WHERE (cad_id = NEW.id AND NEW.revision <> cad_rev_at_sync)
     OR (bim_id = NEW.id AND NEW.revision <> bim_rev_at_sync);
END;
