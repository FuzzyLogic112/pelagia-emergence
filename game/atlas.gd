extends "res://instrument.gd"
# Order matches native/ocean.hpp. The illustration and world share the same shader.
const FORMS=["光帆藻","羽冠虫","尖齿鱼","钩吻蛭","盾甲螺","环伞水母","锚枝珊瑚","裂尾鳐","砂潜蠕虫","赤钳虾","星腕葵","触带乌贼",
 "青蛙","岸蟹","剑龙","霸王龙","赤鹿","野马","野牛","羊驼","赤狐","灰狼","雪橇犬","人类"]
const NICHE=["浅水光合","随流滤食","巡游追猎","近身寄生","披甲刮食","脉动捕食","固着光合","滑翔滤食","底栖食腐","破甲杂食","固着伏击","喷射突袭",
 "两栖跳猎","潮间拾荒","重甲植食","短冲猎杀","警戒避敌","奔行牧食","结群防御","耐寒植食","灵活杂食","协同狩猎","耐寒拾荒","协作采集"]
const ORGAN=["光合帆叶","滤食羽冠","尖颚与叉尾","吸附钩吻","螺旋护壳","伞盖与触丝","锚根与分枝","宽幅胸鳍","环节与消化腔","破甲双钳","辐射状触腕","喷射腔与长腕",
 "弹跳后肢","硬壳与双钳","背板与尾刺","强颚与后肢","鹿角与长腿","长肢与蹄","弯角与厚皮","保温绒毛","尖吻与长尾","犬齿与嗅觉","双层被毛","双手与直立步态"]
const NOTES=[
 ["帆叶利用浅水中的光能和矿物。","随流漂移，逆流追逐能力较弱。"],
 ["用羽冠收集藻类。水流越强，","滤食量越大，维持羽冠也耗能。"],
 ["发现异种时加速追击，咬合有力。","转弯较慢，滤食效率较低。"],
 ["追随异种并在接触时吸取能量。","厚实的外壳会减少吸取量。"],
 ["外壳可抵挡攻击，在近处刮食藻类。","移动慢，受到洋流的影响较小。"],
 ["伞盖间歇收缩，触丝能远距刺击。","容易被强劲的洋流带离原地。"],
 ["锚根获取矿物，向邻近浅水出芽。","无法追逐食物或逃离危险。"],
 ["以宽鳍滑翔，擅长沿途滤食。","转向较慢，利用腐屑的能力弱。"],
 ["循腐屑移动，能高效回收残骸。","速度慢，滤食能力有限。"],
 ["用双钳削弱护甲，也能摄取残骸。","缺少猎物时，单靠藻类难以维生。"],
 ["伏在原地，伸出触腕伏击异种。","攻击距离远，无法迁出贫瘠区。"],
 ["感知范围广，接近异种时喷射加速。","冲刺耗能，间歇期速度较低。"],
 ["在浅水和草地之间迁移，","借助后肢跳跃，接近猎物。"],
 ["能在草地与浅水间移动。","硬壳抵挡攻击，善于清理残骸。"],
 ["在草地上取食，背板防御力强。","体形厚重，移动缓慢。"],
 ["在草地上短距离冲刺，","用强有力的颚撕咬猎物。"],
 ["取食草地的植被，遇险时加速。","成年后为同族幼体提供能量。"],
 ["在草地上快速奔行，沿途采食。","需要充足的食物支撑长途移动。"],
 ["厚皮可抵挡撕咬，倾向结群。","依赖草地植被维持种群。"],
 ["依靠绒毛抵御草地上的寒潮。","以植物为食，也会照顾同族幼体。"],
 ["在草地上灵活转向，","既能采食，也能追捕其他生物。"],
 ["在草地上寻找猎物，","附近有同族时狩猎更有效。"],
 ["耐寒，能在草地上利用残骸。","同族幼体可以获得成年个体照顾。"],
 ["在草地上协作采集食物，","向同族分享能量，照顾幼体。"]
]
const HUES=[.34,.53,.61,.94,.11,.74,.05,.56,.13,.035,.86,.66,
 .28,.04,.33,.08,.08,.05,.04,.12,.06,.60,.58,.11]
var fauna=preload("res://fauna.gd").new()
var rotating=false
func habitat(k):
 return "水域" if k<12 else ("浅水或草地" if k<14 else "草地")
var census=PackedFloat32Array()
var form_of_clade=PackedFloat32Array()
var chosen_form=0
var employer=0
var role=0
var equipped=0

func inspect_worker():
 employer=0
 role=0
 equipped=0
 if specimen.is_empty() or int(specimen[-1])!=23:return
 var work=sim.live.get_data(24)
 for j in range(0,work.size(),4):
  if work[j]!=specimen[0]:continue
  employer=int(work[j+1])
  role=int(work[j+2])
  if work[j+3]>0:equipped=1
  if role==3:equipped=3
  if role==2:
   for row in range(0,sim.towns.size(),sim.TOWN_STRIDE):
    if sim.towns[row]==employer and sim.towns[row+3]>=1:equipped=2
  return
var display_mesh=MultiMesh.new()
var collection=MultiMeshInstance2D.new()
var skin=ShaderMaterial.new()
var display_data=PackedFloat32Array()

func prepare_collection():
 display_mesh.transform_format=MultiMesh.TRANSFORM_2D
 display_mesh.use_colors=true
 display_mesh.use_custom_data=true
 display_mesh.mesh=QuadMesh.new()
 display_mesh.mesh.size=Vector2.ONE
 display_mesh.instance_count=13
 display_mesh.custom_aabb=AABB(Vector3(-10,-10,-1),Vector3(1460,920,2))
 collection.multimesh=display_mesh
 skin.shader=preload("res://life.gdshader")
 collection.material=skin
 collection.visible=false
 collection.z_index=2
 add_child(collection)
 add_child(fauna)
 field.creature.set_shader_parameter("models",fauna.get_texture())
 skin.set_shader_parameter("models",fauna.get_texture())

