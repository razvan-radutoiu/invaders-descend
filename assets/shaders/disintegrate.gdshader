shader_type canvas_item;

uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D noise_texture;
uniform float edge_thickness : hint_range(0.0, 0.2) = 0.05;
uniform vec4 edge_color : source_color = vec4(1.0, 0.5, 0.0, 1.0);

void fragment() {
    vec4 tex_color = texture(TEXTURE, UV);
    float noise = texture(noise_texture, UV).r;

    // Create dissolve effect
    float dissolve_edge = dissolve_amount + edge_thickness;

    if (noise < dissolve_amount) {
        discard;
    } else if (noise < dissolve_edge) {
        // Edge glow
        COLOR = edge_color * tex_color.a;
    } else {
        COLOR = tex_color;
    }
}