extends TileMapLayer

var source_id: int

func _ready() -> void:
	var used_cells := get_used_cells()
	source_id = tile_set.get_source_id(0) 
	var source := tile_set.get_source(source_id) as TileSetAtlasSource
	
	var decoration_array : Array = []
	
	for tile_id in source.get_tiles_count():
		var atlas_coords = source.get_tile_id(tile_id)
		var tile_data : TileData = source.get_tile_data(atlas_coords, 0)
		var tile_type = tile_data.get_custom_data("type")
		
		if tile_type == "decoration":
			decoration_array.append(atlas_coords)
	
	for cell in used_cells:
		var cell_data : TileData = get_cell_tile_data(cell)
		var cell_type : String = cell_data.get_custom_data("type")
		
		if cell_type == "upward":
			_randomize_decoration(Vector2i(cell.x, cell.y - 1), decoration_array)

func _randomize_decoration(cell : Vector2i, decor_array : Array) -> void:
	if decor_array.is_empty():
		return
	var prob = randf_range(0.0, 1.0)
	if prob > 0.7:
		return
	
	set_cell(cell, source_id, decor_array.pick_random())
