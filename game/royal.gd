extends "res://empire.gd"
# Sheets 4–6 share one on-demand viewport. The simulation owns all prices and state.
const PRICES=[[0,0],[1,1],[4,3],[5,3],[6,4],[2,2],[7,6]]
const IMPACT=["清空地块，不退还物资","连通王城与相邻建筑","容纳 4 人","每日供粮 1.25","每日收入 1.2 金","无需道路，守城战力 +0.5","守城战力 +2"]
const NEWS=[
 [],
 ["田渠见底，农户等待开仓。","拨 5 金引水    粮 +9","放弃秋收    粮 −4","粮 −12"],
 ["三名流民在城门外等候。","拨 6 粮安置    流民 +3","征收路费    金 +3","秩序 −10"],
 ["钱庄挤兑，商会请求担保。","拨 8 金担保    秩序 +10","加征急税    金 +9","金 −12"],
 ["洪水逼近粮仓，堤坝告急。","用 5 木加固    粮 +6","拆桥泄洪    木 −3","木 −8"]]
const DECREE_FAIL=["命令无效","决策已失效","王城不可改建","请先拆除原建筑","金钱、木材或粮食不足","仅可在交战时变更阵形","请先在军团页派兵","这封急报已过期","人口或谱系已达上限","在位满 12 天且已立储方可禅让"]
var theatre=preload("res://theatre.gd").new()
var court=PackedFloat32Array()
var chosen_house=1
var successor=1
var tool_id=3
var plot_id=10
var tactic=0
var syncing_id=0
var last_report=[]
var last_enemy=0
var after_battle=""
var animation_time=0.
var action_time=0.
var frozen=false
var alert_seen=[]

func royal_open():
 return imperial_open and sheet>=4 and tab==10 and nation_id>0

func check_urgent():
 # Outside the chamber, stop at a new emergency for the selected country.
 if !nation_id or royal_open():return
 var h=sim.live.get_data(37,nation_id)
 if h.size()!=115 or !h[0]:return
 var key=[nation_id,int(h[10]),int(h[6]>0),int(h[1])]
 if alert_seen==key:return
 alert_seen=key
 if h[7] or h[6]:
  paused=true
  batch=0
  notify("王朝急报    /    "+(INCIDENTS[int(h[7])] if h[7] else "王位纷争")+"，请进入王朝处理")

func royal_sync():
 if !royal_open():return
 var h=sim.live.get_data(37,nation_id)
 if h.size()!=115 or empire_data.size()<18:return
 var foe=int(empire_data[5])
 if nation_id!=syncing_id:
  syncing_id=nation_id
  chosen_house=(nation_id-1)%8+1
  successor=maxi(1,int(h[3]))
  tactic=int(h[11])
  plot_id=10
  last_report=[]
  last_enemy=0
  after_battle=""
 if last_enemy and !foe:
  var victor=int(banners[last_enemy][2]) if banners.has(last_enemy) else 0
  after_battle= "战役结束  ·  "+(realm_name(last_enemy)+"已臣服" if victor==nation_id else "本国战败臣服" if empire_data[2]==last_enemy else "双方停战，军团归营")
  tactic=0
  paused=true
  batch=0
 if foe:after_battle=""
 last_enemy=foe
 court=h
 var report=[nation_id,int(h[10]),int(h[6]>0),int(h[1])]
 if report!=last_report:
  if h[7] or h[6] or (last_report.size() and h[1]>last_report[3]):
   paused=true
   batch=0
   if sheet!=4:notify("王朝急报，请查看朝政" if h[7] or h[6] else "新君已即位")
  last_report=report
 alert_seen=report
 var first=BANNERS[nation_row(nation_id)/sim.NATION%6]
 if sheet==4:
  var paved=false
  for road in road_data.values():
   if (road[0]==nation_id or road[1]==nation_id) and road[3] and road[5]>0:paved=true
  model_view.refresh(sim.live.get_data(30,nation_id),nation_id,first,paved,details and board_edge>=800,sim.nations[nation_row(nation_id)+3],empire_data.slice(11,15))
  model_view.skylight(6+int(sim.stats[0]/12)%3,details)
  return
 var second=BANNERS[nation_row(foe)/sim.NATION%6] if foe else ROSE
 theatre.prepare(6 if sheet==6 else 5,board_edge,h,first,second,empire_data,campaign_progress()[0],details)
 theatre.mark(plot_id if sheet==5 else -1)

