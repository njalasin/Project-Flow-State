shader_type spatial;
render_mode unshaded, cull_back;

uniform vec4 base_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 rim_color : source_color = vec4(0.2, 0.85, 1.0, 1.0);
uniform float fresnel_power : hint_range(0.5, 10.0) = 3.0;
uniform float rim_intensity : hint_range(0.0, 10.0) = 1.0;

void fragment()
{
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - ndotv, fresnel_power);
	ALBEDO = base_color.rgb + rim_color.rgb * rim * rim_intensity;
}
