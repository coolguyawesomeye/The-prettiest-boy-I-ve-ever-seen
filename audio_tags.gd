extends RefCounted


static func read_mp3(path: String) -> Dictionary:
	var result := {"title": "", "artist": "", "bpm": 0.0, "cover": null}
	
	var f := FileAccess.open(path,  FileAccess.READ)
	if f == null:
		return result
	var header := f.get_buffer(10)
	if header.size() < 10 or header.slice(0, 3).get_string_from_ascii() != "ID3":
		return result
		
	var version: int = header[3]
	var flags: int = header[5]
	var data := f.get_buffer(_synchsafe(header, 6))
	f.close()
	
	var pos := 0
	if version >= 3 and (flags &  0x40) !=0 and data.size() >= 4:
		if version == 4:
			pos = _synchsafe(data, 0)
		else:
			pos = _be32(data, 0) + 4
			
	var id_len := 3 if version == 2 else 4
	var head_len := 6 if version == 2 else 10
	
	while pos + head_len <= data.size():
		if data[pos] == 0:
			break
		var frame_id := data.slice(pos, pos + id_len).get_string_from_ascii()
		var size := 0
		if version == 2:
			size = (data[pos + 3] << 16) | (data[pos + 4] << 8) | data[pos + 5]
		elif version == 4:
			size = _synchsafe(data, pos + 4)
		else:
			size = _be32(data, pos + 4)
			
		var start := pos + head_len
		if size <= 0 or start + size > data.size():
			break
		var body := data.slice(start, start + size)
		if version == 4 and (data[pos + 9] & 0x01) != 0 and body.size() > 4:
			body = body.slice(4)
			
		match frame_id:
			"TIT2", "TT2":
				result["title"] = _text_frame(body)
			"TPE1", "TP1":
				result["artist"] = _text_frame(body)
			"TBPM", "TBP":
				result["bpm"] = float(_text_frame(body))
			"APIC", "PIC":
				if result["cover"] == null:
					result["cover"] = _picture_frame(body, version == 2)
					
		pos = start + size
		
	return result
	
static func _synchsafe(d: PackedByteArray, at: int) -> int:
	return ((d[at] & 0x7F) << 21) | ((d[at + 1]) << 14) | ((d[at + 2] & 0x7F) << 7) | (d[at + 3] & 0x7F)
	
static func _be32(d: PackedByteArray, at: int) -> int:
	return (d[at] << 24) | (d[at + 1] << 16) | (d[at + 2] << 8) | d[at + 3]
	
static func _text_frame(body: PackedByteArray) -> String:
	if body.size() < 2:
		return ""
	return _decode(body[0], body.slice(1))
	
static func _decode(enc: int, bytes: PackedByteArray) -> String:
	var s := ""
	match enc:
		0:
			for b in bytes:
				s += char(b)
		1, 2:
			var raw := _trim_nulls(bytes, 2)
			var big := enc == 2
			if raw.size() >= 2 and raw[0] == 0xFF and raw[1] == 0xFE:
				raw = raw.slice(2)
			elif raw.size() >= 2 and raw[0] == 0xFE and raw[1] == 0xFF:
				raw = raw.slice(2)
				big = true
			if big:
				raw = _swap16(raw)
			s = raw.get_string_from_utf16()
		3:
			s = _trim_nulls(bytes, 1).get_string_from_utf8()
	return s.replace(char(0), "").strip_edges()

static func _trim_nulls(b: PackedByteArray, unit: int) -> PackedByteArray:
	var end := b.size()
	while end >= unit:
		var all_zero := true
		for k in unit:
			if b[end - 1 - k] != 0:
				all_zero = false
				break
		if not all_zero:
			break
		end -= unit
	return b.slice(0, end)
	
static func _swap16(b: PackedByteArray) -> PackedByteArray:
	var out := b.duplicate()
	var i := 0
	while i + 1 < out.size():
		var t := out[i]
		out[i] = out[i + 1]
		out[i + 1] = t
		i += 2
	return out
	
static func _picture_frame(body: PackedByteArray, is_v22: bool) -> Image:
	if body.size() < 6:
		return null
	var enc: int = body[0]
	var pos := 1
	if is_v22:
		pos += 3
	else:
		while pos < body.size() and body[pos] != 0:
			pos += 1
		pos += 1
	pos += 1
	
	if enc == 1 or enc == 2:
		while pos + 1 < body.size() and not (body[pos] == 0 and body[pos + 1] == 0):
			pos += 2
		pos += 2
	else:
		while pos < body.size() and body[pos] != 0:
			pos += 1
		pos += 1

	if pos >= body.size():
		return null
	return _image_from_bytes(body.slice(pos))
	
static func _image_from_bytes(bytes: PackedByteArray) -> Image:
	if bytes.size() < 4:
		return null
	var img := Image.new()
	var err := ERR_FILE_UNRECOGNIZED
	if bytes[0] == 0x89 and bytes[1] == 0x50:
		err = img.load_png_from_buffer(bytes)
	elif bytes[0] == 0xFF and bytes[1] == 0xD8:
		err = img.load_jpg_from_buffer(bytes)
	elif bytes[0] == 0x52 and bytes[1] == 0x49:
		err = img.load_webp_from_buffer(bytes)
	if err != OK:
		return null
	return img
