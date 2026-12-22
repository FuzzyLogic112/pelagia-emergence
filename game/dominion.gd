extends "res://society.gd"
const BANNERS=[Color("55e2d2"),Color("ffcf71"),Color("ff8871"),Color("bc99ff"),Color("b0d561"),Color("7fc2ff")]
const TREATIES=["中立","通商","同盟","交战","停战"]
const TINTS=[GREY,BRASS,Color("7ce3cb"),ROSE,GREY]
const POLICY=["民生","求知","扩军"]
const EFFECT=["提高农田收成","提高财政收入","强化军队训练","抵御干旱与温差","增加运量与关税","加强领土防御"]
const DEEP=Color("081820")
const STROKE=Color("294047")
var nation_id=0
var partner_id=0
var council=0
var council_zoom=false
var mandates=PackedFloat32Array()

func nation_row(id):
 for i in range(0,sim.nations.size(),sim.NATION):
  if int(sim.nations[i])==id:return i
 return -1

func ensure_nation():
 if sim.nations.is_empty():
  nation_id=0
  partner_id=0
  return
 if nation_row(nation_id)<0:nation_id=int(sim.nations[0])
 if partner_id==nation_id or nation_row(partner_id)<0:
  partner_id=0
  for i in range(0,sim.nations.size(),sim.NATION):
   if sim.nations[i]!=nation_id:
    partner_id=int(sim.nations[i])
    break

func select_realm(id):
 if nation_row(id)<0:return
 if id==partner_id:partner_id=nation_id
 nation_id=id
 ensure_nation()

func cycle_realm(direction):
 if !nation_id:return
 var row=nation_row(nation_id)
 select_realm(int(sim.nations[posmod(row+direction*sim.NATION,sim.nations.size())]))
 if !Rect2(94,155,747,580).has_point(map_point(nation_row(nation_id))):
  focus=capital(nation_row(nation_id))+Vector2(250./unit,0.)

func capital(row):
 return Vector2(sim.nations[row+1],sim.nations[row+2])

func map_point(row):
 return field.view+(capital(row)-focus)*unit

func strategic_fit():
 if !nation_id:
  unit=730./sim.stats[10]
  focus=Vector2.ONE*sim.stats[10]*.5+Vector2(250./unit,0.)
  return
 var bounds=Rect2(capital(0),Vector2.ZERO)
 for row in range(0,sim.nations.size(),sim.NATION):
  bounds=bounds.expand(capital(row))
 unit=minf(800./(bounds.size.x+18.),650./(bounds.size.y+17.))
 focus=bounds.get_center()+Vector2(253.,-12.)/unit
 pin=false

func pick_realm(q):
 var n=int(sim.stats[10])
 if !Rect2(0,0,n,n).has_point(q):return
 var grid=sim.live.bytes(28)
 if grid.size()!=n*n:return
 var index=int(grid[int(q.y)*n+int(q.x)])-1
 if index>=0 and index*sim.NATION<sim.nations.size():
  select_realm(int(sim.nations[index*sim.NATION]))

func pair_row():
 var pairs=sim.relations
 for i in range(0,pairs.size(),sim.PAIR):
  if (pairs[i]==nation_id and pairs[i+1]==partner_id) or (pairs[i]==partner_id and pairs[i+1]==nation_id):return i
 return -1

func issue_order(kind,value):
 var result=sim.live.get_data(27,nation_id,kind,value)
 if result.is_empty():return "未收到政令结果"
 if result[0]!=1:
  var errors=["政令无效","国家已不存在","政令无效","外交对象已失效","现有条约不允许该行动","国库不足","存粮不足","两国关系未达要求","请先研究前置技术","该技术已掌握","军力不足 8","停战期内无法宣战","一方已有战事，不能再开战线","没有通往对方的陆路"]
  return errors[clampi(-int(result[0]),0,13)]
 sim.refresh()
 if kind==8:return realm_name(nation_id)+"已恢复自主外交"
 if kind==0:return realm_name(nation_id)+"改行"+POLICY[value]+"政策"
 if kind==1:return realm_name(nation_id)+"开始研究"+TECH[value]
 return realm_name(nation_id)+"与"+realm_name(value)+["","","开通商路","缔结同盟","进入战争","达成停战","完成援助交割","解除条约"][kind]