func enact(op,a=0,b=0):
 var response=sim.live.get_data(38,nation_id,op,a,b)
 if response.is_empty():return
 if response[0]<0:
  notify(DECREE_FAIL[clampi(-int(response[0]),0,9)])
  return
 sim.refresh()
 empire_sync()
 royal_sync()
 action_time=t
 notify(["王朝已建立，请选定继承人","继承人已册立","急报已处置","王位纷争平息","军令已传达","新区规划已更新","新君即位，记得再次立储"][op])

func royal_command(cmd,arg):
 ttl=0
 if cmd=="royal":
  immersive=false
  if !imperial_open:enter_empire()
  sheet=arg
  if sheet<4:
   empire_sync()
   empire_fit()
   return
  paused=true
  batch=0
  frozen=false
  empire_sync()
  royal_sync()
  return
 if !royal_open() or court.size()<115:return
 match cmd:
  "house":chosen_house=posmod(chosen_house-1+arg,8)+1
  "found":enact(0,chosen_house)
  "heir":successor=arg+1
  "appoint":enact(1,successor)
  "resolve":enact(2,arg%2,arg/2)
  "settle":enact(3)
  "handover":enact(6)
  "tactic":tactic=arg
  "order":enact(4,tactic)
  "tool":tool_id=arg
  "construct":enact(5,plot_id,tool_id)
  "reset_view":reset_stage()
  "still":frozen=!frozen

func reset_stage():
 if sheet==4:
  model_view.yaw=.46
  model_view.distance=13.4
  model_view.orbit(0)
 else:theatre.reset_camera()

func scene_orbit(turn,ratio=1.):
 if sheet==4:
  model_view.orbit(turn,ratio)
  return
 theatre.drift=false
 theatre.lookout(turn,ratio)

func royal_hit(pos):
 if sheet!=5:return
 var k=theatre.tile_at(pos-Vector2(0,100))
 if k<0:return
 plot_id=k
 theatre.mark(k)
 ttl=0

func mission():
 var h=court
 var goals=[h[1]>=2 and !h[6],h[12]>=3,h[5]>=65]
 var done=goals.count(true)
 var x=24
 var w=board_edge-48.
 rect(x,629,w,139,Color("04141df5"))
 line(x,629,x+w,629,BRASS,2)
 title_text(x+20,644,"盛世已成" if done==3 else "盛世之约",28,IVORY)
 right(x+w-22,650,"已达成   %d / 3"%done,21,BRASS)
 for i in 3:
  var left=x+24+i*(w-32)/3.
  var color=CYAN if goals[i] else GREY
  draw_arc(Vector2(left+9,725),9,0,TAU,24,color,2,true)
  if goals[i]:draw_circle(Vector2(left+9,725),5,CYAN)
  text(left+29,708,["顺利传位","新区运转 %d/3"%mini(3,int(h[12])),"民望 %d/65"%h[5]][i],21,color)

