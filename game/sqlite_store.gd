extends RefCounted
# Lector y escritor mínimo de archivos SQLite 3 (páginas de 4096 bytes) para el guardado
# local. No usa JSON ni bibliotecas externas: genera un archivo .db estándar con
# sqlite_master válido, tablas rowid normales y registros en formato SQLite. Los archivos
# se pueden abrir con cualquier lector SQLite (sqlite3, Python sqlite3, DB Browser...).
# Soporta tablas TEXT/INTEGER, hojas y páginas interiores, y celdas con desbordamiento.
#
# Esquema: Array de {"name": String, "columns": Array[String], "sql": String}.
# Tablas: Dictionary nombre -> Array de Dictionary {columna: valor}.

const PAGE_SIZE := 4096
const MAGIC := "SQLite format 3"
const SQLITE_VERSION_NUMBER := 3050004
const MASTER_COLUMNS := ["type", "name", "tbl_name", "rootpage", "sql"]


# Escribe la base completa (reemplaza el archivo de forma atómica con un temporal).
static func write_file(path: String, schema: Array, tables: Dictionary) -> bool:
    if path == "" or schema.is_empty():
        return false
    var dir_path := path.get_base_dir()
    if dir_path != "" and not DirAccess.dir_exists_absolute(dir_path):
        DirAccess.make_dir_recursive_absolute(dir_path)
        if not DirAccess.dir_exists_absolute(dir_path):
            return false
    var pages := {}
    var roots := {}
    var next_page := 2
    for t in schema:
        var tname := str(t.get("name", ""))
        var cols: Array = t.get("columns", [])
        var rows: Array = tables.get(tname, [])
        var built: Dictionary = _build_table(rows, cols, next_page, pages)
        if not bool(built.get("ok", false)):
            return false
        roots[tname] = int(built.get("root", 0))
        next_page = int(built.get("next", next_page))
    # sqlite_master (página 1, tras la cabecera de 100 bytes)
    var master_cells: Array = []
    for i in schema.size():
        var t: Dictionary = schema[i]
        var tname2 := str(t.get("name", ""))
        var mrow := {
            "type": "table", "name": tname2, "tbl_name": tname2,
            "rootpage": int(roots.get(tname2, 0)), "sql": str(t.get("sql", "")),
        }
        var payload := _encode_record(mrow, MASTER_COLUMNS)
        master_cells.append(_leaf_cell(payload, i + 1))
    var page1 := _make_leaf_page(master_cells, 100)
    if page1.is_empty():
        return false
    var page_count := next_page - 1
    var header := _make_db_header(page_count)
    for i in 100:
        page1[i] = header[i]
    pages[1] = page1
    var full := PackedByteArray()
    full.resize(page_count * PAGE_SIZE)
    full.fill(0)
    for p in range(1, page_count + 1):
        var pg = pages.get(p, null)
        if not (pg is PackedByteArray) or (pg as PackedByteArray).size() != PAGE_SIZE:
            return false
        var base := (p - 1) * PAGE_SIZE
        var arr: PackedByteArray = pg
        for j in PAGE_SIZE:
            full[base + j] = arr[j]
    var tmp := path + ".tmp"
    var f := FileAccess.open(tmp, FileAccess.WRITE)
    if f == null:
        return false
    f.store_buffer(full)
    f.close()
    var err := DirAccess.rename_absolute(tmp, path)
    if err != OK:
        DirAccess.remove_absolute(path)
        err = DirAccess.rename_absolute(tmp, path)
    if err != OK:
        DirAccess.remove_absolute(tmp)
        return false
    return true


