extends Node2D

# --- CONFIGURATION ---
const GRID_SIZE : int = 20
const MOVE_INTERVAL : float = 0.12
const BOOST_MOVE_INTERVAL : float = 0.06
const BOOST_COST_TIME : float = 2.0
const MIN_SNAKE_LENGTH_FOR_ACTION : int = 4
const SAVE_FILE_PATH : String = "user://snaknita_save.json" # FEATURE: Save File Path

# --- ENEMY & COMBAT CONFIG ---
const ENEMY_SPAWN_INTERVAL : float = 6.0
const ENEMY_MOVE_INTERVAL : float = 0.109 
const ENEMY_MAX_HP : int = 2
const PENALTY_SCORE : int = 5
const PROJECTILE_LIFESPAN : float = 3.0

# --- MUSIC TRACKS ---
const MENU_TRACKS = ["res://music1.ogg", "res://music2.ogg", "res://music3.ogg", "res://music4.ogg", "res://music5.ogg", "res://music6.ogg", "res://music7.ogg", "res://music8.ogg"]

# --- VISUALS ---
const BG_COLOR : Color = Color.BLACK
const JOYSTICK_RADIUS : float = 60.0
const JOYSTICK_STICK_RADIUS : float = 25.0
const JOYSTICK_COLOR_BASE : Color = Color(1, 1, 1, 0.2)
const JOYSTICK_COLOR_STICK : Color = Color(1, 1, 1, 0.6)
const INTRO_DURATION : float = 5.0

# --- COLOR PALETTES ---
const PALETTE_SNAKE = {
	"LIME": Color.LIME_GREEN, "CYAN": Color.CYAN, "MAGENTA": Color.MAGENTA, 
	"GOLD": Color.GOLD, "RED": Color(1, 0.2, 0.2), "WHITE": Color.WHITE,
	"PURPLE": Color(0.6, 0.2, 0.8), "ORANGE": Color(1, 0.5, 0), "PINK": Color(1, 0.4, 0.7),
	"TEAL": Color(0, 0.5, 0.5), "BLUE": Color(0.2, 0.2, 1.0), "GREY": Color.LIGHT_SLATE_GRAY
}
const PALETTE_FOOD = {
	"RED": Color.ORANGE_RED, "YELLOW": Color.YELLOW, "GREEN": Color.GREEN_YELLOW,
	"BLUE": Color.DEEP_SKY_BLUE, "VIOLET": Color.VIOLET, "WHITE": Color.WHITE
}

# --- ENUMS & STATE ---
enum GameState { SPLASH, MENU, CUSTOMISE, SETTINGS, EXIT_CONFIRM, GAME, GAME_OVER }
enum SnakeShape { SQUARE, CIRCLE, ROUNDED }

var current_state = GameState.SPLASH
var current_snake_shape = SnakeShape.SQUARE
var music_enabled : bool = true

# --- PLAYER VARIABLES ---
var snake_body : Array[Vector2i] = []
var current_direction : Vector2i = Vector2i.RIGHT
var next_direction : Vector2i = Vector2i.RIGHT
var food_position : Vector2i = Vector2i.ZERO
var score : int = 0
var player_hp : float = 100.0
var fire_energy : float = 0.0
var fire_charge_speed : float = 15.0 
var time_accumulator : float = 0.0
var grid_dimensions : Vector2i = Vector2i.ZERO
var base_snake_color : Color = Color.LIME_GREEN
var food_color : Color = Color.ORANGE_RED

# --- AUDIO VARIABLES ---
var music_player : AudioStreamPlayer
var menu_music_player : AudioStreamPlayer
var sfx_fire_player : AudioStreamPlayer
var sfx_gameover_player : AudioStreamPlayer
var last_played_menu_track : String = ""

# --- SPLASH VIDEO NODES ---
var video_player : VideoStreamPlayer
var video_display : TextureRect

# --- ABILITY VARIABLES ---
var is_boosting : bool = false
var boost_cost_accumulator : float = 0.0
var projectiles : Array = [] 
var fire_button_rect : Rect2

# --- ENEMY VARIABLES ---
var enemy_active : bool = false
var enemy_body : Array[Vector2i] = []
var enemy_hp : int = 0
var enemy_spawn_timer : float = 0.0
var enemy_move_timer : float = 0.0
var enemy_flash_timer : float = 0.0

# --- AI BACKGROUND VARIABLES ---
var ai_body : Array[Vector2i] = []
var ai_dir : Vector2i = Vector2i.RIGHT
var ai_food : Vector2i = Vector2i.ZERO
var ai_timer : float = 0.0
var ai_col_timer : float = 0.0
var ai_curr_col : Color = Color.CYAN
var ai_targ_col : Color = Color.MAGENTA

# --- INPUT VARIABLES ---
var joystick_finger_index : int = -1
var boost_finger_index : int = -1
var joystick_center : Vector2 = Vector2.ZERO
var joystick_current : Vector2 = Vector2.ZERO

# --- INTRO ---
var intro_timer : float = 0.0
var intro_visible : bool = false

# --- UI REFERENCES ---
var canvas_layer : CanvasLayer
var main_bg_rect : TextureRect
var title_label : Label
var credits_label : Label 
var menu_container : HBoxContainer
var customise_container : VBoxContainer
var settings_container : VBoxContainer
var exit_popup : PanelContainer
var score_label : Label
var game_over_label : Label
var game_over_container : VBoxContainer
var boost_label : Label
var guide_left : Label
var guide_right : Label
var fire_btn_label : Label

# --- NEW UI VARIABLES (PAUSE) ---
var pause_button : Button
var pause_overlay_label : Label
var is_game_paused : bool = false

