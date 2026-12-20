extends CanvasLayer
## All HUD: resource bar, build panel, actions, minimap, research, tutorial, menu, game over.

var game
var res_label: Label
var wave_label: Label
var info: RichTextLabel
var grid: GridContainer
var cat := "Belts"
var cat_buttons := {}
var block_buttons := {}
var rotate_btn: Button
var erase_btn: Button
var free_btn: Button
var waves_btn: Button
var research_btn: Button
var research_panel: PanelContainer
var tut_panel: PanelContainer
var tut_label: Label
var toast_panel: PanelContainer
var toast_label: Label
var toast_t := 0.0
var menu: Control
var over_box: Control
var over_label: Label
var info_t := 0.0
var top_row: HBoxContainer
var bottom_row: HBoxContainer
const ARROWS := ["right", "down", "left", "up"]

func _ignore(c: Control) -> Control:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _ready() -> void:
	layer = 10
	var root := _ignore(Control.new())
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	_ignore(margin)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	root.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	_ignore(col)
	margin.add_child(col)
	top_row = HBoxContainer.new()
	_ignore(top_row)
	col.add_child(top_row)
	var mid := Control.new()
	_ignore(mid)
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(mid)
	bottom_row = HBoxContainer.new()
	_ignore(bottom_row)
	col.add_child(bottom_row)
	_build_hud()
	_build_panel()
	_build_actions()
	_build_minimap()
	_build_overlays()
	refresh()

func _panel(parent: Node) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("22262b")
	sb.border_color = Color("3a4048")
	sb.set_border_width_all(1)
	sb.set_content_margin_all(6)
	p.add_theme_stylebox_override("panel", sb)
	parent.add_child(p)
	return p

func _button(text: String, cb: Callable, toggle := false) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = toggle
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b

func _build_hud() -> void:
	var left := VBoxContainer.new()
	_ignore(left)
	top_row.add_child(left)
	var p := _panel(left)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	p.add_child(h)
	res_label = Label.new()
	wave_label = Label.new()
	h.add_child(res_label)
	h.add_child(wave_label)
	tut_panel = _panel(left)
	var th := HBoxContainer.new()
	tut_panel.add_child(th)
	tut_label = Label.new()
	th.add_child(tut_label)
	th.add_child(_button("Skip", func():
		game.tut_step = 99
		refresh_tut()))
	tut_panel.visible = false
	var midc := VBoxContainer.new()
	_ignore(midc)
	midc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(midc)
	toast_panel = _panel(midc)
	toast_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	toast_panel.visible = false
	toast_label = Label.new()
	toast_panel.add_child(toast_label)

func _build_panel() -> void:
	var p := _panel(bottom_row)
	p.size_flags_vertical = Control.SIZE_SHRINK_END
	var v := VBoxContainer.new()
	p.add_child(v)
	info = RichTextLabel.new()
	info.bbcode_enabled = true
	info.fit_content = true
	info.custom_minimum_size = Vector2(260, 22)
	info.scroll_active = false
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(info)
	var h := HBoxContainer.new()
	v.add_child(h)
	var cv := VBoxContainer.new()
	h.add_child(cv)
	for c in Defs.CATS:
		var b := _button(c, func(): _set_cat(c), true)
		b.custom_minimum_size = Vector2(70, 28)
		cv.add_child(b)
		cat_buttons[c] = b
	grid = GridContainer.new()
	grid.columns = 4
	h.add_child(grid)
	_set_cat(cat)