func seal(p,r,index,col):
 draw_set_transform(p,0.,Vector2.ONE*(r/24.))
 var crest=PackedVector2Array([Vector2(-21,-21),Vector2(0,-25),Vector2(21,-21),Vector2(19,6),Vector2(14,15),Vector2(0,24),Vector2(-14,15),Vector2(-19,6),Vector2(-21,-21)])
 draw_colored_polygon(crest,Color("0a1822"))
 draw_polyline(crest,col,1.6,true)
 draw_colored_polygon([Vector2(0,-23),Vector2(19,-19),Vector2(17,5),Vector2(13,13),Vector2(0,22)],Color(col,.17))
 match index%3:
  0:
   for i in 3:
    var y=-5.+i*6.
    draw_polyline([Vector2(-13,y),Vector2(-6,y+2),Vector2(0,y-2),Vector2(6,y+2),Vector2(13,y)],col,2,true)
   draw_circle(Vector2(0,-14),3.,col,true,-1,true)
  1:compass(Vector2(0,-3),15,col)
  2:
   draw_polyline([Vector2(-14,4),Vector2(-5,-10),Vector2(4,4),Vector2(13,-7)],col,2.7,true)
   draw_polyline([Vector2(-10,9),Vector2(3,-12),Vector2(13,5)],col,1.6,true)
 draw_set_transform(Vector2.ZERO)

func plaque(x,y,w,h,label,cmd,active=false,col=BRASS,sz=19):
 var hover=cmd!="" and zone(x,y,w,h,cmd)
 var surface=Color("132932") if cmd!="" else Color("0c2029")
 if hover or active:surface=surface.lerp(col,.18 if hover else .11)
 rect(x+1,y+1,w-2,h-2,surface)
 draw_rect(Rect2(x+1,y+1,w-2,h-2),col if active else Color(col,.52) if hover else STROKE,false,1.)
 if active:
  rect(x+2,y+h-4,w-4,3,col)
  for dx in [x+2,x+w-14]:line(dx,y+2,dx+12,y+2,col,2)
  for dx in [x+2,x+w-2]:line(dx,y+2,dx,y+13,col,2)
 text(x,y+(h-sz)*.5-4,label,sz,col if hover or active else WHITE if cmd!="" else GREY,w,HORIZONTAL_ALIGNMENT_CENTER)

var city_open=false
var road_data={}
func read_roads():
 road_data.clear()
 var a=sim.live.get_data(32)
 var k=0
 while k+11<=a.size():
  var end=k+11+int(a[k+10])*2
  road_data[Vector2i(int(a[k]),int(a[k+1]))]=a.slice(k,end)
  k=end