# --- POWERUPS & COMBOS ---
enum FoodType { NORMAL, SPEED, SHIELD, BOMB }
var current_food_type : FoodType = FoodType.NORMAL
var active_powerups : Dictionary = { "SPEED": 0.0, "SHIELD": 0.0, "BOMB": 0.0 }
var combo_multiplier : int = 1
var combo_timer : float = 0.0
var difficulty_factor : float = 1.0
var game_runtime : float = 0.0
var hazards : Array[Vector2i] = []
var hazard_spawn_timer : float = 0.0
var screen_flash_timer : float = 0.0
var screen_flash_color : Color = Color.WHITE
var shake_intensity : float = 0.0

func _ready() -> void:
	randomize()
	load_game() # FEATURE: Load settings on startup
	resize_grid()
	get_tree().root.size_changed.connect(resize_grid)
	setup_audio()
	setup_ui_system()
	reset_ai_game()
	setup_splash_video()

func setup_splash_video() -> void:
	video_player = VideoStreamPlayer.new()
	video_player.stream = load("res://splash.ogv")
	video_player.autoplay = false
	video_player.finished.connect(_on_splash_finished)
	add_child(video_player)
	
	video_display = TextureRect.new()
	video_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	video_display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	video_display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas_layer.add_child(video_display)
	
	change_state(GameState.SPLASH)
	video_player.play()

func _on_splash_finished() -> void:
	if video_player:
		video_player.stop()
		video_player.queue_free()
	if video_display:
		video_display.queue_free()
	change_state(GameState.MENU)

func setup_audio() -> void:
	# Gameplay Music
	music_player = AudioStreamPlayer.new()
	var m_stream = load("res://play1.ogg")
	if m_stream:
		m_stream.loop = true
		music_player.stream = m_stream
	add_child(music_player)
	
	# Menu Music
	menu_music_player = AudioStreamPlayer.new()
	menu_music_player.finished.connect(_on_menu_music_finished)
	add_child(menu_music_player)
	
	sfx_fire_player = AudioStreamPlayer.new()
	sfx_fire_player.stream = load("res://fire.ogg")
	add_child(sfx_fire_player)
	
	sfx_gameover_player = AudioStreamPlayer.new()
	sfx_gameover_player.stream = load("res://gameover.ogg")
	add_child(sfx_gameover_player)

func play_random_menu_music():
	if not music_enabled: return
	if menu_music_player.playing: return
	
	# Create a list of tracks excluding the last one played to ensure variety
	var available_tracks = MENU_TRACKS.filter(func(t): return t != last_played_menu_track)
	if available_tracks.is_empty(): available_tracks = MENU_TRACKS
	
	var track_path = available_tracks[randi() % available_tracks.size()]
	last_played_menu_track = track_path
	
	var stream = load(track_path)
	if stream:
		stream.loop = false # Disable looping for menu tracks
		menu_music_player.stream = stream
		menu_music_player.volume_db = 0
		menu_music_player.play()

func _on_menu_music_finished():
	# If we are still in a menu-related state, play another random track
	var menu_states = [GameState.MENU, GameState.CUSTOMISE, GameState.SETTINGS, GameState.EXIT_CONFIRM]
	if current_state in menu_states:
		play_random_menu_music()

func fade_music(fade_out_player: AudioStreamPlayer, fade_in_player: AudioStreamPlayer):
	var tween = create_tween()
	
	if fade_out_player and fade_out_player.playing:
		tween.parallel().tween_property(fade_out_player, "volume_db", -80.0, 1.5)
		tween.parallel().tween_callback(fade_out_player.stop).set_delay(1.5)
		
	if fade_in_player and music_enabled:
		if fade_in_player == menu_music_player: play_random_menu_music()
		fade_in_player.volume_db = -80.0
		if not fade_in_player.playing: fade_in_player.play()
		tween.parallel().tween_property(fade_in_player, "volume_db", 0.0, 1.5)

func trigger_damage_feedback():
	# Feature 3: Vibration Feedback (Damage Only)
	Input.vibrate_handheld(400)
	
	# Feature 2: Dynamic Music Volume (Damage Only)
	if music_player and music_player.playing:
		var tween = create_tween()
		# Fade volume down quickly
		tween.tween_property(music_player, "volume_db", -15.0, 0.2)
		# Wait briefly
		tween.tween_interval(0.1)
		# Fade volume back to normal smoothly
		tween.tween_property(music_player, "volume_db", 0.0, 0.5)

func resize_grid() -> void:
	var vp_size = get_viewport_rect().size
	grid_dimensions = Vector2i(vp_size) / GRID_SIZE
	var btn_size = 140
	fire_button_rect = Rect2(30, vp_size.y - btn_size - 30, btn_size, btn_size)
	if canvas_layer: layout_ui_elements()

