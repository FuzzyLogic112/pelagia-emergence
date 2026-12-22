extends SubViewport
# The world samples shared 3D poses, including three equipped worker poses.
# regardless of population. In the atlas the selected stage is a turntable.
const MODELS=["Frog","Crab","Stegosaurus","Trex","Stag","Horse","Bull","Alpaca","Fox","Wolf","Husky","Adventurer","Adventurer","Adventurer","Adventurer"]
const YAW=[.58,.48,1.15,1.08,.85,1.05,.96,.84,1.08,1.10,1.02,.48,.48,.48,.48]
const TOOLS=["Axe","Hammer_Small","Shovel"]
var workers=[]
var pivots:Array[Node3D]=[]
var rig:Skeleton3D
var stride=0.
var angle=0.
var selected=-1
var clips:Array[AnimationPlayer]=[]
var arms=[]
var visible_last=false

func _ready():
 size=Vector2i(1024,1024)
 transparent_bg=true
 own_world_3d=true
 render_target_update_mode=UPDATE_DISABLED
 var camera=Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=12.
 camera.position.z=12.
 camera.environment=Environment.new()
 camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 camera.environment.ambient_light_color=Color("dce9ff")
 camera.environment.ambient_light_energy=1.16
 add_child(camera)
 for side in [1,-1]:
  var light=DirectionalLight3D.new()
  light.rotation_degrees=Vector3(-42.,36. if side==1 else -134.,0.)
  light.light_color=Color("ffefd8") if side==1 else Color("bcdcff")
  light.light_energy=1.52 if side==1 else .88
  add_child(light)
 for i in MODELS.size():mount(i)

func mount(i):
 var pivot=Node3D.new()
 add_child(pivot)
 pivots.append(pivot)
 var scene=load("res://"+MODELS[i]+".glb").instantiate()
 pivot.add_child(scene)
 var bounds
 for part in scene.find_children("*","MeshInstance3D",true,false):
  var box=part.global_transform*part.mesh.get_aabb()
  bounds=box if bounds==null else bounds.merge(box)
 # Two imported meshes carry an extra root scale in their bind bounds.
 if i in [2,3]:
  var factor=2. if i==2 else 3.
  bounds=AABB(bounds.position/factor,bounds.size/factor)
 if MODELS[i]=="Adventurer":
  # The modular backpack's unskinned bounds extend below the feet.
  bounds=AABB(Vector3(-.84,0,-.32),Vector3(1.68,1.86,.64))
  var skeleton=scene.find_children("*","Skeleton3D",true,false)[0]
  if i>=12:
   var item=load("res://"+TOOLS[i-12]+".glb").instantiate()
   scene.add_child(item)
   item.scale=Vector3.ONE*[.235,.18,.295][i-12]
   var local=scene.global_transform.affine_inverse()*skeleton.global_transform
   workers.append([skeleton,item,skeleton.find_bone("Hand.R"),local])
  else:rig=skeleton
  for side in (["L","R"] if i==11 else []):
   for joint in ["UpperArm","LowerArm","UpperLeg","LowerLeg","Foot"]:
    var bone=rig.find_bone(joint+"."+side)
    var parent=rig.get_bone_parent(bone)
    var axes=(rig.global_transform*rig.get_bone_global_rest(parent)).basis.orthonormalized().inverse()
    arms.append([bone,axes,rig.get_bone_rest(bone).basis.get_rotation_quaternion()])
 else:
  var player=scene.find_children("*","AnimationPlayer",true,false)[0]
  clips.append(player)
  for clip in player.get_animation_list():
   if clip.ends_with("Idle" if i==0 else "Walk"):
    player.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
    player.play(clip)
    player.seek(.037*i,true)
    player.advance(0.)
    player.speed_scale=.78
    break
 scene.position-=bounds.get_center()
 pivot.scale=Vector3.ONE*(2.52/bounds.size[bounds.get_longest_axis_index()])
 pivot.position=Vector3((i%4-1.5)*3.,(1.5-i/4)*3.,0.)
 face(i,0.)

func face(i,offset):
 pivots[i].basis=Basis(Vector3.RIGHT,.22)*Basis(Vector3.UP,YAW[i]+offset)*Basis.from_scale(pivots[i].scale)

# Rotate around anatomical axes in the model's rest frame. Arms and legs
# counter-swing. The trailing shin bends on the recovery half of each stride.
func walk(person,phase,tool=-1):
 for side in 2:
  var sign_dir=1. if side==0 else -1.
  var swing=sin(phase)*sign_dir
  var knee=maxf(0.,-cos(phase)*sign_dir)
  for j in 5:
   var part=arms[side*5+j]
   var axes=part[1]
   var pitch=[.34*swing,-.24,-.40*swing-.18*knee,.72*knee,-.26*knee][j]
   if tool>=0 and side==1:
    if j==0:pitch=-.32+.12*swing
    if j==1:pitch=-.88-.14*swing
   var pose=Quaternion(axes*Vector3.RIGHT,pitch)
   if j==0:pose*=Quaternion(axes*Vector3.BACK,-1.4*sign_dir)
   person.set_bone_pose_rotation(part[0],pose*part[2])
 if tool>=0:
  var mount=workers[tool]
  var hand=mount[3]*person.get_bone_global_pose(mount[2])
  var wrist=hand.origin+hand.basis.y.normalized()*.088
  mount[1].position=wrist+Vector3(-.018,0.,.024)
  mount[1].rotation=Vector3(.18+.18*sin(phase),-.32,.32 if tool!=2 else -.3)

func refresh(enabled,moving,focus_id,delta):
 if !enabled:
  render_target_update_mode=UPDATE_DISABLED
  visible_last=false
  return
 if selected!=focus_id:
  visible_last=false
  if selected>=0:face(selected,0.)
  selected=focus_id
  angle=0.
 if selected>=0:face(selected,angle)
 for player in clips:player.active=moving
 if moving:stride+=delta*5.4
 walk(rig,stride)
 for k in workers.size():walk(workers[k][0],stride+1.7*k,k)
 render_target_update_mode=UPDATE_ALWAYS if moving else (UPDATE_ONCE if !visible_last else UPDATE_DISABLED)
 visible_last=true
