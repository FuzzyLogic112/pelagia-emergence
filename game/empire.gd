extends "res://city.gd"
# Imperial map uses the same projection and touch coordinates as the diplomacy screen.
var imperial_open=false
var empire_data=PackedFloat32Array()
var provinces=[]
var own=[]
var banners={}
var board_edge=870.
var board_scale=1.
var sheet=0
var site=Vector2i(-1,-1)
var candidates=[]
var cursor=0
var charter=0
var regiment=0
var policy=0
var selected_province=-1
var acting=0
var cached_sites=[]
var site_code=0
const DENIAL=["无效命令","目标已变化，请重新选择","请选择陆地","请在本国领土内选址","距聚落至少 8 格，距分城至少 6 格","分城已达四座","国库、木材或存粮不足","陆路中断，无法执行","已达到上限","请先宣战或选择待命军团","每支出征军团需要 4 军力","请等工程完工后再调换城区","独立意愿须达到 50"]
const OUTCOME=["屯田城落成","商埠开市","边塞建成","分城已扩建","赈济已送达","官道通车","政令已颁布","军团出征","军团已撤回","城区调换完成","已恢复独立"]
const SPECIALTY=["每日向首都运送 1.6 粮","每日向国库缴纳 1.4 金","每日供木 1，守城战力增加 2"]
const ARMS=["稳守阵线    战力 +4","快速突击    途中 +5，抵达 +2","远程攻城    途中 +1，抵达 +8"]
const LAWS=["每日补粮 0.8，分城民心 +1","每日征收 2 金，分城民心 −2","战力提升 18%，分城民心 −2","每日秩序 +1，分城民心 +3"]

func notify(s):
 announce=s
 ttl=3.2

func enter_empire():
 imperial_open=true
 city_open=false
 council_zoom=false
 relocating=-1
 immersive=false
 sheet=0
 charter=0
 acting=0
 ttl=0
 board_scale=1.2 if DisplayServer.window_get_size().y<650 or OS.has_feature("mobile") else 1.
 board_edge=1440.-570.*board_scale
 empire_sync()
 empire_fit()

func empire_fit():
 var bounds=Rect2(capital(0),Vector2.ZERO)
 for i in range(0,sim.nations.size(),sim.NATION):bounds=bounds.expand(capital(i))
 for p in provinces:bounds=bounds.expand(Vector2(p[2],p[3]))
 unit=minf((board_edge-80.)/(bounds.size.x+15.),614./(bounds.size.y+15.))
 focus=bounds.get_center()+Vector2(720.-board_edge*.5,0)/unit
 pin=false

func empire_sync():
 var changed=acting!=nation_id
 if changed:
  selected_province=-1
  site=Vector2i(-1,-1)
  acting=nation_id
  cached_sites=[]
  cursor=0
  regiment=0
 banners.clear()
 for i in range(0,sim.nations.size(),sim.NATION):
  var id=int(sim.nations[i])
  banners[id]=sim.live.get_data(33,id)
 empire_data=banners[nation_id]
 if changed:policy=int(empire_data[1])
 provinces.clear()
 own.clear()
 var data=sim.live.get_data(35)
 var j=0
 while j+11<=data.size():
  var stop=j+11+2*int(data[j+10])
  var p=data.slice(j,stop)
  provinces.append(p)
  if p[0]==nation_id:own.append(int(p[1]))
  j=stop
 if selected_province!=-1 and !own.has(selected_province):selected_province=-1
 if changed and own.size():selected_province=own[0]
 if selected_province<0 and sheet==0:
  var sig=[nation_id,int(sim.stats[0]/12),provinces.size(),int(sim.stats[10])]
  if sig!=cached_sites:
   cached_sites=sig
   candidates.clear()
   var spots=sim.live.get_data(36,nation_id,-1)
   for k in range(0,spots.size(),2):candidates.append(Vector2i(int(spots[k]),int(spots[k+1])))
   if site.x<0 and candidates.size():site=candidates[0]
  site_code=int(sim.live.get_data(36,nation_id,site.x,site.y)[0]) if site.x>=0 else -3

