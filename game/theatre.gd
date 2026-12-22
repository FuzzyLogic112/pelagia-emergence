extends "res://capital.gd"
# A single on-demand stage for the suburban plan and the battlefield.
var mode=0
var highlighted=-1
var tile_marker
var units=[]
var horses=[]
var flights=[]
var flags=[]
var arm
var stone
var last_time=0.
var drift=true
var reduced=false
var duel=false
var battle_score=0.
var active_stance=0

func lookout(turn=0.,zoom=1.):
 if mode==5:
  yaw+=turn
  distance=clampf(distance*zoom,13.,25.)
  cam.size=distance
  cam.position=Vector3(16*sin(yaw),27,16*cos(yaw))
  cam.look_at(Vector3.ZERO)
 else:
  yaw=clampf(yaw+turn,-1.1,1.1)
  distance=clampf(distance*zoom,8.,21.)
  cam.size=distance
  var angle=yaw+(.085*sin(last_time*.42) if drift else 0.)
  var target=Vector3(clampf(battle_score*.014,-1.4,1.4),.95,0)
  cam.position=target+Vector3(sin(angle)*21,12,cos(angle)*21)
  cam.look_at(target)
 render_target_update_mode=UPDATE_ONCE

func reset_camera():
 yaw=.30 if mode==5 else -.44
 distance=19.4 if mode==5 else 14.6
 drift=true
 lookout()

func tile_pos(k):
 return Vector3((k%7-3)*2.05,0,(k/7-3)*2.05)

func tile_at(point):
 var ray=cam.project_ray_normal(point)
 var hit=Plane(Vector3.UP,.04).intersects_ray(cam.project_ray_origin(point),ray)
 if hit==null:return -1
 var i=roundi(hit.x/2.05)+3
 var j=roundi(hit.z/2.05)+3
 return j*7+i if i>=0 and i<7 and j>=0 and j<7 else -1

func mark(k):
 highlighted=k
 if mode==5 and is_instance_valid(tile_marker):
  tile_marker.visible=k>=0
  if k>=0:tile_marker.position=tile_pos(k)
  render_target_update_mode=UPDATE_ONCE

func terrain(radius):
 var turf=disk(Vector3(0,-.16,0),radius,.3,"798755",40)
 var material=ShaderMaterial.new()
 material.shader=preload("res://earth.gdshader")
 turf.material_override=material

func standard(at,col):
 block(at+Vector3(0,1.38,0),Vector3(.06,2.76,.06),"62482d")
 var mast=Node3D.new()
 root3.add_child(mast)
 mast.position=at+Vector3(0,2.22,0)
 block(Vector3(.53,0,0),Vector3(1.06,.63,.045),col,mast)
 block(Vector3(.15,0,0),Vector3(.08,.635,.06),"f8ce83",mast)
 block(Vector3(.63,0,0),Vector3(.26,.26,.06),"ffeaca",mast).rotation.z=PI*.25
 flags.append(mast)

func layout(plan,col):
 terrain(10.9)
 disk(Vector3(0,-.53,0),11.2,.6,"8a7147",40)
 for j in 36:
  var d=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/36.)
  var p=d*(9.5+.4*cos(j))
  if maxf(absf(p.x),absf(p.z))>8:
   model("Resource_PineTree_Group" if j%4 else "Rock_Group",p,1.1+.28*sin(j),j)
 for i in 49:
  var p=tile_pos(i)
  var kind=int(plan[i+17])
  var active=plan[66+i]>0
  var fill=["53785e","587f60","627f55","5e7b5d"][(i*7+i/7)%4]
  if kind>0:fill="ad9059" if active else "8c5744"
  block(p,Vector3(1.97,.07,1.97),fill)
  if !kind and !reduced:
   for j in (i*7%3)+1:
    var offset=Vector3(sin(i*13.1+j*2.3)*.65,.051,cos(i*2.8+j*9.1)*.72)
    block(p+offset,Vector3(.15,.035,.055),"778956" if j%2 else "41644b").rotation.y=i+j
  if kind==1:
   for dir in [-7,7,-1,1]:
    var q=i+dir
    if q>=0 and q<49 and abs(i%7-q%7)<2 and plan[17+q]:
     lane(p+Vector3.UP*.055,(p+tile_pos(q))*.5+Vector3.UP*.055,.62)
   block(p+Vector3.UP*.06,Vector3(.72,.08,.72),"d4b67c")
  if kind>=2:
   var asset=["","","Houses_SecondAge_1_Level3","Farm_FirstAge_Level1_Wheat","Market_SecondAge_Level3","Wall_SecondAge","WatchTower_SecondAge_Level3","TownCenter_SecondAge_Level3"][kind]
   var angle=0.
   if kind==5 and ((i>=7 and plan[17+i-7]==5) or (i<42 and plan[17+i+7]==5)):angle=PI*.5
   model(asset,p+Vector3.UP*.04,2.06 if kind==5 else 1.86,angle)
   if !active:block(p+Vector3(0,.16,.81),Vector3(1.4,.14,.12),"f4876a")
 standard(Vector3(.83,0,.84),col)
 tile_marker=Node3D.new()
 root3.add_child(tile_marker)
 for j in 4:
  var d=Vector3.RIGHT.rotated(Vector3.UP,j*PI*.5)
  block(d*.98+Vector3.UP*.11,Vector3(.09,.16,2.06) if j%2==0 else Vector3(2.06,.16,.09),"ffcf50",tile_marker)
 mark(highlighted)

