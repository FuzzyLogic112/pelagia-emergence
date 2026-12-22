extends SceneTree
var a
func _initialize():call_deferred("run")
func wait_frames():
 for i in 4:await process_frame

func shot(label):
 a.ttl=0
 await wait_frames()
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://../docs/"+label+".png")

func tap(x,y):
 for state in [true,false]:
  var e=InputEventScreenTouch.new()
  e.index=0
  e.pressed=state
  e.position=Vector2(x,y)
  a._input(e)
 await wait_frames()

func run():
 a=load("res://main.tscn").instantiate()
 a.test_run=true
 a.sim.folder="user://city_qa_"
 root.add_child(a)
 a.dispatch("kingdoms")
 await wait_frames()
 await tap(456,756)
 assert(a.city_open and a.city_data.size()==29)
 await shot("city")
 var initial=a.model_view.yaw
 await tap(199,849)
 assert(initial!=a.model_view.yaw)
 await tap(328,855)
 a.sim.fork()
 await tap(1172,832)
 assert(a.city_data[5]==1 and a.sim.control.get_data(30,1)[5]==0)
 await shot("works")
 a.dispatch("day")
 var state=a.sim.live.bytes(12)
 assert(a.sim.save(1))
 a.dispatch("day")
 assert(a.sim.restore(1) and a.sim.live.bytes(12)==state)
 a.dispatch("day")
 a.dispatch("day")
 await wait_frames()
 assert(a.city_data[0]==1 and a.city_data[5]==0)
 a.dispatch("map")
 a.dispatch("edict:2:2")
 a.dispatch("edict:6:2")
 a.dispatch("edict:3:2")
 a.dispatch("freight:2")
 await wait_frames()
 print("Initial route ",a.corridor," stores ",a.sim.nations[4]," ",a.sim.nations[6])
 await tap(1088,833)
 assert(a.corridor[3] and a.corridor[5]>0)
 a.dispatch("day")
 await shot("freight")
 await tap(1331,829)
 assert(!a.corridor[5] and a.corridor[4])
 await tap(1200,830)
 assert(a.corridor[5]>0 and !a.corridor[4])
 a.dispatch("map")
 await shot("highroads")
 a.dispatch("city")
 for k in [1,2,3,4,0,1,2,3]:
  for j in 60:
   var u=a.sim.live.get_data(30,1)
   var n=a.sim.nations
   if !u[5] and n[4]>=u[14+k*3] and n[6]>=u[15+k*3]:break
   a.dispatch("day")
  a.dispatch("district:"+str(k))
  a.dispatch("commission:"+str(k))
  var work=a.sim.live.get_data(30,1)
  print("District ",k," day ",a.sim.stats[0]/12," ",a.announce)
  assert(work[5]==k+1)
  for j in int(work[6]):a.dispatch("day")
 await wait_frames()
 assert(a.city_data[4]==1 and a.city_data[3]==2)
 a.dispatch("district:4")
 await shot("imperial")
 a.dispatch("ledger:2")
 await shot("estates")
 var sum_people=0
 for i in range(9,14):sum_people+=a.city_data[i]
 assert(sum_people==a.sim.nations[3])
 a.dispatch("ledger:3")
 await shot("city_book")
 assert(a.city_record.size()>0)
 a.dispatch("tab:7")
 await shot("city_history")
 a.dispatch("rewind",true)
 assert(!a.sim.live.get_data(30,1)[4])
 print("PASS 3D urban view, touch, all district tiers, empire, road upgrade, closure, restoration and rewind")
 quit()
