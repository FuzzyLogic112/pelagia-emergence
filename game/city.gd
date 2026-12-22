extends "res://dominion.gd"
var district=0
var relocating=-1
var ledger=0
var city_record=[]
var city_data=PackedFloat32Array()
var corridor=PackedFloat32Array()
var model_view=preload("res://capital.gd").new()
const BENEFIT=["每级增加 8 个床位","每级让每块农田多收 3 粮","每级运量 +0.5，税收 +10%","每级增加 12 个百分点的防御加成","税收 +15%，领土半径增加 2 格"]
const REASONS=["","国家或项目已失效","请先完成当前工程","已达到最高等级","四个城区都需至少一级","需要一位盟友或一次胜利","国库或木材不足","请先通商或结盟","陆路中断或处于封锁状态","只有封路方可以复通"]

func city_sync():
 if !city_open or !nation_id:return
 city_data=sim.live.get_data(30,nation_id)
 corridor=sim.live.get_data(32,nation_id,partner_id) if partner_id else PackedFloat32Array()
 if ledger==3:
  city_record.clear()
  var logbook=sim.live.get_data(14)
  for k in range(logbook.size()-4,-1,-4):
   var type=int(logbook[k+1])
   var source=int(logbook[k+2])
   var end=int(logbook[k+3])
   if type<10:continue
   var pair=type in [13,14,15,16,17,18,19,23,24,25,26,27,28]
   if source!=nation_id and !((pair or type in [35,36,37]) and end==nation_id):continue
   var info=""
   match type:
    29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49:info=imperial_event(type,source,end)
    10,11:info="建国" if type==10 else "政权解体"
    12:info="掌握"+TECH[end]
    20:info="施政转向"+POLICY[end]
    21,22:info=("开工  " if type==21 else "落成  ")+PROJECTS[end]
    _:
     if !pair:continue
     var action=["通商","结盟","宣战","停战","战胜","援助","解约"][type-13] if type<20 else ["铺路","封锁","断供","复通","改道","解封"][type-23]
     info=realm_name(source)+"  ·  "+action+"  ·  "+realm_name(end)
   var other=end if source==nation_id else source
   var cmd="district:"+str(end) if type in [21,22] else "freight:"+str(other) if pair and nation_row(other)>=0 else ""
   city_record.append([int(logbook[k]/12)+1,info,cmd])
   if city_record.size()==7:break
 var i=nation_row(nation_id)
 var color=BANNERS[i/sim.NATION%6]
 var paved=false
 for path in road_data.values():
  if (path[0]==nation_id or path[1]==nation_id) and path[3] and path[5]>0:paved=true
 model_view.refresh(city_data,nation_id,color,paved,details,sim.nations[i+3],sim.live.get_data(33,nation_id).slice(11,15))
 model_view.skylight(int(sim.stats[0]),details)

func project(kind):
 if !nation_id or !city_open:return "城市已失效"
 var result=int(sim.live.get_data(31,nation_id,kind,partner_id)[0])
 if result<0:return REASONS[-result]
 sim.refresh()
 if kind<5:return PROJECTS[kind]+"已开工，运行时间以推进建设"
 return ["驿道已铺设，双方共享运量加成","已封锁商路，停止交易","已解除封锁"][kind-5]

func neighbor(step):
 var j=nation_row(partner_id)
 for i in sim.nations.size()/sim.NATION:
  j=posmod(j+step*sim.NATION,sim.nations.size())
  if sim.nations[j]!=nation_id:
   partner_id=int(sim.nations[j])
   return

