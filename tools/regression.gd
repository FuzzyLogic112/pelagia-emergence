extends SceneTree
func _initialize():call_deferred("test")
func test():
 var s=load("res://session.gd").new()
 var path=OS.get_user_data_dir().get_base_dir().path_join("Pelagia Studio/capture_world2.dat")
 if FileAccess.file_exists(path):
  var f=FileAccess.open(path,FileAccess.READ)
  var source=f.get_var(false).world
  var families={}
  for a in source.animals:families[a.sid]=true
  assert(s.import_studio(path))
  assert(s.stats[1]==source.animals.size() and s.stats[2]==families.size())
  print("PASS Studio migration ",s.stats[1]," individuals ",s.stats[2]," families")
  s.step(12)
 s.start(104729,1,12,4)
 assert(s.stats[1]==12 and s.humans[0]==6 and s.humans[2]==0)
 for n in 60:
  s.step(12)
  if s.met:break
 print("Human goal ",s.met," step ",s.stats[0]," population, juveniles, transfers ",s.humans)
 assert(s.met)
 for goal in [1,2,3]:
  s.start(104729,1 if goal==1 else 3,1 if goal==1 else 1600,goal)
  if goal==3:s.live.bytes(11,4,1)
  for i in 200:
   s.step(60)
   if s.met:break
  print("Goal ",goal," ",s.met," at step ",s.stats[0]," living ",s.stats[1]," gen ",s.stats[3])
  assert(s.met)
 var a=load("res://main.tscn").instantiate()
 a.test_run=true
 a.sim.folder="user://qa_emergence_"
 root.add_child(a)
 for action in ["new","task:1","start","pause","day","tab:3","gene:2","plus","compare","tab:4","tab:1","expand","brush:7","radius:1","tab:8","fork","tune:1","shock:1","day","files","save:2","files","load:2","yes","tab:8","rewind","yes","tab:5","live","next","tab:6","tab:7","older","home","options","switch:1","switch:1","back","help","back","resume"]:
  a.dispatch(action)
  await process_frame
 assert(a.stage=="game" and !a.sim.origin.size())
 print("PASS game commands and rewind")
 quit()
