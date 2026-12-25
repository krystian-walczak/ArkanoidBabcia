shader_type canvas_item;
// Blurs the photo by its clarity (0 = vague colours, 1 = the untouched photo).

uniform sampler2D photo : source_color, filter_linear_mipmap, repeat_disable;
uniform float clarity = 0.0;
uniform float brightness = 1.0;

void fragment() {
	float amount = 1.0 - clamp(clarity, 0.0, 1.0);
	vec3 color;
	if (amount < 0.002) {
		color = textureLod(photo, UV, 0.0).rgb;
	} else {
		float lod = amount * 6.8;
		vec2 radius = exp2(lod) * 1.6 / vec2(textureSize(photo, 0));
		vec3 sum = vec3(0.0);
		for (int i = 0; i < 32; i++) {
			float f = (float(i) + 0.5) / 32.0;
			float a = float(i) * 2.39996;
			sum += textureLod(photo, UV + vec2(cos(a), sin(a)) * sqrt(f) * radius, lod).rgb;
		}
		color = sum / 32.0;
	}
	COLOR = vec4(color * brightness, 1.0);
}
