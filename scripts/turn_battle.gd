extends CanvasLayer
## Modal battle owns its actors and HP. World physics/spawning stop until finished.
signal finished(result: String, remaining_health: int)
signal state_changed(value: String)

const BACKDROP = preload("res://scripts/battle_backdrop.gd")
const QUIET_IDLE = preload("res://scripts/quiet_idle.gd")
const SHADOW = preload("res://assets/meadow/shadow_soft.png")
const FLASH = preload("res://shaders/hit_flash.gdshader")
const GOLD := Color("d8bf7a")
const INK := Color("21382f")
var phase := "closed"
var outcome := ""
var round_number := 1
var hp := 30
var maximum_hp := 30
var herbs := 2
var guarded := false
var selected := 0
var pace := 1.0
var enemies: Array[Dictionary] = []
var hero: Node2D
var hero_sprite: AnimatedSprite2D
var home := Vector2(1385, 686)
var root_ui: Control
var stage: Control
var curtain: ColorRect
var scene_root: Control
var hero_hp: ProgressBar
var hp_label: Label
var message: Label
var round_label: Label
var turn_label: Label
var target_label: Label
var buttons: Array[Button] = []
var result_panel: Panel
var result_title: Label
var result_detail: Label
var result_button: Button
var banner: Label

func _ready() -> void:
	layer = 20
	root_ui = Control.new()
	root_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ui.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root_ui)
	stage = Control.new()
	stage.size = Vector2(1920, 1080)
	root_ui.add_child(stage)
	scene_root = Control.new()
	scene_root.size = stage.size
	stage.add_child(scene_root)
	var backdrop := Node2D.new()
	backdrop.set_script(BACKDROP)
	scene_root.add_child(backdrop)
	build_interface()
	curtain = ColorRect.new()
	curtain.color = Color("182c27")
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ui.add_child(curtain)
	get_viewport().size_changed.connect(fit)
	fit()
	hide()

func fit() -> void:
	var available := get_viewport().get_visible_rect().size
	stage.scale = available / Vector2(1920, 1080)

func style(color: Color = INK, border: Color = GOLD) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(12)
	return box

func panel(at: Vector2, dimensions: Vector2, parent: Node = null) -> Panel:
	if parent == null:
		parent = scene_root
	var item := Panel.new()
	item.position = at
	item.size = dimensions
	item.add_theme_stylebox_override("panel", style())
	parent.add_child(item)
	return item

func text(value: String, at: Vector2, font_size: int, parent: Node = null, color: Color = Color("f3ecd5")) -> Label:
	if parent == null:
		parent = scene_root
	var item := Label.new()
	item.text = value
	item.position = at
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", color)
	item.add_theme_color_override("font_outline_color", Color("25362b"))
	item.add_theme_constant_override("outline_size", 3)
	parent.add_child(item)
	return item

func button(value: String, at: Vector2, dimensions: Vector2, parent: Node = null) -> Button:
	if parent == null:
		parent = scene_root
	var item := Button.new()
	item.text = value
	item.position = at
	item.size = dimensions
	item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	item.add_theme_font_size_override("font_size", 24)
	item.add_theme_color_override("font_color", Color("f3ecd5"))
	item.add_theme_stylebox_override("normal", style(Color("30473a"), Color("6d7952")))
	item.add_theme_stylebox_override("hover", style(Color("526349")))
	item.add_theme_stylebox_override("pressed", style(Color("69754e")))
	item.add_theme_stylebox_override("focus", style(Color(0, 0, 0, 0)))
	item.add_theme_stylebox_override("disabled", style(Color("293b32"), Color("465445")))
	parent.add_child(item)
	return item