func setup_ui_system() -> void:
	canvas_layer = CanvasLayer.new()
	add_child(canvas_layer)
	
	main_bg_rect = TextureRect.new()
	main_bg_rect.texture = load("res://mainbg.png")
	main_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	main_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	main_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_bg_rect.visible = false
	canvas_layer.add_child(main_bg_rect)
	
	title_label = Label.new()
	title_label.text = "SNAKNITA"
	title_label.add_theme_font_size_override("font_size", 80)
	title_label.visible = false 
	canvas_layer.add_child(title_label)
	
	menu_container = HBoxContainer.new()
	menu_container.add_theme_constant_override("separation", 40)
	canvas_layer.add_child(menu_container)
	
	add_image_button(menu_container, "play.png", "pressed.png", _on_play)
	add_image_button(menu_container, "customise.png", "pressed.png", _on_customise)
	add_image_button(menu_container, "settings.png", "pressed.png", _on_settings)
	add_image_button(menu_container, "exit.png", "pressed.png", _on_exit)

	credits_label = Label.new()
	credits_label.text = "MADE WITH LOVE BY KLEY & BAW"
	credits_label.add_theme_color_override("font_color", Color(1,1,1,0.6))
	canvas_layer.add_child(credits_label)

	customise_container = VBoxContainer.new()
	customise_container.alignment = BoxContainer.ALIGNMENT_CENTER
	canvas_layer.add_child(customise_container)
	
	add_ui_label(customise_container, "SNAKE COLOR", 28, Color.WHITE)
	var snake_grid = GridContainer.new()
	snake_grid.columns = 6
	snake_grid.add_theme_constant_override("h_separation", 10)
	customise_container.add_child(snake_grid)
	for c_name in PALETTE_SNAKE:
		add_color_btn(snake_grid, c_name, PALETTE_SNAKE[c_name], true)
	
	add_ui_spacer(customise_container, 15)
	add_ui_label(customise_container, "FOOD COLOR", 28, Color.WHITE)
	var food_grid = GridContainer.new()
	food_grid.columns = 6
	food_grid.add_theme_constant_override("h_separation", 10)
	customise_container.add_child(food_grid)
	for c_name in PALETTE_FOOD:
		add_color_btn(food_grid, c_name, PALETTE_FOOD[c_name], false)
	
	add_ui_spacer(customise_container, 15)
	add_ui_label(customise_container, "SNAKE SHAPE", 28, Color.WHITE)
	var shape_hbox = HBoxContainer.new()
	shape_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	shape_hbox.add_theme_constant_override("separation", 15)
	customise_container.add_child(shape_hbox)
	add_ui_button(shape_hbox, "SQUARE", func(): current_snake_shape = SnakeShape.SQUARE)
	add_ui_button(shape_hbox, "CIRCLE", func(): current_snake_shape = SnakeShape.CIRCLE)
	add_ui_button(shape_hbox, "ROUND", func(): current_snake_shape = SnakeShape.ROUNDED)
	
	add_ui_spacer(customise_container, 20)
	add_ui_button(customise_container, "BACK", _on_back)

	settings_container = VBoxContainer.new()
	settings_container.alignment = BoxContainer.ALIGNMENT_CENTER
	canvas_layer.add_child(settings_container)
	add_ui_label(settings_container, "SETTINGS", 40, Color.WHITE)
	add_ui_spacer(settings_container, 20)
	
	var music_hbox = HBoxContainer.new()
	music_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	settings_container.add_child(music_hbox)
	add_ui_label(music_hbox, "MUSIC: ", 32, Color.WHITE)
	var music_toggle_btn = Button.new()
	music_toggle_btn.text = "ON" if music_enabled else "OFF"
	music_toggle_btn.custom_minimum_size = Vector2(100, 50)
	music_toggle_btn.pressed.connect(func():
		music_enabled = !music_enabled
		music_toggle_btn.text = "ON" if music_enabled else "OFF"
		if not music_enabled:
			menu_music_player.stop()
			music_player.stop()
		else:
			if current_state == GameState.GAME: music_player.play()
			else: play_random_menu_music()
	)
	music_hbox.add_child(music_toggle_btn)
	
	add_ui_spacer(settings_container, 40)
	add_ui_button(settings_container, "BACK", _on_back)

	setup_exit_popup()
	
	# --- FEATURE 1: PAUSE BUTTON UI ---
	pause_button = Button.new()
	pause_button.text = "||"
	pause_button.custom_minimum_size = Vector2(50, 50)
	pause_button.add_theme_font_size_override("font_size", 28)
	pause_button.pressed.connect(_on_pause_toggle)
	pause_button.visible = false
	canvas_layer.add_child(pause_button)
	
	pause_overlay_label = Label.new()
	pause_overlay_label.text = "PAUSED"
	pause_overlay_label.add_theme_font_size_override("font_size", 64)
	pause_overlay_label.add_theme_color_override("font_color", Color.YELLOW)
	pause_overlay_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_overlay_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pause_overlay_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_overlay_label.visible = false
	canvas_layer.add_child(pause_overlay_label)

	score_label = Label.new()
	score_label.add_theme_font_size_override("font_size", 32)
	canvas_layer.add_child(score_label)
	
	boost_label = Label.new()
	boost_label.text = ">> BOOSTING <<"
	boost_label.add_theme_color_override("font_color", Color.YELLOW)
	canvas_layer.add_child(boost_label)
	
	game_over_container = VBoxContainer.new()
	game_over_container.alignment = BoxContainer.ALIGNMENT_CENTER
	game_over_container.add_theme_constant_override("separation", 20)
	canvas_layer.add_child(game_over_container)
	
	game_over_label = Label.new()
	game_over_label.text = "GAME OVER"
	game_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_label.add_theme_font_size_override("font_size", 64)
	game_over_label.add_theme_color_override("font_color", Color.RED)
	game_over_container.add_child(game_over_label)
	
	var go_buttons = HBoxContainer.new()
	go_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	go_buttons.add_theme_constant_override("separation", 20)
	game_over_container.add_child(go_buttons)
	add_ui_button(go_buttons, "REPLAY", _on_play)
	add_ui_button(go_buttons, "MAIN MENU", _on_back)
	
	guide_left = Label.new()
	guide_left.text = "HOLD AREA\nTO BOOST"
	guide_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide_left.add_theme_color_override("font_color", Color(1,1,1,0.5))
	canvas_layer.add_child(guide_left)
	
	guide_right = Label.new()
	guide_right.text = "DRAG TO\nSTEER"
	guide_right.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide_right.add_theme_color_override("font_color", Color(1,1,1,0.5))
	canvas_layer.add_child(guide_right)
	
	fire_btn_label = Label.new()
	fire_btn_label.text = "FIRE"
	fire_btn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fire_btn_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fire_btn_label.add_theme_font_size_override("font_size", 32)
	fire_btn_label.add_theme_color_override("font_color", Color.WHITE)
	canvas_layer.add_child(fire_btn_label)

	layout_ui_elements()