func route(r,s):
 var pts=PackedVector2Array()
 for j in range(11,r.size(),2):
  pts.append(field.view+(Vector2(r[j],r[j+1])-focus)*unit)
 var col=TINTS[s]
 var blocked=s in [1,2] and r[5]<=0
 if pts.size()<2:
  pts.append(map_point(nation_row(r[0])))
  pts.append(map_point(nation_row(r[1])))
 var center=pts[0].lerp(pts[-1],.5)
 var length=0.
 for i in range(1,pts.size()):length+=pts[i-1].distance_to(pts[i])
 if blocked:col=ROSE
 var width=5. if r[3] and s in [1,2] else 2.
 if r[2]>=0:
  draw_polyline(pts,Color("0b1719aa"),width+3,true)
  draw_polyline(pts,col,width,true)
 else:
  for k in range(0,20,2):draw_line(pts[0].lerp(pts[-1],k*.05),pts[0].lerp(pts[-1],(k+1)*.05),col,2,true)
 var travel=fposmod(field.motion*.17,1.)
 for i in range(0,1 if blocked or s==4 else 3):
  var ratio=.5
  if i>0:
   if s==3:
    var pair=sim.relations
    var score=0.
    for j in range(0,pair.size(),sim.PAIR):
     if pair[j]==r[0] and pair[j+1]==r[1]:score=pair[j+5]
    ratio=.5+score*.0014+(-1 if i==1 else 1)*(.205+.042*cos(TAU*travel))
   else:ratio=travel if i==1 else 1.-travel
  var rest=length*ratio
  var p=pts[0]
  for k in range(1,pts.size()):
   var part=pts[k-1].distance_to(pts[k])
   if rest<=part:
    p=pts[k-1].lerp(pts[k],rest/maxf(.001,part))
    break
   rest-=part
  if !i:
   center=p
  elif s==3:
   var row=nation_row(r[i-1])
   var color=BANNERS[row/sim.NATION%6]
   var size=clampf(unit*2.1,32.,54.)
   for j in (3 if sim.nations[row+7]>9 else 1):
    var q=p+Vector2([0,-.41,.41][j]*size,(.17 if j!=0 else 0)*size)
    draw_circle(q+Vector2(0,size*.37),size*.17,Color(color,.73))
    draw_texture_rect_region(fauna.get_texture(),Rect2(q-Vector2.ONE*size*.5,Vector2.ONE*size),Rect2(769,513,254,254))
    draw_line(q+Vector2(size*.14,size*.22),q+Vector2(size*.2,-size*.52),IVORY,1.4)
   seal(p+Vector2(0,-size*.68),12,row/sim.NATION,color)
  else:
   draw_circle(p,7,DEEP)
   rect(p.x-4,p.y-4,8,8,BRASS)
   line(p.x,p.y-4,p.x,p.y+4,INK)
 var caption="封锁" if r[4] else "断供" if blocked else "驿道" if r[3] and s in [1,2] else TREATIES[s]
 rect(center.x-34,center.y-17,68,34,Color("04161af0"))
 text(center.x-34,center.y-12,caption,16,col,68,HORIZONTAL_ALIGNMENT_CENTER)
 if s in [1,2] and (r[0]==nation_id or r[1]==nation_id) and Rect2(50,128,833,560).has_point(center):
  zone(center.x-35,center.y-26,70,52,"freight:"+str(int(r[1] if nation_id==r[0] else r[0])))

func draw_chart():
 var pairs=sim.relations
 for k in range(0,pairs.size(),sim.PAIR):
  var s=int(pairs[k+2])
  if s==0 or (sim.nations.size()>sim.NATION*6 and pairs[k]!=nation_id and pairs[k+1]!=nation_id):continue
  var a=nation_row(int(pairs[k]))
  var b=nation_row(int(pairs[k+1]))
  var key=Vector2i(int(pairs[k]),int(pairs[k+1]))
  if a>=0 and b>=0 and road_data.has(key):route(road_data[key],s)
 var positions=[]
 var rows=range(0,sim.nations.size(),sim.NATION)
 if nation_id:
  var first=nation_row(nation_id)
  rows.erase(first)
  rows.push_front(first)
 for j in rows:
  var id=int(sim.nations[j])
  var p=map_point(j)
  if !Rect2(4,78,928,732).has_point(p):continue
  var col=BANNERS[(j/sim.NATION)%6]
  var active=id==nation_id
  var pos=Vector2(clampf(p.x-93.,10.,735.),p.y-107. if p.y>196. else p.y+45.)
  var box=Rect2(pos,Vector2(186,56))
  var clear=true
  for other in positions:
   if box.intersects(other):clear=false
  if !clear:
   draw_circle(p,7,col,true,-1,true)
   continue
  positions.append(box)
  var reach=Vector2(box.get_center().x,box.end.y if pos.y<p.y else pos.y)
  draw_line(p,reach,Color("0b141a"),3,true)
  draw_line(p,reach,col,1.4,true)
  var hover=zone(pos.x,pos.y,186,56,"realm:"+str(id))
  if active or hover:
   draw_arc(p,36.+1.6*sin(t*2.),0,TAU,64,Color(col,.74),1.8,true)
   draw_arc(p,41.,0,TAU,64,Color(col,.29),1.,true)
  rect(pos.x+3,pos.y+5,186,56,Color("0a141944"))
  draw_rect(box,Color("102b32") if hover else Color("07171ff5"))
  draw_rect(box,col if active else Color(col,.6),false,2. if active else 1.)
  seal(pos+Vector2(27,28),18,j/sim.NATION,col)
  title_text(pos.x+52,pos.y+12,realm_name(id),21,IVORY)
  right(pos.x+172,pos.y+17,"%d 人"%sim.nations[j+3],15,col,70)
 compass(Vector2(58,146),30,BRASS)
 text(42,91,"N",15,IVORY,32,HORIZONTAL_ALIGNMENT_CENTER)
 if nation_id:plaque(22,724,296,78,"帝国疆域    E","empire",true,CYAN,25)
 if nation_id:
  plaque(328,724,220,78,"城市建设    V","city",false,BRASS,23)
 if nation_id:plaque(558,724,188,78,"放大议事","magnify",false,BRASS,23)
 if nation_id:plaque(761,724,157,78,"王朝   R","royal:4",true,BRASS,24)
 else:plaque(768,735,140,56,"全境视图","overview")
 rect(0,812,935,88,DEEP)
 line(0,812,935,812,STROKE)
 for i in 4:
  var x=34+i*117
  var col=TINTS[i+1]
  line(x,855,x+21,855,col,2)
  draw_circle(Vector2(x+11,855),3,col)
  text(x+31,841,TREATIES[i+1],18,col)
 plaque(522,827,180,57,"聚落与分工","visit" if nation_id else "tab:9")
 plaque(717,827,191,57,"返回生态观察","tab:0")

