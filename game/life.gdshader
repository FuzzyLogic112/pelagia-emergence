shader_type canvas_item;
render_mode unshaded;
uniform float t=0.;
uniform sampler2D models:filter_linear,repeat_disable;
varying vec4 genes;
varying vec4 anatomy;
varying float phase;
void vertex(){
 genes=COLOR;
 anatomy=INSTANCE_CUSTOM;
 phase=t*(2.+anatomy.y*3.)+genes.x*27.+anatomy.z*16.;
}
float oval(vec2 p,vec2 radii){
 return (length(p/radii)-1.)*min(radii.x,radii.y);
}
float stroke(vec2 p,vec2 a,vec2 b,float width){
 vec2 x=p-a,d=b-a;
 return length(x-d*clamp(dot(x,d)/dot(d,d),0.,1.))-width;
}
float filled(float d,float aa){return 1.-smoothstep(-aa,aa,d);}
void fragment(){
 vec2 p=UV*2.-1.;
 int kind=int(floor(anatomy.w*24.));
 if(kind>=12){
  int tile=kind-12;
  if(kind==23)tile+=int(floor(anatomy.x*.5));
  vec2 cell=vec2(float(tile%4),float(tile/4));
  vec4 fur=texture(models,(cell+clamp(vec2(UV.x,1.-UV.y),vec2(.003),vec2(.997)))/vec2(4.,4.));
  float base=tile==0||tile==2||tile==8||tile==9?.41:(tile==1||tile==3||tile==6?.51:.76);
  float shade=1.-smoothstep(.05,1.,length((p+vec2(0.,base))/vec2(tile>=11?.31:.71,.12)));
  fur.rgb=pow(max(fur.rgb,vec3(0.)),vec3(tile==2||tile==3||tile==6?.67:.83));
  vec3 tint=vec3(1.)+.085*cos(6.283*(genes.x+vec3(.0,.6667,.3333)));
  COLOR=vec4(mix(vec3(.02,.05,.07),fur.rgb*tint,fur.a),max(fur.a,.43*shade));
 }else{
 float sym=clamp((fract(anatomy.w*24.)-.1)*1.25,0.,1.);
 float aa=clamp(fwidth(p.x)*.72,.004,.29);
 float beat=sin(phase);
 float seg=3.+floor(anatomy.x*9.);
 float wag=sin(p.x*5.+phase)*(.36-p.x);
 if(kind==3 || kind==8)p.y+=.21*wag;
 else if(kind!=6 && kind!=10 && kind!=4)p.y+=wag*(.032+.055*anatomy.z);
 float x=p.x;
 float y=abs(p.y);
 vec2 q=vec2(x,y);
 float angle=atan(p.y,x+.00001);
 float radial=length(p);
 float wave=sin(phase*.75+x*6.);
 float body=2.;
 float fringe=2.;
 float lens=2.;
 float stripe=0.;
 float gem=2.;
 float thick=(1.-genes.y)*.12;
 vec3 tint=vec3(1.);
 if(kind==0){
  // Three-veined light sails with a long narrowing stem.
  tint=vec3(.33,.91,.56);
  body=oval(p-vec2(.04,0.),vec2(.74,.32+thick))+.08*sin(3.*angle+beat*.14);
  float lobe=sin(6.*angle+sym*.7);
  fringe=radial-(.54+.14*lobe+.04*wave);
  stripe=pow(abs(cos(7.*angle+.32*sin(radial*8.))),8.);
  gem=abs(length(p-vec2(.05,0.))-.23)-.024;
 }else if(kind==1){
  // Paired ciliated feeding fans.
  tint=vec3(.46,.85,1.);
  body=oval(p-vec2(-.17,0.),vec2(.55,.18+thick));
  vec2 a=q-vec2(.13,0.);
  float u=atan(a.y,a.x+.00001);
  float cilia=cos(u*(34.+seg)+.52*beat);
  fringe=max(max(.08-u,u-1.31-.09*beat),length(a)-.69-.056*cilia);
  stripe=pow(abs(cilia),6.);
  gem=oval(p-vec2(-.11,0.),vec2(.16,.09));
  lens=length(q-vec2(.19,.1))-.039;
 }else if(kind==2){
  // Tapered hunter, crescent tail and pointed jaws.
  tint=vec3(.27,.73,.98);
  float taper=.71+.45*x;
  body=oval(p-vec2(.12,0.),vec2(.73,(.27+thick)*taper));
  body=max(body,-(y-.19*(x-.55))*.6);
  float fork=max(abs(x+.51+y*.88)-.16*(1.-y),y-.44-.04*beat);
  float fin=max(max(y-.5,abs(x+.18+y*.6)-.155),.16-y);
  fringe=min(fork,fin);
  stripe=pow(.5+.5*cos((x-y*.39)*28.),3.);
  gem=oval(p-vec2(.03,0.),vec2(.28,.045));
  lens=length(q-vec2(.53,.114))-.057;
 }else if(kind==3){
  tint=vec3(.96,.36,.51);
  body=oval(p-vec2(-.03,0.),vec2(.78,.105+thick*.6))+.016*cos(seg*x*5.);
  fringe=min(length(p-vec2(.71,0.))-.17,length(p+vec2(.78,0.))-.106);
  stripe=pow(.5+.5*cos(38.*x),4.);
  gem=abs(length(p-vec2(.71,0.))-.105)-.025;
  lens=length(p-vec2(.72,0.))-.069;
 }else if(kind==4){
  tint=vec3(1.,.63,.29);
  vec2 a=p+vec2(.17,0.);
  body=length(a)-.54-.05*genes.z;
  float spiral=length(a)*26.-atan(a.y,a.x+.00001);
  stripe=pow(.5+.5*cos(spiral),5.);
  fringe=min(oval(p-vec2(.24,0.),vec2(.56,.235)),stroke(q,vec2(.51,.1),vec2(.86,.35+beat*.04),.023));
  lens=length(q-vec2(.86,.35+beat*.04))-.05;
  gem=length(a)-.114;
 }else if(kind==5){
  tint=vec3(.76,.48,1.);
  float r=.585+.082*beat;
  float edge=.02+.048*cos(y*29.);
  body=max(oval(p-vec2(.06,0.),vec2(.68-.07*beat,r)),edge-x);
  float tendril=abs(y+.07*wave-.21+.016*sin(x*7.+phase));
  fringe=max(abs(mod(tendril+.079,.158)-.079)-.016,max(x-.18,max(y-.47,-x-.83+.14*sin(y*29.))));
  stripe=pow(.5+.5*cos(28.*y+1.7*x),4.);
  gem=oval(q-vec2(.19,.135),vec2(.098,.074));
 }else if(kind==6){
  // Branching reef polyp. The local axis grows from the foot.
  tint=vec3(1.,.43,.31);
  body=stroke(p,vec2(-.81,0.),vec2(.74,.0),.057);
  gem=length(p-vec2(.76,0.))-.092;
  for(int j=0;j<3;j++){
   float i=float(j);
   vec2 a=vec2(-.57+.39*i,.0);
   vec2 b=a+vec2(.22,.4-.044*i);
   vec2 c=b+vec2(.28+.035*beat,.28-.042*i);
   body=min(body,min(stroke(q,a,b,.046),stroke(q,b,c,.031)));
   fringe=min(fringe,stroke(q,b,vec2(b.x-.09,c.y),.023));
   gem=min(gem,min(length(q-c)-.079,length(q-vec2(b.x-.09,c.y))-.052));
  }
  stripe=.5+.5*sin(x*36.+y*45.);
 }else if(kind==7){
  tint=vec3(.29,.89,.84);
  float spread=.81+.11*beat;
  body=oval(p-vec2(.24,0.),vec2(.5,.201+thick));
  fringe=min(max(abs(x-.15+.26*y+.04*wave)-.46*(1.-y/spread),y-spread),stroke(p,vec2(-.91,.0),vec2(.14,.0),.025));
  stripe=pow(.5+.5*cos(31.*(y+.37*x)),5.);
  lens=length(q-vec2(.48,.129))-.046;
  gem=oval(p-vec2(.07,0.),vec2(.23,.041));
 }else if(kind==8){
  tint=vec3(.96,.7,.42);
  float arc=cos((seg+3.)*4.*x+.4*wave);
  body=oval(p,vec2(.827,.135+thick*.58))+.027*arc;
  fringe=max(y-.23+.064*arc,abs(x)-.71);
  stripe=.52+.47*arc;
  gem=stroke(p,vec2(-.64,.0),vec2(.63,.0),.031);
  lens=length(q-vec2(.685,.058))-.031;
 }else if(kind==9){
  tint=vec3(1.,.45,.19);
  body=oval(p+vec2(.16,0.),vec2(.53,.268+thick))+.018*cos(33.*x);
  float legs=max(abs(x+.12)-.405,max(y-.54,abs(fract((x+y*.61)*5.+.1*beat)-.5)-.103));
  float pincers=oval(q-vec2(.61,.37),vec2(.237,.162));
  pincers=max(pincers,-oval(q-vec2(.817,.36+.031*beat),vec2(.179,.056)));
  body=min(body,pincers);
  fringe=min(legs,stroke(q,vec2(.12,.11),vec2(.53,.42),.058));
  stripe=pow(.5+.5*cos((x+.17*y)*30.),3.);
  gem=length(p-vec2(-.01,.0))-.105;
  lens=length(q-vec2(.294,.118))-.05;
 }else if(kind==10){
  tint=vec3(1.,.42,.67);
  float arm=cos(angle*(6.+floor(anatomy.y*5.))+.6*wave+.36*sin(radial*6.+phase));
  body=radial-.335-.045*arm;
  fringe=radial-.56-.224*arm-.055*beat;
  stripe=pow(.5+.5*arm,4.);
  gem=abs(radial-.19)-.032;
  lens=radial-.079;
 }else{
  tint=vec3(.57,.59,.99);
  body=oval(p-vec2(.298,0.),vec2(.55,.18+thick))+.055*x;
  float fins=max(abs(x-.59+.26*y)-.23*(1.-y/.51),y-.51);
  float arm=abs(mod(y+.049+.033*wave,.105)-.0525)-.017;
  fringe=min(fins,max(arm,max(x+.018,max(-x-.78+.117*cos(y*28.),y-.29))));
  stripe=.5+.5*sin(39.*x+.4*wave);
  gem=oval(p-vec2(.314,0.),vec2(.224,.068));
  lens=length(q-vec2(-.097,.13))-.075;
 }
 vec3 pigment=.59+.39*cos(6.283*(genes.x+vec3(0.,.6667,.3333)));
 tint=mix(tint,pigment,.27);
 float edge=filled(abs(body)-.016,aa);
 float membrane=filled(abs(fringe)-.009,aa);
 float tissue=filled(body,aa);
 float wing=filled(fringe,aa);
 float light=clamp(.6-p.y*.66+.15*stripe,.22,1.24);
 vec3 col=tint*light*(.83+.33*stripe+.16*cos(body*33.));
 col+=vec3(.5,.67,.76)*(edge*.94+membrane*.61+stripe*.28);
 float alpha=max(tissue*(.72+.17*genes.z),wing*(.41+.31*stripe))+.31*edge+.32*membrane;
 float pearl=filled(gem,aa);
 float eye=filled(lens,aa);
 col=mix(col,vec3(1.,.765,.33)+.12*cos(gem*24.),pearl);
 col=mix(col,vec3(.025,.092,.133),eye);
 col+=vec3(.84,.95,1.)*filled(abs(lens)-.01,aa)*.89;
 alpha=max(alpha,max(eye,pearl));
 COLOR=vec4(col,clamp(alpha,0.,1.));
 }
}