func _icon(id: String) -> ImageTexture:
	var g := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	match id:
		"conveyor":
			g.fill_rect(Rect2i(2, 2, 20, 20), Color("34373d"))
			g.fill_rect(Rect2i(2, 2, 20, 3), Color("5b606a"))
			g.fill_rect(Rect2i(2, 19, 20, 3), Color("5b606a"))
			for i in 5:
				g.fill_rect(Rect2i(8 + i, 7 + i, 2, 2), Color("8a909a"))
				g.fill_rect(Rect2i(8 + i, 16 - i, 2, 2), Color("8a909a"))
		"router":
			g.fill_rect(Rect2i(2, 2, 20, 20), Color("6a5a3a"))
			g.fill_rect(Rect2i(4, 11, 16, 2), Color("c9b27a"))
			g.fill_rect(Rect2i(11, 4, 2, 16), Color("c9b27a"))
		"drill":
			g.fill_rect(Rect2i(1, 1, 22, 22), Color("55595f"))
			g.fill_rect(Rect2i(5, 5, 14, 14), Color("202327"))
			for i in 8:
				g.fill_rect(Rect2i(8 + i, 8 + i, 2, 2), Color("9aa0aa"))
				g.fill_rect(Rect2i(15 - i, 8 + i, 2, 2), Color("9aa0aa"))
		_:
			g.fill_rect(Rect2i(2, 2, 20, 20), Color("4a4f57"))
			g.fill_rect(Rect2i(6, 6, 12, 12), Color("8a5a3a"))
			g.fill_rect(Rect2i(12, 10, 10, 3), Color("cfd3d8"))
	return ImageTexture.create_from_image(g)

func _set_cat(c: String) -> void:
	cat = c
	for k in cat_buttons:
		cat_buttons[k].set_pressed_no_signal(k == cat)
	for ch in grid.get_children():
		ch.queue_free()
	block_buttons.clear()
	for id in Defs.BUILDINGS:
		if Defs.BUILDINGS[id].cat != cat:
			continue
		var b := _button("", func(): game.select(id), true)
		b.icon = _icon(id)
		b.expand_icon = true
		b.custom_minimum_size = Vector2(52, 52)
		grid.add_child(b)
		block_buttons[id] = b
	_sync()

func _build_actions() -> void:
	var gap := Control.new()
	_ignore(gap)
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_row.add_child(gap)
	var p := _panel(bottom_row)
	p.size_flags_vertical = Control.SIZE_SHRINK_END
	var h := HBoxContainer.new()
	p.add_child(h)
	rotate_btn = _button("Rotate", func():
		game.rot = (game.rot + 1) % 4
		refresh())
	erase_btn = _button("Erase", func():
		game.erase = not game.erase
		refresh(), true)
	free_btn = _button("Free", func():
		game.sandbox = not game.sandbox
		refresh(), true)
	waves_btn = _button("Waves", func():
		game.waves_on = not game.waves_on
		if game.waves_on:
			game.countdown = maxf(game.countdown, 10.0)
		refresh(), true)
	research_btn = _button("Research", func(): _open_research())
	for b in [rotate_btn, erase_btn, free_btn, waves_btn, research_btn]:
		b.custom_minimum_size = Vector2(76, 40)
		h.add_child(b)
	var rr := _ignore(Control.new())
	add_child(rr)
	rr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rc := CenterContainer.new()
	_ignore(rc)
	rr.add_child(rc)
	rc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	research_panel = _panel(rc)
	research_panel.visible = false

func _build_minimap() -> void:
	var m := Control.new()
	m.set_script(preload("res://scripts/ui/minimap.gd"))
	m.game = game
	m.custom_minimum_size = Vector2(128, 128)
	m.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top_row.add_child(m)

func _build_overlays() -> void:
	menu = _overlay()
	var v: VBoxContainer = menu.get_meta("box")
	var title := Label.new()
	title.text = "FOUNDRY FRONTIER"
	title.add_theme_font_size_override("font_size", 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := Label.new()
	sub.text = "Mine, build conveyors, feed turrets, survive."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var n := _button("Normal: waves on, costs resources, research", func(): game.start_mode("normal"))
	var s := _button("Sandbox: everything free, toggle waves", func(): game.start_mode("sandbox"))
	for b in [n, s]:
		b.custom_minimum_size = Vector2(420, 52)
		v.add_child(b)
	over_box = _overlay()
	over_box.visible = false
	var ov: VBoxContainer = over_box.get_meta("box")
	var t2 := Label.new()
	t2.text = "CORE DESTROYED"
	t2.add_theme_font_size_override("font_size", 40)
	ov.add_child(t2)
	over_label = Label.new()
	ov.add_child(over_label)
	ov.add_child(_button("New game", func(): get_tree().reload_current_scene()))

func _overlay() -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.06, 0.55)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	c.add_child(v)
	root.set_meta("box", v)
	add_child(root)
	return root

