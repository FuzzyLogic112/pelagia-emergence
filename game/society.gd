extends "res://panels.gd"

const SYMBOLS=[0,8,2,3,7,6]
const LOT_NAMES=["营火","工具作坊","木屋","议事场","麦田","粮仓","集市"]
const PRIORITIES=["均衡分工","优先建造","优先食物"]
var town_id=0
var inspect_phase=-1
const LESSONS=[
 ["附近的人类在草地上生火扎营。","幼体长到 45 步时加入劳动。"],
 ["工匠消耗木材，把知识变为工具。","使用工具可以提高采集效率。"],
 ["每间木屋增加五个床位。","有住所的居民日常能耗更低。"],
 ["部落把不同谱系的人组织到一起。","共享食物可以救济饥饿的邻居。"],
 ["农民耕作，收成存入粮仓。","作物生长受阳光、温度和矿物影响。"],
 ["聚落有了稳定分工和公共供给。","分配食物时优先照顾幼体。"]
]

# The progress bar reports the limiting factor. Show its name and threshold.
const NEEDS=[{11:8,9:3},{11:18,9:6},{11:32,9:8,12:20,4:5},
 {11:52,9:9,10:2,12:20,4:5},{11:80,9:12,12:60,10:5,13:2,4:8}]
const RESOURCE_NAMES={4:"居民",9:"木材",10:"储粮",11:"知识",12:"协作",13:"收获次数"}
func guidance(v,phase):
 if phase>=5:return "储粮帮助居民渡过短缺，留意人口与床位。"
 if v[5]<2:return "至少需要两名成年居民，幼体在 45 步后长大。"
 var missing=[]
 for k in NEEDS[phase]:
  if v[k]<NEEDS[phase][k]:missing.append(RESOURCE_NAMES[k]+" "+str(NEEDS[phase][k]))
 if missing.is_empty():return "条件已满足，需有可用草地和成年劳动力。"
 var msg="还需达到  "+"  ·  ".join(missing.slice(0,3))
 return msg+(" 等" if missing.size()>3 else "")

func town_offset():
 for j in range(0,sim.towns.size(),sim.TOWN_STRIDE):
  if sim.towns[j]==town_id:return j
 return -1

func point_town(shift=0):
 var row=town_offset()
 if sim.towns.is_empty():
  town_id=0
  return
 if row<0:row=0
 row=posmod(row+shift*sim.TOWN_STRIDE,sim.towns.size())
 town_id=int(sim.towns[row])
 unit=65.
 focus=Vector2(sim.towns[row+1],sim.towns[row+2])+Vector2(225./unit,0.)
 pin=false

func order_work(which):
 if town_offset()<0:return
 sim.live.bytes(23,town_id,which)
 sim.refresh()

func milestone(v,i):
 var y=466
 rect(24,y,336,286,Color("061821f7"))
 line(24,y,360,y,GOLD,2.)
 text(43,y+17,PHASES[i]+"阶段",21,WHITE)
 right(291,y+22,"已到达" if i<=int(v[3]) else "未到达",15,CYAN)
 button(307,y+10,42,42,"×","milestone:-1")
 for r in 2:text(43,y+62+r*25,LESSONS[i][r],16,GREY)
 line(43,y+124,340,y+124)
 if i==0:
  text(43,y+152,"至少三名人类在同一处草地相遇。",16)
  text(43,y+190,"本营地建立于第 %d 天。"%(1+int(v[19]/12.)),16,GOLD)
  return
 text(43,y+137,"建成时的要求" if i<=int(v[3]) else "需要两名成年人和可用草地",15,CYAN)
 var row=0
 for k in NEEDS[i-1]:
  var n=NEEDS[i-1][k]
  var val=str(n) if i<=int(v[3]) else "%d/%d"%[int(v[k]),n]
  var tint=WHITE if v[k]>=n or i<=int(v[3]) else GOLD
  text(43+row%2*151,y+171+31*(row/2),RESOURCE_NAMES[k]+" "+val,15,tint)
  row+=1