func draw_city():
 if !nation_id or city_data.is_empty():return
 var i=nation_row(nation_id)
 if i<0:return
 var n=sim.nations.slice(i,i+sim.NATION)
 var u=city_data
 var color=BANNERS[i/sim.NATION%6]
 rect(0,0,1440,900,DEEP)
 rect(0,78,960,734,Color("12313a"))
 for k in 11:
  draw_arc(Vector2(480,455),300.+31*k,0,TAU,160,Color("84c5ba14"),1.,true)
 rect(0,0,1440,78,DEEP)
 rect(960,78,480,822,DEEP)
 draw_texture(model_view.get_texture(),Vector2(0,78))
 if details and int(sim.stats[0]/12)%7 in [2,5]:
  for drop in 110:
   var pos=Vector2(fposmod(drop*77.37-field.motion*107.,940.)+10.,fposmod(drop*93.51+field.motion*510.,709.)+84.)
   draw_line(pos,pos+Vector2(-3,13),Color("d2ebff52"),1.3,true)
 for j in model_view.dots.size():
  var p=model_view.cam.unproject_position(model_view.dots[j])+Vector2(0,78)
  if !Rect2(30,119,900,622).has_point(p):continue
  var active=ledger==0 and j==district
  var hover=zone(p.x-31,p.y-31,62,62,"district:"+str(j))
  draw_circle(p,21,BRASS if active or hover else DEEP,true,-1,true)
  draw_arc(p,21,0,TAU,40,BRASS if u[5]==j+1 or active else WHITE,1.5,true)
  text(p.x-21,p.y-14,str(j+1),19,INK if active or hover else IVORY,42,HORIZONTAL_ALIGNMENT_CENTER)
 line(0,78,1440,78,Color("746445"))
 title_text(30,16,"城邦建设",30)
 text(218,25,"第 %d 天"%[1+int(sim.stats[0]/12)],20)
 plaque(365,10,107,57,"运行" if paused else "暂停","pause",paused)
 plaque(480,10,108,57,"+ 1 天","day")
 plaque(597,10,95,57,"1×","speed:1",!paused and speed==1)
 plaque(700,10,95,57,"3×","speed:3",!paused and speed==3)
 plaque(982,10,124,57,"存档","files")
 plaque(1118,10,121,57,"聚落","visit")
 plaque(1251,10,161,57,"战略地图","map")
 rect(0,812,960,88,DEEP)
 line(0,812,960,812,STROKE)
 plaque(24,827,114,57,"左转","orbit:-1")
 plaque(144,827,114,57,"右转","orbit:1")
 plaque(265,827,114,57,"复位","orbit:0")
 plaque(411,821,223,69,"取消调换" if relocating>=0 else "调换城区","relocate" if district<4 and !u[5] else "",relocating>=0)
 plaque(661,821,262,69,"帝国疆域    E","empire",false,CYAN,21)
 if relocating>=0:
  rect(136,106,674,60,DEEP)
  text(136,120,"点选另一个编号，与"+PROJECTS[relocating]+"调换位置",23,BRASS,674,HORIZONTAL_ALIGNMENT_CENTER)
 line(960,78,960,900,STROKE)
 seal(Vector2(1015,141),33,i/sim.NATION,color)
 title_text(1064,102,realm_name(nation_id),30)
 text(1065,151,("帝都" if u[4] else "城邦")+"    /    %d 人"%n[3],17,color)
 plaque(1277,112,60,60,"<","cycle:-1")
 plaque(1347,112,60,60,">","cycle:1")
 for j in 3:
  var x=990+143*j
  text(x,202,["国库","木材","存粮"][j],17,GREY)
  text(x,228,"%.1f"%n[[4,6,5][j]],24,BRASS if !j else IVORY)
 for j in 4:
  plaque(986+108*j,286,104,56,["营建","商路","居民","城史"][j],"ledger:"+str(j),ledger==j)
 match ledger:
  0:construction(u,n)
  1:freight(n)
  2:population(u,n)
  3:
   text(991,369,"近期纪事",21,BRASS)
   for k in city_record.size():
    var y=418+k*65
    var entry=city_record[k]
    if entry[2]!="" and zone(981,y,434,61,entry[2]):rect(981,y,434,61,Color("18333a"))
    text(990,y+17,"第 %d 天"%entry[0],16,GREY)
    text(1100,y+14,entry[1],18,WHITE)
    if entry[2]!="":right(1404,y+15,">",18,BRASS,25)
    line(990,y+61,1410,y+61,STROKE)
 if u[5]:
  var k=int(u[5])-1
  rect(24,732,429,63,Color("05191df2"))
  text(43,744,PROJECTS[k]+"施工中",18,BRASS)
  right(426,744,"剩余 %d 天"%u[6] if u[8] else "等待工匠",18,WHITE)
  meter(43,779,381,1.-u[6]/u[16+3*k],BRASS)

