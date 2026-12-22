extends SubViewport
# District-scale view. Each capital has one reusable scene and one camera.
const SITES=[Vector3(-3.7,0,2.65),Vector3(-3.8,0,-2.7),Vector3(2.95,0,3.1),Vector3(3.5,0,-2.8),Vector3.ZERO]
var cam=Camera3D.new()
var root3=Node3D.new()
var key=[]
var yaw=.46
var distance=13.4
var dots=[]
var people=[]
var walker
var mats={}
var meshes={}
var last_frame=-1
var sun=DirectionalLight3D.new()

func _ready():
 size=Vector2i(960,734)
 transparent_bg=true
 own_world_3d=true
 render_target_update_mode=SubViewport.UPDATE_DISABLED
 add_child(root3)
 add_child(cam)
 msaa_3d=Viewport.MSAA_2X
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.environment=Environment.new()
 cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 cam.environment.ambient_light_color=Color("e8edff")
 cam.environment.ambient_light_energy=.52
 sun.rotation_degrees=Vector3(-48,-34,0)
 sun.light_color=Color("ffe2b0")
 sun.light_energy=.76
 sun.directional_shadow_max_distance=55
 sun.shadow_bias=.045
 add_child(sun)
 var rim=DirectionalLight3D.new()
 rim.rotation_degrees=Vector3(-25,150,0)
 rim.light_color=Color("9ccdff")
 rim.light_energy=.26
 add_child(rim)
 orbit(0)

func orbit(turn,amount=1.):
 yaw+=turn
 distance=clampf(distance*amount,8.,18.)
 cam.size=distance
 cam.position=Vector3(sin(yaw)*22,19.,cos(yaw)*22)
 cam.look_at(Vector3(0,.46,0))
 render_target_update_mode=SubViewport.UPDATE_ONCE

func shape(mesh,point,tint,parent):
 var item=MeshInstance3D.new()
 item.mesh=mesh
 if !mats.has(tint):
  var material=StandardMaterial3D.new()
  material.albedo_color=Color(tint)
  material.roughness=.95
  mats[tint]=material
 item.material_override=mats[tint]
 parent.add_child(item)
 item.position=point
 return item

func block(point,dimensions,tint,parent=root3):
 if !meshes.has("cube"):meshes.cube=BoxMesh.new()
 var item=shape(meshes.cube,point,tint,parent)
 item.scale=dimensions
 return item

func disk(p,r,h,tint,sides=12):
 var m=CylinderMesh.new()
 m.top_radius=r
 m.bottom_radius=r
 m.height=h
 m.radial_segments=sides
 return shape(m,p,tint,root3)

func model(path,p,w,angle=0.):
 var pivot=Node3D.new()
 root3.add_child(pivot)
 var scene=load("res://"+path+".glb").instantiate()
 pivot.add_child(scene)
 var part=scene.find_children("*","MeshInstance3D",true,false)[0]
 var bounds=(pivot.global_transform.affine_inverse()*part.global_transform)*part.mesh.get_aabb()
 scene.position-=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
 var factor=w/maxf(bounds.size.x,bounds.size.z)
 pivot.scale=Vector3.ONE*factor
 pivot.rotation.y=angle
 pivot.position=p
 return bounds.size.y*factor

func beam(a,b,width,h,color):
 var item=block((a+b)*.5+Vector3.UP*h*.5,Vector3(width,h,a.distance_to(b)),color)
 item.rotation.y=atan2(b.x-a.x,b.z-a.z)

func lane(a,b,w):
 beam(a,b,w+.11,.022,"947353")
 beam(a,b,w,.038,"bd985f")

func place_marker(p,h):
 dots.append(p+Vector3.UP*minf(h+.28,3.65))

