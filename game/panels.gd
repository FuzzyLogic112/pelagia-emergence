extends "res://atlas.gd"

func reload_data():
 data.clear()
 sorted.clear()
 if tab==5 or tab==6:
  data=sim.live.get_data(7 if tab==5 else 9)
  if tab==5:form_of_clade=sim.live.get_data(19)
  var stride=8 if tab==5 else 4
  for i in range(0,data.size(),stride):
   if tab==6 or !live_only or data[i+3]>0:sorted.append(i)
  sorted.sort_custom(func(i,j):return data[i+3]>data[j+3])
  rows=sorted.size()
  offset=clampi(offset,0,maxi(0,rows-10))
 if tab in [7,8]:
  data=sim.live.get_data(8)
  events=sim.live.get_data(14)
  if sim.origin.size():control_data=sim.control.get_data(8)
  sample=clampi(sample,0,maxi(0,events.size()/4-6))

func region(x,w,title):
 rect(x,82,w,734,PANEL)
 line(x,82,x+w,82,CYAN,1.6)
 text(x+26,103,title,23)
 button(x+w-82,98,64,40,"收起","tab:0",false,15)
 line(x+25,153,x+w-25,153)

func environment():
 region(959,457,"世界编辑")
 choice(980,168,414,["实景","植被","温度","矿物"],[0,1,2,3],layer,"layer")
 var s=sim.stats
 for i in 4:
  var y=232+44*i
  text(989,y,["基础温度","突变倍率","矿物供给","洋流强度"][i],17,GREY)
  right(1239,y,("%.1f ℃" if i==0 else "%.1f ×")%s[12+i],17,WHITE,112)
  button(1260,y-6,65,37,"−","tune:"+str(i*2))
  button(1327,y-6,65,37,"+","tune:"+str(i*2+1))
 line(984,412,1391,412)
 text(988,424,"画笔",17)
 choice(1144,418,250,["1 格","3 格","6 格"],[1,3,6],radius,"radius")
 for i in ACTIONS.size():
  button(981+i%4*103,470+int(i/4)*39,103,39,ACTIONS[i],"brush:"+str(i),brush==i,15)
 button(1290,548,103,39,"扩展地图","expand",false,15)
 text(987,601,FORMS[brush-7]+"  /  "+habitat(brush-7) if brush>=7 else "点击地图，右键复位",15,GREY)
 button(1227,591,165,39,"全部生物    B","atlas",brush>=11,15)
 line(984,636,1391,636)
 text(988,648,"环境事件    /    持续五天",16,CYAN)
 for i in 4:button(981+i*103,682,103,42,["寒潮","热浪","藻华","矿物枯竭"][i],"shock:"+str(i+1),false,15)
 button(981,743,412,46,"大灭绝    /    约 80% 个体","purge")

