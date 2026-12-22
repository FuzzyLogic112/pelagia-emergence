extends Node2D
const FONT=preload("res://sea.ttf")
const HERO=preload("res://harbor.png")
const CROWN=preload("res://crown.ttf")
const BRASS=Color("ebca8e")
const IVORY=Color("fff2d6")
const TECH=["农学","铸币","操练","灌溉","商路","筑城"]
const PROJECTS=["民居扩建","粮食磨坊","商贸街区","城防驻地","帝都大殿"]
const REALMS=["澜屿","琥珀","赤岬","远川","青丘","朔原","安陵","苍梧"]
const INK=Color("06151d")
const PANEL=Color("081923f8")
const CYAN=Color("91cfdb")
const WHITE=Color("ebf4ef")
const GOLD=Color("f4b679")
const GREY=Color("a2b9c4")
const EDGE=Color("29434f")
const ROSE=Color("df8678")
const NAMES=["观察","世界","解剖","基因","神经","物种","关系","历史","实验","文明","列国"]
const TRAITS=["体型","运动肢","护甲","感知","光合","颚力","消化","耐温","色素","体节","纤长度","早熟","育幼投入","亲群","寄生","尾部","易变性","对称性"]
const ACTIONS=["选择","植被","草地","浅海","深海","矿物","清除","引入光合","引入滤食","引入捕食","引入寄生"]
const GOALS=["自由演化","单一始祖","物种辐射","寒潮幸存","人类群落","文明演化","列国时代"]
const AIM=["从海陆混合群落开始，按 N 查看立体动物与人类。","从一个个体延续到第 25 代。","累计分化 10 次，同时维持 5 个物种。","寒潮开局，第 30 天后保有 500 个体。","让人类达到 10 人，并观察到同族分享食物。","从六人营地发展出有分工和公共粮仓的社会。","度过 30 天后，至少保有一对盟国。"]
const TAB_W=101
const PHASES=["营地","工具","定居","部落","农耕","社会"]
var sim=preload("res://session.gd").new()
var field=preload("res://field.gd").new()
var stage="home"
var tab=0
var pointer=Vector2(-10,-10)
var hits=[]
var zone_scale=1.
var zone_offset=Vector2.ZERO
var keyboard=-1
var t=0.
var focus=Vector2.ZERO
var unit=48.
var layer=0
var target=0
var pin=false
var specimen=PackedFloat32Array()
var reference=PackedFloat32Array()
var brush=0
var radius=2
var active_gene=0
var rows=0
var offset=0
var last_save=""
var sample=0
var archive=[]
var live_only=true
var speed=1
var paused=false
var immersive=false
var task=0
var map_size=3
var start_n=1600
var seed_id=104729
var batch=0
var details=true
var music_on=false
var auto=true
var announce=""
var ttl=0.
var confirm_id=""
var calling="home"
var dialog=""
var last_day=-1
var data=PackedFloat32Array()
var control_data=PackedFloat32Array()
var events=PackedFloat32Array()
var sorted=[]
var chart=1
var shown=0
var new_seed=false

func text(x,y,s,sz=18,col=WHITE,width=-1,alignment=HORIZONTAL_ALIGNMENT_LEFT):
 draw_string(FONT,Vector2(x,y+sz),str(s),alignment,width,sz,col)

func right(x,y,s,sz=18,col=WHITE,w=220):
 text(x-w,y,s,sz,col,w,HORIZONTAL_ALIGNMENT_RIGHT)

func rect(x,y,w,h,col=PANEL):
 draw_rect(Rect2(x,y,w,h),col)

func line(x,y,u,v,col=EDGE,thickness=1.):
 draw_line(Vector2(x,y),Vector2(u,v),col,thickness,true)

func zone(x,y,w,h,cmd):
 var local_box=Rect2(x,y,w,h)
 var box=Rect2(local_box.position*zone_scale+zone_offset,local_box.size*zone_scale)
 hits.append([box,cmd])
 var hover=box.has_point(pointer) or keyboard==hits.size()-1
 if keyboard==hits.size()-1:draw_rect(local_box.grow(-1),GOLD,false,1.5)
 return hover

func button(x,y,w,h,title,cmd,active=false,sz=17):
 var hover=zone(x,y,w,h,cmd)
 if hover or active:rect(x+2,y+2,w-4,h-4,Color("25505b") if hover else Color("1a3846"))
 else:rect(x+2,y+2,w-4,h-4,Color("112935"))
 if active:line(x+4,y+h-2,x+w-4,y+h-2,GOLD,2)
 text(x,y+(h-sz)*.5-3,title,sz,GOLD if active else (WHITE if hover else Color("c7d9df")),w,HORIZONTAL_ALIGNMENT_CENTER)

