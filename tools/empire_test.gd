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
 await press("empire")
 assert(a.imperial_open and a.candidates.size()>0)
 await shot("imperium")
 await press("emp_scale")
 await press("picksite")
 await press("charter:1")
 await shot("imperium_touch")
 a.sim.fork()
 await press("colonize")
 assert(a.own.size()==1 and a.provinces[0][4]==1)
 await press("road15")
 await press("province_up")
 assert(a.provinces[0][5]==2 and a.provinces[0][7]==1)
 await shot("province")
 await press("city")
 await press("relocate")
 await press("district:2")
 assert(a.sim.live.get_data(33,1)[11]==2)
 a.sim.step(30)
 a.dirty=true
 await shot("replanned")
 a.dispatch("rewind",true)
 await frames()
 assert(a.sim.live.get_data(35).is_empty())
 a.dispatch("map")
 await press("empire")
 await press("empire_cycle:1")
 await press("colonize")
 await press("empire_cycle:-1")
 await press("edict_page:2")
 await press("estate:2")
 await press("policy15")
 assert(a.empire_data[1]==2)
 await shot("law")
 a.dispatch("edict:4:2",true)
 await press("edict_page:1")
 for k in 3:
  await press("corps:"+str(k))
  await press("march")
 a.dispatch("day")
 a.dispatch("day")
 await shot("legions")
 assert(a.empire_data[16]==13)
 var battle=a.campaign_progress()
 assert(battle[1]==3 and battle[0]>20)
 print("BATTLE ",battle)
 assert(a.sim.save(1))
 var state=a.sim.live.bytes(12)
 a.dispatch("day")
 assert(a.sim.restore(1) and a.sim.live.bytes(12)==state)
 for k in 5:a.dispatch("day")
 await press("edict_page:3")
 assert(a.banners[2][2]==1 and a.own.size()==1)
 await shot("suzerain")
 await press("empire_cycle:1")
 await shot("tribute")
 a.dispatch("city")
 a.dispatch("ledger:3")
 await shot("chronicles")
 a.dispatch("tab:7")
 await shot("events15")
 print("PASS Empire UI, scaling, construction, transport, rearrangement, laws, 3 armies, save, victory, subjects and rewind")
 quit()