func specimen_panel():
 var x=872 if tab==4 else 948
 region(x,1416-x,["个体解剖","基因组","神经网络"][tab-2])
 if specimen.is_empty():
  text(x+30,217,"个体已离开，点击地图重新选择。",17,GREY)
  button(x+30,300,273,45,"寻找最近存活个体","locate")
  return
 var v=specimen
 text(x+26,171,"个体 %d    /    谱系 %d    /    第 %d 代"%[v[0],v[1],v[2]],17,CYAN)
 if tab==2:
  button(976,215,147,39,FORMS[int(v[-1])],"atlas",true,16)
  if int(v[-1])==23 and employer:
   button(1252,215,137,39,"聚落 %02d"%employer,"employer",false,16)
   var tool=["","  /  斧","  /  锤","  /  铲"][equipped]
   text(985,266,["幼体","采集","建造","耕作"][role]+tool,16,GOLD)
  line(979,448,1385,448)
  var labels=["能量","年龄","后代","特化结构","活动网络","运动输出","捕食倾向","逃逸倾向"]
  var fields=["%.3f / 3"%v[8],"%.1f 天"%(v[3]/12.),str(int(v[4])),ORGAN[int(v[-1])],"%d 节点    %d 连接"%[v[9],v[10]],"%.3f"%v[37],"%.3f"%v[39],"%.3f"%v[40]]
  for i in labels.size():
   text(982,460+32*i,labels[i],16,GREY)
   right(1382,460+32*i,fields[i],17)
  button(975,737,138,46,"取消追踪" if pin else "追踪","pin",pin)
  button(1114,737,136,46,"基因组","tab:3")
  button(1252,737,138,46,"神经网络","tab:4")
 elif tab==3:
  for i in 18:
   var y=209+i*26
   if zone(970,y,422,26,"gene:"+str(i)) or i==active_gene:rect(971,y,421,26,Color("21404e"))
   text(977,y,TRAITS[i],15,WHITE if i==active_gene else GREY)
   meter(1068,y+12,183,v[11+i])
   right(1313,y,"%.2f"%v[11+i],15,WHITE,56)
   if reference.size():right(1382,y,"%+.2f"%(v[11+i]-reference[11+i]),14,GOLD,70)
  button(976,689,174,42,"固定对比样本","compare",reference.size()>0,16)
  button(1154,689,115,42,"− 0.05","minus")
  button(1272,689,115,42,"+ 0.05","plus")
  text(979,744,"修改 "+TRAITS[active_gene]+" 会影响个体及其后代。",15,GREY)
  if reference.size():text(979,771,"金色数值为与个体 %d 的差值"%reference[0],15,GOLD)
 else:network(v)

func network(v):
 var inputs=["食物","威胁","同类","温差","能量","方向","信号","偏置"]
 var outputs=["运动","转向","捕食","逃离","繁殖","交流"]
 var positions=[]
 var count=int(v[9])
 for i in count:
  if i<8:positions.append(Vector2(981,265+56*i))
  elif i<14:positions.append(Vector2(1295,284+68*(i-8)))
  else:positions.append(Vector2(1138,470+(i-14-(count-15)*.5)*43))
 for i in int(v[10]):
  var j=29+count+i*3
  var a=positions[int(v[j])]
  var b=positions[int(v[j+1])]
  var value=v[j+2]
  var col=Color(CYAN if value>=0. else ROSE,clampf(.27+abs(v[29+int(v[j])])*.65,.28,.94))
  if a==b:draw_arc(a+Vector2(12,0),14,0,TAU,28,col,1.6,true)
  else:
   draw_line(a,b,col,clampf(abs(value)*1.42,.6,3.),true)
   var dir=(b-a).normalized()
   var end=b-dir*13
   draw_colored_polygon(PackedVector2Array([end,end-dir.rotated(.4)*8,end-dir.rotated(-.4)*8]),col)
 for i in count:
  var p=positions[i]
  var z=v[29+i]
  draw_circle(p,11,INK)
  draw_arc(p,11,0,TAU,24,GREY,1.,true)
  draw_circle(p,2+minf(1.,abs(z))*7.,GOLD if z>0 else CYAN)
  if i<8:text(913,p.y-12,inputs[i],15)
  elif i<14:text(1322,p.y-12,outputs[i-8],15)
 text(903,707,"%d 个节点    %d 条连接    %d 个记忆节点"%[count,v[10],count-14],17)
 text(903,751,"蓝线兴奋，红线抑制。圆心大小表示当前活动强度。",15,GREY)

func network_node(pos,id,col):
 var hot=zone(pos.x-39,pos.y-17,78,34,"clade:"+str(id))
 var c=GOLD if id==shown or hot else col
 rect(pos.x-37,pos.y-15,74,30,INK)
 draw_rect(Rect2(pos-Vector2(37,15),Vector2(74,30)),c,false,1.)
 text(pos.x-37,pos.y-12,"S%d"%id,15,c,74,HORIZONTAL_ALIGNMENT_CENTER)

