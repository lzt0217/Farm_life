extends SceneTree

const ROOT_FILES := ["res://README.md"]
const ROOT_DIRECTORIES := ["res://scripts", "res://docs", "res://data", "res://scenes"]
const TEXT_EXTENSIONS := ["gd", "md", "json", "ps1", "tscn", "tres", "godot", "cfg"]
# Numeric code points avoid embedding damaged text samples in the detector itself.
const SUSPICIOUS_CODEPOINT_SEQUENCES := [
	[0x951B],
	[0x9286],
	[0x9225],
	[0x922B],
	[0x9983],
	[0x20AC, 0xFFFD],
	[0x6D93, 0x20AC],
	[0x7EE0, 0x535E],
	[0x95C4, 0x5C80],
	[0x9414, 0x71B8],
	[0x93C8, 0x5B2A],
	[0x6D5C, 0x8336],
	[0x6769, 0x6A40, 0x6E36],
	[0x9350, 0x5D86, 0x66A1],
	[0x6FC2, 0x5241, 0x58B0],
	[0x7F01, 0x7535, 0x7DE4],
	[0x705E, 0x8FA9, 0x7DE4],
	[0x942D, 0x630E, 0x790A],
	[0x93C0, 0x60E7, 0x53C6, 0x9351, 0x54C4, 0x656D],
	[0x5A13, 0x546F, 0x608A, 0x93CD],
	[0x6D60, 0x5A42, 0x3049, 0x5BB8, 0x832C, 0x7CA1],
]

var failures: Array[String] = []
var scanned_files := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var paths: Array[String] = []
	paths.append_array(ROOT_FILES)
	for directory in ROOT_DIRECTORIES:
		_collect_text_files(directory, paths)
	paths.sort()
	for path in paths:
		_audit_file(path)
	if failures.is_empty():
		print("Text encoding audit passed: %d UTF-8 files checked." % scanned_files)
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	quit(1)

func _collect_text_files(directory_path: String, paths: Array[String]) -> void:
	var directory := DirAccess.open(directory_path)
	if directory == null:
		failures.append("Cannot open text directory: %s" % directory_path)
		return
	directory.list_dir_begin()
	var entry_name := directory.get_next()
	while not entry_name.is_empty():
		if not entry_name.begins_with("."):
			var path := directory_path.path_join(entry_name)
			if directory.current_is_dir():
				_collect_text_files(path, paths)
			elif TEXT_EXTENSIONS.has(path.get_extension().to_lower()):
				paths.append(path)
		entry_name = directory.get_next()
	directory.list_dir_end()

func _audit_file(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		failures.append("Cannot read text file: %s" % path)
		return
	var text := file.get_as_text()
	scanned_files += 1
	if _contains_codepoint(text, 0xFFFD):
		failures.append("%s contains the Unicode replacement character" % path)
	if _contains_private_use_character(text):
		failures.append("%s contains private-use characters typical of damaged encoding" % path)
	for sequence in SUSPICIOUS_CODEPOINT_SEQUENCES:
		var fragment := _string_from_codepoints(sequence)
		if text.contains(fragment):
			failures.append("%s contains suspicious mojibake sequence: %s" % [path, _format_codepoints(sequence)])

func _contains_codepoint(text: String, expected_codepoint: int) -> bool:
	for index in range(text.length()):
		if text.unicode_at(index) == expected_codepoint:
			return true
	return false

func _string_from_codepoints(codepoints: Array) -> String:
	var result := ""
	for codepoint in codepoints:
		result += String.chr(int(codepoint))
	return result

func _format_codepoints(codepoints: Array) -> String:
	var parts: Array[String] = []
	for codepoint in codepoints:
		parts.append("U+%04X" % int(codepoint))
	return " ".join(parts)

func _contains_private_use_character(text: String) -> bool:
	for index in range(text.length()):
		var codepoint := text.unicode_at(index)
		if codepoint >= 0xE000 and codepoint <= 0xF8FF:
			return true
	return false
