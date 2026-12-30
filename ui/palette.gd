class_name Palette
## The colours of the menus. They change with whoever holds the planet you are on.

static var panel := Color("232422")
static var dark := Color("121312")
static var button := Color("3f413c")
static var frame := Color("57584f")
static var accent := Color("e3b02c")

static var _roles := {}              ## Which text colours of the theme follow which of ours.


static func of(role: String) -> Color:
	match role:
		"panel": return panel
		"dark": return dark
		"button": return button
		"hover": return button.lerp(Color.WHITE, 0.12)
		"frame": return frame
		"accent": return accent
		"bright": return accent.lerp(Color.WHITE, 0.15)
		"deep": return accent.lerp(Color.BLACK, 0.15)
		"red": return Color("b3261a")
		"red hover": return Color("cc3325")
		"red dark": return Color("6b130b")
		"cream": return Color("e9e3d2")
		"tan": return Color("8d7f5a")
		"screen": return Color("36403a")
		"black": return Color.BLACK
	return Color.TRANSPARENT


static func dress(theme: Theme, planet_id: int) -> void:
	if _roles.is_empty():  # The theme is saved in the colours of the first planet.
		for type in theme.get_color_type_list():
			for key in theme.get_color_list(type):
				var c := theme.get_color(key, type)
				if c.to_html(false) == accent.to_html(false):
					_roles[[type, key]] = "accent"
				elif c.to_html(false) == dark.to_html(false):
					_roles[[type, key]] = "dark"
	var f: Dictionary = Data.FACTIONS[planet_id]
	accent = Color(f.accent)
	panel = Color(f.ui[0])
	dark = Color(f.ui[1])
	button = Color(f.ui[2])
	frame = Color(f.ui[3])
	for at: Array in _roles:
		theme.set_color(at[1], at[0], Color(of(_roles[at]), theme.get_color(at[1], at[0]).a))
