extends SceneTree
var a
func _initialize():call_deferred("run")
func shot(n):
 a.ttl=0
 a.dirty=true
 for i in 4:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://../docs/"+n+".png")
func run():
 a=load("res://main.tscn").instantiate()
 a.test_run=true
 a.sim.folder="user://civic_test_"
 root.add_child(a)
 a.dispatch("new")
 a.dispatch("task:5")
 await shot("civilization_menu")
 a.dispatch("start")
 assert(a.sim.goal==5 and a.tab==9 and a.paused and a.sim.towns.size()==24)
 assert(a.sim.towns[3]==0 and a.sim.towns[4]==6)
 await shot("camp")
 a.dispatch("milestone:4")
 await shot("requirements")
 a.dispatch("milestone:-1")
 a.sim.fork()
 var milestones=[]
 var old=0
 for day in range(1,121):
  a.dispatch("day")
  assert(a.sim.live.bytes(12)==a.sim.control.bytes(12))
  var v=a.sim.towns
  assert(v.size()>=24 and v[14]+v[15]+v[16]==v[5])
  if v[3]>old:
   old=int(v[3])
   milestones.append(day)
   await shot(["camp","workshop","homes","tribe","crops","society"][old])
  if old==5:break
 assert(a.sim.met and milestones.size()==5)
 print("Civilization stages in elapsed days ",milestones," town ",a.sim.towns)
 var jobs=a.sim.live.get_data(24)
 var shown=[]
 for j in range(0,jobs.size(),4):
  var role=int(jobs[j+2])
  if role in shown or role==0 or (role==1 and jobs[j+3]==0):continue
  shown.append(role)
  a.target=int(jobs[j])
  a.pin=true
  a.unit=156.
  a.dispatch("tab:2")
  await shot(["","axe","builder","farmer"][role])
  assert(a.employer==1 and a.equipped==role)
  a.dispatch("employer")
  assert(a.town_id==1 and a.tab==9)
 assert(shown.size()==3)
 a.sim.step(48)
 await shot("village")
 a.dispatch("priority:2")
 assert(a.sim.towns[18]==2 and a.sim.control.get_data(21)[18]==0)
 a.sim.step(24)
 var live=a.sim.live.bytes(12)
 var lots=a.sim.live.get_data(22)
 assert(lots.size()>=35)
 var ref=a.sim.control.bytes(12)
 assert(a.sim.save(1))
 a.dispatch("priority:1")
 a.sim.step(36)
 assert(a.sim.restore(1))
 assert(a.sim.live.bytes(12)==live and a.sim.control.bytes(12)==ref and a.sim.live.get_data(22)==lots)
 a.dispatch("town:0")
 await shot("harvest")
 a.dispatch("tab:0")
 a.paint(a.field.village.position_of(0))
 assert(a.tab==9 and a.town_id==1)
 a.dispatch("tab:7")
 await shot("chronicle")
 a.dispatch("rewind",true)
 assert(!a.sim.met and a.sim.towns[3]==0 and a.sim.live.get_data(22).size()==5)
 a.sim.live.bytes(10,4,16000,16000,13)
 a.sim.step(12)
 assert(a.sim.towns.is_empty() and a.sim.live.get_data(22).is_empty())
 await shot("flood")
 a.dispatch("tab:7")
 await shot("abandoned")
 print("PASS civilization, milestones, site picking, priorities, paired save, rewind, flood")
 quit()