func setup_exit_popup():
	exit_popup = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1,0.1,0.1,0.95)
	style.border_width_top=2;
	style.border_color=Color.WHITE
	exit_popup.add_theme_stylebox_override("panel", style)
	canvas_layer.add_child(exit_popup)
	var vbox = VBoxContainer.new()
	exit_popup.add_child(vbox)
	var m = MarginContainer.new()
	m.add_theme_constant_override("margin_top",20); m.add_theme_constant_override("margin_bottom",20)
	m.add_theme_constant_override("margin_left",20); m.add_theme_constant_override("margin_right",20)
	vbox.add_child(m)
	var content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 20)
	m.add_child(content)
	add_ui_label(content, "Are you sure you\nwanna leave me 💔🥺", 28, Color.WHITE)
	var hbox = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 30)
	content.add_child(hbox)
	# FEATURE: Save when Exit button is pressed
	add_ui_button(hbox, "YES", func(): save_game(); get_tree().quit())
	add_ui_button(hbox, "NO", _on_back)

func layout_ui_elements():
	var vp = get_viewport_rect().size
	var center = vp / 2
	var menu_size = menu_container.get_combined_minimum_size()
	menu_container.global_position = Vector2(center.x - menu_size.x / 2, vp.y - menu_size.y - 40)
	customise_container.global_position = center - customise_container.get_combined_minimum_size()/2
	settings_container.global_position = center - settings_container.get_combined_minimum_size()/2
	exit_popup.global_position = center - exit_popup.get_combined_minimum_size()/2
	game_over_container.global_position = center - game_over_container.get_combined_minimum_size()/2
	# Adjusted score label to make room for pause button
	pause_button.global_position = Vector2(20, 20)
	score_label.position = Vector2(20, 80)
	boost_label.global_position = Vector2((vp.x * 0.25) - boost_label.size.x/2, vp.y - 150)
	credits_label.position = Vector2(20, vp.y - 40)
	guide_left.global_position = Vector2((vp.x*0.25) - guide_left.size.x/2, center.y)
	guide_right.global_position = Vector2((vp.x*0.75) - guide_right.size.x/2, center.y)
	fire_btn_label.size = fire_button_rect.size
	fire_btn_label.global_position = fire_button_rect.position

func add_image_button(parent, normal_path, pressed_path, cb):
	var btn = TextureButton.new()
	btn.texture_normal = load("res://" + normal_path)
	btn.texture_pressed = load("res://" + pressed_path)
	btn.texture_hover = load("res://" + normal_path)
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.custom_minimum_size = Vector2(600, 240)
	btn.pressed.connect(cb)
	parent.add_child(btn)

func add_ui_button(parent, text, cb, transparent=false):
	var btn = Button.new()
	btn.text = text
	btn.add_theme_font_size_override("font_size", 24)
	if transparent:
		btn.flat = true
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var empty = StyleBoxEmpty.new()
		for s in ["normal","hover","pressed","focus","disabled"]: btn.add_theme_stylebox_override(s, empty)
	else:
		btn.custom_minimum_size = Vector2(160, 50)
	btn.pressed.connect(cb)
	parent.add_child(btn)

func add_color_btn(parent, name, col, is_snake):
	var btn = Button.new()
	btn.custom_minimum_size = Vector2(35, 35)
	var style = StyleBoxFlat.new()
	style.bg_color = col
	style.border_width_bottom = 2
	style.border_color = Color.WHITE
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("pressed", style)
	if is_snake: btn.pressed.connect(func(): base_snake_color = col)
	else: btn.pressed.connect(func(): food_color = col)
	parent.add_child(btn)

func add_ui_label(p, t, s, c):
	var l = Label.new(); l.text=t; l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", s);
	l.add_theme_color_override("font_color", c)
	p.add_child(l)

func add_ui_spacer(p, h): var c = Control.new(); c.custom_minimum_size.y = h; p.add_child(c)

func change_state(new_state):
	var old_state = current_state
	current_state = new_state
	var is_splash = (new_state == GameState.SPLASH)
	var is_menu = (new_state == GameState.MENU)
	main_bg_rect.visible = is_menu
	menu_container.visible = is_menu
	credits_label.visible = is_menu
	customise_container.visible = (new_state == GameState.CUSTOMISE)
	settings_container.visible = (new_state == GameState.SETTINGS)
	exit_popup.visible = (new_state == GameState.EXIT_CONFIRM)
	var is_game = (new_state == GameState.GAME)
	score_label.visible = (is_game or new_state == GameState.GAME_OVER) and not is_splash
	fire_btn_label.visible = is_game
	game_over_container.visible = (new_state == GameState.GAME_OVER)
	boost_label.visible = false
	guide_left.visible = false;
	guide_right.visible = false
	
	# Pause Button Visibility
	pause_button.visible = is_game
	is_game_paused = false
	pause_overlay_label.visible = false
	
	if new_state == GameState.GAME: 
		reset_game()
		fade_music(menu_music_player, music_player)
	elif old_state == GameState.GAME and new_state == GameState.GAME_OVER:
		fade_music(music_player, menu_music_player)
	elif is_menu or new_state == GameState.CUSTOMISE or new_state == GameState.SETTINGS:
		if not menu_music_player.playing: play_random_menu_music()

	if new_state == GameState.GAME_OVER:
		if sfx_gameover_player: sfx_gameover_player.play()
		trigger_flash(Color(0.5, 0, 0, 0.4))
		trigger_shake(15.0)
	queue_redraw()

func _on_play(): change_state(GameState.GAME)
func _on_customise(): change_state(GameState.CUSTOMISE)
func _on_settings(): change_state(GameState.SETTINGS)
func _on_exit(): change_state(GameState.EXIT_CONFIRM)
func _on_back(): change_state(GameState.MENU)

