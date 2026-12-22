extends SceneTree
var a
func _initialize():call_deferred("run")
func frames():
 for i in 3:await process_frame

func press(cmd):
 await frames()
 for hit in a.hits:
  if hit[1]!=cmd:continue
  for down in [true,false]:
   var e=InputEventScreenTouch.new()
   e.position=hit[0].get_center()
   e.index=0
   e.pressed=down
   a._input(e)
  await frames()
  return
 print("missing ",cmd," ",a.announce)
 quit(1)

func shot(label):
 a.ttl=0
 await frames()
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://../docs/"+label+".png")

func run():
 a=load("res://main.tscn").instantiate()
 a.test_run=true
 a.sim.folder="user://empire_check_"
 root.add_child(a)
 await press("kingdoms")
 await press("royal:4")
 assert(a.royal_open() and a.court.size()==115)
 await shot("throne")
 await press("found")
 await press("heir:1")
 await press("appoint")
 assert(a.court[3]==2)
 await press("royal:5")
 for tile in [10,26,30]:
  var point=a.theatre.cam.unproject_position(a.theatre.tile_pos(tile)+Vector3.UP*.04)+Vector2(0,100)
  for down in [true,false]:
   var e=InputEventScreenTouch.new()
   e.position=point
   e.index=0
   e.pressed=down
   a._input(e)
  await frames()
  assert(a.plot_id==tile)
  await press("tool:"+str(3 if tile==10 else 2 if tile==26 else 4))
  await press("construct")
 assert(a.court[12]==3 and a.court[14]==1.25)
 await shot("suburb")
 await press("emp_scale")
 await press("royal:4")
 for i in 4:await press("day")
 assert(a.court[7]==1 and a.court[8]==4)
 assert(a.sim.save(4))
 await shot("crisis")
 await press("resolve:2")
 assert(a.court[7]==0 and a.court[5]==68)
 var decided=a.sim.live.bytes(12)
 a.dispatch("load:4",true)
 await frames()
 await press("royal:4")
 await press("resolve:2")
 assert(a.sim.live.bytes(12)==decided)
 for i in 8:a.dispatch("day")
 await frames()
 await press("handover")
 assert(a.court[1]==2 and a.court[4]==2 and a.court[5]>=65)
 await shot("dynasty")
 await press("royal:6")
 await shot("training")
 assert(a.theatre.units.size()>=8)
 a.dispatch("edict:4:2",true)
 await frames()
 await press("royal:1")
 for k in 3:
  await press("corps:"+str(k))
  await press("march")
 await press("royal:6")
 await press("tactic:2")
 await press("order")
 assert(a.court[11]==2 and is_instance_valid(a.theatre.arm))
 await press("day")
 await shot("battlefield")
 await press("still")
 var old=a.theatre.last_time
 await frames()
 assert(old==a.theatre.last_time)
 await press("emp_scale")
 await shot("battlefield_zoom")
 await press("still")
 for i in 21:a.dispatch("day")
 await frames()
 assert(!a.empire_data[5] and a.court[11]==0)
 await shot("settlement")
 a.dispatch("tab:7")
 await frames()
 print("PASS dynasty, grid touch, active yields, crisis replay, succession, battle, reduced motion, demobilisation")
 quit()
