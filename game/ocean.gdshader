shader_type canvas_item;
render_mode unshaded;
uniform sampler2D habitat:filter_linear,repeat_disable;
uniform sampler2D owners:filter_nearest,repeat_disable;
uniform bool strategy=false;
uniform vec2 center;
uniform float scale;
uniform float side;
uniform float solar=1.;
uniform int layer=0;
uniform float t=0.;
uniform bool detail=true;
float hash(vec2 v){
 vec3 p=fract(v.xyx*vec3(.1031,.1030,.0973));
 p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}
float noise(vec2 v){
 vec2 q=floor(v),p=fract(v);
 p=p*p*(3.-2.*p);
 return mix(mix(hash(q),hash(q+vec2(1,0)),p.x),mix(hash(q+vec2(0,1)),hash(q+1.),p.x),p.y);
}
float land(vec2 q){
 return 1.-step(.001,texelFetch(habitat,ivec2(clamp(q,vec2(0.),vec2(side-1.))),0).r);
}
float owner(vec2 q){
 return floor(255.*texelFetch(owners,ivec2(clamp(q,vec2(0.),vec2(side-1.))),0).r+.5);
}
vec3 livery(float id){
 float c=mod(id-1.,6.);
 if(c<.5)return vec3(.25,.90,.85);
 if(c<1.5)return vec3(1.,.76,.33);
 if(c<2.5)return vec3(1.,.40,.32);
 if(c<3.5)return vec3(.71,.56,1.);
 if(c<4.5)return vec3(.64,.83,.30);
 return vec3(.46,.71,.98);
}
void fragment(){
 vec2 pos=(UV-.5)*vec2(1440.,900.)/scale+center;
 vec2 uv=pos/side;
 vec2 dp=vec2(0.64/side,0.);
 vec4 biome=texture(habitat,uv);
 float dep=biome.r;
 float light=texture(habitat,uv-dp.xy).r-texture(habitat,uv+dp.xy).r;
 light+=texture(habitat,uv-dp.yx).r-texture(habitat,uv+dp.yx).r;
 float grain=noise(pos*6.73);
 float haze=noise(pos*.32+vec2(.04*t,.018*t));
 float caustic=sin(pos.x*1.4+sin(pos.y*2.3-.67*t)+t*.39)+cos(pos.y*1.6+sin(pos.x*2.2+.43*t));
 float beams=pow(1.-abs(caustic)*.48,9.);
 vec3 col=mix(vec3(.066,.28,.31),vec3(.006,.04,.088),pow(dep,.66));
 col+=vec3(.065,.16,.105)*biome.g*(.48+grain)*(.5+haze);
 col+=vec3(.18,.28,.31)*(light*.54+haze*.21+grain*.063);
 if(detail)col+=vec3(.10,.16,.15)*beams*(1.-dep)*.62;
 col*=.62+.56*solar;
 if(layer==1)col=mix(vec3(.02,.06,.12),vec3(.16,.71,.48),biome.g);
 if(layer==2)col=mix(vec3(.05,.14,.4),vec3(.86,.36,.15),biome.b);
 if(layer==3)col=mix(vec3(.025,.04,.1),vec3(.65,.44,.21),biome.a);
 if(detail){
  float fine=noise(pos*18.32);
  float shelf=noise(pos*2.8+grain*.26);
  col+=vec3(.07,.16,.19)*(shelf+.5*grain+.24*fine-.83)*(.8-dep*.55);
  float shafts=noise(vec2(pos.x*.41+pos.y*.19+t*.045,0.3));
  col+=vec3(.08,.18,.24)*pow(shafts,4.)*(1.-UV.y);
 }
 if(layer==0){
  // Interpolate a land mask separately from depth so deep and shallow
  // neighbours create the same shoreline around a grassland tile.
  vec2 base=floor(pos-.5);
  vec2 f=fract(pos-.5);
  vec4 corners=vec4(land(base),land(base+vec2(1,0)),land(base+vec2(0,1)),land(base+1.));
  float dry=mix(mix(corners.x,corners.y,f.x),mix(corners.z,corners.w,f.x),f.y);
  if(dry>.0){
   float meadow_patch=noise(pos*.81+grain*.13);
   float cover=clamp(biome.g+.14*meadow_patch+.1*grain-.11,0.,1.);
   vec3 soil=mix(vec3(.29,.20,.125),vec3(.47,.39,.21),.4*grain+.6*meadow_patch);
   vec3 sod=mix(vec3(.093,.26,.18),vec3(.42,.55,.255),.26*grain+.37*noise(pos*.22)+.37*meadow_patch);
   vec3 meadow=mix(soil,sod,smoothstep(.02,.82,cover));
   if(detail && scale>18.){
    vec2 field=pos*2.6+vec2(.74*meadow_patch,.53*grain);
    vec2 id=floor(field);
    float h=hash(id);
    vec2 v=fract(field)-.25-.5*vec2(h,hash(id+9.));
    v.y=-v.y;
    float blades=abs(v.x-.08*v.y);
    float tips=min(abs(blades-.69*v.y),abs(v.x+.1*v.y)+max(v.y-.22,0.));
    float blade=(1.-smoothstep(.002,.054,tips+.14*v.y))*step(0.,v.y)*step(v.y,.23);
    float small=smoothstep(18.,76.,scale)*smoothstep(.19,.72,cover)*smoothstep(.38,.76,h);
    float shade=1.-smoothstep(.01,.19,length(v*vec2(.85,2.)));
    meadow+=small*(blade*(vec3(.29,.28,.07)+.16*h)-.099*shade);
    if(h>.93)meadow+=small*vec3(.65,.47,.26)*(1.-smoothstep(.012,.058,length(v-vec2(-.02,.2))));
    meadow+=.055*(noise(pos*28.)-.5);
   }
   float edge=dry+.13*(grain-.5)+.14*(meadow_patch-.5);
   vec3 beach=mix(vec3(.74,.60,.38),vec3(.84,.77,.53),grain);
   float lightness=.63+.52*solar;
   vec3 surf=mix(col,vec3(.16,.54,.52)*lightness,smoothstep(.08,.42,edge));
   float foam=1.-smoothstep(.0,.077,abs(edge-.425+.022*sin(t*1.4+pos.y*3.)));
   surf+=vec3(.41,.38,.30)*foam*lightness;
   vec3 island=mix(beach,meadow,smoothstep(.56,.80,edge));
   col=mix(surf,island*lightness,smoothstep(.45,.51,edge));
  }
 }
 if(strategy){
  vec2 q=pos+vec2(.09*(grain-.5),.1*(noise(pos*5.)-.5));
  float id=owner(q);
  vec2 base=floor(q-.5);
  vec2 f=fract(q-.5);
  vec4 m=vec4(owner(base),owner(base+vec2(1.,0.)),owner(base+vec2(0.,1.)),owner(base+1.));
  if(id==0.)id=max(max(m.x,m.y),max(m.z,m.w));
  float speck=hash(floor(UV*vec2(1440.,900.)));
  float contour=noise(pos*.157+noise(pos*.41)*.17);
  float relief=contour*.66+noise(pos*.64)*.24+noise(pos*1.6)*.10;
  float shade=clamp((dFdx(relief)*.62+dFdy(relief))*scale*2.9,-.29,.29);
  vec3 ground=mix(vec3(.12,.22,.19),vec3(.56,.50,.31),smoothstep(.15,.9,relief));
  ground+=vec3(.037,.065,.032)*biome.g+shade*.42;
  float band=abs(fract(9.*relief)-.5);
  ground-=.059*(1.-smoothstep(.0,.07,band));
  vec3 water=mix(vec3(.055,.24,.26),vec3(.015,.084,.13),sqrt(dep));
  water+=.046*(grain-.5)+.024*(haze-.5);
  water+=.045*(1.-smoothstep(.0,.05,abs(fract(5.*dep)-.5)))*step(.005,dep);
  if(detail && scale>11.){
   // A small engraved canopy follows vegetation density.
   vec2 forest=pos*1.37;
   vec2 tile=floor(forest);
   float seed=hash(tile);
   vec2 pine=fract(forest)-.5+vec2(seed-.5,hash(tile+2.)-.5)*.26;
   float grove=noise(tile*.21)+.23*seed+.43*biome.g;
   float height=.40+.24*seed;
   float py=pine.y/height+.5;
   float crown=abs(pine.x)-py*height*.45;
   float needle=(1.-smoothstep(-.025,.045,crown))*step(.0,py)*step(py,1.);
   float cover=smoothstep(1.04,1.23,grove)*smoothstep(10.,19.,scale);
   float shadow=1.-smoothstep(.04,.24,length(pine-vec2(.09,.25)));
   ground+=cover*(needle*(.135-.29*step(.0,pine.x)-.10*py)-.12*shadow);
   ground-=cover*.115*(1.-smoothstep(.015,.048,abs(crown)))*step(.0,py)*step(py,1.);
  }
  col=mix(water,ground,1.-smoothstep(.005,.09,dep));
  if(id>.5){
   vec4 eq=1.-step(vec4(.1),abs(m-id));
   float coverage=mix(mix(eq.x,eq.y,f.x),mix(eq.z,eq.w,f.x),f.y);
   vec3 tint=livery(id);
   float w=clamp(1.5/scale,.024,.21);
   float stroke=1.-smoothstep(w*.24,w,abs(coverage-.5));
   float inside=smoothstep(.47,.54,coverage);
   float rim=1.-smoothstep(.51,1.,coverage);
   col=mix(col,ground*.74+tint*(.18+.17*relief+.22*rim),inside);
   col+=stroke*tint*.71;
  }
  col+=(speck-.5)*.036;
 }
 if(min(uv.x,uv.y)<0.||max(uv.x,uv.y)>1.) col=vec3(.007,.031,.047);
 col*=1.-.73*dot(UV-.5,UV-.5);
 COLOR=vec4(col,1.);
}