func _on_pause_toggle():
	if current_state == GameState.GAME:
		is_game_paused = !is_game_paused
		pause_overlay_label.visible = is_game_paused

func reset_game():
	score = 0
	player_hp = 100.0
	fire_energy = 0.0
	score_label.text = "Score: 0"
	current_direction = Vector2i.RIGHT
	next_direction = Vector2i.RIGHT
	snake_body = [grid_dimensions/2, (grid_dimensions/2)-Vector2i.RIGHT, (grid_dimensions/2)-Vector2i.RIGHT*2]
	spawn_food(false)
	joystick_finger_index = -1
	boost_finger_index = -1
	is_boosting = false
	intro_timer = 0.0
	intro_visible = true
	enemy_active = false
	enemy_spawn_timer = 0.0
	projectiles.clear()
	active_powerups = { "SPEED": 0.0, "SHIELD": 0.0, "BOMB": 0.0 }
	combo_multiplier = 1
	combo_timer = 0.0
	difficulty_factor = 1.0
	game_runtime = 0.0
	hazards.clear()
	hazard_spawn_timer = 0.0

func reset_ai_game():
	ai_body = [Vector2i(5,5), Vector2i(4,5)];
	ai_dir = Vector2i.RIGHT; spawn_food(true)

func _process(delta):
	if current_state == GameState.SPLASH:
		if video_player and video_display: video_display.texture = video_player.get_video_texture()
		return 
	if current_state in [GameState.MENU, GameState.CUSTOMISE, GameState.SETTINGS, GameState.EXIT_CONFIRM]: update_ai(delta)
	
	# Feature 1: Check pause before updating game logic
	if current_state == GameState.GAME: 
		if not is_game_paused:
			update_game_logic(delta)
			
	if screen_flash_timer > 0: screen_flash_timer -= delta
	if shake_intensity > 0: shake_intensity = lerp(shake_intensity, 0.0, delta * 5.0)
	queue_redraw()

func update_game_logic(delta):
	game_runtime += delta
	difficulty_factor = 1.0 + (game_runtime / 120.0) + (score / 200.0)
	if fire_energy < 100.0:
		fire_energy = min(100.0, fire_energy + (fire_charge_speed * delta))
	if intro_timer < INTRO_DURATION:
		intro_timer += delta
		intro_visible = int(intro_timer * 2) % 2 == 0 
	else: intro_visible = false
	guide_left.visible = intro_visible;
	guide_right.visible = intro_visible
	for key in active_powerups.keys():
		if active_powerups[key] > 0: active_powerups[key] -= delta
	if combo_timer > 0:
		combo_timer -= delta
		if combo_timer <= 0: combo_multiplier = 1
	hazard_spawn_timer += delta
	if hazard_spawn_timer > (8.0 / difficulty_factor):
		hazard_spawn_timer = 0
		refresh_hazards()
	if not enemy_active:
		enemy_spawn_timer += delta
		if enemy_spawn_timer >= (ENEMY_SPAWN_INTERVAL / clamp(difficulty_factor, 1.0, 3.0)): spawn_enemy()
	time_accumulator += delta
	var current_move_interval = MOVE_INTERVAL
	if (is_boosting or active_powerups["SPEED"] > 0) and snake_body.size() > MIN_SNAKE_LENGTH_FOR_ACTION:
		current_move_interval = BOOST_MOVE_INTERVAL
	if is_boosting and snake_body.size() > MIN_SNAKE_LENGTH_FOR_ACTION:
		boost_label.visible = true
		boost_cost_accumulator += delta
		if boost_cost_accumulator >= BOOST_COST_TIME:
			boost_cost_accumulator = 0
			snake_body.pop_back()
			trigger_shake(2.0)
	else:
		boost_label.visible = false
		boost_cost_accumulator = 0
	if time_accumulator >= (current_move_interval / clamp(difficulty_factor, 1.0, 1.5)):
		time_accumulator = 0
		move_snake()
		update_projectiles(delta)
	if enemy_active:
		enemy_flash_timer -= delta
		enemy_move_timer += delta
		if enemy_move_timer >= ENEMY_MOVE_INTERVAL: 
			enemy_move_timer = 0
			move_enemy()

func move_snake():
	current_direction = next_direction
	var head = snake_body[0]
	var new_head = wrap_pos(head + current_direction)
	if new_head in snake_body and new_head != snake_body.back():
		if active_powerups["SHIELD"] > 0:
			active_powerups["SHIELD"] = 0
			trigger_flash(Color.CYAN)
		else:
			trigger_damage_feedback() # Damage trigger
			change_state(GameState.GAME_OVER);
			return
	if enemy_active and new_head in enemy_body:
		if active_powerups["BOMB"] > 0: kill_enemy_bomb()
		elif active_powerups["SHIELD"] > 0:
			active_powerups["SHIELD"] = 0
			enemy_active = false
			trigger_flash(Color.CYAN)
		else:
			handle_enemy_collision();
			return
	if new_head in hazards: apply_hazard_hit()
	snake_body.push_front(new_head)
	if new_head == food_position:
		apply_food_logic()
		spawn_food(false)
	else:
		snake_body.pop_back()

func spawn_enemy():
	enemy_active = true
	enemy_hp = ENEMY_MAX_HP + int(difficulty_factor / 2)
	enemy_spawn_timer = 0
	var pos = Vector2i.ZERO
	while true:
		pos = Vector2i(randi()%grid_dimensions.x, randi()%grid_dimensions.y)
		if pos.distance_to(snake_body[0]) > 10: break
	enemy_body = [pos, pos, pos]