func meter(x,y,w,v,col=CYAN):
 rect(x,y,w,4,EDGE)
 rect(x,y,w*clampf(v,0,1),4,col)

func tick(x,y,r,col=CYAN):
 line(x-r,y,x+r,y,col)
 line(x,y-r,x,y+r,col)

func title_text(x,y,s,sz,col=IVORY,w=-1,alignment=HORIZONTAL_ALIGNMENT_LEFT):
 draw_string(CROWN,Vector2(x,y+sz),s,alignment,w,sz,col)

const HOUSES=["未立朝","望舒","长宁","昭明","云麓","景行","天衡","沧澜","星野"]
const HEIRS=["未指定","农政","经商","统军"]
const INCIDENTS=["太平","久旱无雨","流民叩关","国库告急","河堤决口"]
const PLOTS=["拆除","道路","民居","农田","市集","城墙","哨塔","王城"]
const STANCES=["常阵","固守","攻城"]
const OUTPOSTS=["屯田城","商埠","边塞"]
const EDICTS=["休养","通商","征兵","礼祭"]
const CORPS=["步兵","骑兵","弓兵"]
func imperial_event(code,a,b):
 var label=realm_name(a)
 match code:
  29,30,31,38:return label+{29:"建立",30:"扩建",31:"修筑官道至",38:"因叛乱失去"}[code]+OUTPOSTS[clampi(b,0,2)]
  32:return label+"颁布"+EDICTS[clampi(b,0,3)]+"令"
  33,34:return label+CORPS[clampi(b,0,2)]+("出征" if code==33 else "撤回")
  35:return label+"降服"+realm_name(b)
  36:return label+"接管"+realm_name(b)+"的分城"
  37:return label+"脱离"+realm_name(b)
  39,44:return label+("立朝" if code==39 else "政变改朝")+" · "+HOUSES[clampi(b,0,8)]
  40,41:return label+("立储" if code==40 else "新君登基")+" · "+HEIRS[clampi(b,0,3)]
  42:return label+"爆发王位纷争"
  43:return label+"平定内乱"
  45,46,47:return label+["急报","处置","错失时机"][code-45]+" · "+INCIDENTS[clampi(b,0,4)]
  48:return label+"新区 · "+PLOTS[clampi(b,0,7)]
  49:return label+"变阵 · "+STANCES[clampi(b,0,2)]
 return label

func realm_name(id):
 return REALMS[id-1] if id>0 and id<=REALMS.size() else "城邦 %02d"%id

func compass(p,r,c):
 draw_arc(p,r*.77,0,TAU,64,c,1,true)
 for i in 8:
  var v=Vector2.UP.rotated(i*PI/4.)
  var tip=p+v*r*(1.1 if i%2==0 else .62)
  var tangent=v.orthogonal()*r*.165
  draw_colored_polygon([p,tip,p+tangent],c)
  draw_colored_polygon([p,tip,p-tangent],Color(c,.36))
 draw_circle(p,r*.15,INK,true,-1,true)
 draw_circle(p,r*.075,c,true,-1,true)

func item(y,label,cmd):
 var hover=zone(104,y,372,59,cmd)
 if hover:
  rect(105,y,368,58,Color("e7c18c18"))
  line(105,y+6,105,y+53,BRASS,2)
 text(135 if hover else 121,y+12,label,23,BRASS if hover else WHITE)
 line(109,y+58,473,y+58,Color("e0c69338"))

func menu():
 var ratio=maxf(1440./HERO.get_width(),900./HERO.get_height())
 var size=HERO.get_size()*ratio
 draw_texture_rect(HERO,Rect2((Vector2(1440,900)-size)*.5,size),false)
 for j in 80:
  rect(j*10,0,10,900,Color(.01,.045,.065,.54*pow(1.-j/80.,1.25)))
 for i in 42:
  var x=fposmod(i*583.5+t*(2+i%3),1440.)
  var y=fposmod(i*137.8-t*(2+i%7),900.)
  draw_circle(Vector2(x,y),.55+(i%5)*.22,Color(.98,.83,.58,.24+.19*sin(t+i)),true,-1,true)
 compass(Vector2(132,108),25,BRASS)
 text(178,95,"P E L A G I A     /     E M E R G E N C E",16,BRASS)
 title_text(105,128,"涌 现",106)
 text(118,272,"数 字 生 命   ·   文 明 演 化",20,IVORY)
 var visit=zone(108,336,367,78,"kingdoms")
 rect(108,336,367,78,Color("ffe3a9") if visit else Color("e2c38e"))
 draw_rect(Rect2(113,341,357,68),Color("71512882"),false,1)
 title_text(135,356,"帝国时代",25,INK)
 text(288,363,"王朝兴替",17,Color("473725"))
 line(410,375,447,375,INK,1.5)
 line(437,368,447,375,INK,1.5)
 line(437,382,447,375,INK,1.5)
 var y=429
 if sim.stats.size()>0 or last_save!="":
  item(y,"继续游戏","resume" if sim.stats.size()>0 else "load:0")
  y+=59
 item(y,"文明演化","civilization")
 item(y+59,"新建世界","new")
 item(y+118,"载入存档","files")
 item(y+177,"游戏手册","help")
 item(y+236,"偏好设置","options")
 if !OS.has_feature("web"):item(y+295,"退出游戏","exit")
 right(1378,837,"P E L A G I A     /     1.0",15,IVORY,250)

