extends CanvasLayer

@onready var player: CharacterBody2D = get_parent().get_node("EntitiesLayer/Player")
var health_label: Label
var stun_value: Label
var death_panel: PanelContainer

func _ready() -> void:
	health_label = Label.new()
	health_label.position = Vector2(36, 102)
	health_label.add_theme_font_size_override("font_size", 24)
	health_label.add_theme_color_override("font_outline_color", Color("30251e"))
	health_label.add_theme_constant_override("outline_size", 5)
	add_child(health_label)
	player.health_changed.connect(update_health)
	update_health(player.health, player.max_health)
	if player.turn_based:
		get_node("Title").text = "MEADOW / 林間小徑"
		get_node("Hint").text = "WASD / 方向鍵移動　·　接近史萊姆進入回合戰鬥"
		return

	var settings := HBoxContainer.new()
	settings.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	settings.position = Vector2(36, -60)
	settings.add_theme_constant_override("separation", 16)
	add_child(settings)
	var title := Label.new()
	title.text = "受擊僵直"
	settings.add_child(title)
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(180, 32)
	slider.min_value = 0.0
	slider.max_value = 0.6
	slider.step = 0.01
	slider.value = player.hit_stun_duration
	slider.focus_mode = Control.FOCUS_NONE
	settings.add_child(slider)
	stun_value = Label.new()
	settings.add_child(stun_value)
	slider.value_changed.connect(func(value):
		player.hit_stun_duration = value
		stun_value.text = "%.2f 秒" % value
	)
	stun_value.text = "%.2f 秒" % player.hit_stun_duration

	death_panel = PanelContainer.new()
	death_panel.position = Vector2(760, 350)
	death_panel.custom_minimum_size = Vector2(400, 210)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.1, 0.075, 0.92)
	style.set_corner_radius_all(16)
	style.content_margin_left = 32
	style.content_margin_right = 32
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	death_panel.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	death_panel.add_child(column)
	var message := Label.new()
	message.text = "旅者倒下了"
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 30)
	column.add_child(message)
	var retry := Button.new()
	retry.text = "重新開始　[R]"
	retry.custom_minimum_size.y = 52
	retry.pressed.connect(func(): player.retry_requested.emit())
	column.add_child(retry)
	add_child(death_panel)
	death_panel.hide()
	player.retry_requested.connect(func():
		if player.dead and player.death_finished:
			get_parent().call_deferred("retry_combat")
	)

func _process(_delta: float) -> void:
	if player.turn_based:
		return
	death_panel.visible = player.dead and player.death_finished and player.controls_enabled
	var size := get_viewport().get_visible_rect().size
	death_panel.position = Vector2((size.x - death_panel.size.x) * 0.5, size.y * 0.24)

func update_health(current: int, maximum: int) -> void:
	health_label.text = "生命  %d / %d" % [current, maximum]
