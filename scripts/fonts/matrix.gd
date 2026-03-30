@tool
extends RichTextEffect
class_name RichTextMatrix

# Syntax: [matrix clean=2.0 dirty=1.0 span=50][/matrix]

# Define the tag name.
var bbcode = "matrix"

# Gets TextServer for retrieving font information.
func get_text_server():
	return TextServerManager.get_primary_interface()

func _process_custom_fx(char_fx):
	var clear_time = char_fx.env.get("clean", 2.0)
	var dirty_time = char_fx.env.get("dirty", 1.0)
	var text_span = char_fx.env.get("span", 50)

	var matrix_time = fmod(
		char_fx.elapsed_time + (char_fx.range.x / float(text_span)),
		clear_time + dirty_time
	)

	if matrix_time < clear_time:
		# Clean phase → keep original glyph
		return true

	matrix_time = (matrix_time - clear_time) / dirty_time

	# Random ASCII A–Z
	var random_char = randi_range(65, 90)

	char_fx.glyph_index = get_text_server().font_get_glyph_index(
		char_fx.font,
		1,
		random_char,
		0
	)

	return true
