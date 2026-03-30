shader_type canvas_item;

uniform vec4 outline_color : source_color = vec4(1.0, 0.0, 0.0, 1.0);
uniform float outline_size = 5;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	
	if (tex.a == 0.0) {
		float alpha = 0.0;
		vec2 pixel = TEXTURE_PIXEL_SIZE * outline_size;

		alpha += texture(TEXTURE, UV + vec2(pixel.x, 0.0)).a;
		alpha += texture(TEXTURE, UV - vec2(pixel.x, 0.0)).a;
		alpha += texture(TEXTURE, UV + vec2(0.0, pixel.y)).a;
		alpha += texture(TEXTURE, UV - vec2(0.0, pixel.y)).a;

		if (alpha > 0.0) {
			COLOR = outline_color;
		} else {
			discard;
		}
	} else {
		COLOR = tex;
	}
}