# Lee el archivo. Devuelve {"ok": bool, "tables": {nombre: Array[Dictionary]}}.
# Un archivo ausente, corrupto o sin las tablas del esquema devuelve ok = false.
static func read_file(path: String, schema: Array) -> Dictionary:
    var fail := {"ok": false, "tables": {}}
    if path == "" or not FileAccess.file_exists(path):
        return fail
    var data := FileAccess.get_file_as_bytes(path)
    if data.size() < 512:
        return fail
    var magic := MAGIC.to_utf8_buffer()
    for i in magic.size():
        if data[i] != magic[i]:
            return fail
    if int(data[15]) != 0:
        return fail
    var ps_raw := _r16(data, 16)
    var page_size := 65536 if ps_raw == 1 else ps_raw
    if page_size < 512 or page_size > 65536 or (page_size & (page_size - 1)) != 0:
        return fail
    if data.size() % page_size != 0:
        return fail
    var page_count := int(data.size() / page_size)
    if page_count < 1:
        return fail
    var reserved := int(data[20])
    var usable := page_size - reserved
    if usable < 480:
        return fail
    var hdr_pages := _r32(data, 28)
    if hdr_pages != 0 and hdr_pages != page_count:
        return fail
    if _r32(data, 56) != 1:  # solo UTF-8
        return fail
    var master := _read_table(data, page_size, usable, 1, MASTER_COLUMNS)
    if not bool(master.get("ok", false)):
        return fail
    var roots := {}
    for row in master.get("rows", []):
        if row is Dictionary and str(row.get("type", "")) == "table":
            roots[str(row.get("name", ""))] = int(row.get("rootpage", -1))
    var out := {}
    for t in schema:
        var tname := str(t.get("name", ""))
        if not roots.has(tname):
            return fail
        var rp := int(roots[tname])
        if rp < 1 or rp > page_count:
            return fail
        var cols: Array = t.get("columns", [])
        var tr := _read_table(data, page_size, usable, rp, cols)
        if not bool(tr.get("ok", false)):
            return fail
        out[tname] = tr.get("rows", [])
    return {"ok": true, "tables": out}


# ---------- cabecera y enteros big-endian ----------

static func _w16(buf: PackedByteArray, pos: int, v: int) -> void:
    buf[pos] = (v >> 8) & 0xFF
    buf[pos + 1] = v & 0xFF


static func _w32(buf: PackedByteArray, pos: int, v: int) -> void:
    buf[pos] = (v >> 24) & 0xFF
    buf[pos + 1] = (v >> 16) & 0xFF
    buf[pos + 2] = (v >> 8) & 0xFF
    buf[pos + 3] = v & 0xFF


static func _r16(buf: PackedByteArray, pos: int) -> int:
    return (int(buf[pos]) << 8) | int(buf[pos + 1])


static func _r32(buf: PackedByteArray, pos: int) -> int:
    return (int(buf[pos]) << 24) | (int(buf[pos + 1]) << 16) | (int(buf[pos + 2]) << 8) | int(buf[pos + 3])


static func _make_db_header(page_count: int) -> PackedByteArray:
    var h := PackedByteArray()
    h.resize(100)
    h.fill(0)
    var magic := MAGIC.to_utf8_buffer()
    for i in magic.size():
        h[i] = magic[i]
    h[15] = 0
    _w16(h, 16, PAGE_SIZE)
    h[18] = 1  # versión de escritura (diario de rollback)
    h[19] = 1  # versión de lectura
    h[20] = 0  # bytes reservados
    h[21] = 64  # fracción máxima de carga útil incrustada
    h[22] = 32  # fracción mínima
    h[23] = 32  # fracción para hojas
    _w32(h, 24, 1)  # contador de cambios
    _w32(h, 28, page_count)
    _w32(h, 32, 0)  # primera página libre
    _w32(h, 36, 0)  # páginas libres
    _w32(h, 40, 1)  # cookie de esquema
    _w32(h, 44, 4)  # formato de esquema
    _w32(h, 48, 0)  # caché por defecto
    _w32(h, 52, 0)  # raíz más alta (sin vacuum)
    _w32(h, 56, 1)  # codificación UTF-8
    _w32(h, 60, 0)  # user version
    _w32(h, 64, 0)  # vacuum incremental
    _w32(h, 68, 0)  # application id
    _w32(h, 92, 1)  # version-valid-for
    _w32(h, 96, SQLITE_VERSION_NUMBER)
    return h


# ---------- varints y registros ----------

static func _varint(v: int) -> PackedByteArray:
    if v < 0:
        v = 0
    if v <= 0x7F:
        var one := PackedByteArray()
        one.append(v)
        return one
    var groups: Array = []
    var x := v
    while x > 0:
        groups.append(x & 0x7F)
        x >>= 7
    groups.reverse()
    var out := PackedByteArray()
    for i in groups.size():
        var b: int = int(groups[i])
        if i < groups.size() - 1:
            b |= 0x80
        out.append(b)
    return out