func choice(x,y,w,labels,values,value,cmd):
 var width=w/float(labels.size())
 for i in labels.size():button(x+width*i,y,width,43,labels[i],cmd+":"+str(values[i]),value==values[i],16)

func modal():
 rect(0,0,1440,900,Color("020c14b8"))
 rect(280,102,880,696,Color("081923fc"))
 line(280,102,1160,102,CYAN,2)
 text(332,143,{"new":"建立新世界","files":"世界存档","options":"偏好设置","help":"观测手册","confirm":"请确认操作"}.get(dialog,""),30)
 button(1020,144,88,42,"返回","back")
 line(332,210,1108,210)
 if dialog=="new":
  text(332,234,"研究方向",17,GREY)
  choice(332,271,776,GOALS,[0,1,2,3,4,5,6],task,"task")
  text(335,330,AIM[task],18,GOLD)
  text(332,391,"世界尺度",18)
  if task==6:text(510,382,"64 × 64  /  三座城邦",19,CYAN)
  else:choice(495,382,613,["32 × 32","96 × 96","160 × 160","256 × 256"],[1,3,5,8],map_size,"size")
  text(332,462,"初始种群",18)
  if task==6:text(510,462,"三个拥有粮仓、国库和常备军的社会",18,CYAN)
  elif task==1:text(510,462,"1   /   单始祖",18,CYAN)
  elif task in [4,5]:text(510,462,"6 名人类、3 只赤鹿和 3 只羊驼",18,CYAN)
  else:choice(495,451,613,["240","1,600","10,000","50,000"],[240,1600,10000,50000],start_n,"count")
  text(332,529,"世界种子",18)
  button(495,520,310,44,str(seed_id)+("  |" if new_seed else ""),"seed",new_seed)
  button(815,520,293,44,"随机种子","random")
  text(332,591,"点击种子可用退格键编辑。同种子、同平台和相同操作可以重现实验。",16,GREY)
  if OS.has_feature("web"):text(332,627,"浏览器采用单线程推演。大型种群建议使用桌面版。",16,GOLD)
  button(825,692,283,55,"开始演化","start",true,21)
 elif dialog=="files":
  for i in 5:
   var y=246+i*90
   var info=sim.info(i)
   text(331,y,"自动" if !i else "%02d"%i,18,CYAN)
   text(405,y,info if info!="" else "空存档",16,WHITE if info!="" else GREY)
   if info!="":button(890,y-7,99,41,"载入","load:"+str(i))
   if i and sim.stats.size():button(995,y-7,111,41,"保存","save:"+str(i))
   line(331,y+53,1108,y+53)
  text(332,708,"每 30 天自动保存一次。手动保存包含平行分支。",16,GREY)
  if !OS.has_feature("web"):
   button(887,690,224,42,"导入 Studio 存档","legacy")
   text(332,747,"导入保留地形与存活群落，重建网络与谱系，原文件不变。",15,GREY)
 elif dialog=="options":
  var names=["环境音乐与战鼓","画面细节与战场人数","自动存档","全屏显示"]
  for i in 4:
   var y=258+i*95
   text(332,y,names[i],20)
   var on=[music_on,details,auto,DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN][i]
   button(960,y-6,148,44,"开启" if on else "关闭","switch:"+str(i),on)
  if !OS.has_feature("web"):button(333,687,255,47,"打开存档目录","folder")
 elif dialog=="help":
  var tips=[["镜头","滚轮缩放，拖动平移，F 总览全图，Tab 隐藏界面。"],["时间","空格暂停，右方向键推进一天。高速受设备性能限制。"],["标本","按 B 打开图鉴，N 查看立体动物。单击个体查看解剖。"],["世界","用草地画笔造陆。蛙蟹可在浅水生活，人类需要草地。"],["演化","后代继承性状与网络，连接和节点都可能突变。允许灭绝。"],["实验","建立对照后只改处理组。两组同步推演，可回退或导出。"],["王朝","按 R 立朝、立储，点新区规划道路，战场可变阵。Esc 返回。"],["存档","不同世界请分槽保存。浏览器清理站点数据会移除本地档案。"]]
  for i in tips.size():
   text(332,245+i*60,tips[i][0],18,GOLD)
   text(450,245+i*60,tips[i][1],17)
 elif dialog=="confirm":
  if confirm_id.begins_with("edict:4:"):
   text(332,292,"确认宣战？战争将消耗军力与钱粮，战败可能失去领土。",21,ROSE)
  else:text(332,292,"继续将替换当前进度。请先保存需要保留的世界或分支。",21)
  button(800,664,140,48,"取消","back")
  button(953,664,155,48,"确认","yes",true)