var lighting=-1
func skylight(tick,detail):
 var hour=tick%12
 var rain=detail and (tick/12)%7 in [2,5]
 var state=hour+(12 if rain else 0)
 if state==lighting:return
 lighting=state
 var daylight=.5-.5*cos(hour*TAU/12.)
 sun.rotation_degrees=Vector3(-34.-25.*daylight,-45.+60.*sin(hour*TAU/12.),0.)
 sun.light_energy=(.24+.55*daylight)*(.7 if rain else 1.)
 sun.light_color=Color("c4d4ff").lerp(Color("ffe6bb"),daylight)
 cam.environment.ambient_light_color=Color("8fa8df").lerp(Color("f2f2ff"),daylight)
 cam.environment.ambient_light_energy=.5 if !rain else .44
 render_target_update_mode=SubViewport.UPDATE_ONCE

func lot(pos,k,layout):
 var turns=[0,3,1,2]
 return pos.rotated(Vector3.UP,(turns[int(layout[k])]-turns[k])*PI*.5)

func refresh(city,id,tint,paved,detail,pop,layout=PackedFloat32Array([0,1,2,3])):
 var signature=[id,city.slice(0,6),paved,detail,layout,mini(8,int(pop/5))]
 if key==signature:return
 key=signature
 dots.clear()
 people.clear()
 for child in root3.get_children():child.free()
 sun.shadow_enabled=detail
 var rng=RandomNumberGenerator.new()
 rng.seed=734+int(id)
 # Stepped coastline with a lip above the water table.
 disk(Vector3(0,-.71,0),8.03,.25,"19515c",24)
 disk(Vector3(0,-.56,0),7.82,.29,"d1b682",24)
 disk(Vector3(0,-.32,0),7.6,.43,"80664a")
 var turf=disk(Vector3(0,-.12,0),7.56,.24,"869855")
 var grass=ShaderMaterial.new()
 grass.shader=preload("res://earth.gdshader")
 turf.material_override=grass
 for i in 45:
  var pos=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/45.)*rng.randf_range(6.46,7.24)
  var tree=["Resource_PineTree_Group","Resource_Tree1","Rock_Group"][i%3]
  if minf(absf(pos.x),absf(pos.z))>.67:
   model(tree,pos,rng.randf_range(.48,1.14),i*.85)
 for i in 4:
  var dir=Vector3.RIGHT.rotated(Vector3.UP,i*PI/2)
  lane(dir*1.25,dir*7.47,.68 if paved else .45)
  lane(dir*1.95,dir.rotated(Vector3.UP,PI/2)*1.95,.39)
  var corner=dir*5.45
  lane(corner,corner.rotated(Vector3.UP,PI/2),.33)
 disk(Vector3(0,.03,0),1.87,.09,"91714a",16)
 disk(Vector3(0,.08,0),1.57,.06,"aa9368",16)
 var center="TownCenter_FirstAge_Level3" if city[4]==0 else "Temple_SecondAge_Level3"
 var homes=["Houses_FirstAge_1_Level1","Houses_FirstAge_2_Level1","Houses_SecondAge_1_Level3"]
 var markets=["Market_FirstAge_Level1","Market_FirstAge_Level3","Market_SecondAge_Level3"]
 var forts=["Barracks_FirstAge_Level1","Barracks_FirstAge_Level3","Barracks_SecondAge_Level3"]
 var specs=[homes[int(city[0])],"Windmill_FirstAge" if city[1] else "Farm_FirstAge_Level1",markets[int(city[2])],forts[int(city[3])],center]
 for k in 5:
  var p=lot(SITES[k],k,layout) if k<4 else SITES[k]
  var w=[2.46,2.15,2.85,2.72,3.15][k]
  var h=model(specs[k],p+Vector3.UP*(.13 if k==4 else .04),w,[.45,1.,-.65,-.35,.25][k])
  place_marker(p,h)
  if city[5]==k+1:
   for j in 4:
    var d=Vector3.RIGHT.rotated(Vector3.UP,(j+.5)*PI*.5)
    var next=d.rotated(Vector3.UP,PI*.5)
    block(p+d*w*.76+Vector3.UP*.81,Vector3(.085,1.6,.085),"85502a")
    for y in [.38,1.27]:
     beam(p+d*w*.76+Vector3.UP*y,p+next*w*.76+Vector3.UP*y,.063,.1,"ffc868")
 for j in range(3+int(city[0])):
  var pt=[Vector3(-1.48,0,3.9),Vector3(-5.41,0,1.25),Vector3(-2.85,0,5.07),Vector3(-1.51,0,5.58),Vector3(-5.57,0,3.3)][j]
  model(homes[(j+int(city[0]))%3 if city[0]>0 else j%2],lot(pt,0,layout),1.46,.12*j)
 for j in 4:
  var pos=lot(Vector3(-1.67-j*.75,0,-4.8),1,layout)
  block(pos+Vector3.UP*.04,Vector3(.69,.09,2.15),"854d2d").rotation.y=lot(Vector3.FORWARD,1,layout).signed_angle_to(Vector3.FORWARD,Vector3.UP)
  for i in 5:
   block(pos+lot(Vector3(0,.13,(i-2)*.40),1,layout),Vector3(.46,.21,.42),"f4bc50" if j%2 else "c99439")
 model("Storage_SecondAge_Level3" if city[1]==2 else "Storage_FirstAge_Level1",lot(Vector3(-5.44,0,-1.2),1,layout),1.55)
 model("Crate_Stack1",lot(Vector3(4.94,0,2.2),2,layout),1.)
 if city[2]:model("Market_FirstAge_Level1",lot(Vector3(1.3,0,5.35),2,layout),1.7)
 if city[2]==2:model("Storage_SecondAge_Level3",lot(Vector3(5.37,0,1.05),2,layout),1.64)
 if city[3]:
  model("WatchTower_SecondAge_Level3",lot(Vector3(1.4,0,-5.62),3,layout),1.37)
  model("WallTowers_Door_SecondAge",Vector3(0,0,6.36),2.64)
  for x in [-2.38,2.38]:model("Wall_SecondAge",Vector3(x,0,6.36),2.4)
 if city[3]==2:
  model("WatchTower_SecondAge_Level3",lot(Vector3(5.78,0,-1.3),3,layout),1.51)
 if city[4]:model("Wonder_SecondAge_Level3",Vector3(4.26,0,5.03),1.94)
 for j in 4:
  var p=Vector3.RIGHT.rotated(Vector3.UP,PI*.5*j+.12)*5.68
  block(p+Vector3.UP*.85,Vector3(.045,1.7,.045),"684323")
  block(p+Vector3(.23,1.47,0),Vector3(.52,.32,.044),tint)
 for i in int(signature[-1])+2:
  var actor=Node3D.new()
  root3.add_child(actor)
  var citizen=preload("res://Adventurer.glb").instantiate()
  actor.add_child(citizen)
  citizen.scale=Vector3.ONE*.28
  var rig=citizen.find_children("*","Skeleton3D",true,false)[0]
  if i%2:
   block(Vector3(.126,.30,0),Vector3(.022,.60,.022),"49331b",actor)
   block(Vector3(.156,.55,0),Vector3(.097,.082,.021),tint,actor)
  people.append([actor,rig])
 last_frame=-1
 orbit(0)

func animate(clock):
 var frame=int(clock*24.)
 if frame==last_frame:return
 last_frame=frame
 for i in people.size():
  var progress=fposmod(i*.473+clock*.105,1.)
  var p=Vector3(.115 if i%2 else -.115,.04+.018*absf(sin(clock*8+i)),1.94+4.6*absf(2*progress-1))
  people[i][0].position=p.rotated(Vector3.UP,(i%4)*PI*.5)
  people[i][0].rotation.y=(i%4)*PI*.5+(PI if progress<.5 else 0.)
  walker.walk(people[i][1],clock*5.4+i*1.31)
 render_target_update_mode=SubViewport.UPDATE_ONCE