func reform(op,a=0,b=0):
 var result=sim.live.get_data(34,nation_id,op,a,b)
 if result.is_empty():return DENIAL[1]
 if result[0]<0:return DENIAL[clampi(-int(result[0]),1,DENIAL.size()-1)]
 sim.refresh()
 if imperial_open:
  cached_sites=[]
  empire_sync()
 return OUTCOME[op]

func choose_site(q):
 if sheet!=0:return
 selected_province=-1
 site=Vector2i(floori(q.x),floori(q.y))
 ttl=0
 empire_sync()
 if site_code<0:notify(DENIAL[-site_code])

func empire_command(key,arg):
 if !imperial_open or !nation_id:return
 ttl=0
 match key:
  "empire_cycle":
   cycle_realm(arg)
   empire_sync()
   empire_fit()
  "emp_scale":
   board_scale=1.2 if board_scale<1.1 else 1.
   board_edge=1440.-570.*board_scale
   empire_fit()
  "emp_focus":empire_fit()
  "edict_page":
   sheet=arg
   if sheet==2:policy=int(empire_data[1])
   empire_sync()
  "picksite":
   if !candidates.is_empty():
    cursor=posmod(cursor+1,candidates.size())
    site=candidates[cursor]
    selected_province=-1
    empire_sync()
    if !Rect2(60,170,board_edge-120,540).has_point(board_pos(site.x,site.y)):
     focus=Vector2(site)+Vector2(.5,.5)+Vector2(720.-board_edge*.5,0)/unit
  "newcity":
   selected_province=-1
   site=Vector2i(-1,-1)
   cached_sites=[]
   cursor=0
   empire_sync()
  "charter":charter=arg
  "province":
   sheet=0
   selected_province=arg
  "townstep":
   if own.size():selected_province=own[posmod(own.find(selected_province)+arg,own.size())]
  "colonize":
   if selected_province>=0 or site_code!=1:return
   var before=own.duplicate()
   notify(reform(charter,site.x,site.y))
   for k in own:
    if !before.has(k):selected_province=k
  "province_up":notify(reform(3,selected_province))
  "fund":notify(reform(4,selected_province))
  "road15":notify(reform(5,selected_province))
  "corps":regiment=arg
  "march":notify(reform(8 if empire_data[15+regiment] else 7,regiment))
  "estate":policy=arg
  "policy15":notify(reform(6,policy))
  "free15":notify(reform(10))

func board_pos(x,y):
 return field.view+(Vector2(x+.5,y+.5)-focus)*unit

func pin_castle(pt,col,kind,chosen,idx=0):
 var r=26. if kind>=0 else 31.
 draw_circle(pt+Vector2(2,5),r+3,Color("030a10a0"),true,-1,true)
 draw_circle(pt,r,Color("0a202a"),true,-1,true)
 draw_arc(pt,r,0,TAU,48,col,2.5,true)
 if chosen:
  draw_arc(pt,r+7.+sin(t*3.)*1.4,0,TAU,60,BRASS,2.,true)
  for h in 4:
   var v=Vector2.RIGHT.rotated(PI*.5*h)
   draw_line(pt+v*(r+5),pt+v*(r+13),BRASS,3,true)
 if kind<0:
  seal(pt,21,idx,col)
  return
 var x=pt.x
 var y=pt.y
 if kind==0:
  for l in 3:
   var base=pt+Vector2((l-1)*7,12)
   var tip=base+Vector2((l-1)*5,-23+abs(l-1)*5)
   draw_line(base,tip,col,2,true)
   for h in 3:
    var p=base.lerp(tip,.45+h*.25)
    draw_line(p,p+Vector2(-4,-5),BRASS,2,true)
    draw_line(p,p+Vector2(4,-5),BRASS,2,true)
 elif kind==1:
  draw_colored_polygon([pt+Vector2(-16,0),pt+Vector2(-10,-12),pt+Vector2(10,-12),pt+Vector2(16,0)],col)
  for j in 5:draw_circle(pt+Vector2((j-2)*6,0),3,BRASS if j%2 else col)
  for dx in [-12,10]:rect(x+dx,y,2,13,col)
  rect(x-14,y+10,28,4,col)
 else:
  for j in 3:
   rect(x-15+j*11,y-11,8,8,col)
  rect(x-15,y-4,30,16,col)
  rect(x-4,y+3,8,9,DEEP)

