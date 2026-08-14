# SPDX-License-Identifier: MIT
# Copyright (c) 2026 odayou
@tool
extends EditorPlugin

const HARBOR_YAML := ".harbor.yaml"
const DISMISS_FILE := ".harbor-bootstrap-dismissed"
const HARBOR_LOCK := "harbor.lock"
const BRIDGE_DIR := "addons/harbor-bridge"
const DOWNLOAD_URL := "https://github.com/odayou/GodotHarbor/releases/latest"

var btn_container: Control = null
var toolbar_btn: Button = null
var red_dot: ColorRect = null
var popup: PopupPanel = null
var plugins_count: int = 0
var plugins_list: Array = []
var current_action: String = ""
var auto_popup_shown: bool = false

func _enter_tree() -> void:
	btn_container = Control.new()
	btn_container.custom_minimum_size = Vector2(36, 32)

	toolbar_btn = Button.new()
	toolbar_btn.text = "⚓"
	toolbar_btn.tooltip_text = "Harbor Bootstrap"
	toolbar_btn.flat = true
	toolbar_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	toolbar_btn.pressed.connect(_on_btn_pressed)
	btn_container.add_child(toolbar_btn)

	red_dot = ColorRect.new()
	red_dot.color = Color(1.0, 0.25, 0.25, 1.0)
	red_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	red_dot.anchor_left = 1.0
	red_dot.anchor_right = 1.0
	red_dot.anchor_top = 0.0
	red_dot.anchor_bottom = 0.0
	red_dot.offset_left = -12
	red_dot.offset_right = -4
	red_dot.offset_top = 4
	red_dot.offset_bottom = 12
	btn_container.add_child(red_dot)

	add_control_to_container(EditorPlugin.CONTAINER_TOOLBAR, btn_container)

	call_deferred("_evaluate_and_maybe_popup")

func _exit_tree() -> void:
	_cleanup()

# ========== 状态机（持久状态判断，零探活） ==========
#
# 决策树：
#   bridge 存在      → 退场不显示图标（Harbor 已接管）
#   lock 存在无 bridge → 显示图标无红点（Harbor 接触过未完整接管）
#   无 lock 无 bridge  → 引导态：
#     Harbor 已装    → "Open Harbor"，调 harbor://open
#     Harbor 未装    → "Get Harbor"，跳 GitHub Releases
#   dismiss 文件存在 → 隐藏红点但保留图标

func _evaluate_and_maybe_popup() -> void:
	_evaluate_state()

	# 自动弹出引导框：仅当需要显示红点（引导态）且本会话尚未弹过
	if red_dot != null and red_dot.visible and not auto_popup_shown:
		auto_popup_shown = true
		# 再延迟一帧，确保 toolbar 按钮已布局完成
		call_deferred("_show_popup")

func _evaluate_state() -> void:
	var project_dir := ProjectSettings.globalize_path("res://")

	# 1. Harbor 已接管 → 完全退场
	if _bridge_exists(project_dir):
		btn_container.visible = false
		return

	btn_container.visible = true

	# 2. 解析 .harbor.yaml
	var has_yaml := FileAccess.file_exists(project_dir + HARBOR_YAML)
	if has_yaml:
		var result := _parse_harbor_yaml(project_dir + HARBOR_YAML)
		plugins_count = result["count"]
		plugins_list = result["list"]
	else:
		plugins_count = 0
		plugins_list = []

	# 3. 决定按钮行为
	var installed := _harbor_installed()
	var lock_exists := FileAccess.file_exists(project_dir + HARBOR_LOCK)
	var dismissed := FileAccess.file_exists(project_dir + DISMISS_FILE)

	var show_red := not lock_exists and not dismissed and not installed
	if not show_red and dismissed:
		show_red = false
	red_dot.visible = show_red

	if installed:
		current_action = "open_harbor"
		if has_yaml and plugins_count > 0:
			toolbar_btn.tooltip_text = "Open GodotHarbor to manage %d recommended plugins" % plugins_count
		else:
			toolbar_btn.tooltip_text = "Open GodotHarbor to manage this project"
	else:
		current_action = "get_harbor"
		toolbar_btn.tooltip_text = "Get GodotHarbor to manage plugins"

	push_warning("[HarborBootstrap] state: installed=%s lock=%s yaml=%s dismissed=%s plugins=%d action=%s" % [str(installed), str(lock_exists), str(has_yaml), str(dismissed), plugins_count, current_action])

# ========== Harbor 安装检测（跨平台） ==========

func _harbor_installed() -> bool:
	var flag_path := _get_harbor_install_flag_path()
	if flag_path == "":
		return false
	return FileAccess.file_exists(flag_path)

func _get_harbor_install_flag_path() -> String:
	match OS.get_name():
		"Windows":
			var appdata := OS.get_environment("APPDATA")
			if appdata != "":
				return appdata + "/GodotHarbor/installed.flag"
		"macOS":
			var home := OS.get_environment("HOME")
			if home != "":
				return home + "/Library/Application Support/GodotHarbor/installed.flag"
		"Linux", "FreeBSD", "NetBSD", "OpenBSD":
			var home := OS.get_environment("HOME")
			if home != "":
				return home + "/.local/share/GodotHarbor/installed.flag"
	return ""

func _bridge_exists(project_dir: String) -> bool:
	return FileAccess.file_exists(project_dir + BRIDGE_DIR + "/plugin.cfg")

# ========== YAML 解析（兼容 plugins:/recommended_plugins:） ==========