func tree_view():
 if data.is_empty():return
 rect(27,393,674,342,PANEL)
 text(52,408,"谱系分支",19)
 right(679,412,"亲本    /    焦点    /    直系后代",15,GREY,318)
 line(52,450,679,450)
 var id=shown
 if !id or id>data.size()/8:id=int(sorted[offset]/8)+1 if rows else 1
 var parent=int(data[(id-1)*8])
 var root_node=Vector2(299,580)
 var children=[]
 for i in range(0,data.size(),8):
  if int(data[i])==id:children.append(i/8+1)
  if children.size()==6:break
 if parent:
  line(116,580,299,580,CYAN)
  network_node(Vector2(116,580),parent,CYAN)
 else:text(76,566,"始祖谱系",16,GREY)
 line(171,580,299,580,CYAN)
 if children.is_empty():text(446,567,"尚未发生分化",16,GREY)
 for i in children.size():
  var pos=Vector2(562,580+(i-(children.size()-1)*.5)*39)
  var family=children[i]
  var color=CYAN if data[(family-1)*8+3] else ROSE
  line(299,580,420,580,EDGE)
  line(420,580,420,pos.y,color)
  line(420,pos.y,pos.x-38,pos.y,color)
  network_node(pos,family,color)
 network_node(root_node,id,GOLD)
 text(51,697,"点击节点可沿树追溯。红色表示已灭绝，最多显示前六个子分支。",15,GREY)

func food_web():
 if !rows:return
 rect(27,370,674,379,PANEL)
 text(52,388,"群落接触",19)
 var colors=[ROSE,GOLD,CYAN,GREY]
 for i in 4:text(341+83*i,391,["捕食","寄生","共享","竞争"][i],16,colors[i])
 var nodes={}
 var pairs=[]
 for i in mini(rows-offset,10):
  var j=sorted[offset+i]
  var src=int(data[j])
  var dst=int(data[j+1])
  if nodes.size()>=8 and (!nodes.has(src) or !nodes.has(dst)):continue
  nodes[src]=null
  nodes[dst]=null
  pairs.append(j)
 var k=0
 for id in nodes.keys():
  nodes[id]=Vector2(363,562)+Vector2(241,115)*Vector2.from_angle(k*TAU/nodes.size())
  k+=1
 for j in pairs:
  var a=nodes[int(data[j])]
  var b=nodes[int(data[j+1])]
  var along=(b-a).normalized()
  var perp=along.orthogonal()
  var color=colors[int(data[j+2])]
  var mid=(a+b)*.5+perp*(14.+data[j+2]*11.)
  var dir=(b-mid).normalized()
  var end=b-dir*minf(39./maxf(.01,abs(dir.x)),18./maxf(.01,abs(dir.y)))
  draw_polyline(PackedVector2Array([a,mid,end]),Color(color,.77),1.+log(data[j+3]+1.)*.22,true)
  draw_colored_polygon(PackedVector2Array([end,end-dir.rotated(.46)*11,end-dir.rotated(-.46)*11]),color)
 for id in nodes.keys():network_node(nodes[id],id,CYAN)
 text(52,711,"箭头由发起方指向接触对象。翻页查看其他高频关系。",15,GREY)

