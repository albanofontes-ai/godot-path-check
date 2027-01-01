@tool
extends EditorPlugin

const Checker := preload("checker.gd")
const MENU := "Check resource paths"

var _dialog: AcceptDialog
var _output: TextEdit


func _enter_tree() -> void:
	_dialog = AcceptDialog.new()
	_dialog.title = "Godot Path Check"
	_dialog.ok_button_text = "Close"
	_dialog.add_button("Copy report", true, "copy")
	_dialog.custom_action.connect(_on_action)
	_output = TextEdit.new()
	_output.editable = false
	_output.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_dialog.add_child(_output)
	EditorInterface.get_base_control().add_child(_dialog)
	add_tool_menu_item(MENU, _run_check)


func _run_check() -> void:
	var report := Checker.new().scan(ProjectSettings.globalize_path("res://"))
	_output.text = Checker.format_report(report)
	_dialog.popup_centered_clamped(Vector2i(880, 480), 0.8)


func _on_action(action: StringName) -> void:
	if action == &"copy":
		DisplayServer.clipboard_set(_output.text)


func _exit_tree() -> void:
	remove_tool_menu_item(MENU)
	_dialog.queue_free()
