extends Node2D

@onready var tilemap : TileMapLayer = $TileMapLayer
@onready var camera : Camera2D = $Camera2D
@onready var ui_size : Vector2i = $CanvasLayer/VBoxContainer.size


@export var map_size : int = 20
@export var mine_density : float = 0.1

var debug_render_size : int = 20
var neighbors : Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
	Vector2i(-1, 0),                   Vector2i(1, 0),
	Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)
	]

var map : Dictionary[Vector2i, int]
var exposed_flag_map : Dictionary[Vector2i, bool]

const FLAG : int = -4
const UNREVEALED : int = -3
const BORDER : int = -2
const MINE : int = -1

var mine_amount : int = 0

var kill_cell : Vector2i = Vector2i(-1, -1)
var dead : bool = true
var initialized : bool = false
var stopwatch : float = 0.0

func _ready():
	$CanvasLayer/VBoxContainer/MapSizeLineEdit.text = str(map_size)
	$CanvasLayer/VBoxContainer/MapSizeHSlider.value = map_size
	$CanvasLayer/VBoxContainer/MineDensityLineEdit.text = str(mine_density)
	$CanvasLayer/VBoxContainer/MineDensityHSlider.value = mine_density
	clear_map()
	#initialize_map(map_size, mine_density)
	#print(mine_amount)
	#print(tilemap.get_used_cells_by_id(0, int_to_tileset_pos(MINE)).size())
	
func _physics_process(delta):
	if !dead:
		stopwatch += delta
		
		$CanvasLayer/VBoxContainer/StopwatchLabel.text = str(snapped(stopwatch, 0.01)) + " seconds"
	
func clear_map():
	map.clear()
	exposed_flag_map.clear()
	tilemap.clear()
	
	for x in range(map_size + 1):
		for y in range(map_size + 1):
			tilemap.set_cell(Vector2i(x, y), 0, int_to_tileset_pos(UNREVEALED))
			
	scale_window(map_size)
	
func initialize_map(size : int, _mine_density : float, start_pos : Vector2i):
	var _mine_amount = size * size * _mine_density
	
	map.clear()
	exposed_flag_map.clear()
	tilemap.clear()
	
	# set border
	#for x in size + 2:
		#map.set(Vector2i(x - 1, -1), BORDER)
		#map.set(Vector2i(x - 1, size + 1), BORDER)
		#
	#for y in size + 2:
		#map.set(Vector2i(-1, y - 1), BORDER)
		#map.set(Vector2i(size + 1, y - 1), BORDER)
		#
	#map.set(Vector2i(size + 1, size + 1), BORDER)
		
	# set mines
	mine_amount = _mine_amount
	while _mine_amount > 1:
		var pos : Vector2i = Vector2i(randi_range(0, size), randi_range(0, size))
		if pos != start_pos and map.get(pos, UNREVEALED) == UNREVEALED:
			map.set(pos, MINE)
			_mine_amount -= 1
			
	# set numbers
	for x in size + 1:
		for y in size + 1:
			var pos : Vector2i = Vector2i(x, y)
			if map.get(pos, -3) == -3:
				#if get_mines_around(pos) != 0:
				map.set(pos, get_mines_around(pos))
				
	#queue_redraw()
	update_tiles()
	scale_window(size)
	update_remaining_mine_count_in_window_name()

func get_mines_around(pos) -> int:
	var amount : int = 0
	for i in neighbors.size():
		if map.get(pos + neighbors[i], -3) == MINE:
			amount += 1
			
	return amount
	
func update_tiles():
	for key in map.keys():
		tilemap.set_cell(key, 0, int_to_tileset_pos(-3))
	#update_tiles_debug()
	
func update_tiles_debug():
	for key in map.keys():
		#tilemap.set_cell(key, 0, Vector2i(0, 0) if map.get(key) == -1 else int_to_tileset_pos(map[key]))
		if tilemap.get_cell_atlas_coords(key) != int_to_tileset_pos(FLAG):
			tilemap.set_cell(key, 0, int_to_tileset_pos(map[key]))
			
	tilemap.set_cell(kill_cell, 0, Vector2i(1, 0))
	kill_cell = Vector2i(-1, -1)
		
func int_to_tileset_pos(value : int) -> Vector2i:
	var pos : Vector2i = Vector2i.ZERO
	match value:
		-4: pos = Vector2i(2, 0) # FLAG
		-3: pos = Vector2i(3, 0) # UNREVEALDED
		-2: pos = Vector2i(5, 0) # BORDER
		-1: pos = Vector2i(0, 0) # MINE
		0: pos = Vector2i(4, 0) # REVEALED 0
		_: pos = Vector2i(value - 1, 1) # REVEALED NUMBERS
		
	return pos
	