func sample_at(k,x,y,width,angle=0.,real_body=false):
 var hue=HUES[k]
 var slim=.52
 var armor=.58
 var green=.49
 var segments=.62
 var fin=.58
 var tail=.56
 var sym=.7
 if real_body:
  hue=specimen[19]
  slim=specimen[21]
  armor=specimen[13]
  green=specimen[15]
  segments=specimen[20]+(2.*equipped if k==23 else 0.)
  fin=specimen[12]
  tail=specimen[26]
  sym=specimen[28]
 if k>=12:angle=0.
 var u=cos(angle)*width
 var v=sin(angle)*width
 var code=(k+.1+.8*sym)/float(FORMS.size())
 display_data.append_array(PackedFloat32Array([u,-v,0,x,v,u,0,y,hue,slim,armor,green,segments,fin,tail,code]))

func update_collection(delta):
 var inspecting=dialog=="atlas" and chosen_form>=12
 fauna.refresh(stage=="game",inspecting or (!paused and dialog==""),chosen_form-12 if inspecting else -1,delta)
 display_data.clear()
 if stage=="game" and dialog=="atlas":
  for i in 12:sample_at(i+(12 if chosen_form>=12 else 0),166+(i%4)*232,231+(i/4)*211,143.,-.18)
  sample_at(chosen_form,1190,281,233.,-.15)
 elif stage=="game" and tab==2 and !immersive and dialog=="" and specimen.size():
  sample_at(int(specimen[-1]),1180,324,244.,-.18,true)
 collection.visible=display_data.size()>0
 if !collection.visible:return
 skin.set_shader_parameter("t",t)
 display_mesh.visible_instance_count=display_data.size()/16
 display_data.resize(13*16)
 display_mesh.buffer=display_data

func show_atlas(k=-1):
 if k>=0:chosen_form=k
 census=sim.live.get_data(18)
 dialog="atlas"
 ttl=0.

func draw_atlas():
 rect(0,0,1440,900,Color("04141d"))
 var appeared=0
 var living=0
 for i in FORMS.size():
  appeared+=int(census[i*6+1]>0)
  living+=int(census[i*6]>0)
 text(59,39,"生物图鉴",34)
 text(247,54,"已记录  %d / 24      现存  %d      第 %d 天"%[appeared,living,1+int(sim.stats[0]/12)],17,CYAN)
 button(734,43,167,44,"海洋生物","form:0",chosen_form<12)
 button(904,43,239,44,"陆地、两栖与人类","form:23",chosen_form>=12)
 button(1253,43,133,44,"返回世界","back")
 line(54,108,1387,108)
 for slot in 12:
  var i=slot+(12 if chosen_form>=12 else 0)
  var x=54+slot%4*232
  var y=137+(slot/4)*211
  var n=int(census[i*6])
  var known=census[i*6+1]>0
  var hover=zone(x,y,222,201,"form:"+str(i))
  var selected=chosen_form==i
  rect(x+2,y+2,218,197,Color("153c49") if selected else Color("102e3c") if hover else Color("091f2b"))
  if selected:line(x+2,y+2,x+220,y+2,GOLD,2.)
  text(x+15,y+12,FORMS[i],18,GOLD if selected else WHITE)
  right(x+206,y+14,str(n) if n else ("已消失" if known else "未出现"),15,CYAN if n else GREY,74)
  text(x,y+162,NICHE[i],15,GREY,222,HORIZONTAL_ALIGNMENT_CENTER)
 var k=chosen_form
 var j=k*6
 line(993,144,993,755)
 text(1021,139,FORMS[k],26,WHITE)
 right(1377,149,NICHE[k],16,GOLD,144)
 text(1016,390,ORGAN[k],19,CYAN,359,HORIZONTAL_ALIGNMENT_CENTER)
 for row in 2:text(1019,433+28*row,NOTES[k][row],16,WHITE)
 line(1019,506,1379,506)
 var origins=[]
 if census[j+5]>0:origins.append("初始或迁入")
 if census[j+4]>0:origins.append("人工引入")
 if census[j+3]>0:origins.append("自然分化")
 var source="、".join(origins) if origins.size() else "尚未出现"
 var first="第 %d 天"%(1+int(census[j+2]/12)) if census[j+2]>=0 else "无记录"
 text(1019,524,source,16,GOLD)
 for row in 3:
  text(1019,562+33*row,["首次自然分化","当前个体","累计个体"][row],16,GREY)
  right(1376,562+33*row,[first,str(int(census[j])),str(int(census[j+1]))][row],17,WHITE,167)
 if census[j]>0:button(1018,689,174,55,"追踪活体","find_form",true)
 else:text(1018,704,"暂无活体",16,GREY,174,HORIZONTAL_ALIGNMENT_CENTER)
 button(1200,689,181,55,"引入"+("水域" if k<12 else "岸边" if k<14 else "草地"),"place_form",census[j]==0)
 line(54,793,1387,793)
 if k>=12:
  button(1017,263,48,44,"<","turn:-1")
  button(1333,263,48,44,">","turn:1")
  text(57,818,"左右拖动右侧模型可旋转观察。栖息地为"+habitat(k)+"。演化路线为虚构设定。",17,GREY)
 else:text(57,818,"图示为代表形态。不同谱系可演化出相同体形，个体性状各异。",17,GREY)
 right(1382,818,"观测暂停    /    B 返回",16,CYAN,308)