func draw_royal():
 if court.size()!=115:return
 var j=nation_row(nation_id)
 var v=sim.nations.slice(j,j+sim.NATION)
 var col=BANNERS[j/sim.NATION%6]
 rect(0,0,1440,900,DEEP)
 rect(0,100,board_edge,690,Color("153139"))
 for i in 9:draw_arc(Vector2(board_edge*.5,445),200+i*42,0,TAU,128,Color("addbb420"),1.,true)
 if sheet==4:
  draw_texture_rect_region(model_view.get_texture(),Rect2(0,100,board_edge,690),Rect2((960-board_edge)*.5,22,board_edge,690))
  mission()
 else:draw_texture(theatre.get_texture(),Vector2(0,100))
 if sheet==6:
  var battle=campaign_progress()
  var foe=int(empire_data[5])
  rect(22,126,board_edge-44,85,Color("04141deb"))
  if foe:
   var w=board_edge-100
   text(47,137,realm_name(nation_id)+"   %+.0f"%battle[0],23,col)
   right(board_edge-48,137,realm_name(foe)+"   %+.0f"%(-battle[0]),23,BRASS)
   text(0,138,"战役第 %d 天   /   20"%battle[1],21,IVORY,board_edge,HORIZONTAL_ALIGNMENT_CENTER)
   var point=50+w*(.5+battle[0]*.005)
   line(50,190,point,190,col,5)
   line(point,190,50+w,190,BRASS,5)
   draw_circle(Vector2(point,190),7,IVORY,true,-1,true)
  else:text(22,149,after_battle if after_battle else "沙场演武    /    和平期展示，不消耗兵力",23,IVORY,board_edge-44,HORIZONTAL_ALIGNMENT_CENTER)
 if sheet==5:
  rect(19,119,230,52,Color("04141de5"))
  text(32,129,"轻点选址  ·  拖动旋转",20,IVORY)
 if t-action_time<.5 and action_time>0:
  draw_rect(Rect2(1,101,board_edge-2,688),Color(BRASS,1.-(t-action_time)*2),false,3.)
 line(0,100,board_edge,100,BRASS)
 line(0,790,board_edge,790,STROKE)
 title_text(25,23,["王朝纪事","新区规划","前线战场"][sheet-4],32)
 text(181,32,"第 %d 天"%[1+int(sim.stats[0]/12)],21,BRASS)
 var edge=board_edge-438
 plaque(edge,10,137,80,"运行" if paused else "暂停","pause",paused,BRASS,24)
 plaque(edge+144,10,137,80,"+ 1 天","day",false,BRASS,24)
 plaque(edge+288,10,132,80,"3×","speed:3",!paused and speed==3,BRASS,24)
 var bw=(board_edge-28.)/5.
 for k in 5:
  plaque(12+k*bw,804,bw-4,82,["地图","军团","存档","复位","动态" if frozen else "定格"][k],["map","royal:1","files","reset_view","still"][k],k==4 and frozen,BRASS,23)
 rect(board_edge,0,570*board_scale,900,Color("0a1b23"))
 line(board_edge,0,board_edge,900,Color("a4895b"),2)
 var top=(900-750*board_scale)*.5
 if top>20:
  text(board_edge+24,23,["D Y N A S T Y    /    王 室","C A P I T A L    /    营 建","C A M P A I G N    /    军 令"][sheet-4],18,BRASS)
  line(board_edge+24,65,1416,65,STROKE)
  text(board_edge+24,847,"拖动旋转     ·     滚轮或双指缩放     ·     定格仅停止画面",18,GREY)
 zone_offset=Vector2(board_edge,top)
 zone_scale=board_scale
 draw_set_transform(zone_offset,0,Vector2.ONE*zone_scale)
 var emblem=zone_offset+Vector2(55,52)*zone_scale
 seal(emblem,31*zone_scale,j/sim.NATION,col)
 draw_set_transform(zone_offset,0,Vector2.ONE*zone_scale)
 title_text(101,10,realm_name(nation_id),34,IVORY)
 text(101,62,("民望 %d"%court[5]) if court[0] else "尚未立朝",21,col)
 plaque(262,15,85,78,"<","empire_cycle:-1",false,col,30)
 plaque(353,15,85,78,">","empire_cycle:1",false,col,30)
 plaque(445,15,101,78,"放大" if board_scale<1.1 else "标准","emp_scale",false,col,22)
 for k in 3:
  var x=27+k*177
  text(x,111,["国库","木材","粮食"][k],21,GREY)
  text(x+57,106,"%.1f"%v[[4,6,5][k]],25,BRASS if !k else WHITE)
 for k in 4:
  var label=["朝政","新区","战场","疆域"][k]
  if k==0 and (court[7] or court[6]):label="急报"
  plaque(24+k*131,161,128,78,label,"royal:"+str([4,5,6,0][k]),k==sheet-4,ROSE if label=="急报" else CYAN,24)
 match sheet:
  4:throne_panel()
  5:suburb_panel()
  6:war_panel()
 draw_set_transform(Vector2.ZERO)
 zone_scale=1.
 zone_offset=Vector2.ZERO