func draw_dominion():
 if !council_zoom or !nation_id:draw_chart()
 else:rect(0,78,1440,822,Color("04161be6"))
 rect(935,76,505,824,DEEP)
 line(935,77,935,900,Color("827860"))
 rect(0,0,1440,78,Color("06141bf9"))
 line(0,78,1440,78,Color("75694f"))
 title_text(32,15,"帝国时代",31)
 line(202,19,202,58,STROKE)
 text(236,24,"第 %d 天   %02d 时"%[1+int(sim.stats[0]/12),int(sim.stats[0])%12*2],21,WHITE)
 plaque(434,10,108,57,"运行" if paused else "暂停","pause",paused)
 plaque(550,10,114,57,"+ 1 天","day")
 for i in 3:
  var multiplier=[1,3,10][i]
  plaque(690+88*i,10,84,57,"%d×"%multiplier,"speed:"+str(multiplier),!paused and speed==multiplier)
 plaque(1042,10,116,57,"大事记","tab:7")
 plaque(1168,10,116,57,"存档","files")
 plaque(1294,10,116,57,"菜单","home")
 var j=nation_row(nation_id)
 if j<0:
  compass(Vector2(1187,252),64,BRASS)
  title_text(965,354,"尚无国家",32,IVORY,445,HORIZONTAL_ALIGNMENT_CENTER)
  text(978,436,"有了成熟的社会，聚落才有机会建立国家。",19,GREY)
  text(978,475,"你可以继续发展聚落，或开局执掌三座城邦。",19,GREY)
  plaque(984,550,406,64,"观察聚落","tab:9")
  plaque(984,627,406,64,"新建列国世界","kingdoms",true)
  return
 var v=sim.nations.slice(j,j+sim.NATION)
 var index=j/sim.NATION
 var color=BANNERS[index%6]
 if council_zoom:
  large_council(v,index,color)
  return
 seal(Vector2(1000,149),38,index,color)
 title_text(1059,103,realm_name(nation_id),34)
 text(1061,160,"%d 居民    ·    %d 格领土"%[v[3],v[23]],17,color)
 plaque(1289,116,57,59,"<","cycle:-1")
 plaque(1354,116,57,59,">","cycle:1")
 for i in 3:
  var x=960+i*153
  var hover=zone(x,210,148,63,"council:"+str(i))
  if i==council or hover:rect(x,210,148,63,Color("14292f"))
  line(x,271,x+147,271,BRASS if i==council else STROKE,2.)
  text(x,226,["政务","外交","科技"][i],21,BRASS if i==council else WHITE,148,HORIZONTAL_ALIGNMENT_CENTER)
 match council:
  0:administration(v)
  1:diplomacy(v)
  2:research(v)
 line(965,812,1409,812,STROKE)
 var objective="度过 30 天后，保有一对盟国" if !sim.met else "目标达成   ·   列国结盟"
 if sim.goal!=6:objective="国家 %d    ·    聚落 %d"%[sim.nations.size()/sim.NATION,sim.towns.size()/sim.TOWN_STRIDE]
 text(967,842,objective,17,BRASS)
 if index*7<mandates.size() and mandates[index*7]:
  plaque(1277,828,136,57,"交还外交","edict:8:0",false,BRASS,17)
 else:right(1409,842,"自主外交",17,CYAN,115)

