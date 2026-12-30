extends PanelContainer
## The build tools along the bottom.

const BUTTON := preload("res://ui/tool_button.tscn")

@onready var world: World = World.current


func _ready() -> void:
	Game.licences_changed.connect(rebuild)
	Game.colony_loaded.connect(rebuild)
	world.tool_changed.connect(show_tool)
	%Remove.tool = World.REMOVE
	for b: ToolButton in %Actions.get_children():
		b.icon_texture = Art.tool_icon(String(b.name).to_lower())
	%Move.pressed.connect(func() -> void: world.set_tool(World.NONE))
	%Remove.pressed.connect(func() -> void: world.toggle_tool(World.REMOVE))
	%Turn.toggle_mode = false
	%Undo.toggle_mode = false
	%Turn.pressed.connect(world.turn)
	%Undo.pressed.connect(Game.builder.undo)
	get_viewport().size_changed.connect(arrange)
	rebuild()


func rebuild() -> void:
	Ui.clear(%Machines)
	var i := 0
	for type: int in Data.TOOLBAR:
		if not Game.can_build(type):
			continue
		var b: ToolButton = BUTTON.instantiate()
		b.tool = type
		b.title = Data.MACHINES[type].name
		b.icon_texture = Art.machine_icon(type)
		b.tooltip_text = "%s (%s)" % [b.title, str((i + 1) % 10) if i < 10 else Data.TOOL_KEYS[type]]
		b.pressed.connect(func() -> void: world.toggle_tool(type))
		%Machines.add_child(b)
		i += 1
	show_tool()
	refresh()
	arrange()


func show_tool() -> void:
	%Move.set_on(world.tool == World.NONE)
	%Remove.set_on(world.tool == World.REMOVE)
	for b: ToolButton in %Machines.get_children():
		b.set_on(b.tool == world.tool)
		if b.tool == world.tool:
			b.icon_texture = Art.machine_icon(b.tool, Game.builder.rotation)
			_reveal.call_deferred(b)


func refresh() -> void:
	for b: ToolButton in %Machines.get_children():
		var price := Game.builder.price(b.tool)
		b.note = Data.short_number(price) if price else "free"
		b.affordable = price <= Game.credits
		b.refresh()


## The machines scroll if they do not fit. On narrower windows the actions go
## underneath, or shrink to pictures on a phone.
func arrange() -> void:
	const GAP := 5.0
	const FRAME := 52.0              ## Margins, borders and the divider.
	const MACHINE := 84.0
	const ACTION := 76.0
	var view := get_viewport_rect().size
	var count: int = %Machines.get_child_count()
	var small := view.x <= 620 or view.y <= 500
	var stacked := not small and view.x <= 1100
	%Box.vertical = stacked
	%Divider.visible = not stacked
	for b: ToolButton in %Machines.get_children():
		b.set_shape(ToolButton.TALL, MACHINE)
	for b: ToolButton in %Actions.get_children():
		if small:
			b.set_shape(ToolButton.BARE, 42)
		elif stacked:
			b.set_shape(ToolButton.WIDE, minf(150, (view.x - FRAME) / 4 - GAP))
		else:
			b.set_shape(ToolButton.TALL, ACTION)
	var room := view.x - FRAME
	if not stacked:
		room -= 4 * ((44.0 if small else ACTION) + GAP)
	%Scroll.custom_minimum_size = Vector2(minf(count * (MACHINE + GAP) - GAP, room), 88)


func _reveal(b: Variant) -> void:
	if is_instance_valid(b) and %Scroll.is_ancestor_of(b):
		%Scroll.ensure_control_visible(b)
