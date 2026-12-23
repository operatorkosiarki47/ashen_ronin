extends RefCounted
## THE MENU'S FINISHED PICTURES (art/menu_gallery.res): the five depths of the
## backdrop, every foe's likeness and every weapon's thumbnail, painted ahead of
## time by tools/bake_menu.gd so that the menu opens at once. A picture that is
## not in the file is painted on the spot instead (slower, same look).
## After changing a fighter, a weapon or the backdrop: tools/bake_menu.sh

const FILE: String = "res://art/menu_gallery.res"

static var painting: bool = false            # the bake tool: ignore the file, paint everything
static var painted: Dictionary = {}          # what was painted on the spot: name -> SubViewport or Texture2D
static var _pictures: Dictionary = {}
static var _looked: bool = false


static func find(called: String) -> Texture2D:
	if painting:
		return null
	if not _looked:
		_looked = true
		if ResourceLoader.exists(FILE):
			_pictures = load(FILE).get_meta("pictures", {})
	return _pictures.get(called)
