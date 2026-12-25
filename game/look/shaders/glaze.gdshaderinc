// Glazed pottery, shared by things, sea and sky.
vec3 lin(vec3 c){ return c*(c*(c*0.305306011+0.682171111)+0.012522878); }  // Screen colour to light, near enough and cheap.
// Minimal AgX by Benjamin Wrensch (Missing Deadlines), MIT, changed here. Its notice is in licences/shaders.txt.
vec3 tone(vec3 c){
	const mat3 A=mat3(vec3(0.842479,0.0423282,0.0423757),vec3(0.0784336,0.8784686,0.0784336),vec3(0.0792237,0.0791661,0.879143));
	const mat3 B=mat3(vec3(1.196879,-0.0528969,-0.0529716),vec3(-0.0980209,1.1519031,-0.0980435),vec3(-0.0990297,-0.0989612,1.1510737));
	c=clamp((log2(max(A*c,vec3(1e-6)))+12.47393)/16.5,0.0,1.0); vec3 x=c*c,y=x*x;
	c=15.5*y*x-40.14*y*c+31.96*y-6.868*x*c+0.4298*x+0.1191*c-0.00232;
	c=pow(max(c,vec3(0.0)),vec3(1.42)); float l=dot(c,vec3(0.2126,0.7152,0.0722)); return clamp(B*mix(vec3(l),c,1.42),0.0,1.0); }

// Wild grass through the year. Only grass changes: sand, earth and rock stay as they are. At 0 nothing does.
vec3 in_season(vec3 c, float green) {
	float over = c.g / max(c.r, 0.001), blue = c.g / max(c.b, 0.001);
	float grass = max(smoothstep(0.86, 1.08, over) * smoothstep(1.2, 1.8, blue), smoothstep(0.48, 0.60, over) * smoothstep(3.2, 5.5, blue));  // Fresh, or dry already.
	float light = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 to = green > 0.0 ? light * vec3(0.62, 1.16, 0.40) : light * vec3(1.62, 1.02, 0.34);
	return mix(c, to, grass * abs(green) * 0.65);
}