func large_council(v,index,color):
 rect(689,78,751,822,DEEP)
 line(688,79,688,900,STROKE)
 seal(Vector2(344,234),79,index,color)
 title_text(40,342,realm_name(nation_id),48,IVORY,608,HORIZONTAL_ALIGNMENT_CENTER)
 text(40,427,"%d 位居民    ·    %d 格领土"%[v[3],v[23]],25,color,608,HORIZONTAL_ALIGNMENT_CENTER)
 plaque(66,319,93,86,"<","cycle:-1",false,BRASS,25)
 plaque(528,319,93,86,">","cycle:1",false,BRASS,25)
 for k in 3:plaque(58+k*195,507,181,91,["政务","外交","科技"][k],"council:"+str(k),council==k,BRASS,29)
 if index*7<mandates.size() and mandates[index*7]:
  plaque(174,643,340,76,"交还外交","edict:8:0",false,CYAN,24)
 else:text(44,656,"自主外交",24,CYAN,600,HORIZONTAL_ALIGNMENT_CENTER)
 plaque(58,758,571,88,"返回战略地图","magnify",true,BRASS,26)
 zone_scale=1.48
 zone_offset=Vector2(725.,115.)-Vector2(962.,292.)*zone_scale
 draw_set_transform(zone_offset,0.,Vector2.ONE*zone_scale)
 match council:
  0:administration(v)
  1:diplomacy(v)
  2:research(v)
 zone_scale=1.
 zone_offset=Vector2.ZERO
 draw_set_transform(Vector2.ZERO)

func administration(v):
 for i in 3:
  var x=970+i*152
  text(x,301,["国库","存粮","木材"][i],17,GREY)
  text(x,330,"%.1f"%v[4+i],28,BRASS if i==0 else IVORY)
  if i==2:continue
  var balance=v[20+i]
  text(x,371,"%+.1f / 日"%balance,16,CYAN if balance>=0 else ROSE)
 line(965,412,1409,412,STROKE)
 for i in 3:
  var y=435+i*43
  text(969,y,["民心","影响力","军力"][i],18,WHITE)
  var value=v[[8,9,7][i]]
  var limit=100. if i<2 else maxf(50.,v[7])
  meter(1063,y+13,246,value/limit,[CYAN,BRASS,ROSE][i])
  right(1406,y,"%.1f"%value,18,WHITE,86)
 text(970,578,"施政方向",19,IVORY)
 right(1404,580,"%d 胜  %d 负    ·    厌战 %.0f"%[v[17],v[18],v[22]],16,GREY,285)
 for i in 3:
  plaque(964+i*152,622,142,61,POLICY[i],"edict:0:"+str(i),v[15]==i)
 text(970,701,["提高税收和影响力，增加国库结余。","投入更多资源，加快科技研究。","优先征募和操练，提升军力。"][int(v[15])],18,GREY)
 var current=int(v[13])
 text(970,757,"在研   "+TECH[current] if current>=0 else "暂无在研科技",17,BRASS)
 if current>=0:
  meter(1124,770,205,v[14],BRASS)
  right(1406,756,"%d%%"%(100*v[14]),17,BRASS,75)

