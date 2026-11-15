shader_type spatial;
// The car window of r120, drawn the way TexRender.cpp does it.
//
// The game does not mirror anything: TexRenderInit() makes an EFB copy, the models registered with
// TexRenderModAddOt (r120.cpp: pl0010, the driver) are drawn into it, CopyTexRenderMgr() stores the
// finished frame, and MirrorDraw2() reprojects that picture onto the glass with a camera-space
// texture matrix (C_MTXLightPerspective, GX texgen 0x1E on POSITION). Projecting a vertex with the
// camera is the same as its screen position, so the picture lands on the glass at exactly the
// coordinates it already occupies on screen -- which is what SCREEN_UV samples here.
//
// `mirror` is the per-cut switch: r120.cpp calls EvtTexRenderCamTrans only in cuts 0, 2 and 6, and
// outside them the glass keeps its imported material, so the animation drives this from 0 to 1.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
// MirrorDraw2's invisibleFactor, 0.4 for this glass
uniform float blend_amount = 0.4;
// 0 = not a mirror here, 1 = the game's blend
uniform float mirror = 1.0;

void fragment() {
	vec3 shot = texture(screen_tex, SCREEN_UV).rgb;
	ALBEDO = shot;
	ALPHA = clamp(blend_amount * mirror, 0.0, 1.0);
}