# Devuelve [valor, posición_siguiente] o [] si no cabe.
static func _read_varint(buf: PackedByteArray, pos: int) -> Array:
    if pos < 0 or pos >= buf.size():
        return []
    var v := 0
    for i in 9:
        if pos >= buf.size():
            return []
        var b := int(buf[pos])
        pos += 1
        if i == 8:
            v = (v << 8) | b
            return [v, pos]
        v = (v << 7) | (b & 0x7F)
        if (b & 0x80) == 0:
            return [v, pos]
    return [v, pos]


static func _int64_bytes(v: int) -> PackedByteArray:
    var out := PackedByteArray()
    out.resize(8)
    for i in 8:
        out[7 - i] = v & 0xFF
        v >>= 8
    return out


static func _read_signed(buf: PackedByteArray, pos: int, size: int) -> int:
    var v := 0
    for i in size:
        v = (v << 8) | int(buf[pos + i])
    if size < 8:
        var bits := size * 8
        if (v & (1 << (bits - 1))) != 0:
            v -= 1 << bits
    return v


static func _encode_record(row: Dictionary, cols: Array) -> PackedByteArray:
    var types := PackedByteArray()
    var body := PackedByteArray()
    for col in cols:
        var v = row.get(col, null)
        if typeof(v) == TYPE_INT:
            types.append(6)  # entero de 8 bytes con signo
            body.append_array(_int64_bytes(int(v)))
        elif typeof(v) == TYPE_FLOAT:
            types.append(7)  # REAL de 8 bytes (IEEE 754)
            var fb := PackedByteArray()
            fb.resize(8)
            fb.encode_double(0, float(v))
            body.append_array(fb)
        elif typeof(v) == TYPE_BOOL:
            types.append(9 if bool(v) else 8)  # 1 / 0
        elif typeof(v) == TYPE_STRING:
            var b: PackedByteArray = str(v).to_utf8_buffer()
            types.append_array(_varint(13 + 2 * b.size()))
            body.append_array(b)
        else:
            types.append_array(_varint(0))  # NULL
    var hlen := 1 + types.size()
    var hvar := _varint(hlen)
    while hvar.size() + types.size() != hlen:
        hlen = hvar.size() + types.size()
        hvar = _varint(hlen)
    var rec := PackedByteArray()
    rec.append_array(hvar)
    rec.append_array(types)
    rec.append_array(body)
    return rec


static func _decode_record(payload: PackedByteArray, cols: Array) -> Dictionary:
    var hr := _read_varint(payload, 0)
    if hr.is_empty():
        return {}
    var hdr_size := int(hr[0])
    var pos := int(hr[1])
    if hdr_size < pos or hdr_size > payload.size():
        return {}
    var serials: Array = []
    while pos < hdr_size:
        var sr := _read_varint(payload, pos)
        if sr.is_empty():
            return {}
        serials.append(int(sr[0]))
        pos = int(sr[1])
    if pos != hdr_size:
        return {}
    var bpos := hdr_size
    var row := {}
    for i in serials.size():
        var st := int(serials[i])
        var val = null
        var size := 0
        if st == 0:
            val = null
        elif st >= 1 and st <= 6:
            size = [0, 1, 2, 3, 4, 6, 8][st]
            if bpos + size > payload.size():
                return {}
            val = _read_signed(payload, bpos, size)
        elif st == 7:
            size = 8
            if bpos + size > payload.size():
                return {}
            val = payload.slice(bpos, bpos + size).decode_double(0)
        elif st == 8:
            val = 0
        elif st == 9:
            val = 1
        elif st >= 12 and (st & 1) == 0:
            size = (st - 12) >> 1
            if bpos + size > payload.size():
                return {}
            val = payload.slice(bpos, bpos + size)
        elif st >= 13:
            size = (st - 13) >> 1
            if bpos + size > payload.size():
                return {}
            val = payload.slice(bpos, bpos + size).get_string_from_utf8()
        else:
            return {}
        bpos += size
        if i < cols.size():
            row[cols[i]] = val
    if bpos != payload.size():
        return {}
    return row


# ---------- páginas b-tree ----------

static func _leaf_cell(payload: PackedByteArray, rowid: int) -> PackedByteArray:
    var out := PackedByteArray()
    out.append_array(_varint(payload.size()))
    out.append_array(_varint(rowid))
    out.append_array(payload)
    return out


