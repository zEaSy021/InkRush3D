shader_type spatial;
render_mode cull_disabled;
uniform vec3 offset;
uniform bool upper;
void vertex(){
	float waist = VERTEX.y;
	float weight;
	if(upper){
		weight=smoothstep(.31,.49,waist)*(1.0-smoothstep(.525,.608,waist))*smoothstep(-.02,.16,VERTEX.z);
		VERTEX.z+=weight*(.017-.015*exp(-pow(abs(VERTEX.x)*19.,2.)));
	}else{
		weight=(1.-smoothstep(.0,.061,waist))*smoothstep(-.16,-.067,waist)*smoothstep(.02,.155,-VERTEX.z);
	}
	VERTEX+=weight*offset;
}
void fragment(){
	ALBEDO=vec3(.066,.053,.128);
	ROUGHNESS=.79;
}