func draw_society():
 var village=field.village
 if tab in [0,9] and pointer.x<(928 if tab==9 else 1436) and pointer.y>70 and pointer.y<792:
  var lot=village.pointing_at(pointer)
  if lot>=0:
   var k=int(village.buildings[lot+1])
   var tag="聚落 %02d    %s"%[village.buildings[lot],LOT_NAMES[k]]
   if k==4:tag+="    %d%%"%roundi(village.buildings[lot+4]*100)
   var x=clampf(pointer.x+14.,25.,712. if tab==9 else 1180.)
   rect(x,pointer.y-3,210,36,INK)
   text(x+13,pointer.y+4,tag,16,GOLD)
 if tab!=9:return
 var j=town_offset()
 var count=sim.towns.size()/sim.TOWN_STRIDE
 if count==0:
  region(934,482,"文明演化")
  for i in 6:
   var xx=994+i*69
   draw_texture_rect_region(village.picture,Rect2(xx-28,184,56,56),village.tile(SYMBOLS[i]))
   text(xx-33,251,PHASES[i],16,GREY,66,HORIZONTAL_ALIGNMENT_CENTER)
  line(962,295,1386,295)
  text(966,323,"尚未形成营地",23,GOLD)
  text(966,376,"让至少三名人类在同一片草地上靠近。",18)
  text(966,414,"可以等待人类自然演化，或按 N 引入。",17,GREY)
  text(966,451,"把握食物供给，避免把所有人放在一格。",17,GREY)
  button(963,520,421,47,"选择人类并投放","place_people",true)
  button(963,580,421,47,"用草地画笔造陆","meadow")
  text(966,720,"想直接观察聚落，可新建「文明演化」世界。",16,CYAN)
  return
 if j<0:j=0
 var v=sim.towns.slice(j,j+sim.TOWN_STRIDE)
 var phase=int(v[3])
 if phase==5:button(677,104,227,56,"城市建设    V","city",true,19)
 region(934,482,"聚落 %02d    /    %s"%[v[0],PHASES[phase]])
 if count>1:
  button(1164,98,40,40,"<","town:-1")
  button(1206,98,40,40,">","town:1")
 button(1253,98,74,40,"定位","town:0")
 for i in 6:
  var x=994+i*71
  var lit=i<=phase
  var hover=zone(x-34,164,68,94,"milestone:"+str(i))
  if i==phase or i==inspect_phase or hover:rect(x-33,166,66,86,Color("295261") if hover or i==inspect_phase else Color("1a3943"))
  var tint=Color.WHITE if lit else Color(.58,.67,.76,.50)
  if i==0:tint=Color("ff9945")
  if i==inspect_phase or hover:tint=Color.WHITE if i else Color("ff9945")
  draw_texture_rect_region(village.picture,Rect2(x-26,168,52,52),village.tile(SYMBOLS[i]),tint)
  text(x-34,221,PHASES[i],16,GOLD if i==phase else WHITE if lit else GREY,68,HORIZONTAL_ALIGNMENT_CENTER)
  line(x-31,254,x+31,254,GOLD if lit else EDGE,2.)
 if inspect_phase>=0:milestone(v,inspect_phase)
 var heading="迈向"+PHASES[phase+1] if phase<5 else "社会已形成"
 text(962,270,heading,18,CYAN)
 right(1386,272,"阶段始于第 %d 天    /    %d%%"%[1+int(v[20]/12.),floori(v[17]*100)],15,GREY,276)
 meter(963,304,423,v[17],GOLD)
 text(963,317,guidance(v,phase),16,WHITE)
 line(962,353,1386,353)
 var labels=["居民 / 床位","工具 / 房屋","木材","知识","协作","公共储粮"]
 var values=["%d / %d"%[v[4],v[22]],"%d / %d"%[v[6],v[7]],"%.1f"%v[9],"%.1f"%v[11],"%.1f"%v[12],"%.1f"%v[10]]
 for i in 6:
  var x=965+i%3*149
  var y=367+i/3*66
  text(x,y,labels[i],15,GREY)
  text(x,y+21,values[i],22,WHITE if i!=5 else GOLD)
 line(962,499,1386,499)
 text(963,513,"劳动分工",17,CYAN)
 right(1386,514,"成年 %d    /    幼体 %d"%[v[5],v[4]-v[5]],16,GREY)
 var colors=[Color("88d6ac"),Color("efae72"),Color("8abce1")]
 var start=964.
 rect(start,549,422,7,EDGE)
 for i in 3:
  var w=422.*v[14+i]/maxf(1.,v[5])
  if w>0:rect(start,549,w,7,colors[i])
  start+=w
  text(965+146*i,565,["采集","建造","耕作"][i]+"  %d"%v[14+i],16,colors[i])
 choice(961,600,426,PRIORITIES,[0,1,2],int(v[18]),"priority")
 line(962,660,1386,660)
 text(963,675,"麦田 %d    /    收获 %d 次"%[v[8],v[13]],16,CYAN)
 right(1386,675,"供餐 %d 次"%v[21],16,GOLD,165)
 meter(964,707,422,v[23],Color("91c57b"))
 text(964,719,"最高作物成熟度  %d%%"%roundi(v[23]*100) if v[8]>0 else "点击上方阶段图标查看发展条件",15,GREY)
 button(961,759,211,41,"查看历史","tab:7",false,16)
 button(1175,759,212,41,"推演 10 天" if !batch else "停止推演","run:10" if !batch else "stop",true,16)
