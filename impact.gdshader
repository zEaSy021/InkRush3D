shader_type canvas_item;
uniform float strength;
void fragment(){
 vec2 d=abs(UV*2.-1.);
 float edge=1.-(1.-pow(d.x,4.))*(1.-pow(d.y,4.));
 COLOR=vec4(1.,.012,.03,strength*(.82*edge+.16*smoothstep(.78,1.,edge)));
}