func construction(u,n):
 for k in 5:
  var y=360+62*k
  var hover=zone(985,y,428,61,"district:"+str(k))
  if hover or district==k:
   rect(985,y,428,60,Color("1c3337"))
   rect(985,y,3,60,BRASS)
  text(1000,y+17,"%02d"%(k+1),17,BRASS)
  text(1051,y+14,PROJECTS[k],20,IVORY)
  right(1397,y+16,"施工中" if u[5]==k+1 else "已落成" if k==4 and u[4] else "未建" if k==4 else "%d   /   2 级"%u[k],17,CYAN if u[k] else GREY)
  line(986,y+61,1412,y+61,STROKE)
 var c=14+district*3
 text(988,686,BENEFIT[district],19,IVORY)
 var reason=""
 if !u[c+2]:reason="已达到最高等级"
 elif u[5]:reason="当前有工程在建"
 elif district==4 and u.slice(0,4).has(0.):reason="四区均达一级，并结盟或取得一胜"
 elif district==4 and !n[17]:
  reason="需结盟或取得一胜"
  for k in range(0,sim.relations.size(),sim.PAIR):
   var r=sim.relations
   if (r[k]==nation_id or r[k+1]==nation_id) and r[k+2]==2:reason=""
 if !reason and (n[4]<u[c] or n[6]<u[c+1]):reason="金或木材不足"
 text(989,737,"费用    %d 金    ·    %d 木    ·    %d 天"%[u[c],u[c+1],u[c+2]] if u[c+2] else "本区工程已全部完成",18,BRASS)
 plaque(986,795,427,72,reason if reason else "开工    /    "+PROJECTS[district],"commission:"+str(district) if !reason else "",!reason,BRASS,20)

func population(u,n):
 text(990,367,"居住与职业",22,IVORY)
 right(1409,370,"床位  %d / %d"%[minf(u[7],n[3]),u[7]],18,CYAN)
 var colors=[CYAN,BRASS,Color("94cb8a"),ROSE,Color("c7acde")]
 var x=990.
 for k in 5:
  var w=415.*u[9+k]/maxf(1.,n[3])
  rect(x,421,w,9,colors[k])
  x+=w
  var y=458+k*50
  rect(992,y+8,10,10,colors[k])
  text(1025,y,["平民","工匠","商人","卫士","幼体"][k],19)
  right(1407,y,"%d 人"%u[9+k],19,IVORY)
 text(990,727,"住房缺口  %d 人"%maxf(0,n[3]-u[7]),19,ROSE if n[3]>u[7] else CYAN)
 text(990,769,"职业按军力、商贸和劳动力估算。",17,GREY)
 text(990,805,"聚落实际参与建造的工人有 %d 人。"%u[8],17,GREY)

func freight(n):
 if !partner_id or !corridor.size():
  text(991,396,"等待其他聚落建国",20,GREY)
  return
 var r=corridor
 var status=int(sim.relations[pair_row()+2])
 plaque(985,368,61,58,"<","neighbor:-1")
 plaque(1350,368,61,58,">","neighbor:1")
 title_text(1046,377,realm_name(partner_id)+"   ·   "+TREATIES[status],23,IVORY,304,HORIZONTAL_ALIGNMENT_CENTER)
 var condition="陆路中断" if r[2]<0 else realm_name(int(r[4]))+"封锁" if r[4] else "石铺驿道" if r[3] else "土路"
 text(990,459,condition,19,ROSE if r[2]<0 or r[4] else CYAN)
 right(1407,459,"%d 格"%r[2] if r[2]>=0 else "需恢复陆地连接",19)
 line(988,507,1411,507,STROKE)
 text(990,526,"单项日运量上限",18,GREY)
 right(1407,519,"%.2f"%r[5],24,BRASS)
 for k in 2:
  var y=576+43*k
  var amount=r[6+k]*(1 if r[0]==nation_id else -1)
  text(990,y,["粮食","木材"][k]+"   /   上次结算",17,GREY)
  right(1407,y,("运出  " if amount>0 else "运入  " if amount<0 else "")+"%.2f"%absf(amount),18)
 if status not in [1,2]:
  text(989,688,"两城通商后可升级运输线路。",18,GREY)
  plaque(986,795,427,72,"前往外交","talk",true)
  return
 if r[2]<0:
  text(986,692,"陆地被水域隔断，交易暂停。",18,ROSE)
  plaque(986,786,427,72,"前往世界编辑","tab:1",true)
  return
 if r[4]:
  text(990,693,"封路期间停止交易，只有封路方能解除。",17,ROSE)
  plaque(986,794,427,72,"恢复通行" if r[4]==nation_id else "等待对方复通","commission:7" if r[4]==nation_id else "",r[4]==nation_id)
  return
 text(989,688,"双方共享驿道，基础运量提升 80%。",17,CYAN if r[3] else GREY)
 if !r[3]:text(989,728,"铺设成本    %d 金    ·    %d 木"%[r[8],r[9]],18,BRASS)
 var funds=n[4]>=r[8] and n[6]>=r[9]
 plaque(986,795,252,72,"已铺设" if r[3] else "铺设驿道" if funds else "物资不足","commission:5" if funds and !r[3] else "",funds and !r[3])
 plaque(1251,795,162,72,"封锁商路","commission:6",false,ROSE)