func soldier(p,side,kind,col,phase):
 var unit=Node3D.new()
 root3.add_child(unit)
 unit.position=p
 unit.rotation.y=side*PI*.5
 var shade=disk(Vector3.ZERO,.42,.02,"4b503a",12)
 shade.reparent(unit,false)
 shade.position=Vector3(0,.047,0)
 shade.scale=Vector3(.92,.6,1.9 if kind==1 else .72)
 var mount=Node3D.new()
 unit.add_child(mount)
 if kind==1:
  var horse=preload("res://Horse.glb").instantiate()
  unit.add_child(horse)
  var mesh=horse.find_children("*","MeshInstance3D",true,false)[0]
  var bounds=(unit.global_transform.affine_inverse()*mesh.global_transform)*mesh.mesh.get_aabb()
  var s=2.36/maxf(bounds.size.z,bounds.size.x)
  horse.scale*=s
  horse.position-=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*s
  var player=horse.find_children("*","AnimationPlayer",true,false)[0]
  for clip in player.get_animation_list():
   if clip.ends_with("Run") or clip.ends_with("Gallop") or clip.ends_with("Walk"):
    player.play(clip)
    player.pause()
    horses.append([player,phase,player.get_animation(clip).length])
    break
  mount.position=Vector3(0,.64,-.21)
 var actor=preload("res://Adventurer.glb").instantiate()
 mount.add_child(actor)
 actor.scale=Vector3.ONE*.68
 var rig=actor.find_children("*","Skeleton3D",true,false)[0]
 block(Vector3(0,1.16,0),Vector3(.43,.23,.44),"516070",mount)
 block(Vector3(0,1.28,0),Vector3(.12,.14,.33),col,mount)
 block(Vector3(0,.69,-.20),Vector3(.50,.63,.08),col,mount)
 var shield=block(Vector3(-.19,.64,.29),Vector3(.51,.68,.09),col,mount)
 shield.rotation.x=-.12
 block(Vector3(-.19,.65,.353),Vector3(.085,.59,.05),"ffda92",mount)
 var weapon=block(Vector3(.31,1.02,.35),Vector3(.043,1.95,.045),"62452c",mount)
 weapon.rotation.x=.7 if kind==1 else .19
 if kind==2:
  weapon.scale.y=1.15
  for dx in [-1,1]:
   block(Vector3(.31,1.02+dx*.26,.46),Vector3(.047,.63,.047),"f2c77f",mount).rotation.x=-.45*dx
 else:
  block(weapon.position+weapon.basis.y.normalized()*.98,Vector3(.10,.23,.1),"eeeecc",mount).rotation.x=weapon.rotation.x
 units.append([unit,rig,p,side,kind,phase,mount])

func siege():
 var base=Vector3(-5.4,.25,3.32)
 for j in [-1,1]:
  block(base+Vector3(0,.24,j*.58),Vector3(2.1,.22,.16),"5b3824")
  block(base+Vector3(.25,.74,j*.5),Vector3(.18,1.25,.17),"9a653a")
  for i in [-1,1]:
   disk(base+Vector3(i*.69,.1,j*.68),.36,.21,"593623",12).rotation.x=PI*.5
 block(base+Vector3(.25,1.24,0),Vector3(.24,.25,1.35),"51372b")
 arm=Node3D.new()
 root3.add_child(arm)
 arm.position=base+Vector3(.25,1.24,0)
 block(Vector3(-.65,0,0),Vector3(2.55,.15,.19),"ac763d",arm)
 block(Vector3(-1.81,0,0),Vector3(.53,.22,.57),"67472c",arm)
 stone=disk(Vector3.ZERO,.23,.37,"484752",9)

