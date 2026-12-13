// THE MAN PIG's skin (scripts/manpig_model.gd; assets/enemies/manpig/manpig_albedo.png, built by
// tools/manpig/build_manpig.py). PS2-style: one filtered 1024 albedo, no normal map, a matte skin with a
// little wet sheen where the texture's alpha says so (fresh blood and the mouth wet, dried blood and filth
// damp, the hair greasy, the skin a faint sweat). `flash` is the hit flash (rgb, amount): the model
// sets it on its own copy of the material (one Man Pig at a time: no instance uniforms).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float rough_dry = 0.9;
uniform float rough_wet = 0.34;
uniform float spec_dry = 0.18;
uniform float spec_wet = 0.6;
uniform float contrast = 1.08;
uniform vec4 flash = vec4(0.0);

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	vec3 c = clamp((t.rgb - 0.5) * contrast + 0.5, 0.0, 1.0) * tint.rgb;
	float w = clamp(t.a, 0.0, 1.0);
	ALBEDO = mix(c, flash.rgb, clamp(flash.a, 0.0, 1.0));
	ROUGHNESS = mix(rough_dry, rough_wet, w);
	SPECULAR = mix(spec_dry, spec_wet, w);
	EMISSION = flash.rgb * max(flash.a - 0.5, 0.0);
}