static func _interior_cell(child: int, key: int) -> PackedByteArray:
    var out := PackedByteArray()
    out.resize(4)
    _w32(out, 0, child)
    out.append_array(_varint(key))
    return out


# Página hoja de tabla (0x0D). header_offset = 100 en la página 1 (sqlite_master).
static func _make_leaf_page(cells: Array, header_offset: int) -> PackedByteArray:
    var n := cells.size()
    var total := 8 + 2 * n
    for c in cells:
        total += (c as PackedByteArray).size()
    if total > PAGE_SIZE - header_offset:
        return PackedByteArray()
    var page := PackedByteArray()
    page.resize(PAGE_SIZE)
    page.fill(0)
    var hdr := header_offset
    page[hdr] = 0x0D
    _w16(page, hdr + 3, n)
    page[hdr + 7] = 0
    var content := PAGE_SIZE
    for i in n:
        var c: PackedByteArray = cells[i]
        content -= c.size()
        for j in c.size():
            page[content + j] = c[j]
        _w16(page, hdr + 8 + 2 * i, content)
    _w16(page, hdr + 5, content)
    return page


# Página interior de tabla (0x05): células (hijo_izq + clave) y puntero derecho.
static func _make_interior_page(cells: Array, right_most: int) -> PackedByteArray:
    var n := cells.size()
    var total := 12 + 2 * n
    for c in cells:
        total += (c as PackedByteArray).size()
    if total > PAGE_SIZE:
        return PackedByteArray()
    var page := PackedByteArray()
    page.resize(PAGE_SIZE)
    page.fill(0)
    page[0] = 0x05
    _w16(page, 3, n)
    _w32(page, 8, right_most)
    var content := PAGE_SIZE
    for i in n:
        var c: PackedByteArray = cells[i]
        content -= c.size()
        for j in c.size():
            page[content + j] = c[j]
        _w16(page, 12 + 2 * i, content)
    _w16(page, 5, content)
    return page


# Construye una tabla completa (hojas + interiores si hace falta) a partir de start_page.
static func _build_table(rows: Array, cols: Array, start_page: int, pages: Dictionary) -> Dictionary:
    var groups: Array = []
    var cur_cells: Array = []
    var cur_bytes := 0
    for i in rows.size():
        var row = rows[i]
        if not (row is Dictionary):
            row = {}
        var payload := _encode_record(row, cols)
        if payload.size() > PAGE_SIZE - 35:
            return {"ok": false}
        var cell := _leaf_cell(payload, i + 1)
        var add := 2 + cell.size()
        if cur_cells.size() > 0 and 8 + cur_bytes + add > PAGE_SIZE:
            groups.append({"cells": cur_cells, "key": i})
            cur_cells = []
            cur_bytes = 0
        cur_cells.append(cell)
        cur_bytes += add
    groups.append({"cells": cur_cells, "key": rows.size()})
    var next_page := start_page
    var entries: Array = []
    for g in groups:
        var pg := _make_leaf_page(g["cells"], 0)
        if pg.is_empty():
            return {"ok": false}
        pages[next_page] = pg
        entries.append({"child": next_page, "key": int(g["key"])})
        next_page += 1
    while entries.size() > 1:
        # intentar una sola página interior con todas las entradas
        var all_cells: Array = []
        var total := 12
        for i in entries.size() - 1:
            var c := _interior_cell(int(entries[i]["child"]), int(entries[i]["key"]))
            all_cells.append(c)
            total += 2 + c.size()
        if total <= PAGE_SIZE:
            var pg2 := _make_interior_page(all_cells, int(entries[entries.size() - 1]["child"]))
            if pg2.is_empty():
                return {"ok": false}
            pages[next_page] = pg2
            entries = [{"child": next_page, "key": int(entries[entries.size() - 1]["key"])}]
            next_page += 1
            continue
        # repartir en varios niveles: cada página interior admite hasta 273 hijos
        var n := entries.size()
        var max_children := 273
        var chunks := int(ceil(float(n) / float(max_children)))
        var base := int(n / chunks)
        var extra := n % chunks
        var new_entries: Array = []
        var idx := 0
        for ci in chunks:
            var count := base + (1 if ci < extra else 0)
            var cells: Array = []
            for m in count - 1:
                cells.append(_interior_cell(int(entries[idx + m]["child"]), int(entries[idx + m]["key"])))
            var last = entries[idx + count - 1]
            var pg3 := _make_interior_page(cells, int(last["child"]))
            if pg3.is_empty():
                return {"ok": false}
            pages[next_page] = pg3
            new_entries.append({"child": next_page, "key": int(last["key"])})
            next_page += 1
            idx += count
        entries = new_entries
    return {"ok": true, "root": int(entries[0]["child"]), "next": next_page}


