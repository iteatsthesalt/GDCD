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

const FOLDERS := ["res://assets/chars", "res://assets/props"]
const FLOOR_DB := 34.0


func _init() -> void:
	var rows: Array = []        # [dB, name, is_normal]
	var skipped := 0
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
			if packed.is_compressed():
				packed.decompress()
			packed.clear_mipmaps()
			source.clear_mipmaps()
			var normal: bool = n.get_basename().ends_with("_normal")
			# a normal map keeps two channels in its GPU format; compare those two only
			var fmt := Image.FORMAT_RG8 if normal else Image.FORMAT_RGB8
			packed.convert(fmt)
			source.convert(fmt)
			if packed.get_size() != source.get_size():
				skipped += 1
				continue
			var m: Dictionary = source.compute_image_metrics(packed, false)
			rows.append([float(m["peak_snr"]), n, normal])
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
	quit(0 if ok else 1)
