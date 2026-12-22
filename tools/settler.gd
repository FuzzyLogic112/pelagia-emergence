extends SceneTree
func _initialize():call_deferred("run")
func run():
 var s=load("res://session.gd").new()
 s.start(104729,1,1,1)
 var recorded={}
 for i in 1500:
  s.step(12)
  for j in range(0,s.towns.size(),s.TOWN_STRIDE):
   var stage=int(s.towns[j+3])
   if !recorded.has(stage):
    recorded[stage]=s.stats[0]
    print("Sole founder, new milestone ",stage," by tick ",s.stats[0]," residents ",s.towns[j+4]," tools ",s.towns[j+6])
 var forms=s.live.get_data(18)
 for i in 24:assert(forms[i*6+4]==0)
 assert(forms[23*6+3]>0)
 print("PASS no introduction. Town milestones ",recorded)
 quit()
