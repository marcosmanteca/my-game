shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

varying vec3 tinte;
varying vec3 local;
uniform float intensidad = 1.0;
uniform float desgaste = 1.0;
uniform bool calle = false;

float ruido(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*.1031);
	v += dot(v,v.yzx + 33.33);
	return fract((v.x+v.y)*v.z);
}
void vertex() {
	local = VERTEX;
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	vec3 luz = normalize(vec3(-0.49, 0.79, -0.51));
	float lambert = max(0.0, dot(n,luz));
	float borde = max(0.0, dot(n, vec3(0.78,0.10,0.54)));
	vec3 tono = pow(max(COLOR.rgb, vec3(0.001)),vec3(0.48));
	vec3 frio=vec3(.42,.51,.58);
	vec3 calido=vec3(.63,.57,.49);
	tinte = tono * (frio + calido*lambert) + borde*vec3(.09,.119,.135);
	tinte *= intensidad;
	if(calle) {
		tinte *= mix(.64,.94,clamp(local.y*.73,0.,1.));
		tinte = mix(tinte,vec3(.115,.16,.18),.074);
	} else {
		tinte += vec3(.022,.021,.015);
	}
}
void fragment() {
	vec2 uv = local.xz+local.y*.49;
	float marcas = ruido(floor(uv*37.));
	float fino = ruido(floor(uv*vec2(11.,20.)));
	float gotas = ruido(floor(uv*vec2(36.,5.)));
	float mugre = (.10*(marcas-.5)+.055*(fino-.5)) * desgaste;
	if (calle) {
		mugre -= (.18 * smoothstep(.91,1.,marcas) * fino + .08 * smoothstep(.92,1.,gotas)) * desgaste;
	}
	ALBEDO = clamp(tinte*(1.+mugre)+vec3(mugre*.22),vec3(.018),vec3(1.));
}