# ---------- public API used by game ----------
func hide_menu() -> void:
	menu.visible = false
	refresh_tut()

func show_over(text: String) -> void:
	over_label.text = text
	over_box.visible = true

func toast(text: String) -> void:
	toast_label.text = text
	toast_panel.visible = true
	toast_t = 4.0

func refresh_tut() -> void:
	if game.mode == "" or game.tut_step >= game.TUT.size():
		tut_panel.visible = false
		return
	tut_label.text = game.TUT[game.tut_step]
	tut_panel.visible = true

func refresh() -> void:
	_sync()
	var sb: bool = game.mode == "sandbox"
	free_btn.visible = sb
	waves_btn.visible = sb
	free_btn.set_pressed_no_signal(game.sandbox)
	waves_btn.set_pressed_no_signal(game.waves_on)
	erase_btn.set_pressed_no_signal(game.erase)
	rotate_btn.text = "Rotate: " + ARROWS[game.rot]

func _sync() -> void:
	if game == null:
		return
	for id in block_buttons:
		block_buttons[id].set_pressed_no_signal(id == game.selected and not game.erase)

func _open_research() -> void:
	for c in research_panel.get_children():
		c.queue_free()
	var v := VBoxContainer.new()
	research_panel.add_child(v)
	var h := Label.new()
	h.text = "Research"
	h.add_theme_font_size_override("font_size", 24)
	v.add_child(h)
	for k in [["drill", "Drill speed (+50% per level)"], ["gun", "Gun damage (+50% per level)"], ["belt", "Conveyor speed (+50% per level)"]]:
		var row := HBoxContainer.new()
		var l := Label.new()
		l.text = "%s   L%d/3" % [k[1], game.rs[k[0]]]
		l.custom_minimum_size = Vector2(320, 0)
		row.add_child(l)
		var key: String = k[0]
		var maxed: bool = game.rs[key] >= 3
		var c: Dictionary = game.research_cost(key)
		var txt := "Maxed" if maxed else ("Free" if game.sandbox else "%d copper, %d lead" % [c.copper, c.lead])
		var b := _button(txt, func():
			game.buy_research(key)
			_open_research())
		b.disabled = maxed
		row.add_child(b)
		v.add_child(row)
	v.add_child(_button("Close", func(): research_panel.visible = false))
	research_panel.visible = true

func _process(delta: float) -> void:
	if game == null:
		return
	var inv: Dictionary = game.inventory
	res_label.text = "Copper %d   Lead %d   Coal %d" % [inv.copper, inv.lead, inv.coal]
	if game.mode == "":
		wave_label.text = ""
	elif game.waves_on:
		wave_label.text = "Wave %d, next in %ds" % [game.wave, ceili(game.countdown)]
	else:
		wave_label.text = "Waves off"
	if toast_t > 0.0:
		toast_t -= delta
		if toast_t <= 0.0:
			toast_panel.visible = false
	info_t -= delta
	if info_t <= 0.0:
		info_t = 0.15
		_update_info()

func _update_info() -> void:
	var hov = game.get_building(game.mouse_cell())
	var txt := ""
	if game.erase:
		txt = "[b]Erase[/b]"
	else:
		var d: Dictionary = Defs.BUILDINGS[game.selected]
		txt = "[b]%s[/b] " % d.name
		for k in d.cost:
			var need: int = 0 if game.sandbox else int(d.cost[k])
			var ok: bool = int(game.inventory.get(k, 0)) >= need
			txt += "[color=%s]%s %d[/color] " % ["#e6e9ec" if ok else "#ff6a5a", k, need]
	if hov != null:
		txt += "\n" + hov.info_text()
	info.text = txt