func species_panel():
 var family=tab==5
 region(736,680,"物种谱系" if family else "生态关系")
 if family:
  tree_view()
  button(769,165,136,41,"存活谱系","live",live_only)
  button(909,165,136,41,"全部谱系","all",!live_only)
  button(1180,165,195,41,"生物图鉴    B","atlas")
  for i in 6:text([775,873,982,1081,1180,1269][i],220,["谱系","体形","亲本","出现日","存活","累计出生"][i],16,GREY)
 else:
  food_web()
  text(766,172,"接触计次，按频率排序。点击一行定位发起方。",16,GREY)
  for i in 4:text([775,888,1055,1204][i],220,["发起方","关系","对象","次数"][i],16,CYAN)
 for i in mini(10,rows-offset):
  var j=sorted[offset+i]
  var y=254+i*39
  var id=int(j/8)+1 if family else int(data[j])
  if zone(764,y,619,38,"clade:"+str(id)):rect(764,y,619,38,EDGE)
  text(775,y+4,"S%d"%id,16,CYAN)
  if family:
   text(873,y+4,FORMS[int(form_of_clade[id-1])],16)
   text(982,y+4,"S%d"%data[j] if data[j] else "始祖",16)
   text(1081,y+4,str(1+int(data[j+1]/12)),16)
   text(1180,y+4,int(data[j+3]) if data[j+3] else "灭绝",16,GOLD if data[j+3] else ROSE)
   text(1269,y+4,int(data[j+4]),16)
  else:
   text(888,y+4,["捕食","寄生","共享能量","资源竞争"][int(data[j+2])],16,GOLD)
   text(1055,y+4,"S%d"%data[j+1],16)
   text(1204,y+4,int(data[j+3]),16)
 if rows==0:text(768,288,"等待群落发生接触。",17,GREY)
 text(769,651,"%d 条记录"%rows,15,GREY)
 button(1126,645,124,39,"上一页","prev")
 button(1251,645,124,39,"下一页","next")
 if family and data.size():
  var id=shown
  if !id or id>data.size()/8:id=int(sorted[offset]/8)+1 if rows else 1
  var chain=[]
  for i in 6:
   chain.push_front("S%d"%id)
   id=int(data[(id-1)*8])
   if !id:break
  text(770,709,"祖先路径    "+("…  " if id else "")+"  →  ".join(chain),16,GOLD)
  text(770,761,"点击谱系查看亲缘路径并在地图中定位。",15,GREY)