func diplomacy(v):
 if !partner_id:
  text(973,328,"目前只有一个国家。",22,IVORY)
  text(973,390,"其他聚落建国后，便可开展外交。",19,GREY)
  return
 var rivals=[]
 for i in range(0,sim.nations.size(),sim.NATION):
  if sim.nations[i]!=nation_id:rivals.append(int(sim.nations[i]))
 var page=rivals.find(partner_id)/3
 var visible_rivals=rivals.slice(page*3,page*3+3)
 var width=450./visible_rivals.size()
 for k in visible_rivals.size():
  var id=visible_rivals[k]
  plaque(964+k*width,296,width-6,58,realm_name(id),"partner:"+str(id),id==partner_id,BANNERS[nation_row(id)/sim.NATION%6])
 if rivals.size()>3:plaque(1262,360,145,45,"更多国家","partner:"+str(rivals[(page*3+3)%rivals.size()]),false,BRASS,16)
 var i=pair_row()
 if i<0:return
 var r=sim.relations.slice(i,i+sim.PAIR)
 var state=int(r[2])
 text(969,376,TREATIES[state],22,TINTS[state])
 text(1054,380,"关系  %+.0f"%r[3],19,IVORY)
 var target_row=nation_row(partner_id)
 var note="累计贸易  %.1f"%r[4]
 if state==3:note="战局  %+.1f"%(r[5] if r[0]==nation_id else -r[5])
 if state==4:note="停战还剩 %d 天"%ceili(r[7]/12.)
 text(970,425,note,18,BRASS)
 right(1404,425,"双方军力   %.1f  /  %.1f"%[v[7],sim.nations[target_row+7]],18,WHITE,265)
 line(968,469,1408,469,STROKE)
 var labels=["通商","结盟","援助","解约","宣战","议和"]
 var cmds=[2,3,6,7,4,5]
 var able=[state==0,state==1,state!=3,state in [1,2],state==0,state==3]
 for k in 6:
  var cmd="edict:%d:%d"%[cmds[k],partner_id]
  plaque(963+(k%2)*229,488+(k/2)*70,216,60,labels[k],cmd if able[k] else "",k==4 and able[4],ROSE if k==4 else BRASS)
 var first=["通商需关系至少 0，花费 5 金。","结盟需关系至少 40，花费 8 金。","解除同盟后，双方回到中立。","议和后停战 12 天。","停战期内不能再次宣战。"][state]
 text(970,712,first,17,IVORY)
 text(970,742,"战争最长持续 20 天。" if state==3 else "援助送出 4 金、4 粮，关系提升 12。",17,GREY)
 if state in [1,2]:plaque(1224,764,180,46,"管理商路","freight",true,BRASS,17)
 if state==0:text(970,772,"宣战需军力 8，消耗 8 金、5 粮。",17,ROSE)

func research(v):
 var bits=int(v[12])
 var current=int(v[13])
 text(970,302,"基础技术",18,GREY)
 text(1213,302,"进阶技术",18,GREY)
 for i in 6:
  var x=964+(i/3)*245
  var y=351+(i%3)*126
  var finished=(bits&(1<<i))!=0
  var locked=i>=3 and (bits&(1<<(i%3)))==0
  var active=i==current
  var hover=false
  if !locked and !finished:hover=zone(x,y,201,108,"edict:1:"+str(i))
  rect(x,y,201,108,Color("23393a") if hover or active else Color("122630") if !locked else Color("0b1d25"))
  draw_rect(Rect2(x,y,201,108),BRASS if active or hover else STROKE,false,1.)
  if i<3:
   line(x+201,y+54,x+245,y+54,CYAN if finished else EDGE,2)
   line(x+231,y+47,x+241,y+54,CYAN if finished else EDGE,2)
   line(x+231,y+61,x+241,y+54,CYAN if finished else EDGE,2)
  title_text(x+15,y+8,TECH[i],22,GREY if locked else IVORY)
  text(x+15,y+42,EFFECT[i],16,GREY)
  var desc="已掌握" if finished else "先研究"+TECH[i%3] if locked else "研究中  %d%%"%(v[14]*100) if active else "研究   %d 点"%(30 if i<3 else 60)
  var idx=nation_row(nation_id)/sim.NATION*7+i+1
  if !finished and !locked and !active and idx<mandates.size() and mandates[idx]>0:
   desc="继续   %.1f / %d"%[mandates[idx],30 if i<3 else 60]
  text(x+15,y+73,desc,16,CYAN if finished else GREY if locked else BRASS)
  if active:meter(x,y+105,201,v[14],BRASS)
 text(970,745,"点选技术调整研究顺序，原有进度保留。",17,GREY)
 text(970,775,"完成后自动续研。" if bits!=63 else "六项技术均已掌握。",17,BRASS)