func throne_panel():
 var h=court
 if !h[0]:
  title_text(26,265,"择定国号",31)
  text(27,326,"立朝后，每 36 天交接一次王位。",23,IVORY)
  text(27,370,"提前立储，守住 35 点民望，避免内乱。",22,GREY)
  plaque(24,439,95,82,"<","house:-1",false,BRASS,27)
  title_text(120,449,HOUSES[chosen_house],38,BRASS,330,HORIZONTAL_ALIGNMENT_CENTER)
  plaque(450,439,95,82,">","house:1",false,BRASS,27)
  text(27,565,"首封急报将在立朝 4 天后送达。",22,CYAN)
  primary("建立"+HOUSES[chosen_house]+"王朝","found")
  return
 if h[7]:
  var code=int(h[7])
  var news=NEWS[code]
  title_text(26,263,INCIDENTS[code],30)
  right(541,270,"还剩 %d 天"%h[8],23,ROSE)
  text(26,322,news[0],23,IVORY)
  text(26,370,"逾期    "+news[3]+"    民望 −12",22,ROSE)
  for k in 2:
   plaque(24,439+105*k,522,94,news[1+k]+("    民望 −8" if k else "    民望 +8"),"resolve:"+str(int(h[10])*2+k),false,GOLD if k else CYAN,22)
  text(26,676,"王位纷争仍在继续，处置后请尽快平乱。" if h[6] else "作出决定后，推演保持暂停。",22,GREY)
  return
 if h[6]:
  title_text(26,264,"王位纷争",32,ROSE)
  text(26,355,"距离政变还有 %d 天"%h[6],25,BRASS)
  meter(26,412,517,h[6]/5.,ROSE)
  text(26,462,"每日秩序 −4、军力 −1，战力下降 32%。",22,IVORY)
  text(26,524,"逾期将改朝，国库损失 30%。",22,GREY)
  primary("平定内乱    12 金    6 粮","settle")
  return
 title_text(26,257,HOUSES[int(h[0])]+" %d 世    在位 %d / 36 天"%[h[1],h[2]],25)
 right(542,266,"急报 %d 天后"%h[9],20,GREY)
 meter(27,312,515,h[2]/36.,BRASS)
 text(26,331,"君主    "+(HEIRS[int(h[4])] if h[4] else "开国")+"       储君    "+HEIRS[int(h[3])],23,IVORY)
 strip(["农政","经商","统军"],successor-1,"heir",391)
 text(26,484,"继位后    "+["每日供粮 +1.5","每日税金 +1.5","战力 +3"][successor-1],23,CYAN)
 var can=h[2]>=12 and h[3]>0
 plaque(24,539,522,83,"民望不足，禅让会引发内乱" if can and h[5]<35 else "禅让王位" if can else "在位满 12 天且立储后可禅让","handover" if can and h[5]>=35 else "",false,BRASS,22)
 primary("已册立此人" if h[3]==successor else "册立"+HEIRS[successor]+"继承人    5 金","appoint" if h[3]!=successor else "")

func suburb_panel():
 var h=court
 var kind=int(h[17+plot_id])
 var linked=h[66+plot_id]>0
 text(26,258,"床位 +%d     粮 +%.2f     金 +%.1f     守城 +%.1f"%[h[13],h[14],h[15],h[16]],21,BRASS)
 for i in 7:
  var k=(i+1)%7
  plaque(24+i%4*131,315+i/4*83,128,78,PLOTS[k],"tool:"+str(k),k==tool_id,CYAN if k else ROSE,23)
 text(26,505,"地块 %02d    %s"%[plot_id+1,PLOTS[kind] if kind else "空地"],23,IVORY)
 right(542,505,"已连通" if linked else "未接通道路" if kind else "沿道路连接王城",21,CYAN if linked else GOLD)
 text(26,569,IMPACT[tool_id],22,GREY)
 var cost=PRICES[tool_id]
 var warning="王城不可改建" if plot_id==24 else "这里已有建筑，请先拆除" if kind and tool_id else "请点选待拆地块" if !kind and !tool_id else ""
 var label="建造%s    %d 金   %d 木"%[PLOTS[tool_id],cost[0],cost[1]] if tool_id else "拆除"+PLOTS[kind]
 primary(warning if warning else label,"" if warning else "construct")

func war_panel():
 var foe=int(empire_data[5])
 var dispatched=[]
 for k in 3:
  if empire_data[15+k]:dispatched.append(CORPS[k])
 title_text(26,260,"对阵  "+realm_name(foe) if foe else "演武场",30)
 right(542,266,"当前    "+STANCES[int(court[11])] if foe else "未开战",22,CYAN)
 text(26,322,"出征    "+("、".join(dispatched) if dispatched.size() else "暂无军团") if foe else "进入外交宣战，在军团页派遣部队。",22,IVORY)
 strip(STANCES,tactic,"tactic",388)
 text(26,490,["撤销特殊阵形，恢复常规作战","战力 +2，减轻军力损失","行军中战力 +1，抵达敌都后 +9"][tactic],22,CYAN)
 text(26,557,"每日结算战况，画面示意兵种与阵形。",22,GREY)
 if !foe:primary("前往外交","talk")
 elif tactic==2 and dispatched.is_empty():primary("前往军团派兵","royal:1")
 elif tactic==court[11]:primary("当前阵形已生效","")
 else:primary(["恢复常阵","下令固守    3 金    1 木","架设投石机    6 金    5 木"][tactic],"order")
