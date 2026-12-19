shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D skin:source_color,filter_linear_mipmap_anisotropic;
uniform ivec4 parts=ivec4(0);
uniform bool cargo=false;
uniform vec3 motion;
void vertex(){
 float h=1.-UV2.y;
 if(cargo){
  float loose=smoothstep(.15,.21,h)*(1.-smoothstep(.29,.39,h));
  VERTEX+=NORMAL*loose*(.003+.006*motion.y*sin(95.*h+motion.x*15.+sign(UV2.x-.5)));
 }else{
  float sleeve=smoothstep(.17,.21,abs(UV2.x-.5))*smoothstep(.49,.54,h)*(1.-smoothstep(.57,.61,h));
  VERTEX+=NORMAL*sleeve*(.003+motion.y*.008*sin(125.*h+motion.x*14.));
 }
}
void fragment(){
 vec3 c=texture(skin,UV).rgb;
 float x=UV2.x-.5;
 float h=1.-UV2.y;
 float a=abs(x);
 if(parts.w>0 && h<.077)discard;
 if(!cargo){
  float lower=parts.z==1?.384:(parts.z==4?.166:(parts.z==3?.115:.153));
  if(parts.z!=2 && h>lower && h<.427 && a<.17)discard;
  float hem=parts.y==1?.607:.556;
  if(parts.y!=0 && h>hem && h<.704 && a<.088 && COLOR.r<.47)discard;
 }
 float shade=clamp(dot(NORMAL,normalize(vec3(-.4,.62,.75))),0.,1.);
 vec3 ink=vec3(.069,.052,.125);
 vec3 mint=vec3(.21,1.,.92);
 vec3 rose=vec3(1.,.109,.452);
 int look_id=h>.744?parts.x:(h>.537?parts.y:(h>.115?parts.z:parts.w));
 float val=cargo?.3:c.r;
 vec3 hair_color=vec3(.872,.836,.957);
 if(look_id==2){rose=vec3(.18,1.,.92);mint=vec3(1.,.109,.452);}
 if(look_id==3){rose=vec3(1.,.32,.15);mint=vec3(1.,.109,.452);}
 if(look_id==4){rose=vec3(.67,.35,1.);}
 if(look_id!=0 && h>.895)hair_color=mix(hair_color,rose,.09);
 if(h>.744){
  if(val<.46 && (h>.895 || a>.059 || COLOR.r<.604)){
   float part=x+.016*sin(45.*h)-.019-.19*(.9-h);
   float t=step(.0,part)*step(x,.082+.011*sin(59.*h));
   if(abs(x+.053-.4*(h-.939))<.006 && h>.917)t=1.;
   c=mix(ink+vec3(.048,.038,.058)*shade,hair_color+.145*shade,t);
   c+=.088*step(.89,h)*step(h,.909)*shade;
  }else if(val<.48 && h>.835 && h<.89 && a<.061){c*=vec3(1.05,.65,1.3);}
  else if(val<.405)c=ink; else if(val>.54)c=mix(c,vec3(1.,.927,.924),.23);
 }else if(h>.537 && val<.46){
  c=ink+vec3(.072,.062,.107)*shade;
  if(a<.114 && h<.598 && h>.577)c=mint;
  if(a>.147 && abs(h-.567-.045*cos(a*26.))<.005)c=mint;
  if(a>.147 && abs(h-.582-.045*cos(a*26.))<.003)c=rose;
 }else if(h<.538 && (a<.18 || h<.436)){
  c=ink*.71+vec3(.134,.126,.185)*shade;
  float edge=h+.19*a;
  if(h>.115){
   if(h>.28 && h<.33)c*=.58;
   if(look_id==1 && h<.38)c=vec3(.116,.071,.156)+shade*.08;
   if(look_id==2 && h<.245 && h>.195 && mod(floor(x*45.)+floor(h*45.),2.)<1.)c=mix(c,rose,.47);
   
   if(look_id==4 && fract(sin(dot(floor(vec2(x,h)*96.),vec2(12.,73.)))*471.2)>.949)c=mint;
   if(abs(edge-.304)<.006 || abs(edge-.323)<.003)c=mint;
   if(h<.145 || abs(h-.448)<.013)c=ink*.5;
   if(abs(h-.14)<.004 || abs(h-.448)<.003)c=rose;
   if(a>.12 && h>.32 && h<.406){
    c=ink+vec3(.135,.119,.182)*shade;
    if(h>.378)c*=1.33;
    if(abs(h-.38)<.004)c=rose;
    if(abs(h-.345)<.003 && x>0.)c=mint;
   }
   if(a>.141 && h<.255)c=rose;
   if(abs(h-.497)<.009)c=vec3(.961,.934,1.);
   if(abs(a-.069)<.008 && h>.484 && h<.51)c=rose;
   if(a<.018 && abs(h-.497)<.011)c=ink;
  }else{
   if(h<.024)c=vec3(.87,.864,.945);
   if(abs(h-.112)<.005)c=mint;
   if(abs(h-.051)<.005)c=rose;
  }
 }
 ALBEDO=c;
}
