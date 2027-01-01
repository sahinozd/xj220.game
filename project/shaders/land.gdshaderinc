// the land as pictures: heights on a 5 m grid, a fine map along the road, and the shade of the trees
uniform sampler2D hmap : filter_linear, repeat_disable;
uniform sampler2D nrmap : filter_linear, repeat_disable;
uniform sampler2D near_map : filter_linear, repeat_disable;
uniform sampler2D shade_map : filter_linear_mipmap, repeat_disable;
uniform vec4 lbox; // x, z of the first grid point, size in metres, points per side
uniform vec3 nbox; // x, z, size
float land_y(vec2 p){ return textureLod(hmap,((p-lbox.xy)/lbox.z*(lbox.w-1.0)+0.5)/lbox.w,0.0).r; }
vec3 land_n(vec2 p){ vec2 n=texture(nrmap,((p-lbox.xy)/lbox.z*(lbox.w-1.0)+0.5)/lbox.w).xy*2.0-1.0; return normalize(vec3(n.x,sqrt(max(0.05,1.0-dot(n,n))),-n.y)); }
vec2 beside(vec2 p){ vec2 u=(p-nbox.xy)/nbox.z; if(u.x<0.0||u.y<0.0||u.x>1.0||u.y>1.0) return vec2(0.0,60.0); return textureLod(near_map,u,0.0).rg; }
vec2 shade_at(vec2 p){ return texture(shade_map,(p-lbox.xy)/lbox.z).rg; }
vec2 shade_lod(vec2 p){ return textureLod(shade_map,(p-lbox.xy)/lbox.z,0.0).rg; }