func move_enemy():
	var head = enemy_body[0]
	var target = snake_body[0]
	var move_dir = Vector2i.ZERO
	if abs(target.x - head.x) > abs(target.y - head.y):
		move_dir = Vector2i.RIGHT if target.x > head.x else Vector2i.LEFT
	else:
		move_dir = Vector2i.DOWN if target.y > head.y else Vector2i.UP
	var new_head = wrap_pos(head + move_dir)
	if new_head in snake_body:
		if active_powerups["BOMB"] > 0: kill_enemy_bomb()
		elif active_powerups["SHIELD"] > 0:
			active_powerups["SHIELD"] = 0;
			enemy_active = false; trigger_flash(Color.CYAN)
		else: handle_enemy_collision()
		return
	enemy_body.push_front(new_head)
	enemy_body.pop_back()

func handle_enemy_collision():
	trigger_flash(Color.RED)
	trigger_shake(10.0)
	trigger_damage_feedback() # Damage trigger
	enemy_active = false
	score = max(0, score - PENALTY_SCORE)
	score_label.text = "Score: %d" % score
	player_hp = max(0.0, player_hp - 30.0)
	if player_hp <= 0: change_state(GameState.GAME_OVER)

func spawn_projectile():
	if fire_energy < 50.0: return
	if sfx_fire_player: sfx_fire_player.play()
	fire_energy -= 50.0 
	projectiles.append({"pos": snake_body[0] + current_direction, "dir": current_direction, "life": PROJECTILE_LIFESPAN})

func update_projectiles(delta):
	for i in range(projectiles.size() - 1, -1, -1):
		var p = projectiles[i]
		p.life -= delta
		if p.life <= 0:
			projectiles.remove_at(i)
			continue
		p.pos = wrap_pos(p.pos + p.dir)
		if enemy_active and p.pos in enemy_body:
			enemy_hp -= 1
			enemy_flash_timer = 0.2
			projectiles.remove_at(i)
			if enemy_hp <= 0: kill_enemy_normal()
			continue

func refresh_hazards():
	hazards.clear()
	var count = int(2 * difficulty_factor)
	for i in range(count):
		var p = Vector2i(randi()%grid_dimensions.x, randi()%grid_dimensions.y)
		if p != food_position and not p in snake_body: hazards.append(p)

func apply_hazard_hit():
	if active_powerups["SHIELD"] > 0:
		active_powerups["SHIELD"] = 0
		trigger_flash(Color.CYAN)
	else:
		trigger_damage_feedback() # Damage trigger
		score = max(0, score - 2)
		player_hp = max(0.0, player_hp - 5.0) 
		score_label.text = "Score: %d" % score
		trigger_flash(Color.PURPLE)
		trigger_shake(5.0)
		if player_hp <= 0: change_state(GameState.GAME_OVER)

func apply_food_logic():
	match current_food_type:
		FoodType.SPEED: active_powerups["SPEED"] = 6.0
		FoodType.SHIELD: active_powerups["SHIELD"] = 12.0
		FoodType.BOMB: active_powerups["BOMB"] = 10.0
	score += (1 * combo_multiplier)
	score_label.text = "Score: %d" % score
	player_hp = min(100.0, player_hp + 2.0) 
	add_combo()

func kill_enemy_normal():
	enemy_active = false
	score += (5 * combo_multiplier)
	score_label.text = "Score: %d" % score
	add_combo()
	trigger_flash(Color.WHITE)
	trigger_shake(8.0)

func kill_enemy_bomb():
	active_powerups["BOMB"] = 0
	enemy_active = false
	score += (10 * combo_multiplier)
	score_label.text = "Score: %d" % score
	add_combo()
	trigger_flash(Color.ORANGE)
	trigger_shake(12.0)

func add_combo():
	combo_multiplier += 1
	combo_timer = 3.5

func trigger_flash(c: Color):
	screen_flash_color = c
	screen_flash_timer = 0.15

func trigger_shake(i: float):
	shake_intensity = i

func _input(event):
	if current_state != GameState.GAME: return
	if is_game_paused: return # Disable input when paused
	
	if event is InputEventScreenTouch:
		if event.pressed:
			if fire_button_rect.has_point(event.position): spawn_projectile()
			elif event.position.x < get_viewport_rect().size.x / 2:
				if boost_finger_index == -1:
					boost_finger_index = event.index
					is_boosting = true
			else:
				if joystick_finger_index == -1:
					joystick_finger_index = event.index
					joystick_center = event.position
					joystick_current = event.position
		else:
			if event.index == joystick_finger_index: joystick_finger_index = -1
			if event.index == boost_finger_index:
				boost_finger_index = -1
				is_boosting = false
	elif event is InputEventScreenDrag:
		if event.index == joystick_finger_index:
			joystick_current = event.position
			var vec = joystick_current - joystick_center
			if vec.length() > JOYSTICK_RADIUS: joystick_current = joystick_center + vec.normalized() * JOYSTICK_RADIUS
			if vec.length() > 10.0:
				if abs(vec.x) > abs(vec.y):
					if vec.x > 0 and current_direction != Vector2i.LEFT: next_direction = Vector2i.RIGHT
					elif vec.x < 0 and current_direction != Vector2i.RIGHT: next_direction = Vector2i.LEFT
				else:
					if vec.y > 0 and current_direction != Vector2i.UP: next_direction = Vector2i.DOWN
					elif vec.y < 0 and current_direction != Vector2i.DOWN: next_direction = Vector2i.UP