func _parse_harbor_yaml(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"count": 0, "list": []}
	var content := file.get_as_text()
	file.close()

	var lines := content.split("\n")
	var in_plugins := false
	var count := 0
	var list: Array = []
	for line in lines:
		var stripped := line.strip_edges()
		if stripped.begins_with("plugins:") or stripped.begins_with("recommended_plugins:"):
			in_plugins = true
			continue
		if in_plugins:
			if stripped.begins_with("- name:") or stripped.begins_with("-name:"):
				count += 1
				var raw := stripped.split(":", true, 1)[1].strip_edges()
				raw = raw.trim_prefix('"').trim_suffix('"')
				list.append(raw)
			elif stripped != "" and not stripped.begins_with("-") and not stripped.begins_with("name:") and not stripped.begins_with("version:") and not stripped.begins_with("source:") and not stripped.begins_with("url:") and not stripped.begins_with("ref:") and not stripped.begins_with("git_ref:") and not stripped.begins_with("subdirectory:") and not stripped.begins_with("#"):
				if not line.begins_with(" ") and not line.begins_with("\t"):
					break
	return {"count": count, "list": list}

# ========== 按钮点击 + Popup ==========

func _on_btn_pressed() -> void:
	# 每次点击重新检测状态：用户可能刚装完 Harbor 回来
	_evaluate_state()
	# Harbor 已安装：直接调深链接，不弹 Popup
	if current_action == "open_harbor":
		_open_harbor()
		return
	# 未安装：弹 Popup 引导
	_show_popup()

func _show_popup() -> void:
	if popup != null:
		popup.queue_free()
		popup = null

	popup = PopupPanel.new()
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	margin.add_child(vbox)
	popup.add_child(margin)

	var title := Label.new()
	title.text = "⚓ Harbor Bootstrap"
	title.add_theme_font_size_override("font_size", 16)
	vbox.add_child(title)

	var desc := Label.new()
	if plugins_count > 0:
		desc.text = "This project has %d recommended plugins. Install GodotHarbor to manage them (upgrade, version switch, team collab restore)." % plugins_count
	else:
		desc.text = "Install GodotHarbor to manage this project's plugins (install, upgrade, version switch, team collab restore)."
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(420, 0)
	vbox.add_child(desc)

	if plugins_list.size() > 0:
		var list_label := Label.new()
		list_label.text = "Recommended plugins:"
		list_label.add_theme_font_size_override("font_size", 13)
		vbox.add_child(list_label)
		for p in plugins_list:
			var item := Label.new()
			item.text = "  • " + p
			item.add_theme_font_size_override("font_size", 13)
			vbox.add_child(item)

	vbox.add_child(HSeparator.new())

	var btn_hbox := HBoxContainer.new()
	btn_hbox.alignment = BoxContainer.ALIGNMENT_END
	btn_hbox.add_theme_constant_override("separation", 8)

	var dismiss_btn := Button.new()
	dismiss_btn.text = "Dismiss"
	dismiss_btn.tooltip_text = "Hide red dot badge for this project"
	dismiss_btn.pressed.connect(_on_dismiss_pressed)
	btn_hbox.add_child(dismiss_btn)

	var install_btn := Button.new()
	install_btn.text = "Get Harbor"
	install_btn.tooltip_text = "Open GitHub Releases download page"
	install_btn.pressed.connect(_on_get_harbor_pressed)
	btn_hbox.add_child(install_btn)

	vbox.add_child(btn_hbox)

	# 已安装 Harbor 的提示（用户可能刚装完，还没重启编辑器）
	var refresh_hint := Label.new()
	refresh_hint.text = "Already installed Harbor? Click ⚓ again to detect."
	refresh_hint.add_theme_font_size_override("font_size", 11)
	refresh_hint.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6, 1.0))
	refresh_hint.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(refresh_hint)

	add_child(popup)
	# 延迟一帧获取尺寸，确保布局已完成
	await get_tree().process_frame
	if popup == null:
		return
	var content_size := popup.get_contents_minimum_size()
	var btn_rect := toolbar_btn.get_global_rect()
	var base := get_editor_interface().get_base_control()
	var max_x: float = base.size.x - content_size.x - 8
	var popup_x: float = clampf(btn_rect.position.x, 8.0, max_x)
	var popup_pos := Vector2(popup_x, btn_rect.position.y + btn_rect.size.y + 4)
	popup.popup(Rect2(popup_pos, content_size))

# ========== 按钮行为 ==========

func _open_harbor() -> void:
	var project_dir := ProjectSettings.globalize_path("res://")
	var encoded := project_dir.uri_encode()
	var url := "harbor://open?project=" + encoded
	var err := OS.shell_open(url)
	if err != OK:
		push_warning("[HarborBootstrap] failed to open harbor:// deep link: " + url)

func _on_get_harbor_pressed() -> void:
	OS.shell_open(DOWNLOAD_URL)
	if popup != null:
		popup.queue_free()
		popup = null

func _on_dismiss_pressed() -> void:
	var project_dir := ProjectSettings.globalize_path("res://")
	var dismiss_path := project_dir + DISMISS_FILE
	var file := FileAccess.open(dismiss_path, FileAccess.WRITE)
	if file != null:
		file.store_string("dismissed\n")
		file.close()
	if red_dot != null:
		red_dot.visible = false
	if popup != null:
		popup.queue_free()
		popup = null

# ========== 清理 ==========

func _cleanup() -> void:
	if popup != null:
		popup.queue_free()
		popup = null
	if btn_container != null:
		remove_control_from_container(EditorPlugin.CONTAINER_TOOLBAR, btn_container)
		btn_container.queue_free()
		btn_container = null
	toolbar_btn = null
	red_dot = null
