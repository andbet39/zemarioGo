shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Per le luci lontane: ciò che sta davanti le copre.
#include "halo.gdshaderinc"
