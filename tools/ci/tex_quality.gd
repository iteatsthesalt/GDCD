extends SceneTree
## How much do the GPU formats cost the model textures in picture quality?
##
##   godot --headless --path . -s tools/ci/tex_quality.gd
##
## For every model texture (the .png and .jpg files beside the models in assets/chars and assets/props) it
## unpacks the imported, GPU-format copy and compares it with the source picture. It prints the ten lowest as
##   TEX QUALITY <file>: <dB>
## and then
##   TEX TEST quality: <n> colour maps, <k> under 34 dB -> ok|FAILED
## PSNR in decibels: higher is closer to the source. Names under the line belong in data/tex_high_quality.json,
## which gives them the better format at twice the size (see tools/tex_modes.py). Normal maps are listed, not judged.
##
## Before that it reads the format each texture was imported in, and prints
##   TEX TEST formats: <n> textures, <k> not in the format they ask for -> ok|FAILED
## A normal map must be in the two-channel normal-map format, a name in data/tex_high_quality.json in the better
## format, every other one in the plain one; each with mipmaps and as large as its source picture.
## tools/tex_modes.py check reads only the .import files, which cannot tell a normal map imported as a colour map.

const FOLDERS := ["res://assets/chars", "res://assets/props"]
const FLOOR_DB := 34.0
const HQ_LIST := "res://data/tex_high_quality.json"


## What is wrong with the format a texture was imported in ("" if nothing).
func _format_wrong(n: String, packed: Image, source: Image, normal: bool, hq: Array) -> String:
	var wrong := PackedStringArray()
	var fmt := packed.get_format()
	if normal:
		if fmt != Image.FORMAT_RGTC_RG:
			wrong.append("not in the normal-map format")
	elif hq.has(n):
		if fmt != Image.FORMAT_BPTC_RGBA:
			wrong.append("listed, not in the better format")
	elif fmt != Image.FORMAT_DXT1 and fmt != Image.FORMAT_DXT5:
		wrong.append("not in the plain format" if fmt != Image.FORMAT_BPTC_RGBA else "in the better format, not listed")
	if not packed.has_mipmaps():
		wrong.append("no mipmaps")
	if packed.get_size() != source.get_size():
		wrong.append("%dx%d, its source is %dx%d" % [packed.get_width(), packed.get_height(), source.get_width(), source.get_height()])
	return "" if wrong.is_empty() else "%s (format %d): %s" % [n, fmt, ", ".join(wrong)]


func _init() -> void:
	var hq: Array = []
	if FileAccess.file_exists(HQ_LIST):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(HQ_LIST))
		if typeof(parsed) == TYPE_ARRAY:
			hq = parsed
	var rows: Array = []        # [dB, name, is_normal]
	var skipped := 0
	var formats := 0            # textures whose format was read
	var bad_formats := PackedStringArray()
	for folder in FOLDERS:
		var dir := DirAccess.open(folder)
		if dir == null:
			continue
		var names: PackedStringArray = dir.get_files()
		names.sort()
		for n in names:
			var lower := n.to_lower()
			if not (lower.ends_with(".png") or lower.ends_with(".jpg") or lower.ends_with(".jpeg")):
				continue
			var path: String = folder + "/" + n
			var tex := load(path) as Texture2D
			var packed: Image = tex.get_image() if tex != null else null
			var source := Image.load_from_file(ProjectSettings.globalize_path(path))
			if packed == null or source == null or packed.is_empty() or source.is_empty():
				skipped += 1
				continue
			var normal: bool = n.get_basename().ends_with("_normal")
			formats += 1
			var why := _format_wrong(n, packed, source, normal, hq)
			if why != "":
				bad_formats.append(why)
			if packed.is_compressed():
				packed.decompress()
			packed.clear_mipmaps()
			source.clear_mipmaps()
			# a normal map keeps two channels in its GPU format; compare those two only
			var fmt := Image.FORMAT_RG8 if normal else Image.FORMAT_RGB8
			packed.convert(fmt)
			source.convert(fmt)
			if packed.get_size() != source.get_size():
				skipped += 1
				continue
			var m: Dictionary = source.compute_image_metrics(packed, false)
			rows.append([float(m["peak_snr"]), n, normal])
	for i in mini(10, bad_formats.size()):
		print("TEX FORMAT %s" % bad_formats[i])
	if bad_formats.size() > 10:
		print("  ... and %d more" % (bad_formats.size() - 10))
	var formats_ok: bool = formats > 0 and bad_formats.is_empty() and skipped == 0
	print("TEX TEST formats: %d textures, %d not in the format they ask for -> %s" % [formats, bad_formats.size(), "ok" if formats_ok else "FAILED"])
	rows.sort_custom(func(a, b): return a[0] < b[0])
	for i in mini(10, rows.size()):
		print("TEX QUALITY %s: %.1f dB%s" % [rows[i][1], rows[i][0], " (normal map)" if rows[i][2] else ""])
	var colour := 0
	var low := PackedStringArray()
	for r in rows:
		if not r[2]:
			colour += 1
			if float(r[0]) < FLOOR_DB:
				low.append(String(r[1]))
	if not low.is_empty():
		print("under %.0f dB: %s" % [FLOOR_DB, ", ".join(low)])
	if skipped > 0:
		print("skipped %d textures that could not be read" % skipped)
	var ok: bool = colour > 0 and low.is_empty() and skipped == 0
	print("TEX TEST quality: %d colour maps, %d under %.0f dB -> %s" % [colour, low.size(), FLOOR_DB, "ok" if ok else "FAILED"])
	quit(0 if ok and formats_ok else 1)
