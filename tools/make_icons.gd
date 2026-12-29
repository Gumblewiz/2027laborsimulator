extends SceneTree
## Makes the bench pictures for the menus in art/machines/, from the same drawing code the floor uses.
## Run it from the project folder with: godot -s tools/make_icons.gd   (then open the project once, to import them)

class Bench extends Node2D:
	var m: Machine

	func _draw() -> void:
		var box := Rect2(Machine.bounds(m.type, m.x, m.y, m.dir))
		var middle := Vector2(m.x, m.y) + Vector2(0.5, 0.5)
		if m.is_path():
			var sides := 15 if m.type == Data.CROSSING else 0
			for p in m.outputs:
				sides |= 1 << p.dir
			sides |= 1 << (m.dir + 2) % 4
			draw_texture_rect_region(Art.file("paths/tiles.png"), box, Rect2(sides * 96, 0, 96, 96))
			if m.type == Data.CROSSING:
				draw_texture_rect(Art.file("paths/bridge.png"), box, false)
			else:
				for p in m.outputs:
					draw_set_transform(middle + Vector2(Data.DX[p.dir], Data.DY[p.dir]) * (0.0 if m.outputs.size() == 1 else 0.22), p.dir * PI / 2)
					var size := 0.62 if m.outputs.size() == 1 else 0.36
					draw_texture_rect(Art.file("paths/arrow.png"), Rect2(-size / 2, -size / 2, size, size), false)
				draw_set_transform(Vector2.ZERO)
		else:
			draw_texture_rect(BenchArt.floor_boards(m.type, m.dir), box, false)
		var job: String = {Data.CUTTER: "CuCuCuCu", Data.ROTATOR: "CuCu----", Data.FUSER: "CuCuSuSu", Data.PAINTER: "CrCrCrCr",
			Data.EVOLVER: "FuFuFuFu", Data.STACKER: "CuCuCuCu:SbSbSbSb", Data.MIXER: "*p"}.get(m.type, "")
		BenchArt.draw(self, m, 0.35, job != "", job, 0.3)


func _init() -> void:
	_make.call_deferred()


func _make() -> void:
	var view := SubViewport.new()
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	for type in Data.MACHINES.size():
		for dir in 4:
			var b := Bench.new()
			b.m = Machine.new(type, 0, 0, dir)
			var box := Rect2(Machine.bounds(type, 0, 0, dir)).grow_side(SIDE_TOP, Art.HEADROOM)
			view.size = Vector2i((box.size * 96).round())
			b.scale = Vector2.ONE * 96
			b.position = -box.position * 96
			b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			view.add_child(b)
			await process_frame
			await RenderingServer.frame_post_draw
			view.get_texture().get_image().save_png("res://art/machines/%s_%d.png" % [Data.MACHINES[type].id, dir])
			b.free()
	quit()
