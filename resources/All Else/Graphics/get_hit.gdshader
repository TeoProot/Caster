shader_type canvas_item;
// Bayit Smart Studio - Pixel FX Lite - Hit Flash
// Flashes a sprite to a solid colour (white by default) while keeping its silhouette.
// Animate `flash_amount` from 1.0 down to 0.0 when a character takes damage.

uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float brighten : hint_range(0.0, 1.0) = 0.0; // adds extra light on top of the flash

varying vec4 v_mod;
void vertex() { v_mod = COLOR; }

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 rgb = mix(tex.rgb, flash_color.rgb, flash_amount);
	rgb += vec3(brighten * 0.5) * tex.a;
	COLOR = vec4(rgb, tex.a) * v_mod;
}