func update_ai(delta):
	ai_col_timer += delta
	if ai_col_timer >= 3.0: ai_col_timer=0;
	ai_targ_col = Color(randf(), randf(), randf())
	ai_curr_col = ai_curr_col.lerp(ai_targ_col, delta*2.0)
	ai_timer += delta
	if ai_timer >= 0.08:
		ai_timer = 0
		var head = ai_body[0]
		var diff = ai_food - head
		if abs(diff.x) > grid_dimensions.x/2: diff.x = -diff.x
		if abs(diff.y) > grid_dimensions.y/2: diff.y = -diff.y
		var dirs = []
		if diff.x > 0: dirs.append(Vector2i.RIGHT)
		elif diff.x < 0: dirs.append(Vector2i.LEFT)
		if diff.y > 0: dirs.append(Vector2i.DOWN)
		elif diff.y < 0: dirs.append(Vector2i.UP)
		if dirs.is_empty(): dirs = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]
		var chosen = Vector2i.ZERO
		for d in dirs:
			if d == -ai_dir: continue
			if not (wrap_pos(head+d) in ai_body): chosen = d;
			break
		if chosen != Vector2i.ZERO:
			ai_dir = chosen
			var nh = wrap_pos(head+ai_dir)
			ai_body.push_front(nh)
			if nh == ai_food: spawn_food(true)
			else: ai_body.pop_back()
		else: reset_ai_game()

func spawn_food(is_ai):
	var pos;
	var valid = false
	while not valid:
		pos = Vector2i(randi()%grid_dimensions.x, randi()%grid_dimensions.y)
		valid = true
		if is_ai:
			if pos in ai_body: valid=false
		else:
			if pos in snake_body or pos in hazards: valid=false
	if is_ai: ai_food = pos
	else:
		food_position = pos
		var r = randf()
		if r < 0.7: current_food_type = FoodType.NORMAL
		elif r < 0.8: current_food_type = FoodType.SPEED
		elif r < 0.9: current_food_type = FoodType.SHIELD
		else: current_food_type = FoodType.BOMB

func wrap_pos(p):
	if p.x<0: p.x=grid_dimensions.x-1
	elif p.x>=grid_dimensions.x: p.x=0
	if p.y<0: p.y=grid_dimensions.y-1
	elif p.y>=grid_dimensions.y: p.y=0
	return p

func _draw():
	if current_state == GameState.SPLASH: return
	var shake_offset = Vector2(randf_range(-shake_intensity, shake_intensity), randf_range(-shake_intensity, shake_intensity))
	draw_set_transform(shake_offset, 0.0, Vector2.ONE)
	if current_state != GameState.MENU: draw_rect(get_viewport_rect(), BG_COLOR)
	if current_state in [GameState.MENU, GameState.CUSTOMISE, GameState.SETTINGS, GameState.EXIT_CONFIRM]:
		draw_snake_generic(ai_body, ai_curr_col, ai_food, Color.GRAY, FoodType.NORMAL)
		draw_rect(get_viewport_rect(), Color(0,0,0,0.4))
	if current_state == GameState.GAME or current_state == GameState.GAME_OVER:
		for h in hazards:
			var hr = Rect2(Vector2(h) * GRID_SIZE, Vector2(GRID_SIZE, GRID_SIZE))
			# NEON GLOW FOR HAZARDS
			draw_rect(hr.grow(5), Color(0.4, 0, 0.6, 0.2)) 
			draw_rect(hr, Color(0.4, 0, 0.6, 0.5))
			draw_line(hr.position, hr.position + hr.size, Color.WHITE, 1.0)
		draw_snake_generic(snake_body, base_snake_color, food_position, food_color, current_food_type)
		if active_powerups["SHIELD"] > 0:
			draw_circle((Vector2(snake_body[0]) * GRID_SIZE) + Vector2(GRID_SIZE/2, GRID_SIZE/2), GRID_SIZE * 1.2, Color(0,1,1,0.2))
		if enemy_active:
			var ec = Color.RED
			if enemy_flash_timer > 0: ec = Color.WHITE
			for seg in enemy_body: 
				var er = Rect2(Vector2(seg) * GRID_SIZE, Vector2(GRID_SIZE,GRID_SIZE))
				# NEON GLOW FOR ENEMY
				draw_rect(er.grow(6), Color(ec.r, ec.g, ec.b, 0.25)) 
				draw_rect(er, ec)
		for p in projectiles:
			var ctr = (Vector2(p.pos) * GRID_SIZE) + Vector2(GRID_SIZE/2, GRID_SIZE/2)
			# NEON GLOW FOR PROJECTILES
			draw_circle(ctr, (GRID_SIZE/2.2) + 6, Color(1, 0.27, 0, 0.3)) 
			draw_circle(ctr, GRID_SIZE/2.2, Color.ORANGE_RED)
			draw_circle(ctr, GRID_SIZE/4.0, Color.YELLOW)
		if current_state == GameState.GAME:
			draw_ui_bars() 
			draw_circle(fire_button_rect.get_center(), fire_button_rect.size.x/2, Color(1, 0, 0, 0.4))
			draw_circle(fire_button_rect.get_center(), fire_button_rect.size.x/2 - 8, Color(1, 0, 0, 0.2))
		if combo_multiplier > 1:
			var c_pos = (Vector2(snake_body[0]) * GRID_SIZE) + Vector2(0, -10)
			draw_string(ThemeDB.fallback_font, c_pos, "x" + str(combo_multiplier), HORIZONTAL_ALIGNMENT_CENTER, -1, 22, Color.YELLOW)
	if joystick_finger_index != -1 and current_state == GameState.GAME and not is_game_paused:
		draw_circle(joystick_center, JOYSTICK_RADIUS, JOYSTICK_COLOR_BASE)
		draw_circle(joystick_current, JOYSTICK_STICK_RADIUS, JOYSTICK_COLOR_STICK)
	if screen_flash_timer > 0: draw_rect(get_viewport_rect(), screen_flash_color)

