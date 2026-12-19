shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform vec4 fabric:source_color;
uniform vec4 trim:source_color;
uniform int piece;
uniform int edition;
uniform vec3 motion;
void vertex(){
 if(piece==1 && edition==3 && UV.y>.51){
  vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
  VERTEX+=transpose(mat3(MODEL_MATRIX))*vec3(0.,max(0.,.032-world.y),0.);
 }
 if(piece==2){
  float h=1.-UV.y;
  float loose=smoothstep(.11,.18,h)*(1.-smoothstep(.32,.43,h));
  float ripple=sin(h*106.+motion.x*16.+sign(UV.x-.5))+sin(h*81.-motion.x*11.)*.45;
  VERTEX+=NORMAL*loose*(.003+.007*motion.y*ripple);
 }
}
void fragment(){
 vec3 n=normalize(NORMAL);
 float light=dot(n,normalize(vec3(-.5,.75,.66)));
 vec3 c=fabric.rgb;
 float x=abs(UV.x-.5)*100.;
 float z=(1.-UV.y)*100.;
 float d=(UV2.x-.5)*100.;
 float u=UV2.y;
 vec3 dark=vec3(.055,.042,.101);
 vec3 snow=vec3(.961,.952,1.);
 vec3 pink=vec3(1.,.092,.437);
 vec3 aqua=vec3(.16,.998,.921);
 vec3 accent=edition==1?pink:(edition==2?aqua:(edition==3?vec3(1.,.32,.15):vec3(.67,.35,1.)));
 vec3 line=edition==1?aqua:(edition==2?pink:(edition==3?pink:aqua));
 float sx=(UV.x-.5)*100.;
 float f=.62+.24*smoothstep(-.25,-.11,light)+.14*smoothstep(.38,.57,light);
 if(piece==0){
  float fall=edition==1?89.:(edition==2?61.:(edition==3?55.:49.));
  float h=z+1.6*sin(x*1.35+.14*z);
  c=mix(accent,dark+vec3(.05,.037,.08),smoothstep(fall,fall+14.,h));
  if(edition==1)c=dark+vec3(.057,.044,.08);
  if(sx>0. && abs(x-(edition==1?10.:(edition==2?2.:(edition==3?14.:6.)))-1.2*sin(z*.24))<1.46)c=mix(line,snow,smoothstep(fall,fall+10.,z));
  if(edition==1 && z<88.)c=mix(pink,snow,smoothstep(69.,82.,z));
  if((edition==1||edition==3) && abs(z-90.-.06*x)<.64)c=accent;
  c+=vec3(.09,.075,.13)*smoothstep(.88,.96,cos(z*1.1+x*.29))*smoothstep(73.,84.,z);
 }
 if(piece==1){
  float hem=edition==1?58.:(edition==2?54.:(edition==3?55.:52.));
  c=dark+vec3(.064,.062,.089);
  if(x>12. && z<70.)c*=1.33;
  if(d< -5. && z<72. && z>hem){
   if(min(u,1.-u)<.013 && x<10.)c=snow;
   if(x>7. && x<11. && abs(z-hem-2.-(x-7.)*.63)<.4)c=line;
   if(x>5. && x<11. && z>61. && z<69.){
    vec2 p=vec2(x-8.,z-65.);
    if(sx<0. && abs(p.x)<1.9 && abs(p.y-.38*p.x)<.45)c=snow;
    if(sx>0. && length(p)<2.1-.68*cos(4.*atan(p.y,p.x)))c=accent;
    if(sx>0. && abs(p.x)+abs(p.y)<.98)c=snow;
   }
  }
  if(d>4. && x<7. && z>56. && z<69.){
   float q=abs(z-62.5)+x;
   if(abs(q-4.9)<.48)c=accent;
   if(x*abs(z-62.5)<.97 && q<4.)c=snow;
  }
  if(z>hem && z<hem+1.6 && x<13.)c=z<hem+.45?line:dark;
  if(z>72. && z<73. && x<10.)c=accent;
  if(x>11.){
   float edge=z-.27*x;
   if(abs(edge-59.8)<.79)c=accent;
   if(abs(edge-61.5)<.25)c=line;
   if(sx<0. && edition==2 && edge>62. && edge<64.)c=snow;
  }
  if(edition==3 && z<48.){
   c=mix(dark,vec3(.24,.052,.19),1.-smoothstep(30.,46.,z));
   if(z<31. || abs(z-32.)<.22)c=accent;
   if(abs(x-10.)<.48 && z<40.)c=line;
  }
 }
 if(piece==2){
  c=dark+vec3(.082,.069,.113);
  float e=z+x*.184;
  if(edition==1){
   if(z<37.45)c=snow;
   if(abs(e-40.)<.35)c=accent;
   if(x>8. && abs(z-51.+x*.89)<.23)c=line;
  }else{
   if(abs(e-30.)<.86)c=accent;
   if(abs(e-32.)<.31)c=line;
   if(abs(e-28.45)<.23)c=snow;
   if(x>14.1 && z<25.)c=accent;
   if(edition==4 && x>11.5 && z>29. && z<39.){
    c=z>36.?vec3(.25,.21,.34):dark;
    if(abs(z-36.)<.34)c=line;
    if(sx>0. && abs(z-32.)<.38)c=snow;
   }
   if(edition==3 && abs(z-10.)<.45)c=line;
  }
  if(z>43.)c=mix(c,dark*1.45,smoothstep(43.,47.,z));
 }
 if(piece==3){
  if(z>3.5 && d< -4. && abs(x-12.4)<2.3 && z>5. && fabric.r>.65)c=snow;
  if(z<.8)c=dark;
  if(x>15.9 && z>5.)c=line;
 }
 ALBEDO=c*f+vec3(.076,.060,.112)*pow(1.-abs(n.z),4.);
}