func show_front(lines_only):
 for id in banners:
  var data=banners[id]
  var foe=int(data[5])
  if foe<=0 or data[6]<=0:continue
  var key=Vector2i(mini(id,foe),maxi(id,foe))
  if !road_data.has(key):continue
  var road=road_data[key]
  var pts=PackedVector2Array()
  for j in range(11,road.size(),2):pts.append(board_pos(road[j]-.5,road[j+1]-.5))
  if pts.size()<2:continue
  if lines_only:
   if id<foe:
    draw_polyline(pts,INK,8,true)
    draw_polyline(pts,ROSE,3,true)
   continue
  if id>foe:pts.reverse()
  var col=BANNERS[nation_row(id)/sim.NATION%6]
  var pins=[]
  for j in 3:
   if !data[15+j]:continue
   var left=maxf(0,data[15+j]-1)*unit
   var pos=pts[-1]
   for k in range(1,pts.size()):
    var segment=pts[k-1].distance_to(pts[k])
    if left<=segment:
     pos=pts[k-1].lerp(pts[k],left/maxf(.1,segment))
     break
    left-=segment
   if Rect2(12,112,board_edge-24,651).has_point(pos):pins.append([pos,j])
  pins.sort_custom(func(a,b):return a[0].x<b[0].x)
  var previous_x=0.
  for i in pins.size():
   var anchor=pins[i][0]
   var x=clampf(anchor.x,previous_x+51.,board_edge-35.-(pins.size()-1-i)*51.)
   var pos=Vector2(x,clampf(anchor.y+(99 if id<foe else -63),134.,743.))
   previous_x=x
   draw_line(anchor,pos,Color(col,.75),1.4,true)
   draw_circle(anchor,4,col,true,-1,true)
   draw_circle(pos,22,INK,true,-1,true)
   draw_arc(pos,21,0,TAU,32,col,2,true)
   text(pos.x-21,pos.y-15,CORPS[pins[i][1]].left(1),22,col,42,HORIZONTAL_ALIGNMENT_CENTER)

func campaign_progress():
 for i in range(0,sim.relations.size(),sim.PAIR):
  if int(sim.relations[i+2])!=3:continue
  var first=int(sim.relations[i])
  if nation_id!=first and nation_id!=int(sim.relations[i+1]):continue
  var advantage=sim.relations[i+5]*(1 if nation_id==first else -1)
  return [advantage,1+int((sim.stats[0]-sim.relations[i+6])/12)]
 return [0.,0]

func empire_map():
 var safe=Rect2(42,140,board_edge-84,610)
 show_front(true)
 for p in provinces:
  var path=PackedVector2Array()
  for j in range(11,p.size(),2):path.append(board_pos(p[j]-.5,p[j+1]-.5))
  if path.size()>1:
   draw_polyline(path,Color("07171dbb"),8,true)
   draw_polyline(path,BRASS if p[7] else Color("d9ddc3"),4 if p[7] else 2,true)
 for i in range(0,sim.nations.size(),sim.NATION):
  var pt=map_point(i)
  if !safe.has_point(pt):continue
  var id=int(sim.nations[i])
  var col=BANNERS[i/sim.NATION%6]
  pin_castle(pt,col,-1,id==nation_id,i/sim.NATION)
  var label=realm_name(id)
  if banners[id][2]:label+=" · 属国"
  var width=135 if banners[id][2] else 94
  var label_y=pt.y-84 if pt.y>595 else pt.y+42
  rect(pt.x-width*.5,label_y,width,38,Color("05141cea"))
  text(pt.x-width*.5,label_y+3,label,22,col,width,HORIZONTAL_ALIGNMENT_CENTER)
 for p in provinces:
  var pt=board_pos(p[2],p[3])
  if !safe.has_point(pt):continue
  var mine=p[0]==nation_id
  var col=BANNERS[nation_row(int(p[0]))/sim.NATION%6] if p[9]>0 else ROSE
  pin_castle(pt,col,int(p[4]),mine and selected_province==p[1] and !sheet)
  if mine:zone(pt.x-36,pt.y-36,72,72,"province:"+str(int(p[1])))
 if !sheet and selected_province<0 and site.x>=0:
  var pt=board_pos(site.x,site.y)
  if safe.has_point(pt):
   var col=BRASS if site_code==1 else ROSE
   draw_circle(pt,38,Color(INK,.78),true,-1,true)
   compass(pt,28,col)
   draw_arc(pt,39,0,TAU,64,col,2,true)
   draw_arc(pt,44+sin(t*3.)*3,0,TAU,64,Color(col,.55),2,true)
 show_front(false)
 if sheet==1:plaque(24,120,193,74,"进入战场","royal:6",true,BRASS,24)
 elif sheet==0:plaque(24,120,193,74,"规划新区","royal:5",true,BRASS,24)
 plaque(board_edge-137,120,112,74,"全境","emp_focus",false,BRASS,22)
 if sheet==1 and empire_data[5] and ttl<=0:
  var foe=int(empire_data[5])
  var battle=campaign_progress()
  var score=battle[0]
  var w=board_edge-60
  var center=board_edge*.5
  var col=BANNERS[nation_row(nation_id)/sim.NATION%6]
  var hostile=BANNERS[nation_row(foe)/sim.NATION%6]
  rect(24,680,board_edge-48,93,Color("04171ff5"))
  text(47,693,realm_name(nation_id)+"   %+.0f"%score,23,col)
  right(board_edge-48,693,realm_name(foe)+("   %+.0f"%(-score) if absf(score)>=.5 else "   0"),23,hostile)
  text(30,694,"战役第 %d 天   /   20"%[battle[1]],21,IVORY,w,HORIZONTAL_ALIGNMENT_CENTER)
  var split_x=center+score*(w-42)*.005
  line(50,748,split_x,748,col,5)
  line(split_x,748,board_edge-50,748,hostile,5)
  line(center,741,center,755,IVORY,1)
  draw_circle(Vector2(split_x,748),7,BRASS,true,-1,true)