func bar_style(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(3)
	return box

func build_interface() -> void:
	var top := panel(Vector2(64, 42), Vector2(365, 92))
	text("MEADOW  /  林間遭遇", Vector2(24, 12), 18, top, GOLD)
	round_label = text("第 01 回合", Vector2(24, 40), 27, top)
	turn_label = text("旅人 → 史萊姆", Vector2(1430, 64), 24)
	turn_label.size.x = 420
	turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	banner = text("遭遇敵人", Vector2(510, 340), 70)
	banner.size.x = 900
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bottom := panel(Vector2(64, 864), Vector2(1792, 166))
	text("旅 人", Vector2(32, 24), 28, bottom)
	text("TRAVELER  /  劍士", Vector2(32, 65), 15, bottom, GOLD)
	hero_hp = ProgressBar.new()
	hero_hp.position = Vector2(32, 110)
	hero_hp.size = Vector2(300, 12)
	hero_hp.show_percentage = false
	hero_hp.add_theme_font_size_override("font_size", 1)
	hero_hp.add_theme_stylebox_override("background", bar_style(Color("142820")))
	hero_hp.add_theme_stylebox_override("fill", bar_style(Color("a8bd70")))
	bottom.add_child(hero_hp)
	hp_label = text("", Vector2(350, 101), 19, bottom)
	message = text("", Vector2(502, 19), 22, bottom)
	var commands := [["1  斬擊", "attack"], ["2  防禦", "guard"], ["3  藥草 ×2", "heal"], ["4  撤退", "flee"]]
	for i in commands.size():
		var item := button(commands[i][0], Vector2(502 + 308 * i, 71), Vector2(288, 64), bottom)
		var action: String = commands[i][1]
		item.pressed.connect(func(): submit(action))
		buttons.append(item)
	target_label = text("點選敵人切換目標 · Tab 切換 · 1–4 選擇指令", Vector2(64, 813), 18)
	result_panel = panel(Vector2(635, 300), Vector2(650, 335))
	result_title = text("", Vector2(50, 42), 48, result_panel, GOLD)
	result_detail = text("", Vector2(50, 120), 24, result_panel)
	result_button = button("繼續探索  ↵", Vector2(50, 226), Vector2(550, 67), result_panel)
	result_button.pressed.connect(close)
	result_panel.hide()

func begin(player: CharacterBody2D, sources: Array[Node]) -> void:
	if phase != "closed":
		return
	outcome = ""
	round_number = 1
	hp = player.health
	maximum_hp = player.max_health
	herbs = 2
	guarded = false
	selected = 0
	result_panel.hide()
	for enemy in enemies:
		enemy.actor.queue_free()
	enemies.clear()
	if is_instance_valid(hero):
		hero.queue_free()
	hero = actor(player.sprite.sprite_frames, home + Vector2(250, 0), true)
	hero_sprite = hero.get_node("Sprite")
	var positions := [Vector2(485, 666), Vector2(670, 536), Vector2(680, 730)]
	for i in sources.size():
		var source: CharacterBody2D = sources[i]
		var at: Vector2 = positions[i]
		var body := actor(source.sprite.sprite_frames, at - Vector2(250, 0), false)
		var maximum: int = source.max_health * 4
		var entry := {"actor": body, "sprite": body.get_node("Sprite"), "home": at, "hp": maximum, "max_hp": maximum, "name": "史萊姆 " + str(i + 1)}
		var title := text(entry.name, Vector2(-90, 24), 22, body)
		title.size.x = 180
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		entry.label = title
		var bar := ProgressBar.new()
		bar.position = Vector2(-64, 61)
		bar.size = Vector2(128, 7)
		bar.show_percentage = false
		bar.add_theme_font_size_override("font_size", 1)
		bar.max_value = maximum
		bar.value = maximum
		bar.add_theme_stylebox_override("background", bar_style(Color("27382d")))
		bar.add_theme_stylebox_override("fill", bar_style(Color("c6a477")))
		body.add_child(bar)
		entry.bar = bar
		var ring := Line2D.new()
		for k in 49:
			ring.add_point(Vector2(cos(k * TAU / 48) * 91, sin(k * TAU / 48) * 22))
		ring.width = 2.5
		ring.default_color = GOLD
		body.add_child(ring)
		entry.ring = ring
		var hitbox := Button.new()
		hitbox.position = Vector2(-100, -160)
		hitbox.size = Vector2(200, 240)
		hitbox.flat = true
		hitbox.focus_mode = Control.FOCUS_NONE
		hitbox.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var index := i
		hitbox.pressed.connect(func(): choose_target(index))
		body.add_child(hitbox)
		enemies.append(entry)
	scene_root.hide()
	show()
	set_phase("entering")
	update_ui()
	entrance()

func actor(frames: SpriteFrames, at: Vector2, is_hero: bool) -> Node2D:
	var body := Node2D.new()
	body.position = at
	scene_root.add_child(body)
	# Actors stay behind the command UI and result panel.
	scene_root.move_child(body, 1)
	var shadow := Sprite2D.new()
	shadow.texture = SHADOW
	shadow.scale = Vector2(1.1, 0.65)
	shadow.modulate = Color(0.62, 0.58, 0.36, 0.68)
	body.add_child(shadow)
	var sprite := AnimatedSprite2D.new()
	if is_hero:
		sprite.set_script(QUIET_IDLE)
	sprite.name = "Sprite"
	sprite.sprite_frames = frames
	sprite.scale = Vector2.ONE * (0.90 if is_hero else 1.20)
	sprite.offset = Vector2(0, -113 if is_hero else -65)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var material := ShaderMaterial.new()
	material.shader = FLASH
	sprite.material = material
	body.add_child(sprite)
	sprite.play("idle_sw" if is_hero else "idle_se")
	return body

func set_phase(value: String) -> void:
	phase = value
	for item in buttons:
		item.disabled = phase != "command"
	state_changed.emit(phase)

func wait(seconds: float) -> void:
	await get_tree().create_timer(maxf(0.001, seconds * pace)).timeout

func move(item: Node2D, at: Vector2, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(item, "position", at, maxf(0.001, seconds * pace)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await tween.finished

func entrance() -> void:
	curtain.show()
	curtain.color = Color(0.95, 0.91, 0.70, 0.0)
	var tween := create_tween()
	tween.tween_property(curtain, "color:a", 1.0, 0.14 * pace)
	tween.tween_property(curtain, "color", Color("182c27"), 0.18 * pace)
	await tween.finished
	scene_root.show()
	banner.text = "遭 遇 敵 人"
	banner.modulate.a = 1.0
	banner.show()
	hero_sprite.play("walk_sw")
	for enemy in enemies:
		enemy.sprite.play("move_se")
	var arrival := create_tween().set_parallel(true)
	arrival.tween_property(curtain, "color:a", 0.0, 0.55 * pace)
	arrival.tween_property(hero, "position", home, 0.70 * pace).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for enemy in enemies:
		arrival.tween_property(enemy.actor, "position", enemy.home, 0.70 * pace).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await arrival.finished
	idle_all()
	await wait(0.45)
	var fade := create_tween()
	fade.tween_property(banner, "modulate:a", 0.0, 0.25 * pace)
	await fade.finished
	banner.hide()
	curtain.hide()
	command_turn()

func idle_all() -> void:
	hero_sprite.play("idle_sw")
	for enemy in enemies:
		if enemy.hp > 0:
			enemy.sprite.play("idle_se")

func living() -> Array[int]:
	var indices: Array[int] = []
	for i in enemies.size():
		if enemies[i].hp > 0:
			indices.append(i)
	return indices

func choose_target(index: int) -> bool:
	if phase != "command" or index < 0 or index >= enemies.size() or enemies[index].hp <= 0:
		return false
	selected = index
	update_ui()
	return true

func command_turn() -> void:
	guarded = false
	if not selected in living():
		selected = living()[0]
	set_phase("command")
	message.text = "選擇旅人的行動"
	update_ui()

func update_ui() -> void:
	round_label.text = "第 %02d 回合" % round_number
	hero_hp.max_value = maximum_hp
	hero_hp.value = hp
	hp_label.text = "HP  %d / %d" % [hp, maximum_hp]
	buttons[2].text = "3  藥草 ×%d" % herbs
	if phase == "command":
		buttons[2].disabled = herbs <= 0 or hp >= maximum_hp
	turn_label.text = "旅人行動   →   敵方行動" if phase in ["entering", "command", "acting"] else "敵方行動   →   旅人行動"
	for i in enemies.size():
		var enemy: Dictionary = enemies[i]
		enemy.bar.value = enemy.hp
		enemy.ring.visible = i == selected and enemy.hp > 0 and phase in ["command", "acting"]
		enemy.label.modulate = GOLD if i == selected and enemy.hp > 0 else Color.WHITE
	if not enemies.is_empty():
		target_label.text = "目標：%s　HP %d / %d　　·　點選敵人 / Tab 切換　·　1–4 下達指令" % [enemies[selected].name, enemies[selected].hp, enemies[selected].max_hp]

func submit(action: String) -> bool:
	if phase != "command" or not action in ["attack", "guard", "heal", "flee"]:
		return false
	if action == "heal" and (herbs <= 0 or hp >= maximum_hp):
		return false
	set_phase("acting")
	update_ui()
	resolve(action)
	return true

func float_number(value: String, at: Vector2, color: Color) -> void:
	var label := text(value, at - Vector2(55, 170), 46, scene_root, color)
	label.size.x = 130
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tween := create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 65, 0.85 * pace).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.35 * pace).set_delay(0.50 * pace)
	tween.finished.connect(label.queue_free)

func flash(sprite: AnimatedSprite2D) -> void:
	sprite.material.set_shader_parameter("flash", 0.85)
	await wait(0.12)
	sprite.material.set_shader_parameter("flash", 0.0)

func resolve(action: String) -> void:
	match action:
		"attack":
			var enemy: Dictionary = enemies[selected]
			message.text = "旅人使用斬擊"
			hero_sprite.play("walk_sw")
			await move(hero, enemy.home + Vector2(130, 20), 0.32)
			hero_sprite.play("attack_sw")
			await wait(2.0 / 14.0)
			enemy.hp = maxi(0, enemy.hp - 6)
			float_number("−6", enemy.actor.position, Color("fff0be"))
			flash(enemy.sprite)
			enemy.sprite.play(("death_" if enemy.hp == 0 else "hit_") + "se")
			update_ui()
			await wait(0.50 if enemy.hp > 0 else 0.85)
			if enemy.hp == 0:
				var fade := create_tween()
				fade.tween_property(enemy.actor, "modulate:a", 0.25, 0.25 * pace)
			hero_sprite.play("walk_ne")
			await move(hero, home, 0.32)
			idle_all()
		"guard":
			guarded = true
			message.text = "旅人防禦，這回合受到的傷害減半"
			float_number("防禦", home, GOLD)
			await wait(0.65)
		"heal":
			herbs -= 1
			var restored := mini(12, maximum_hp - hp)
			hp += restored
			message.text = "旅人使用藥草"
			float_number("+%d" % restored, home, Color("c7e49c"))
			update_ui()
			await wait(0.65)
		"flee":
			message.text = "旅人撤離戰場"
			hero_sprite.play("walk_ne")
			await move(hero, home + Vector2(400, 0), 0.65)
			outcome = "fled"
			close()
			return
	if living().is_empty():
		show_result("victory")
		return
	set_phase("enemy")
	update_ui()
	await wait(0.25)
	for index in living():
		var enemy: Dictionary = enemies[index]
		message.text = "%s 發動撞擊" % enemy.name
		enemy.sprite.play("move_se")
		await move(enemy.actor, home - Vector2(118, 0), 0.32)
		enemy.sprite.play("attack_se")
		await wait(0.19)
		var damage := 1 if guarded else 2
		hp = maxi(0, hp - damage)
		float_number("−%d" % damage, home, Color("ffd0a2"))
		flash(hero_sprite)
		update_ui()
		await wait(0.30)
		enemy.sprite.play("move_nw")
		await move(enemy.actor, enemy.home, 0.30)
		enemy.sprite.play("idle_se")
		if hp == 0:
			hero_sprite.play("death_sw")
			await wait(0.95)
			show_result("defeat")
			return
	round_number += 1
	command_turn()

func show_result(value: String) -> void:
	outcome = value
	set_phase(value)
	update_ui()
	result_title.text = "戰鬥勝利" if value == "victory" else "旅人倒下了"
	result_detail.text = "敵人已擊退，準備回到草原。\n剩餘 HP  %d / %d" % [hp, maximum_hp] if value == "victory" else "整頓裝備後，從地圖起點重新出發。"
	result_button.text = "繼續探索  ↵" if value == "victory" else "重新出發  ↵"
	result_panel.show()
	result_button.grab_focus()

func close() -> void:
	if not phase in ["victory", "defeat", "acting"] or outcome.is_empty():
		return
	set_phase("leaving")
	curtain.color = Color(0.09, 0.16, 0.13, 0)
	curtain.show()
	var tween := create_tween()
	tween.tween_property(curtain, "color:a", 1.0, 0.30 * pace)
	await tween.finished
	scene_root.hide()
	finished.emit(outcome, hp)
	tween = create_tween()
	tween.tween_property(curtain, "color:a", 0.0, 0.35 * pace)
	await tween.finished
	hide()
	set_phase("closed")

func _input(event: InputEvent) -> void:
	if phase == "closed" or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey:
		if phase == "command":
			match event.physical_keycode:
				KEY_1: submit("attack")
				KEY_2: submit("guard")
				KEY_3: submit("heal")
				KEY_4, KEY_ESCAPE: submit("flee")
				KEY_TAB:
					var targets := living()
					choose_target(targets[(targets.find(selected) + 1) % targets.size()])
		elif phase in ["victory", "defeat"] and event.physical_keycode == KEY_ENTER:
			close()
	get_viewport().set_input_as_handled()