func battlefield(col,enemy_color,muster):
 terrain(28)
 lane(Vector3(-12,0,.2),Vector3(15,0,-.2),2.4)
 lane(Vector3(-1,0,-14),Vector3(2,0,14),1.35)
 for i in 34:
  var x=fmod(13.17*i,24.)-12
  var z=-7.-fmod(7.63*i,6.)
  model("Resource_PineTree_Group" if i%3 else "Resource_Tree1",Vector3(x,0,z),1.7+sin(i)*.6,i)
 for j in [-1,1]:
  for i in 3:
   model("Wall_SecondAge",Vector3(6.35,0,j*(2.7+2.4*i)),2.55,PI*.5)
  model("WatchTower_SecondAge_Level3",Vector3(6.2,0,j*4.75),2.36)
  standard(Vector3(5.63,0,j*2.1),enemy_color)
  model("Houses_SecondAge_1_Level3",Vector3(9.,0,j*2.95),2.54)
 model("WallTowers_Door_SecondAge",Vector3(6.35,0,0),3.2,PI*.5)
 model("Temple_SecondAge_Level3",Vector3(10.5,0,-.23),3.55)
 for side in [1,-1]:
  var ink=col if side==1 else enemy_color
  standard(Vector3(-side*3.63,0,1.9*side),ink)
  var count=3 if reduced else 5
  for j in count:
   soldier(Vector3(-1.38*side,0,(j-(count-1)*.5)*1.17),side,0,ink,j*.88)
  if side<0 or muster[2] or !duel:
   for j in (1 if reduced else 3):
    soldier(Vector3(-3.4*side,0,(j-1)*1.05),side,2,ink,1.2*j)
    var arrow=block(Vector3.ZERO,Vector3(.85,.055,.055),"f7c278")
    flights.append([arrow,side,j])
  if side>0 and (!duel or muster[1]):
   for j in (1 if reduced else 2):
    soldier(Vector3(-4.85-j*1.28,0,-3.42-j*1.12),side,1,ink,j*1.27)
 if !duel or active_stance==2:siege()
 if !reduced:
  for i in 55:
   var p=Vector3(fposmod(i*1.47,17.)-8.5,.015,2.4+fposmod(i*3.73,4.8))
   if abs(p.x-.1*p.z)<1.3:continue
   block(p,Vector3(.05,.14,.07),"776c36" if i%4 else "ab9548").rotation.z=.35
   block(p+Vector3(.06,0,0),Vector3(.04,.21,.06),"446235").rotation.z=-.4
 for j in 12:
  var p=Vector3(fmod(7.32*j,15.)-7.5,0,6.+sin(j)*1.4)
  model("Rock_Group" if j%3 else "Resource_PineTree_Group",p,.73+.44*cos(j),j)

func prepare(which,width,plan,first,second,orders,advantage,detail):
 var live=orders[5]>0
 var muster=[orders[15]>0,orders[16]>0,orders[17]>0]
 var signature=[which,width,first,detail,plan.slice(17,66) if which==5 else [second,live,muster,plan[11]]]
 battle_score=advantage
 if key==signature:return
 key=signature
 var changed=mode!=which
 mode=which
 reduced=!detail or width<800
 duel=live
 active_stance=int(plan[11])
 size=Vector2i(int(width),690)
 units.clear()
 horses.clear()
 flights.clear()
 flags.clear()
 tile_marker=null
 stone=null
 arm=null
 for child in root3.get_children():child.free()
 sun.shadow_enabled=!reduced
 sun.rotation_degrees=Vector3(-54.,-47.,0)
 sun.light_energy=.62
 cam.environment.ambient_light_color=Color("c8d8eb")
 cam.environment.ambient_light_energy=.42
 msaa_3d=Viewport.MSAA_DISABLED if reduced else Viewport.MSAA_2X
 if mode==5:layout(plan,first)
 else:battlefield(first,second,muster)
 if changed:reset_camera()
 else:lookout()
 last_frame=-1
 advance(last_time)

func advance(clock):
 var frame=int(clock*(18 if reduced else 30))
 if frame==last_frame:return
 last_frame=frame
 last_time=clock
 for k in flags.size():flags[k].rotation.y=.3*sin(clock*3.7+k)
 if mode==5:
  render_target_update_mode=UPDATE_ONCE
  return
 for data in units:
  var kind=data[4]
  var phase=clock*6.+data[5]
  var advance_x=.46+.38*sin(phase*.55)
  if kind==1:advance_x=2.35-2.25*cos(fmod(clock,5.)*TAU/5.)
  if kind==2:advance_x=.11
  if kind==0 and active_stance==1 and data[3]>0:advance_x*=.24
  data[0].position=data[2]+Vector3(advance_x*data[3]+battle_score*.011,0,0)
  walker.walk(data[1],phase if kind==0 and (active_stance!=1 or data[3]<0) else .1)
  if kind==1:data[6].position.y=.64+.042*cos(clock*9.+data[5])
 for data in horses:data[0].seek(fposmod(clock*1.55+data[1],data[2]),true)
 for data in flights:
  var u=fposmod(clock*.76+data[2]*.21+.2*data[1],1.)
  var arrow=data[0]
  arrow.position=Vector3((u*6.2-3.18)*data[1],1.+8.6*u*(1.-u),(data[2]-1)*1.2)
  arrow.rotation.z=atan2(8.6*(1.-2.*u),6.2*data[1])
 if is_instance_valid(arm):
  var u=fposmod(clock*.31,1.)
  arm.rotation.z=-.05-1.28*smoothstep(.05,.15,u)+1.28*smoothstep(.65,1.,u)
  var arc=clampf((u-.15)*1.42,0.,1.)
  stone.position=arm.position+Vector3(-1.8,.25,0).rotated(Vector3.BACK,arm.rotation.z) if u<.15 else Vector3(-5.38+11.6*arc,3.36+12.*arc*(1.-arc)-arc*2.1,3.32-arc*2.5)
  stone.visible=u<.85
 lookout()