func primary(label,cmd):
 var hover=zone(24,650,522,82,cmd) if cmd!="" else false
 var fill=Color("fbe1aa") if hover else BRASS if cmd!="" else Color("193039")
 rect(24,650,522,82,fill)
 draw_rect(Rect2(30,656,510,70),Color("806b4b") if cmd!="" else STROKE,false,1)
 text(26,670,label,26,INK if cmd!="" else GREY,518,HORIZONTAL_ALIGNMENT_CENTER)

func strip(labels,selected,key,y):
 var w=522./labels.size()
 for i in labels.size():plaque(24+i*w,y,w-2,78,labels[i],key+":"+str(i),i==selected,CYAN,24)

func draw_empire():
 if empire_data.size()<18:return
 var j=nation_row(nation_id)
 var v=sim.nations.slice(j,j+sim.NATION)
 var col=BANNERS[j/sim.NATION%6]
 empire_map()
 rect(0,0,board_edge,100,DEEP)
 rect(0,790,board_edge,110,DEEP)
 line(0,100,board_edge,100,Color("877351"))
 line(0,790,board_edge,790,STROKE)
 title_text(27,23,"帝国疆域",34,IVORY)
 text(206,33,"第 %d 天"%[1+int(sim.stats[0]/12)],22,BRASS)
 var edge=board_edge-438
 plaque(edge,10,137,80,"运行" if paused else "暂停","pause",paused,BRASS,24)
 plaque(edge+144,10,137,80,"+ 1 天","day",false,BRASS,24)
 plaque(edge+288,10,132,80,"3×","speed:3",!paused and speed==3,BRASS,24)
 var w=(board_edge-40)/4.
 for k in 4:
  plaque(14+k*w,804,w-4,82,["战略地图","首都","存档","王朝"][k],["map","city","files","royal:4"][k],k==3,BRASS,24)
 rect(board_edge,0,570*board_scale,900,Color("0a1b23"))
 line(board_edge,0,board_edge,900,Color("a4895b"),2)
 var top=(900-750*board_scale)*.5
 if top>20:
  text(board_edge+24,23,"I M P E R I U M    /    王 国 议 会",18,BRASS)
  line(board_edge+24,65,1416,65,STROKE)
  text(board_edge+24,847,"点选地图选址     ·     拖动平移     ·     滚轮或双指缩放",18,GREY)
 zone_offset=Vector2(board_edge,top)
 zone_scale=board_scale
 draw_set_transform(zone_offset,0,Vector2.ONE*zone_scale)
 title_text(26,14,realm_name(nation_id),35,IVORY)
 text(27,68,"分城  %d / 4     军力  %d"%[own.size(),int(v[7])],21,col)
 plaque(262,15,85,78,"<","empire_cycle:-1",false,col,30)
 plaque(353,15,85,78,">","empire_cycle:1",false,col,30)
 plaque(445,15,101,78,"放大" if board_scale<1.1 else "标准","emp_scale",false,col,22)
 for k in 3:
  var x=27+k*177
  text(x,111,["国库","木材","粮食"][k],21,GREY)
  text(x+57,106,"%.1f"%v[[4,6,5][k]],25,BRASS if !k else WHITE)
 strip(["分城","军团","阶层","宗主"],sheet,"edict_page",161)
 match sheet:
  0:
   if selected_province<0:build_panel(v)
   else:
    for p in provinces:
     if p[0]==nation_id and p[1]==selected_province:province_panel(p,v)
  1:army_panel(v)
  2:law_panel(v)
  3:crown_panel(v)
 draw_set_transform(Vector2.ZERO)
 zone_offset=Vector2.ZERO
 zone_scale=1.

