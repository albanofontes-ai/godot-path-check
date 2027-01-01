extends SceneTree

const Checker := preload("res://addons/godot_path_check/checker.gd")
const USAGE := "godot --headless --path . --script check.gd -- [PROJECT_DIR] [--json]"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "--help" in args or "-h" in args:
		print(USAGE)
		quit(0)
		return
	var use_json := "--json" in args
	if use_json:
		args.remove_at(args.find("--json"))
	if args.size() > 1 or (not args.is_empty() and args[0].begins_with("-")):
		printerr(USAGE)
		quit(2)
		return
	var root := "." if args.is_empty() else args[0].replace("\\", "/")
	if not root.is_absolute_path():
		root = ProjectSettings.globalize_path("res://").path_join(root)
	var report := Checker.new().scan(root)
	print(JSON.stringify(report) if use_json else Checker.format_report(report))
	if not report.errors.is_empty():
		quit(2)
	else:
		quit(0 if report.issues.is_empty() else 1)
