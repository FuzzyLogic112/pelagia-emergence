extends SceneTree
var a
func _initialize():call_deferred("run")
func shot(n):
 a.ttl=0
 a.dirty=true
 for i in 4:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://../docs/"+n+".png")

func finger(id,x,y,pressed):
 var e=InputEventScreenTouch.new()
 e.position=Vector2(x,y)
 e.index=id
 e.pressed=pressed
 a._input(e)

func move_finger(id,x,y):
 var e=InputEventScreenDrag.new()
 e.position=Vector2(x,y)
 e.index=id
 a._input(e)

func tap(x,y):
 finger(0,x,y,true)
 finger(0,x,y,false)
 await process_frame
 await process_frame

func run():
 a=load("res://main.tscn").instantiate()
 a.test_run=true
 a.sim.folder="user://strategy_test_"
 root.add_child(a)
 a.last_save=""
 await shot("home")
 await tap(247,370)
 assert(a.sim.goal==6 and a.tab==10 and a.paused)
 assert(a.sim.nations.size()==72 and a.sim.relations.size()==24)
 assert(a.nation_id==1 and a.partner_id==2)
 print("OPEN ",a.sim.nations)
 await shot("dominion")
 var initial=a.unit
 finger(0,300,350,true)
 finger(1,500,350,true)
 move_finger(1,700,350)
 finger(1,700,350,false)
 finger(0,300,350,false)
 assert(is_equal_approx(a.unit,initial*2) and a.nation_id==1)
 var point=a.focus
 finger(0,589,395,true)
 move_finger(0,665,345)
 finger(0,665,345,false)
 assert(a.focus!=point)
 a.dispatch("overview")
 a.pick_realm(a.capital(48))
 assert(a.nation_id==3)
 a.dispatch("realm:1")
 a.sim.fork()
 await tap(1171,655)
 assert(a.sim.nations[15]==1 and a.sim.control.get_data(25)[15]==0)
 await tap(1335,239)
 await tap(1055,503)
 assert(a.council==2 and a.sim.nations[13]==1)
 a.dispatch("day")
 await shot("research")
 await tap(670,758)
 assert(a.council_zoom)
 await shot("large_research")
 await tap(305,811)
 assert(!a.council_zoom)
 assert(a.sim.nations[11]>0)
 var progress=a.sim.nations[11]
 a.dispatch("edict:1:0")
 assert(a.sim.live.get_data(29)[2]==progress)
 a.dispatch("edict:1:1")
 await tap(1176,242)
 await tap(1035,518)
 assert(a.council==1 and a.sim.relations[2]==1)
 await tap(1035,587)
 await tap(1294,517)
 assert(a.sim.relations[2]==2)
 await shot("treaty")
 await tap(1305,326)
 assert(a.partner_id==3)
 await tap(1033,652)
 assert(a.dialog=="confirm" and a.sim.relations[10]==0)
 a.dispatch("back")
 assert(a.sim.relations[10]==0)
 a.dispatch("edict:4:3")
 a.dispatch("yes")
 assert(a.sim.relations[10]==3)
 a.dispatch("day")
 await shot("campaign")
 assert(a.sim.save(1))
 var before=a.sim.live.bytes(12)
 var reference=a.sim.control.bytes(12)
 a.dispatch("edict:5:3")
 assert(a.sim.relations[10]==4)
 assert(a.sim.restore(1))
 assert(a.sim.live.bytes(12)==before and a.sim.control.bytes(12)==reference)
 a.dispatch("edict:5:3")
 a.sim.step(12*29)
 print("DAY 32 ",a.sim.nations," treaties ",a.sim.relations," goal ",a.sim.met)
 await shot("kingdoms")
 assert(a.sim.met and a.sim.nations[12]>0)
 a.dispatch("edict:8:0")
 assert(a.sim.live.get_data(29)[0]==0)
 a.dispatch("tab:7")
 await shot("diplomatic_log")
 a.dispatch("rewind",true)
 assert(!a.sim.met and a.sim.stats[0]==0 and a.sim.relations[2]==0)
 a.dispatch("visit")
 assert(a.tab==9 and a.town_id==1)
 a.dispatch("task:5")
 a.dispatch("start",true)
 a.dispatch("tab:10")
 await shot("waiting_for_nations")
 assert(!a.nation_id)
 a.sim.step(12*50)
 a.dirty=true
 await shot("first_country")
 assert(a.nation_id>0)
 print("PASS strategy, touch, diplomacy, trade, research, war, truce, restoration, rewind and sovereignty")
 quit()
