extends RefCounted
const Core=preload("res://engine.gd")
var live=Core.new()
var control=Core.new(1)
var origin=PackedByteArray()
var stats:PackedFloat32Array
var ref_stats:PackedFloat32Array
var humans=PackedFloat32Array()
var nations=PackedFloat32Array()
var relations=PackedFloat32Array()
const NATION=24
const PAIR=8
var towns=PackedFloat32Array()
const TOWN_STRIDE=24
var goal=0
var met=false
var branch_met=false
var split=0
var autosave=false
var folder="user://ocean_"

func start(seed_id,size_id,number,task):
 goal=task
 met=false
 finish()
 live.bytes(0,seed_id,number,size_id,4 if task==5 else task)
 refresh()

func refresh():
 stats=live.get_data(2)
 towns=live.get_data(21)
 nations=live.get_data(25)
 relations=live.get_data(26)
 if goal==6 and stats[0]>=30*12:
  for k in range(0,relations.size(),PAIR):
   if relations[k+2]==2:met=true
 if goal==5:
  for j in range(0,towns.size(),TOWN_STRIDE):
   if towns[j+3]==5:met=true
 if origin.size():ref_stats=control.get_data(2)
 if goal==4:
  humans=live.get_data(20)
  if humans[0]>=10 and humans[2]>0:met=true
 if (goal==1 and stats[3]>=25) or (goal==2 and stats[6]>=10 and stats[2]>=5) or (goal==3 and stats[0]>=360 and stats[1]>=500):
  met=true

func fork():
 branch_met=met
 origin=live.bytes(12)
 split=int(stats[0])
 control.load_blob(origin)
 refresh()

func finish():
 origin.clear()
 split=0

func rewind():
 if origin.size() and live.load_blob(origin):
  met=branch_met
  finish()
  refresh()

func step(n):
 live.bytes(1,n)
 if origin.size():control.bytes(1,n)
 refresh()

func path(slot):return folder+str(slot)+".pel"

func import_studio(filename):
 var f=FileAccess.open(filename,FileAccess.READ)
 if !f or f.get_length()>67108864:return false
 var old=f.get_var(false)
 if !(old is Dictionary) or old.get("version",0)!=1:return false
 var w=old.get("world",{})
 if !(w is Dictionary) or !w.has_all(["w","h","animals","land","algae","day","temp","mut","growth","seed"]):return false
 if !(w.animals is Array) or w.w*w.h!=w.land.size() or w.land.size()!=w.algae.size():return false
 var raw=PackedFloat32Array([w.w,w.h,w.animals.size(),w.seed,w.temp,w.day*12,w.mut/16.,w.growth/100.])
 var depths=[.88,.24,.37,.65,.58,.23,.91,.34,0.]
 for i in w.land.size():
  if w.land[i]<0 or w.land[i]>=depths.size():return false
  raw.append(depths[w.land[i]])
  raw.append(w.algae[i])
 for animal in w.animals:
  if !(animal is Dictionary) or !animal.has_all(["p","sid","gen","facing","e","age","g"]) or animal.g.size()<21:return false
  raw.append_array(PackedFloat32Array([animal.p.x,animal.p.y,animal.sid,animal.gen,animal.facing,animal.e/85.,animal.age]))
  for j in [0,20,7,2,5,3,4,10,13,17,19,9,9,15,16,18,11,14]:raw.append(animal.g[j])
 if !live.bytes(17,0,0,0,0,raw.to_byte_array())[0]:return false
 finish()
 goal=0
 met=false
 refresh()
 return true

func info(slot):
 var f=FileAccess.open(path(slot),FileAccess.READ)
 if !f:return ""
 return str(f.get_var())

func save(slot):
 var filename=path(slot)
 var f=FileAccess.open(filename+".new",FileAccess.WRITE)
 if !f:return false
 f.store_var(("列国    " if goal==6 else "")+"第 %d 天    /    %d 个体    /    %d 物种%s"%[1+int(stats[0]/12),stats[1],stats[2],"    /    双分支" if origin.size() else ""])
 var state={"version":8,"goal":goal,"met":met,"branch_met":branch_met,"live":live.bytes(12),"origin":origin,"split":split}
 if origin.size():state["control"]=control.bytes(12)
 f.store_var(state)
 f.flush()
 var ok=f.get_error()==OK
 f.close()
 if !ok:return false
 return DirAccess.rename_absolute(filename+".new",filename)==OK

func restore(slot):
 var f=FileAccess.open(path(slot),FileAccess.READ)
 if !f:return false
 f.get_var()
 var data=f.get_var()
 if !(data is Dictionary) or !data.has("live") or !data.get("version",0) in [1,2,3,4,5,6,7,8]:return false
 var backup=live.bytes(12) if stats.size() else PackedByteArray()
 var base=data.get("origin",PackedByteArray())
 if !(base is PackedByteArray):return false
 if base.size() and !live.load_blob(base):return false
 if !live.load_blob(data.live) or (base.size() and !control.load_blob(data.get("control",null))):
  if backup.size():live.load_blob(backup)
  return false
 origin=base
 split=data.get("split",0)
 goal=clampi(data.get("goal",0),0,6)
 met=data.get("met",false)
 branch_met=data.get("branch_met",met)
 refresh()
 return true

func csv():
 var a=live.get_data(8)
 var b=control.get_data(8) if origin.size() else PackedFloat32Array()
 var text="\uFEFF步,个体,物种,最高世代,植被,温度,平均光合,平均护甲,对照个体,对照物种,对照世代\n"
 for i in range(0,a.size(),8):
  for j in 8:text+=str(a[i+j])+","
  if i<b.size() and b[i]>=split:text+="%d,%d,%d"%[b[i+1],b[i+2],b[i+3]]
  else:text+=",,"
  text+="\n"
 if OS.has_feature("web"):
  JavaScriptBridge.download_buffer(text.to_utf8_buffer(),"pelagia.csv","text/csv")
  return true
 var f=FileAccess.open("user://pelagia.csv",FileAccess.WRITE)
 if !f:return false
 f.store_string(text)
 f.close()
 return true
