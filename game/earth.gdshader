shader_type spatial;
varying vec3 p;
float h(vec2 v){
 vec3 a=fract(v.xyx*vec3(.1031,.103,.0973));
 a+=dot(a,a.yzx+33.33);
 return fract((a.x+a.y)*a.z);
}
float n(vec2 v){
 vec2 q=floor(v),f=fract(v);f=f*f*(3.-2.*f);
 return mix(mix(h(q),h(q+vec2(1.,0.)),f.x),mix(h(q+vec2(0.,1.)),h(q+1.),f.x),f.y);
}
void vertex(){p=VERTEX;}
void fragment(){
 vec2 q=p.xz;
 float f=n(q*1.14)*.56+n(q*3.72)*.25+n(q*11.)*.13+n(q*60.)*.06;
 ALBEDO=mix(vec3(.12,.265,.17),vec3(.59,.65,.29),smoothstep(.14,.86,f));
 ALBEDO*=1.-.23*smoothstep(5.,7.55,length(q));
 ROUGHNESS=1.;
}