func build_panel(v):
 title_text(26,259,"设立分城",30)
 plaque(354,250,192,76,"换一处","picksite" if candidates.size() else "",false,BRASS,23)
 var valid=site_code==1
 text(28,311,"城址   %02d , %02d"%[site.x,site.y] if site.x>=0 else "尚未选址",23,CYAN if valid else ROSE)
 strip(OUTPOSTS,charter,"charter",358)
 text(27,457,SPECIALTY[charter],23,IVORY)
 text(27,505,"点选本国领土，距聚落 8 格、分城 6 格" if valid else DENIAL[-site_code],21,GREY if valid else ROSE)
 line(26,555,544,555,STROKE)
 text(27,580,"开拓费用",22,GREY)
 right(540,577,"14 金    8 木    6 粮",24,BRASS,358)
 var reason="已达四座分城上限" if own.size()>=4 else "请选择有效城址" if !valid else "国库、木材或存粮不足" if v[4]<14 or v[6]<8 or v[5]<6 else ""
 primary(reason if reason else "建立"+OUTPOSTS[charter],"colonize" if !reason else "")

func province_panel(p,v):
 var k=int(p[4])
 var level=int(p[5])
 var linked=p[9]>0
 title_text(26,255,OUTPOSTS[k]+"   %02d"%[selected_province+1],29)
 text(26,302,"%d 级   ·   %d 天   ·   %d , %d"%[level,p[8],p[2],p[3]],21,GREY)
 plaque(360,255,88,75,"<","townstep:-1" if own.size()>1 else "",false,CYAN,26)
 plaque(457,255,88,75,">","townstep:1" if own.size()>1 else "",false,CYAN,26)
 var multiplier=level*(1.5 if p[7] else 1.)*(.5 if p[6]<30 else 1.)
 text(26,357,["供粮  +%.1f"%[multiplier*1.6],"税金  +%.1f"%[multiplier*1.4],"木材  +%.1f    防御 +%d"%[multiplier,level*2]][k] if linked else "断供    每日民心 −8",22,IVORY if linked else ROSE)
 right(544,357,("官道" if p[7] else "土路")+"  %d 格"%p[9] if linked else "陆路中断",22,BRASS,190)
 text(26,400,"民心   %d"%p[6],22,ROSE if p[6]<30 else CYAN)
 right(544,400,"低于 30 减产，归零叛离",20,GREY,333)
 meter(27,446,514,p[6]/100.,ROSE if p[6]<30 else CYAN)
 plaque(23,465,256,80,"赈济  4 金 6 粮","fund" if linked and p[6]<100 else "",false,CYAN,22)
 plaque(286,465,260,80,"官道已通" if p[7] else "修路  8 金 5 木","road15" if linked and !p[7] else "",false,CYAN,22)
 plaque(23,555,523,78,"已达最高等级" if level>=3 else "扩建    %d 金    %d 木"%[12*level,6*level],"province_up" if linked and level<3 else "",false,BRASS,23)
 primary("开拓下一座分城" if own.size()<4 else "四座分城均已设立","newcity" if own.size()<4 else "")