func draw_ui_bars():
	var vp_size = get_viewport_rect().size
	var bar_width = 250
	var bar_height = 20
	var bar_pos = Vector2(vp_size.x - bar_width - 20, 30)
	draw_rect(Rect2(bar_pos, Vector2(bar_width, bar_height)), Color(0.2, 0, 0, 0.8))
	draw_rect(Rect2(bar_pos, Vector2(bar_width * (player_hp/100.0), bar_height)), Color.RED)
	draw_rect(Rect2(bar_pos, Vector2(bar_width, bar_height)), Color.WHITE, false, 2.0)
	var fire_pos = bar_pos + Vector2(0, bar_height + 10)
	draw_rect(Rect2(fire_pos, Vector2(bar_width, bar_height - 5)), Color(0, 0.1, 0.3, 0.8))
	draw_rect(Rect2(fire_pos, Vector2(bar_width * (fire_energy/100.0), bar_height - 5)), Color.CYAN)
	draw_rect(Rect2(fire_pos, Vector2(bar_width, bar_height - 5)), Color.WHITE, false, 1.0)
	draw_line(fire_pos + Vector2(bar_width/2, 0), fire_pos + Vector2(bar_width/2, bar_height-5), Color.WHITE, 2.0)

func draw_snake_generic(body, b_col, f_pos, f_col, f_type):
	var fr = Rect2(Vector2(f_pos) * GRID_SIZE, Vector2(GRID_SIZE,GRID_SIZE))
	match f_type:
		FoodType.NORMAL: 
			draw_rect(fr.grow(6), Color(f_col.r, f_col.g, f_col.b, 0.15)) # GLOW
			draw_rect(fr.grow(3), Color(f_col.r, f_col.g, f_col.b, 0.3))  # GLOW
			draw_rect(fr, f_col)
		FoodType.SPEED: 
			draw_rect(fr.grow(6), Color(1, 1, 0, 0.15)) # GLOW
			draw_rect(fr, Color.YELLOW)
			draw_circle(fr.get_center(), GRID_SIZE/4, Color.WHITE)
		FoodType.SHIELD:
			draw_rect(fr.grow(6), Color(0, 1, 1, 0.15)) # GLOW
			draw_rect(fr, Color.CYAN)
			draw_rect(fr.grow(-4), Color.WHITE, false, 2.0)
		FoodType.BOMB:
			draw_circle(fr.get_center(), GRID_SIZE/2.5, Color(1, 0.27, 0, 0.2)) # GLOW
			draw_rect(fr, Color.BLACK)
			draw_circle(fr.get_center(), GRID_SIZE/3, Color.ORANGE_RED)
			
	var bl = float(body.size())
	for i in range(body.size()):
		var t = 0.0;
		if bl > 1: t = float(i)/(bl-1.0)
		var c = b_col.lerp(Color.WHITE, t*0.7)
		if i==0: c = b_col.darkened(0.1)
		
		if body == snake_body:
			if active_powerups["SPEED"] > 0: c = c.lerp(Color.YELLOW, abs(sin(Time.get_ticks_msec()*0.01)))
			if active_powerups["BOMB"] > 0: c = c.lerp(Color.ORANGE, abs(sin(Time.get_ticks_msec()*0.01)))
			
		var rect = Rect2(Vector2(body[i]) * GRID_SIZE, Vector2(GRID_SIZE,GRID_SIZE))
		var shape_to_draw = current_snake_shape
		if body != snake_body: shape_to_draw = SnakeShape.SQUARE
		
		# --- NEON GLOW VARIABLES ---
		var g_col1 = Color(c.r, c.g, c.b, 0.15)
		var g_col2 = Color(c.r, c.g, c.b, 0.3)
		
		match shape_to_draw:
			SnakeShape.SQUARE: 
				draw_rect(rect.grow(6), g_col1) # Outer Glow
				draw_rect(rect.grow(3), g_col2) # Inner Glow
				draw_rect(rect, c)
			SnakeShape.CIRCLE: 
				draw_circle(rect.get_center(), GRID_SIZE/2 + 6, g_col1)
				draw_circle(rect.get_center(), GRID_SIZE/2 + 3, g_col2)
				draw_circle(rect.get_center(), GRID_SIZE/2, c)
			SnakeShape.ROUNDED:
				var sb1 = StyleBoxFlat.new()
				sb1.bg_color = g_col1
				sb1.set_corner_radius_all((GRID_SIZE/3) + 6)
				draw_style_box(sb1, rect.grow(6))
				
				var sb2 = StyleBoxFlat.new()
				sb2.bg_color = g_col2
				sb2.set_corner_radius_all((GRID_SIZE/3) + 3)
				draw_style_box(sb2, rect.grow(3))
				
				var sb = StyleBoxFlat.new()
				sb.bg_color = c
				sb.set_corner_radius_all(GRID_SIZE/3)
				draw_style_box(sb, rect)

# FEATURE: Save Game Logic
func save_game():
	var save_data = {
		"music_enabled": music_enabled,
		"current_snake_shape": current_snake_shape,
		"base_snake_color": base_snake_color.to_html(),
		"food_color": food_color.to_html()
	}
	var file = FileAccess.open(SAVE_FILE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(save_data))

# FEATURE: Load Game Logic
func load_game():
	if not FileAccess.file_exists(SAVE_FILE_PATH): return
	var file = FileAccess.open(SAVE_FILE_PATH, FileAccess.READ)
	if file:
		var text = file.get_as_text()
		var data = JSON.parse_string(text)
		if data:
			if "music_enabled" in data: music_enabled = data["music_enabled"]
			if "current_snake_shape" in data: current_snake_shape = int(data["current_snake_shape"])
			if "base_snake_color" in data: base_snake_color = Color(data["base_snake_color"])
			if "food_color" in data: food_color = Color(data["food_color"])
			
			if not music_enabled:
				if menu_music_player: menu_music_player.stop()
				if music_player: music_player.stop()

# FEATURE: Auto-save on exit/pause
func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		save_game()
