extends Node2D
# A static 3D contact sheet shared by all settlements, including their HUD icons.
# The order of the first seven tiles matches native query 22.
const MODELS=["Bonfire_Lit","Barracks_FirstAge_Level1","Houses_FirstAge_1_Level1",
 "TownCenter_FirstAge_Level1","Farm_FirstAge_Level1","Storage_FirstAge_Level1",
 "Market_FirstAge_Level1","Farm_FirstAge_Level1_Wheat","Axe"]
const WIDTH=[.99,1.72,1.42,1.76,1.84,1.66,2.05,1.84,1.0]
const TILE=256
const LOT=5
var sheet=SubViewport.new()
var picture:ViewportTexture
var buildings=PackedFloat32Array()
var centers={}
var zoom=1.
var offset=Vector2.ZERO
var selected=0
var time=0.

func _ready():
 sheet.size=Vector2i(TILE*3,TILE*3)
 sheet.transparent_bg=true
 sheet.own_world_3d=true
 add_child(sheet)
 var camera=Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=9.
 camera.position.z=20
 camera.environment=Environment.new()
 camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 camera.environment.ambient_light_color=Color("e4eeff")
 camera.environment.ambient_light_energy=1.26
 sheet.add_child(camera)
 for i in 2:
  var sun=DirectionalLight3D.new()
  sun.rotation_degrees=Vector3(-46,38 if !i else -128,0)
  sun.light_color=Color("ffe4b7") if !i else Color("b2ddff")
  sun.light_energy=1.58 if !i else .8
  sheet.add_child(sun)
 var soil
 for i in MODELS.size():
  var pivot=Node3D.new()
  sheet.add_child(pivot)
  var scene=load("res://"+MODELS[i]+".glb").instantiate()
  pivot.add_child(scene)
  var part=scene.find_children("*","MeshInstance3D",true,false)[0]
  var box=part.global_transform*part.mesh.get_aabb()
  # The dirt and wheat meshes share model space. Make three furrows.
  if i in [4,7]:
   if i==4:soil=box.get_center()
   scene.position-=soil
   for side in [-1,1]:
    var row=scene.duplicate()
    pivot.add_child(row)
    row.position.z+=side*.45
   box=AABB(Vector3(-.9,-.1,-.69),Vector3(1.8,.3,1.38))
  else:
   scene.position-=box.get_center()
   box.position=-box.size*.5
  var axes=Basis(Vector3.RIGHT,.64 if i in [4,7] else .48)*Basis(Vector3.UP,-.43 if i in [4,7] else .57)
  if i==8:axes=Basis(Vector3.BACK,-.65)
  var projected=Transform3D(axes,Vector3.ZERO)*box
  var factor=2.91/maxf(projected.size.x,projected.size.y)
  pivot.basis=axes.scaled(Vector3.ONE*factor)
  pivot.position=Vector3((i%3-1)*3.,(1-i/3)*3.,0.)
 picture=sheet.get_texture()
 sheet.render_target_update_mode=SubViewport.UPDATE_ONCE

func tile(k):
 return Rect2(k%3*TILE+1,k/3*TILE+1,TILE-2,TILE-2)

func sync(sim,focus,unit,view,dirty):
 offset=view-focus*unit
 zoom=unit
 if dirty:
  buildings=sim.live.get_data(22)
  centers.clear()
  for j in range(0,sim.towns.size(),24):
   var v=sim.towns
   centers[int(v[j])]=Vector3(v[j+1],v[j+2],v[j+3])
 queue_redraw()

func position_of(j):
 return offset+Vector2(buildings[j+2],buildings[j+3])*zoom

func pointing_at(point):
 for j in range(buildings.size()-LOT,-1,-LOT):
  var size=WIDTH[int(buildings[j+1])]*zoom
  if point.distance_to(position_of(j))<maxf(6.,.39*size):return j
 return -1

func stamp(kind,p,w,tint=Color.WHITE):
 draw_texture_rect_region(picture,Rect2(p-Vector2.ONE*w*.5,Vector2.ONE*w),tile(kind),tint)

func _draw():
 if buildings.is_empty():return
 var screen=Rect2(0,0,1440,900).grow(zoom*1.25)
 if zoom<10:
  for id in centers:
   var v=centers[id]
   var p=offset+Vector2(v.x,v.y)*zoom
   draw_circle(p,6.,Color("173339"),true,-1,true)
   draw_circle(p,4.,Color("ffbe65"),true,-1,true)
  return
 # Trampled paths appear as the settlement grows.
 for j in range(0,buildings.size(),LOT):
  var id=int(buildings[j])
  if !centers.has(id) or centers[id].z<2:continue
  var v=centers[id]
  var p=position_of(j)
  if !screen.has_point(p):continue
  var start=offset+Vector2(v.x,v.y)*zoom
  draw_line(start,p,Color("513f2666"),zoom*.20,true)
  draw_line(start,p,Color("dfbc795e"),zoom*.14,true)
 for j in range(0,buildings.size(),LOT):
  var k=int(buildings[j+1])
  var p=position_of(j)
  if !screen.has_point(p):continue
  var w=WIDTH[k]*zoom
  var base=p+Vector2(0,.12*w if k!=4 else 0.)
  draw_set_transform(base,0.,Vector2(1,.46))
  draw_circle(Vector2.ZERO,.4*w,Color("18221460"),true,-1,true)
  if selected==int(buildings[j]) and k==0:draw_arc(Vector2.ZERO,.59*w,0.,TAU,48,Color("ffc975"),1.5,true)
  draw_set_transform(Vector2.ZERO)
  if k==0:
   for i in 4:draw_circle(p,w*(.28+.09*i+.03*sin(time*6.)),Color("ff993015"),true,-1,true)
  stamp(k,p,w,Color("ff963a") if k==0 else Color.WHITE)
  if k==4:
   var ripe=buildings[j+4]
   var color=Color("85e775").lerp(Color.WHITE,ripe)
   color.a=.14+.86*ripe
   stamp(7,p,w,color)
  if k==0 and zoom>26:
   for i in 5:
    var t=fposmod(time*.39+i*.2,1.)
    var q=p+w*Vector2(.09*sin(6.*t+i),-.17-.53*t)
    draw_circle(q,zoom*(.021+.07*t),Color(.92,.87,.73,.21*(1.-t)),true,-1,true)
