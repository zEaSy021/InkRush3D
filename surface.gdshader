shader_type spatial;
render_mode unshaded,cull_disabled;
uniform int kind;
uniform float travel;
uniform vec3 tint:source_color;
varying vec3 p;
varying vec2 uvbox;
varying vec3 n;
float hash(vec2 f){return fract(sin(dot(f,vec2(71.137,29.037)))*13567.187);}
float noise(vec2 q){
 vec2 a=floor(q),b=fract(q); b=b*b*(3.-2.*b);
 return mix(mix(hash(a),hash(a+vec2(1,0)),b.x),mix(hash(a+vec2(0,1)),hash(a+1.),b.x),b.y);
}
void vertex(){uvbox=(abs(NORMAL.x)>.5?vec2(-VERTEX.z,-VERTEX.y):vec2(VERTEX.x,-VERTEX.y))+.5;p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;n=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
 vec2 q=vec2(p.x,p.z-travel);
 vec2 f=uvbox-vec2(.5);
 vec3 c=tint;
 if(kind==0 || kind==1){
  float x=abs(p.x);
  float grain=noise(q*86.)*.05+noise(q*5.)*.05;
  float lanes=min(abs(x-1.17),abs(x-3.51));
  vec2 panel=fract(q/vec2(2.34,4.)+vec2(.5,0.));
  float joint=min(min(panel.x,1.-panel.x),min(panel.y,1.-panel.y));
  float seam=1.-smoothstep(.004,.012,joint);
  float glint=pow(.5+.5*sin(q.y*3.+4.*noise(q*vec2(1.,9.))),3.);
  vec3 accent=kind==0?vec3(.93,.09,.59):vec3(1.,.36,.018);
  c=(kind==0?vec3(.129,.097,.238):vec3(.16,.106,.136))+grain;
  c+=accent*(.08+.22*glint)*exp(-lanes*3.);
  c=mix(c,vec3(.04,.023,.09),seam*.77);
  c+=.06*step(abs(panel.x-.5),.18)*step(.89,panel.y);
  if(x>3.04 && x<3.36)c=mix(c,accent,.65*step(.5,fract(q.y*1.35+x*2.7)));
  if(kind==1 && x>3.69)c=mix(vec3(.86,.09,.01),vec3(1.,.83,.12),noise(q*3.));
 }else if(kind==2){
  vec2 st=uvbox*vec2(8.,16.);
  vec2 k=fract(st);
  c=vec3(.086,.048,.155)+.05*noise(p.xy*3.);
  float light=hash(floor(st)+floor(p.z-travel)*.001);
  float pane=step(.16,k.x)*step(.16,k.y)*step(k.x,.91)*step(k.y,.78);
  c+=mix(vec3(.08,.069,.17),tint,step(.66,hash(floor(st))))*pane*(.32+.36*k.y);
 }else if(kind==3){
  float r=length(f*vec2(1.,1.));
  float a=atan(f.y,f.x);
  float spiral=.5+.5*cos(r*68.-TIME*5.+a*4.+sin(a*5.+TIME)*1.5);
  c=tint*(.51+.43*spiral)+vec3(.8)*pow(max(0.,1.-r*2.),3.);
  c+=vec3(.46)*smoothstep(.39,.46,r);
  if(r>.486)discard;
 }else if(kind==4){
  float t=noise(p.xz*1.8+p.y*.46)+.34*noise(p.zy*5.);
  c=vec3(.125,.057,.118)*(.9+t)*(.84+.27*n.y);
  c+=vec3(.94,.21,.03)*pow(max(0.,1.-abs(t-.57)*18.),3.);
  c+=vec3(.68,.093,.003)*exp(-max(0.,p.y)*.65);
 }else if(kind==5){
  c=tint*(.83+.14*noise(uvbox*65.)+.08*sin(uvbox.y*42.));
  c+=vec3(.16)*step(.94,abs(f.x)*2.);
  if(abs(f.y)>.39)c=mix(vec3(.059,.035,.125),tint,step(.5,fract(uvbox.x*9.+uvbox.y*5.)));
 }else if(kind==6){
  c=mix(vec3(.44,.89,1.),vec3(.075,.19,.57),smoothstep(.0,1.,1.-uvbox.y));
  float r=length((uvbox-vec2(.604,.428))*vec2(1.76,1.));
  c+=vec3(.56,.45,.21)*exp(-r*9.);
  c=mix(c,vec3(1.,.96,.79),1.-smoothstep(.043,.045,r));
  c+=vec3(.095)*smoothstep(.65,.94,noise(uvbox*vec2(24.,54.)));
 }else if(kind==7){
  float h=abs(f.y);
  c=mix(tint*.55,tint,uvbox.y)+.08*noise(uvbox*vec2(4.,24.));
  if(abs(f.x)>.405 || h>.449)c=vec3(.07,.05,.16);
  if(abs(f.x)>.45)c+=vec3(.18,.67,.91);
  if(h<.31)c+=.145*step(.91,fract(uvbox.y*16.));
 }
 ALBEDO=c;
}
