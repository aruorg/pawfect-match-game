extends Node
## Texture loading that tolerates missing art.
##
## Every texture the game draws should come through Art.tex(). A file that has
## not been delivered yet is drawn as a translucent magenta square of the right
## size, so a missing asset is loud on screen but never stops the game.
##
## Placeholders are cached per size, so calling this every frame is cheap.

const MISSING_COLOR := Color(1.0, 0.0, 1.0, 0.35)
const DEFAULT_SIZE := Vector2i(256, 256)

var _placeholders: Dictionary = {}


## Returns the texture at [param path], or a placeholder if it is not there yet.
func tex(path: String, size := DEFAULT_SIZE) -> Texture2D:
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture2D:
			return res
		push_warning("Art.tex: %s is not a Texture2D, showing a placeholder." % path)
	return placeholder(size)


## A translucent magenta square. Public so a scene can show one deliberately.
func placeholder(size := DEFAULT_SIZE) -> Texture2D:
	var key := Vector2i(maxi(size.x, 1), maxi(size.y, 1))
	if _placeholders.has(key):
		return _placeholders[key]
	var img := Image.create(key.x, key.y, false, Image.FORMAT_RGBA8)
	img.fill(MISSING_COLOR)
	var texture := ImageTexture.create_from_image(img)
	_placeholders[key] = texture
	return texture
