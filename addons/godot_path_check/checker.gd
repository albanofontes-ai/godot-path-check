@tool
extends RefCounted
## Compare references with directory entries, even on a case-insensitive disk.
## Never load a target project's resources or run its scripts.

const SKIP := [".git", ".godot", ".import", ".hg", ".svn"]
const APP_KEYS := ["run/main_scene", "config/icon", "boot_splash/image"]

var _external := RegEx.create_from_string(r'^\[ext_resource\s+.*?\bpath\s*=\s*"([^"]+)"')
var _setting := RegEx.create_from_string(r'^([^=;#]+?)\s*=\s*"\*?(res://[^"]+)"\s*(?:;.*)?$')
var _root: String
var _index: Dictionary
var _sources: Array[String]
var _report: Dictionary


func scan(project_dir: String) -> Dictionary:
	_root = project_dir.replace("\\", "/").simplify_path()
	_index = {}
	_sources = []
	_report = {"files": 0, "references": 0, "issues": [], "errors": []}
	if not _root.is_absolute_path() or _root.contains("://"):
		_report.errors.append("Expected an absolute project directory on disk.")
		return _report
	if not FileAccess.file_exists(_root.path_join("project.godot")):
		_report.errors.append("No project.godot in the selected directory.")
		return _report
	_index_files()
	if not _sources.has("project.godot"):
		_report.errors.append("Cannot index project.godot as a regular file.")
		return _report
	_sources.sort()
	for source in _sources:
		_read_source(source)
	return _report


func _index_files() -> void:
	var pending: Array[String] = [""]
	while not pending.is_empty():
		var parent: String = pending.pop_back()
		var dir := DirAccess.open(_root.path_join(parent))
		if dir == null or dir.list_dir_begin() != OK:
			_report.errors.append("Cannot list res://" + parent)
			continue
		var name := dir.get_next()
		while name != "":
			var rel := parent.path_join(name)
			if not dir.is_link(name):
				if dir.current_is_dir():
					if name not in SKIP and not dir.file_exists(name.path_join(".gdignore")):
						pending.append(rel)
				else:
					var key := rel.to_lower()
					if not _index.has(key):
						_index[key] = []
					_index[key].append(rel)
					if rel == "project.godot" or rel.get_extension().to_lower() in ["tscn", "tres"]:
						_sources.append(rel)
			name = dir.get_next()
		dir.list_dir_end()


func _read_source(source: String) -> void:
	var file := FileAccess.open(_root.path_join(source), FileAccess.READ)
	if file == null:
		_report.errors.append("Cannot read res://" + source)
		return
	_report.files += 1
	var section := ""
	var line_number := 0
	var length := file.get_length()
	while file.get_position() < length:
		var line := file.get_line().strip_edges().trim_prefix("\ufeff")
		line_number += 1
		if file.get_error() not in [OK, ERR_FILE_EOF]:
			_report.errors.append("Read failed in res://" + source)
			break
		if source == "project.godot":
			if line.begins_with("["):
				section = line.get_slice("]", 0).trim_prefix("[").strip_edges()
				continue
			var entry := _setting.search(line)
			if entry == null:
				continue
			if section == "autoload" or (section == "application" and entry.get_string(1) in APP_KEYS):
				_check(source, line_number, entry.get_string(2))
		elif line.begins_with("[ext_resource"):
			var field := _external.search(line)
			if field != null:
				_check(source, line_number, field.get_string(1))
	file.close()


func _check(source: String, line: int, path: String) -> void:
	var parts := PackedStringArray()
	var original := path
	if path.begins_with("res://"):
		path = path.trim_prefix("res://")
	elif path.contains("://") or path.is_absolute_path():
		return
	else:
		var parent := source.get_base_dir()
		if not parent.is_empty():
			parts = parent.split("/", false)
	_report.references += 1
	var issue := {"source": "res://" + source, "line": line, "path": original, "kind": "", "matches": []}
	for part in path.split("/", false):
		if part == ".":
			continue
		if part == "..":
			if parts.is_empty():
				issue.kind = "outside_project"
				_report.issues.append(issue)
				return
			parts.remove_at(parts.size() - 1)
		else:
			parts.append(part)
	var relative := "/".join(parts)
	issue.path = "res://" + relative
	var candidates: Array = _index.get(relative.to_lower(), [])
	if candidates.size() == 1 and candidates[0] == relative:
		return
	if candidates.is_empty():
		issue.kind = "missing"
	elif candidates.size() == 1:
		issue.kind = "case_mismatch"
	else:
		issue.kind = "ambiguous_case"
	for candidate in candidates:
		issue.matches.append("res://" + candidate)
	issue.matches.sort()
	_report.issues.append(issue)


static func format_report(report: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("Files  %d   |   References  %d   |   Issues  %d   |   Errors  %d" % [
		report.files, report.references, report.issues.size(), report.errors.size()
	])
	for message in report.errors:
		lines.append("ERROR: " + message)
	for issue in report.issues:
		lines.append("%s:%d  %s  %s" % [issue.source, issue.line, issue.kind, issue.path])
		for candidate in issue.matches:
			lines.append("    On disk: " + candidate)
	return "\n".join(lines)