func outline():
 rect(0,0,1440,64,Color("06141ef5"))
 line(0,64,1440,64,EDGE)
 text(26,13,"涌 现",24,WHITE)
 line(123,17,123,47,EDGE)
 var s=sim.stats
 text(150,17,"第 %d 天    %02d 时"%[1+int(s[0]/12),int(s[0])%12*2],18)
 text(363,18,"%.1f ℃"%s[17],17,CYAN)
 button(500,11,83,42,"运行" if paused else "暂停","pause",paused)
 button(586,11,91,42,"+ 1 天","day")
 choice(696,11,294,["1×","5×","20×","100×"],[1,5,20,100],speed,"speed")
 button(1125,11,87,42,"全图","fit")
 button(1215,11,87,42,"存档","files")
 button(1305,11,108,42,"菜单","home")
 rect(0,835,1440,65,Color("05141ef7"))
 line(0,835,1440,835)
 for i in NAMES.size():
  var x=22+i*TAB_W
  var over=zone(x,837,TAB_W,61,"tab:"+str(i))
  if tab==i:
   rect(x,836,TAB_W,3,GOLD)
   rect(x,840,TAB_W,57,Color("153240"))
  text(x,855,NAMES[i],18,GOLD if tab==i else (WHITE if over else GREY),TAB_W,HORIZONTAL_ALIGNMENT_CENTER)
 text(1172,858,"C 文明    K 列国    Tab 沉浸",15,GREY)
 if batch>0:button(1148,852,266,42,"停止推演    余 %d 步"%batch,"stop",true)

func hud():
 var s=sim.stats
 if tab==9:
  rect(24,88,273,51,Color("061821e8"))
  var villagers=0
  for j in range(0,sim.towns.size(),sim.TOWN_STRIDE):villagers+=int(sim.towns[j+4])
  text(39,102,"定居人口  %d    /    聚落  %d"%[villagers,sim.towns.size()/sim.TOWN_STRIDE],16,WHITE)
 else:rect(24,88,239,161,Color("061821da"))
 for i in (0 if tab==9 else 3):
  text(44,105+45*i,["存活个体","现存物种","最高世代"][i],16,GREY)
  right(241,99+45*i,int(s[1+i]),23,WHITE,122)
 if sim.goal:
  var top=147 if tab==9 else 257
  rect(24,top,343,98 if sim.goal==4 else 62,Color("061821da"))
  text(32,top+5,("已达成    " if sim.met else "研究中    ")+GOALS[sim.goal],17,GOLD)
  text(32,top+37,AIM[sim.goal],15,WHITE)
 if sim.goal==4:
  var group=sim.humans
  text(32,215 if tab==9 else 325,"人类 %d    幼体 %d    分享记录 %d 次"%[group[0],group[1],group[2]],16,CYAN)
 if sim.origin.size():text(32,400 if sim.goal==4 else 329,"平行实验    /    处理组",16,CYAN)
 if s[19]>0:text(32,365,["","寒潮","热浪","藻华","矿物枯竭"][int(s[18])]+"    余 %d 步"%s[19],17,ROSE)
 if !s[1]:text(395,409,"生命已灭绝    /    从世界页引入新个体",23,GOLD)
 var m=clampf(pow(10.,round(log(108./unit)/log(10.))),.1,1000)
 line(35,797,35+unit*m,797,WHITE,2)
 line(35,792,35,802,WHITE,2)
 line(35+unit*m,792,35+unit*m,802,WHITE,2)
 text(36,762,"%.1f 格   /   %s"%[m,["实景","植被","温度","矿物"][layer]],16,WHITE)
 if tab==0:
  button(1194,602,214,45,"文明演化    C","tab:9",!sim.towns.is_empty())
  button(1194,655,214,45,"立体动物与人类    N","animals")
  button(1194,708,214,45,"生物图鉴    B","atlas",true)
  right(1409,94,"世界  %d × %d    /    种子  %d"%[s[10],s[10],s[11]],16,GREY,410)
  button(1194,761,214,45,"定位附近个体","locate")