func army_panel(v):
 var foe=int(empire_data[5])
 var m=int(empire_data[15+regiment])
 var length=int(empire_data[6])
 var pace=[4,6,3][regiment]
 var eta=ceili(maxi(0,length-maxi(0,m-1))/float(pace))
 title_text(26,256,"对阵  "+realm_name(foe) if foe else "驻守首都",28)
 right(542,264,"陆路 %d 格"%length if length>0 else "道路中断" if foe else "和平时期",22,ROSE if foe else CYAN)
 strip(CORPS,regiment,"corps",315)
 text(27,411,ARMS[regiment],23,IVORY)
 text(27,453,"日行 %d 格     每日消耗 %.1f 粮"%[pace,[.5,1.,.5][regiment]],22,GREY)
 if foe:
  text(26,505,("已抵达敌都" if !eta else "抵达还需 %d 天"%eta) if m else "待命    预计 %d 天抵达"%eta,23,CYAN)
  meter(27,551,514,(m-1.)/maxi(1,length),CYAN)
  var count=0
  for k in 3:
   if empire_data[15+k]:count+=1
  text(27,582,"已出征 %d 支    缺粮将自动撤回"%count if m else "调动所需    4 军力    3 金    2 粮",21,BRASS)
  var shortfall=v[7]<4*(count+1) or v[4]<3 or v[5]<2
  primary("撤回"+CORPS[regiment] if m else "军力或物资不足" if shortfall else "派遣"+CORPS[regiment],"march" if m or (!shortfall and length>0) else "")
 else:
  line(26,510,544,510,STROKE)
  text(26,535,"宣战后可分派三支军团。",23,CYAN)
  text(26,578,"军团抵达敌都后获胜，可收为属国。",21,GREY)
  primary("前往外交","talk")

func law_panel(v):
 var favor=empire_data
 var changes=[[2,1,0,0],[-2,3,1,-1],[-2,-1,3,0],[1,-1,-1,3]]
 for i in 4:
  var y=255+46*i
  var f=int(favor[7+i])
  text(28,y,["农户","商会","贵族","教士"][i],22,WHITE)
  meter(112,y+17,257,f*.01,ROSE if f<25 else CYAN)
  right(446,y,"%d"%f,23,BRASS,68)
  var delta=changes[policy][i]+int(!policy and f<55)-int(i==0 and v[5]<6)*3
  right(538,y,"%+d"%delta,23,ROSE if delta<0 else CYAN,73)
 strip(EDICTS,policy,"estate",451)
 text(26,549,LAWS[policy],22,IVORY)
 text(26,595,"现行政令    "+EDICTS[int(favor[1])]+"     好感低于 20 损失秩序",20,GREY)
 primary("政令已生效" if policy==favor[1] else "颁布"+EDICTS[policy]+"令    3 金","policy15" if policy!=favor[1] and v[4]>=3 else "")

func crown_panel(v):
 var lord=int(empire_data[2])
 var subjects=[]
 var amount=0.
 for id in banners:
  if banners[id][2]==nation_id:
   subjects.append(realm_name(id))
   amount+=banners[id][4]
 title_text(26,261,"宗主    "+realm_name(lord) if lord else "独立王国" if subjects.is_empty() else "宗主国",30)
 if lord:
  text(27,330,"今日纳贡    %.1f 金"%empire_data[4],24,BRASS)
  text(27,405,"独立意愿    %d / 100"%empire_data[3],25,CYAN)
  meter(27,464,514,empire_data[3]*.01,CYAN)
  text(27,502,"意愿达到 50 可赎回主权。",23,WHITE)
  text(27,555,"达到 100 自动独立。",23,GREY)
  primary("赎回主权    15 金","free15" if empire_data[3]>=50 and v[4]>=15 else "")
 else:
  text(26,326,"属国  %d     今日贡金  %.1f"%[subjects.size(),amount],24,BRASS)
  text(26,380,"    ".join(subjects) if subjects.size() else "尚未征服其他王国",23,CYAN,510)
  line(27,436,542,436,STROKE)
  text(26,470,"派军抵达敌都并取胜，可收取贡金。",22,WHITE)
  text(26,520,"有空位时接管对手等级最高的分城。",22,WHITE)
  text(26,572,"每个属国每日缴纳国库的 10%，上限 3 金。",21,GREY)
  primary("查看军团","edict_page:1")

