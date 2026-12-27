shader_type canvas_item;
// Six ways to hide the photo. clarity 0 = only vague colours, 1 = the untouched photo.

uniform sampler2D photo : source_color, filter_linear_mipmap, repeat_disable;
uniform float clarity = 0.0;
uniform float brightness = 1.0;
// 1 = a photo negative, for "Całą noc nie spałam".
uniform float invert = 0.0;
// 0 blur, 1 pixels, 2 mosaic, 3 dithered palette, 4 old noisy photo, 5 iris
uniform int effect = 0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Points of the blur, spread evenly over a circle. The blurred mipmap does most of the work, so eight look the same as
// 32 and cost a quarter. This shader is the largest cost of a frame: measure any change with tests/profile.gd.
const vec2 POINTS[8] = {
	vec2(0.2921, 0.0380),
	vec2(-0.2771, 0.3305),
	vec2(0.0910, -0.5189),
	vec2(0.4446, 0.5629),
	vec2(-0.6964, -0.0926),
	vec2(0.7417, -0.4071),
	vec2(-0.1918, 0.9085),
	vec2(-0.4041, -0.8213)
};

vec3 blurred(vec2 uv, vec2 size, float lod) {
	if (lod < 0.05) {
		return textureLod(photo, uv, 0.0).rgb;
	}
	vec2 radius = exp2(lod) * 1.6 / size;
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		sum += textureLod(photo, uv + POINTS[i] * radius, lod).rgb;
	}
	return sum / 8.0;
}

vec3 blocks(vec2 uv, vec2 size, float block) {
	vec2 center = (floor(uv * size / block) + 0.5) * block / size;
	return textureLod(photo, min(center, vec2(1.0)), max(log2(block) - 0.5, 0.0)).rgb;
}

float bayer(vec2 cell) {
	ivec2 p = ivec2(mod(cell, 4.0));
	int table[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	return (float(table[p.y * 4 + p.x]) + 0.5) / 16.0 - 0.5;
}

void fragment() {
	vec2 size = vec2(textureSize(photo, 0));
	// The same strength on every screen size.
	float unit = size.y / 1080.0;
	float amount = 1.0 - clamp(clarity, 0.0, 1.0);
	vec3 color;
	if (amount < 0.002) {
		color = textureLod(photo, UV, 0.0).rgb;
	} else if (effect == 1) {
		color = blocks(UV, size, max(exp2(amount * 7.2) * unit, 1.0));
	} else if (effect == 2) {
		// Every tile clears at its own moment.
		vec2 tiles = vec2(24.0, 13.5);
		vec2 tile = floor(UV * tiles);
		float own = clamp(clarity * 1.6 - hash(tile) * 0.6, 0.0, 1.0);
		color = blurred(UV, size, (1.0 - own) * 6.8);
		vec3 flat_color = textureLod(photo, (tile + 0.5) / tiles, 6.0).rgb;
		color = mix(flat_color, color, smoothstep(0.1, 0.7, own));
		vec2 inside = fract(UV * tiles);
		float edge = min(min(inside.x, 1.0 - inside.x) * 1.0, min(inside.y, 1.0 - inside.y));
		float light = inside.x + inside.y < 1.0 ? 0.18 : -0.22;
		color += light * (1.0 - smoothstep(0.0, 0.07, edge)) * (1.0 - own);
	} else if (effect == 3) {
		// A soft picture drawn with few colours and visible 16-bit dithering.
		float block = max(floor(mix(6.0, 2.0, clarity) * unit + 0.5), 1.0);
		color = blurred((floor(UV * size / block) + 0.5) * block / size, size, amount * 6.8);
		float levels = mix(7.0, 24.0, clarity * clarity);
		float gray = dot(color, vec3(0.3, 0.59, 0.11));
		vec3 cool = mix(vec3(0.08, 0.1, 0.3), vec3(1.0, 0.92, 0.7), gray);
		color = mix(cool, color, smoothstep(0.1, 0.8, clarity));
		vec3 stepped = floor(color * levels + 0.5 + bayer(floor(UV * size / block)) * 0.95) / levels;
		color = mix(stepped, color, smoothstep(0.85, 1.0, clarity));
	} else if (effect == 4) {
		color = blurred(UV, size, amount * 6.0);
		vec3 sepia = dot(color, vec3(0.3, 0.59, 0.11)) * vec3(1.12, 0.9, 0.66);
		color = mix(sepia, color, smoothstep(0.35, 1.0, clarity));
		float grain = hash(floor(UV * size / (5.0 * unit)));
		color = mix(color, vec3(grain) * vec3(0.8, 0.68, 0.5), amount * 0.55);
	} else if (effect == 5) {
		vec2 from_middle = (UV - 0.5) * vec2(size.x / size.y, 1.0);
		float corner = length(vec2(size.x / size.y, 1.0) * 0.5);
		float radius = clarity * corner * 1.1;
		float distance_out = length(from_middle) - radius;
		vec3 inside = blurred(UV, size, amount * 6.2);
		vec3 outside = textureLod(photo, UV, 7.0).rgb * 0.45;
		color = mix(inside, outside, smoothstep(-0.02, 0.02, distance_out));
		color += vec3(0.5, 0.42, 0.2) * (1.0 - smoothstep(0.0, 0.012, abs(distance_out)));
	} else {
		color = blurred(UV, size, amount * 6.8);
	}
	color = clamp(color, 0.0, 1.0) * brightness;
	COLOR = vec4(mix(color, 1.0 - color, invert), 1.0);
}