func draw_history():
 var lab=tab==8
 region(386,1030,"平行实验室" if lab else "演化历史")
 var pair=sim.origin.size()>0
 choice(416,168,739,["个体","物种","世代","植被","温度","光合","护甲"],[1,2,3,4,5,6,7],chart,"chart")
 button(1211,168,172,43,"导出 CSV","csv")
 var lo=0.
 var hi=0.01
 var series=[data,control_data] if pair else [data]
 for points in series:
  for j in range(chart,points.size(),8):
   hi=maxf(hi,points[j])
   lo=minf(lo,points[j])
 for i in 5:
  var y=250+i*50
  line(514,y,1375,y)
  right(497,y-10,"%.2f"%lerpf(hi,lo,i*.25) if hi<100 else str(roundi(lerpf(hi,lo,i*.25))),14,GREY,87)
 var span=maxf(12,sim.stats[0])
 for k in series.size():
  var pts=PackedVector2Array()
  var src=series[k]
  for j in range(0,src.size(),8):
   if k==1 and src[j]<sim.split:continue
   pts.append(Vector2(514+861*src[j]/span,450-(src[j+chart]-lo)*200/(hi-lo)))
  if pts.size()>1:draw_polyline(pts,CYAN if k==0 else GOLD,2.,true)
  elif pts.size():draw_circle(pts[0],3,CYAN)
 if pair:
  var mark=514+861*sim.split/span
  line(mark,245,mark,451,GOLD,1)
 text(514,464,"第 1 天",15,GREY)
 right(1376,464,"第 %d 天"%[1+int(sim.stats[0]/12)],15,GREY)
 text(748,462,"处理组" if pair else "每日采样",16,CYAN)
 if pair:text(871,462,"对照组",16,GOLD)
 if lab:
  if !pair:
   text(426,532,"复制当前世界，随后只改变处理组的条件。",21)
   text(426,589,"两组拥有相同初态和随机数状态，按相同步数推演。",18,GREY)
   text(426,626,"单次演化结果受随机性影响，可回退并复现实验。",18,GREY)
   button(426,704,261,53,"建立对照","fork",true)
  else:
   var a=sim.stats
   var b=sim.ref_stats
   text(427,517,"分岔于第 %d 天     /     同步推进 %d 步"%[1+int(sim.split/12),a[0]-sim.split],17,GREY)
   for i in 2:
    var s=a if !i else b
    text(428,559+38*i,["处理组","对照组"][i]+"       %.1f ℃         %d 个体          %d 物种          第 %d 代"%[s[12],s[1],s[2],s[3]],18,CYAN if !i else GOLD)
   text(427,649,"差值    %+d 个体       %+d 物种       %+d 代"%[a[1]-b[1],a[2]-b[2],a[3]-b[3]],17)
   for i in 5:button(424+i*190,714,185,50,["干预处理组","推演 50 天","推演 200 天","回到原点","结束对照"][i],["tab:1","run:50","run:200","rewind","finish"][i],false,16)
 else:
  var s=sim.stats
  text(424,505,"累计出生 %d     死亡 %d     重组 %d     网络变异 %d     分化 %d"%[s[4],s[5],s[9],s[7],s[6]],17,CYAN)
  for i in mini(6,events.size()/4-sample):
   var j=events.size()-4*(sample+i+1)
   var a=int(events[j+2])
   var b=int(events[j+3])
   var title=""
   match int(events[j+1]):
    7:title="谱系 S%d 演化出%s"%[b,FORMS[a]]
    8:title="聚落 %02d 进入%s阶段"%[b,PHASES[a]]
    9:title="聚落 %02d 被废弃"%b
    10:title=realm_name(a)+"建国"
    11:title=realm_name(a)+"解体"
    12:title=realm_name(a)+"掌握了"+TECH[b]
    13,14,15,16,17,18,19:
     title=realm_name(a)+["与%s通商","与%s结盟","向%s宣战","与%s停战","战胜%s","援助%s","与%s解约"][int(events[j+1])-13]%realm_name(b)
    20:title=realm_name(a)+"改行"+["民生","求知","扩军"][b]+"政策"
    21,22:title=realm_name(a)+("开工建设" if events[j+1]==21 else "建成")+PROJECTS[b]
    23,24,25,26,27,28:title=realm_name(a)+"与"+realm_name(b)+["铺设驿道","封路","陆路中断","陆路恢复","商路改道","解除封锁"][int(events[j+1])-23]
    29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49:title=imperial_event(int(events[j+1]),a,b)
    _:title=["地图扩展到 %d 格"%a,"谱系 S%d 从 S%d 分化"%[a,b],"谱系 S%d 灭绝"%a,"环境事件开始","环境恢复","大灭绝","修改个体 %d 的性状"%a][int(events[j+1])]
   text(426,551+37*i,"第 %d 天"%[1+int(events[j]/12)],16,GREY)
   text(592,551+37*i,title,16)
  button(1190,585,181,45,"更早事件","older")
  button(1190,642,181,45,"较新事件","later")
  button(1190,699,181,45,"推演 200 天","run:200")

func sea_view():
 if specimen.size():
  var p=(Vector2(specimen[5],specimen[6])-focus)*unit+field.view
  draw_arc(p,maxf(17,unit*.55),0,TAU,54,GOLD,1.6,true)
  tick(p.x,p.y-maxf(17,unit*.55),4,GOLD)
 if immersive:return
 hud()
 if tab==1:
  environment()
  if brush and pointer.x<950 and dialog=="":
   var color=GOLD
   if brush>=7:
    var cell=Vector2i((focus+(pointer-field.view)/unit).floor())
    var valid=cell.x>=0 and cell.y>=0 and cell.x<sim.stats[10] and cell.y<sim.stats[10]
    if valid and field.terrain!=null:
     var dep=field.terrain.get_pixelv(cell).r
     valid=dep>0 if brush<19 else (dep<=.45 if brush<21 else dep==0)
    color=CYAN if valid else ROSE
    if !valid:text(pointer.x+21,pointer.y-10,"请选择"+habitat(brush-7),15,ROSE)
   draw_arc(pointer,16 if brush>=7 else radius*unit,0,TAU,72,color,1.7,true)
 elif tab in [2,3,4]:specimen_panel()
 elif tab in [5,6]:species_panel()
 elif tab in [7,8]:draw_history()
 outline()


