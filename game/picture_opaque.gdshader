shader_type canvas_item;
// The game picture with the photo already in it, for simple graphics.
render_mode unshaded, blend_disabled;

#include "res://game/picture.gdshaderinc"

void fragment() {
	COLOR = swap_colors(texture(TEXTURE, place_in_picture(UV, TEXTURE_PIXEL_SIZE)));
}