# ---------- lectura de b-tree ----------

static func _read_table(data: PackedByteArray, page_size: int, usable: int, rootpage: int, cols: Array) -> Dictionary:
    var state := {"ok": true, "rows": [], "seen": {}}
    _walk_page(data, page_size, usable, rootpage, cols, state, 0)
    return {"ok": bool(state["ok"]), "rows": state["rows"]}


static func _walk_page(data: PackedByteArray, page_size: int, usable: int, page_no: int, cols: Array, state: Dictionary, depth: int) -> void:
    if not bool(state["ok"]):
        return
    if depth > 32 or page_no < 1:
        state["ok"] = false
        return
    var start := (page_no - 1) * page_size
    if start < 0 or start + page_size > data.size():
        state["ok"] = false
        return
    if (state["seen"] as Dictionary).has(page_no):
        state["ok"] = false
        return
    state["seen"][page_no] = true
    var hdr := start + (100 if page_no == 1 else 0)
    var ptype := int(data[hdr])
    if ptype != 0x0D and ptype != 0x05:
        state["ok"] = false
        return
    var n := _r16(data, hdr + 3)
    var pointer_base := hdr + (12 if ptype == 0x05 else 8)
    if pointer_base + 2 * n > start + page_size:
        state["ok"] = false
        return
    if ptype == 0x05:
        for i in n:
            var ptr := _r16(data, pointer_base + 2 * i)
            var cell := start + ptr
            if cell < hdr + 12 or cell + 4 > start + page_size:
                state["ok"] = false
                return
            var child := _r32(data, cell)
            if _read_varint(data, cell + 4).is_empty():
                state["ok"] = false
                return
            _walk_page(data, page_size, usable, child, cols, state, depth + 1)
            if not bool(state["ok"]):
                return
        _walk_page(data, page_size, usable, _r32(data, hdr + 8), cols, state, depth + 1)
        return
    for i in n:
        var ptr2 := _r16(data, pointer_base + 2 * i)
        var cell2 := start + ptr2
        if cell2 < hdr + 8 or cell2 >= start + page_size:
            state["ok"] = false
            return
        var ps_r := _read_varint(data, cell2)
        if ps_r.is_empty():
            state["ok"] = false
            return
        var payload_size := int(ps_r[0])
        var pos := int(ps_r[1])
        var rid_r := _read_varint(data, pos)
        if rid_r.is_empty():
            state["ok"] = false
            return
        pos = int(rid_r[1])
        if payload_size < 0 or pos > start + page_size:
            state["ok"] = false
            return
        var max_local := usable - 35
        var local := payload_size
        if payload_size > max_local:
            var m := int(((usable - 12) * 32) / 255) - 23
            var k := m + ((payload_size - m) % (usable - 4))
            local = k if k <= max_local else m
        if local < 0 or local > payload_size or pos + local > start + page_size:
            state["ok"] = false
            return
        var payload := PackedByteArray()
        payload.resize(payload_size)
        for j in local:
            payload[j] = data[pos + j]
        if local < payload_size:
            if pos + local + 4 > start + page_size:
                state["ok"] = false
                return
            var ov := _r32(data, pos + local)
            var copied := local
            var guard := 0
            while copied < payload_size:
                guard += 1
                if guard > 100000 or ov < 1:
                    state["ok"] = false
                    return
                var ov_start := (ov - 1) * page_size
                if ov_start + page_size > data.size():
                    state["ok"] = false
                    return
                var next_ov := _r32(data, ov_start)
                var chunk := mini(payload_size - copied, usable - 4)
                for j in chunk:
                    payload[copied + j] = data[ov_start + 4 + j]
                copied += chunk
                ov = next_ov
        var row := _decode_record(payload, cols)
        if row.is_empty():
            state["ok"] = false
            return
        state["rows"].append(row)