func scale_window(size : int):
	get_window().size = Vector2i(size + 1, size + 1) * tilemap.tile_set.tile_size * tilemap.scale.x

	get_window().min_size = Vector2i(size + 1, size + 1) * tilemap.tile_set.tile_size * tilemap.scale.x
	get_window().max_size = Vector2i(size + 1, size + 1) * tilemap.tile_set.tile_size * tilemap.scale.x
	#get_window().unresizable = true # weird
	
	#get_window().move_to_center()

func scale_window_to_ui():
	
	if ui_size.x > get_window().size.x:
		get_window().size.x = ui_size.x

		get_window().min_size.x = ui_size.x
		get_window().max_size.x = ui_size.x
		
	if ui_size.y > get_window().size.y:
		get_window().size.y = ui_size.y

		get_window().min_size.y = ui_size.y
		get_window().max_size.y = ui_size.y
		
	
	#get_window().move_to_center()
	

func update_remaining_mine_count_in_window_name():
	get_window().title = "Flags: " + str(mine_amount - tilemap.get_used_cells_by_id(0, int_to_tileset_pos(FLAG)).size())

func attempt_reveal(pos : Vector2i):
	#print(pos)
	if map.get(pos) == null or tilemap.get_cell_atlas_coords(pos) == int_to_tileset_pos(FLAG):
		return
	
	if map.get(pos) == MINE:
		tilemap.set_cell(pos, 0, int_to_tileset_pos(MINE))
		kill_cell = pos
		game_over()
		return
		
	elif exposed_flag_map.get(pos) != true:
		tilemap.set_cell(pos, 0, int_to_tileset_pos(map.get(pos)))
		exposed_flag_map[pos] = true
		
		if map.get(pos) == 0:
			for neighbor in neighbors:
				attempt_reveal(pos + neighbor)
				
	check_win()

func place_flag(pos : Vector2i):
	if tilemap.get_cell_atlas_coords(pos) == int_to_tileset_pos(FLAG):
		tilemap.set_cell(pos, 0, int_to_tileset_pos(UNREVEALED))
	elif exposed_flag_map.get(pos) != true:
		tilemap.set_cell(pos, 0, int_to_tileset_pos(FLAG))
		
	update_remaining_mine_count_in_window_name()
	check_win()

func check_win():
	if tilemap.get_used_cells_by_id(0, int_to_tileset_pos(UNREVEALED)).size() == 0:
		if tilemap.get_used_cells_by_id(0, int_to_tileset_pos(FLAG)).size() >= 0:
			game_over(true)

func game_over(won : bool = false):
	dead = true
	scale_window_to_ui()
	$CanvasLayer.visible = true
	$CanvasLayer/VBoxContainer/WinLoseLabel.text = "You Win" if won else "You Lose"
	stopwatch = 0.0
	update_tiles_debug()

func _input(event):
	if dead:
		if event is InputEventKey:
			if event.pressed:
				if event.key_label == KEY_R:
					_on_restart_button_pressed()
				elif event.key_label == KEY_V:
					$CanvasLayer.visible = !$CanvasLayer.visible
				#elif event.key_label == KEY_L:
				#update_tiles_debug()
	elif event is InputEventMouseButton:
		if event.pressed:
			if !initialized:
				initialize_map(map_size, mine_density, tilemap.local_to_map(event.position))
				initialized = true
			
			if event.button_index == MouseButton.MOUSE_BUTTON_LEFT:
				attempt_reveal(tilemap.local_to_map(event.position))
			elif event.button_index == MouseButton.MOUSE_BUTTON_RIGHT:
				place_flag(tilemap.local_to_map(event.position))
			#initialize_map(map_size)
		

#func _draw(): # debug
	#for key in map.keys():
		#if map.get(key, -3) == BORDER:
			#draw_rect(Rect2(Vector2(key) * debug_render_size, Vector2.ONE * debug_render_size), Color.BLACK)
		#elif map.get(key, -3) == MINE:
			#draw_rect(Rect2(Vector2(key) * debug_render_size, Vector2.ONE * debug_render_size), Color.RED)
			#
		#draw_string(ThemeDB.fallback_font, key * debug_render_size + Vector2i(0, 15), str(map.get(key, '')))


func _on_restart_button_pressed():
	dead = false
	initialized = false
	$CanvasLayer.visible = false
	var _map_size : int = $CanvasLayer/VBoxContainer/MapSizeLineEdit.text.to_int()
	map_size = clamp(_map_size, 8, 60)
		
	var _mine_density : float = $CanvasLayer/VBoxContainer/MineDensityLineEdit.text.to_float()
	mine_density = clamp(_mine_density, 0.1, 0.9)
	clear_map()
	#initialize_map(_map_size, _mine_density)


func _on_map_size_h_slider_value_changed(value):
	$CanvasLayer/VBoxContainer/MapSizeLineEdit.text = str(str(value).to_int())


func _on_mine_density_h_slider_value_changed(value):
	$CanvasLayer/VBoxContainer/MineDensityLineEdit.text = str(value)
