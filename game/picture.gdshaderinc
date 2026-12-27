// The 640x360 game picture on the screen, for the moments when copying its pixels one to one is not enough:
// a scale that is not a whole number, a tilted screen, or swapped colours.

// Screen pixels for one game pixel. 0 = take the nearest pixel, for whole scales.
uniform vec2 sharp = vec2(0.0);
// 1 = a photo negative.
uniform float invert = 0.0;

// Pixels keep their full size and only their edges are blended, over one screen pixel. The nearest pixel alone would
// make some columns wider than others.
vec2 place_in_picture(vec2 uv, vec2 pixel_size) {
	if (sharp.x > 0.0) {
		vec2 at = uv / pixel_size;
		vec2 edge = floor(at + 0.5);
		return (edge + clamp((at - edge) * sharp, -0.5, 0.5)) * pixel_size;
	}
	return (floor(uv / pixel_size) + 0.5) * pixel_size;
}

// The colours are already multiplied by alpha.
vec4 swap_colors(vec4 color) {
	color.rgb = mix(color.rgb, color.a - color.rgb, invert);
	return color;
}
