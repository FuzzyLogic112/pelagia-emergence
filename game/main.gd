extends "res://royal.gd"
var elapsed=0.
var dirty=true
var dragging=false
var down=Vector2.ZERO
var moved=false
var player=AudioStreamPlayer.new()
var test_run=false
var last_check=0
var picking=FileDialog.new()
var motion_time=0.

var deck
var deck_time=0.

func _ready():
 if OS.has_feature("web"):deck=JavaScriptBridge.get_interface("gameDeck")
 field.visible=false
 field.z_index=-2
 add_child(field)
 add_child(model_view)
 model_view.walker=fauna
 add_child(theatre)
 theatre.walker=fauna
 add_child(drums)
 prepare_collection()
 add_child(player)
 if !OS.has_feature("web"):
  add_child(picking)
  picking.access=FileDialog.ACCESS_FILESYSTEM
  picking.file_mode=FileDialog.FILE_MODE_OPEN_FILE
  picking.filters=PackedStringArray(["*.dat ; Pelagia Studio"])
  picking.title="导入 Studio 世界"
  picking.file_selected.connect(load_studio)
 var prefs=ConfigFile.new()
 if prefs.load("user://settings.ini")==OK:
  details=prefs.get_value("view","detail",true)
  auto=prefs.get_value("view","auto",true)
  music_on=prefs.get_value("view","sound",false)
  music()
 last_save=sim.info(0)
 if "--self-test" in OS.get_cmdline_user_args():call_deferred("self_test")

func self_test():
 test_run=true
 sim.folder="user://package_test_"
 dispatch("count:10000")
 dispatch("start")
 dispatch("day")
 dispatch("tab:8")
 dispatch("fork")
 dispatch("shock:1")
 dispatch("day")
 var valid=sim.stats[1]>0 and sim.stats[17]!=sim.ref_stats[17] and sim.save(1)
 var actual=sim.live.bytes(12)
 dispatch("day")
 valid=valid and sim.restore(1) and sim.live.bytes(12)==actual
 dispatch("fit")
 dispatch("tab:0")
 for i in 8:await get_tree().process_frame
 valid=valid and field.mesh.visible_instance_count==int(sim.stats[1])
 dispatch("animals")
 for i in 4:await get_tree().process_frame
 valid=valid and census.size()==144 and fauna.clips.size()==11 and fauna.rig!=null and fauna.selected==11
 var tiles=fauna.get_texture().get_image()
 for i in 15:
  var tile=tiles.get_region(Rect2i((i%4)*256,(i/4)*256,256,256))
  valid=valid and tile.get_used_rect().size.x>25
 print("PELAGIA PACKAGE TEST ",valid," living ",sim.stats[1]," drawn ",field.mesh.visible_instance_count)
 dispatch("task:5")
 dispatch("start",true)
 sim.step(12*45)
 dirty=true
 for i in 5:await get_tree().process_frame
 valid=valid and sim.met and tab==9 and sim.towns.size()>=24 and sim.towns[3]==5
 valid=valid and field.village.buildings.size()>=35 and sim.save(2)
 var map_state=sim.live.bytes(12)
 sim.step(36)
 valid=valid and sim.restore(2) and sim.live.bytes(12)==map_state
 print("CIVILIZATION PACKAGE TEST ",valid)
 dispatch("task:6")
 dispatch("start",true)
 for i in 4:await get_tree().process_frame
 valid=valid and tab==10 and sim.nations.size()==72 and sim.relations.size()==24 and field.claims!=null
 dispatch("edict:2:2")
 dispatch("edict:6:2")
 dispatch("edict:3:2")
 valid=valid and sim.relations[2]==2 and sim.save(3)
 var nations_state=sim.live.bytes(12)
 sim.step(360)
 valid=valid and sim.restore(3) and sim.live.bytes(12)==nations_state
 print("DOMINION PACKAGE TEST ",valid)
 dispatch("city")
 dispatch("commission:0")
 dispatch("commission:5")
 for i in 4:await get_tree().process_frame
 valid=valid and city_data[5]==1 and corridor[3]==1 and model_view.dots.size()==5
 var scene_img=model_view.get_texture().get_image()
 valid=valid and scene_img.get_used_rect().size.x>350
 print("CITY PACKAGE TEST ",valid)
 dispatch("empire")
 # The opening alliance, residential project and paving leave only 13 gold.
 var before_site=sim.live.bytes(12)
 dispatch("colonize")
 valid=valid and provinces.is_empty() and sim.live.bytes(12)==before_site
 dispatch("day")
 for i in 3:await get_tree().process_frame
 dispatch("colonize")
 for i in 3:await get_tree().process_frame
 valid=valid and imperial_open and provinces.size()==1 and empire_data[0]==1
 print("EMPIRE PACKAGE TEST ",valid)
 # Earlier tests spend nearly all the treasury. Use an independent scenario.
 dispatch("task:6")
 dispatch("start",true)
 dispatch("royal:4")
 dispatch("found")
 dispatch("heir:1")
 dispatch("appoint")
 for i in 4:dispatch("day")
 for i in 4:await get_tree().process_frame
 valid=valid and court.size()==115 and court[7]==1 and court[3]==2
 dispatch("resolve:2")
 dispatch("royal:6")
 for i in 4:await get_tree().process_frame
 valid=valid and !court[7] and theatre.units.size()>5 and theatre.get_texture().get_image().get_used_rect().size.x>300
 print("DYNASTY PACKAGE TEST ",valid)
 get_tree().quit(0 if valid else 1)

func load_studio(path):
 if sim.import_studio(path):
  enter()
  paused=true
  fit()
  notify("已迁入地形与存活群落。新网络和谱系从此刻起记录。")
 else:notify("无法导入，请选择 Studio 版本的世界存档")



func _draw():
 hits.clear()
 if stage=="home":menu()
 elif tab==10 and !immersive:
  if royal_open():draw_royal()
  elif imperial_open and nation_id:draw_empire()
  elif city_open and nation_id:draw_city()
  else:draw_dominion()
 else:
  sea_view()
  if !immersive and dialog=="":draw_society()
 if dialog!="":
  hits.clear()
  if dialog=="atlas":draw_atlas()
  else:modal()
 if ttl>0 and dialog!="atlas":
  var left=20 if imperial_open else 88 if tab==10 else 133 if tab==9 else 337
  var width=board_edge-40 if imperial_open else 766
  var y=113 if royal_open() and sheet==4 else 710 if imperial_open else 625 if tab==10 else 765
  rect(left,y,width,61,Color("03131bf6"))
  text(left,y+14,announce,22 if imperial_open else 16,GOLD,width,HORIZONTAL_ALIGNMENT_CENTER)

func _process(delta):
 t+=delta
 ttl-=delta
 if deck!=null and t>=deck_time:
  deck_time=t+.06
  var active=stage=="game" and dialog=="" and !immersive
  var current="royal:"+str(sheet) if royal_open() else "tab:"+str(tab)
  var key=deck.poll(active,tab==10 and nation_id>0,paused,current)
  if active and key in ["royal:4","royal:5","royal:6","animals","tab:9","tab:10","pause","day","files"]:
   dispatch(key)
 field.visible=stage=="game" and ((!city_open and !royal_open()) or immersive)
 var in_battle=stage=="game" and royal_open() and sheet==6 and !immersive
 if music_on and in_battle and !drums.playing:
  if !drums.stream:drums.stream=percussion()
  drums.play()
 elif drums.playing and (!music_on or !in_battle):drums.stop()
 if stage=="game":
  if dialog=="" and (!paused or batch>0):
   elapsed+=delta*speed*12.
   var begin=Time.get_ticks_usec()
   var n=0
   while batch>0 or elapsed>=1:
    var step=mini(batch,8) if batch>0 else mini(8,int(elapsed))
    var was=sim.met
    sim.step(step)
    if !was and sim.met:notify("研究目标已达成    /    "+GOALS[sim.goal])
    n+=step
    if batch:
     batch-=step
     if batch==0:
      paused=true
      elapsed=0
      notify("推演完成，已暂停")
      break
    else:elapsed-=step
    if Time.get_ticks_usec()-begin>10000 or n>=128:break
   elapsed=minf(elapsed,60.)
   if n:dirty=true
  var smooth=!paused and speed==1 and !batch and sim.stats[1]<25000
  if smooth or dirty:
   sim.live.bytes(16,int(1000*elapsed) if smooth else 1000)
   if target:
    specimen=sim.live.get_data(6,target)
    if specimen.is_empty():
     target=0
     pin=false
     if dialog!="atlas":notify("所选个体已死亡")
    elif pin:follow()
   if dirty and tab==2:inspect_worker()
   if tab==9 and town_offset()<0 and !sim.towns.is_empty():point_town()
   field.village.selected=town_id if tab==9 else 0
   if tab==10:
    ensure_nation()
    if !nation_id:
     city_open=false
     imperial_open=false
    if dirty:
     mandates=sim.live.get_data(29)
     read_roads()
     city_sync()
     if imperial_open:
      empire_sync()
      royal_sync()
     check_urgent()
   if (!city_open and !royal_open()) or immersive:
    field.visible=true
    field.update(sim,focus,unit,layer,dirty,tab==10 and !immersive)
   var day=int(sim.stats[0]/12)
   if day!=last_day:
    if auto and !test_run and day/30>last_day/30 and day>0:
     if !sim.save(0):notify("自动存档失败，请检查存储空间")
    last_day=day
   if dirty and tab in [5,6,7,8] and (paused or Time.get_ticks_msec()-last_check>200):
    last_check=Time.get_ticks_msec()
    reload_data()
   dirty=false
  if !paused:motion_time+=delta*minf(speed,3)
  if field.visible:field.animate(motion_time,details)
  if royal_open() and !immersive and !frozen and !dialog:
   animation_time+=delta
   if sheet==4:model_view.animate(animation_time)
   else:theatre.advance(animation_time)
  if city_open and tab==10 and !immersive:model_view.animate(motion_time)
 update_collection(delta)
 queue_redraw()

func follow():
 focus=Vector2(specimen[5],specimen[6])+Vector2((200. if tab in [2,3,4,5,6] else 0.)/unit,0.)

func fit():
 focus=Vector2.ONE*sim.stats[10]*.5
 unit=742./sim.stats[10]
 pin=false
 dirty=true

func enter():
 stage="game"
 syncing_id=0
 alert_seen=[]
 last_report=[]
 court.clear()
 dialog=""
 tab=0
 unit=48.
 focus=Vector2.ONE*sim.stats[10]*.5
 speed=1
 paused=false
 pin=false
 layer=0
 immersive=false
 reset_selection()
 brush=0
 batch=0
 last_day=int(sim.stats[0]/12)
 elapsed=0
 dirty=true
 shown=0
 field.previous=-1
 town_id=0
 nation_id=0
 partner_id=0
 council=0
 city_open=false
 imperial_open=false
 relocating=-1
 council_zoom=false
 if sim.goal==5:open_tab(9)
 if sim.goal==6:open_tab(10)

func reset_selection():
 target=0
 specimen.clear()
 reference.clear()
 pin=false

func locate(id=0):
 target=int(sim.live.get_data(5,focus.x*1000,focus.y*1000,0,id)[0])
 if target:
  specimen=sim.live.get_data(6,target)
  if id<=0:tab=2
  pin=true
  unit=maxf(unit,82.)
  follow()
  dirty=true
 else:
  pin=false
  specimen.clear()
  notify("没有找到存活个体")

func open_tab(id):
 city_open=false
 imperial_open=false
 relocating=-1
 if tab==10 and id==0:fit()
 tab=id
 inspect_phase=-1
 offset=0
 sample=0
 brush=0
 if tab in [2,3,4] and !target:
  locate()
  tab=id
 if tab!=1:layer=0
 if tab in [5,6,7,8]:reload_data()
 if tab==10:
  reset_selection()
  ensure_nation()
  strategic_fit()
 if tab==9:
  reset_selection()
  point_town()
 if tab in [5,6]:pin=false
 dirty=true

func dispatch(command,confirmed=false):
 keyboard=-1
 var pieces=command.split(":")
 var name_id=pieces[0]
 var arg=int(pieces[1]) if pieces.size()>1 else 0
 if !confirmed and (command.begins_with("edict:4:") or (name_id in ["rewind","finish","purge"]) or (name_id in ["load","start","exit","legacy"] and sim.stats.size()) or (name_id=="save" and sim.info(arg)!="")):
  confirm_id=command
  calling=dialog
  dialog="confirm"
  return
 new_seed=false
 match name_id:
  "yes":
   dialog=""
   dispatch(confirm_id,true)
  "back":
   if dialog=="confirm":dialog=calling
   else:dialog=""
  "kingdoms":
   dispatch("task:6")
   dispatch("start")
  "realm":
   select_realm(arg)
  "partner":partner_id=arg
  "cycle":
   relocating=-1
   cycle_realm(arg)
  "council":council=arg
  "magnify":council_zoom=!council_zoom
  "royal","house","found","heir","appoint","resolve","settle","handover","tactic","order","tool","construct","reset_view","still":
   if tab!=10:open_tab(10)
   if nation_id:royal_command(name_id,arg)
  "empire":
   if tab!=10:open_tab(10)
   if nation_id:enter_empire()
  "province","picksite","edict_page","march","charter","colonize","policy15","newcity","townstep","emp_scale","emp_focus","empire_cycle","corps","estate","road15","fund","province_up","free15":
   empire_command(name_id,arg)
  "city":
   relocating=-1
   imperial_open=false
   if tab==9:select_realm(town_id)
   if tab==10 and !nation_id:ensure_nation()
   if tab!=10:open_tab(10)
   if nation_id:
    city_open=true
    council_zoom=false
    immersive=false
    ledger=0
    district=0
    city_sync()
  "map","talk":
   if imperial_open:strategic_fit()
   imperial_open=false
   relocating=-1
   city_open=false
   if name_id=="talk":council=1
  "relocate":
   if relocating>=0:relocating=-1
   elif district<4 and !city_data[5]:relocating=district
  "district":
   if relocating>=0 and arg<4:
    if arg!=relocating:notify(reform(9,relocating,arg))
    relocating=-1
   district=arg
   ledger=0
  "neighbor":neighbor(arg)
  "ledger":
   relocating=-1
   ledger=arg
  "commission":
   relocating=-1
   notify(project(arg))
  "orbit":
   if arg==0:
    model_view.yaw=.46
    model_view.distance=13.4
   model_view.orbit(arg*PI/4.)
  "freight":
   dispatch("city")
   ledger=1
   if arg>0:partner_id=arg
  "overview":strategic_fit()
  "visit":
   town_id=nation_id
   open_tab(9)
  "edict":
   notify(issue_order(arg,int(pieces[2])))
  "civilization":
   dispatch("task:5")
   dialog="new"
  "new":
   if task==6:dispatch("task:0")
   dialog=name_id
  "files","help","options":dialog=name_id
  "atlas":
   dragging=false
   show_atlas(int(specimen[-1]) if tab==2 and specimen.size() else -1)
  "form":chosen_form=arg
  "turn":fauna.angle+=arg*PI/4.
  "animals":
   dragging=false
   show_atlas(23)
  "find_form":
   dialog=""
   brush=0
   layer=0
   batch=0
   paused=true
   unit=maxf(unit,166.)
   locate(-1-chosen_form)
  "place_form":
   dialog=""
   open_tab(1)
   pin=false
   brush=7+chosen_form
   notify("点击"+habitat(chosen_form)+"引入"+FORMS[chosen_form]+"，右键结束投放")
  "exit":get_tree().quit()
  "resume":stage="game"
  "home":
   stage="home"
   immersive=false
   batch=0
  "task":
   task=arg
   if task in [1,4,5]:map_size=1
   if task==6:map_size=2
   if task not in [1,4,5,6] and map_size<=2:map_size=3
   if task==3:start_n=1600
  "count":
   start_n=arg
   if arg>=10000:map_size=maxi(map_size,8 if arg==50000 else 5)
   elif start_n>1000:map_size=maxi(map_size,3)
  "size":
   map_size=arg
   if start_n>arg*arg*1024:start_n=240 if arg==1 else 1600
  "seed":new_seed=true
  "random":seed_id=randi_range(1,9999999)
  "start":
   if task==6:map_size=2
   if task not in [1,4,5,6] and start_n>map_size*map_size*1024:map_size=8 if start_n==50000 else (5 if start_n==10000 else 3)
   sim.start(maxi(seed_id,1),map_size,1 if task==1 else 12 if task in [4,5] else 48 if task==6 else start_n,task)
   enter()
   if task==1:
    locate()
    tab=0
    unit=145
   if task==4:
    unit=84.
    paused=true
    notify("按空格运行，观察人类采集、分享食物和育幼。按 N 打开立体图鉴。")
   if task==6:paused=true
   if task==5:
    paused=true
    notify("按空格运行，或点「推演 10 天」。在右侧调整劳动分工。")
   if task==3:
    sim.live.bytes(11,4,1)
    sim.refresh()
  "load":
   if sim.restore(arg):
    enter()
    paused=true
    notify("已恢复世界，按空格继续")
   else:notify("无法读取该存档，原世界已保留")
  "legacy":
   dialog="files"
   picking.current_dir=OS.get_user_data_dir().get_base_dir().path_join("Pelagia Studio")
   picking.popup_centered_ratio(.74)
  "save":
   if sim.save(arg):
    dialog=""
    notify("世界已保存至 %02d 号档案"%arg)
   else:notify("保存失败，请检查磁盘空间")
  "pause":
   batch=0
   paused=!paused
   elapsed=0
  "day":
   batch=0
   paused=true
   var was=sim.met
   sim.step(12)
   if !was and sim.met:notify("研究目标已达成    /    "+GOALS[sim.goal])
   dirty=true
  "speed":
   batch=0
   speed=arg
   paused=false
  "run":
   batch=arg*12
   paused=false
  "stop":
   batch=0
   elapsed=0
   paused=true
  "tab":open_tab(arg)
  "town":point_town(arg)
  "employer":
   town_id=employer
   open_tab(9)
  "priority":order_work(arg)
  "milestone":inspect_phase=-1 if inspect_phase==arg else arg
  "place_people":
   chosen_form=23
   dispatch("place_form")
  "meadow":
   open_tab(1)
   brush=2
   notify("在地图上涂出草地，按 N 引入人类。")
  "fit":fit()
  "locate":locate()
  "pin":
   pin=!pin
   if pin:follow()
  "compare":
   if reference.size() and reference[0]==specimen[0]:reference.clear()
   else:reference=specimen.duplicate()
  "gene":active_gene=arg
  "minus","plus":
   if specimen.size():
    sim.live.bytes(15,target,active_gene,roundi(specimen[11+active_gene]*100)+(5 if name_id=="plus" else -5))
    dirty=true
  "live","all":
   live_only=name_id=="live"
   offset=0
   reload_data()
  "clade":
   shown=arg
   locate(arg)
  "prev":offset=maxi(0,offset-10)
  "next":offset=mini(maxi(rows-10,0),offset+10)
  "older":sample=mini(maxi(0,events.size()/4-6),sample+6)
  "later":sample=maxi(0,sample-6)
  "chart":chart=arg
  "csv":
   if sim.csv():notify("数据已导出    /    "+("pelagia.csv" if OS.has_feature("web") else "存档目录中的 pelagia.csv"))
   else:notify("导出失败")
  "fork":
   sim.fork()
   paused=true
   reload_data()
   notify("对照已建立，进入世界页干预处理组")
  "rewind":
   sim.rewind()
   enter()
   paused=true
  "finish":
   sim.finish()
   reload_data()
   notify("对照已结束，保留处理组")
  "brush":brush=arg
  "radius":radius=arg
  "layer":layer=arg
  "tune":
   var i=int(arg/2)
   sim.live.bytes(11,i,roundi(sim.stats[12+i]*10)+(10 if !i else 2)*(1 if arg%2 else -1))
   sim.refresh()
  "shock":
   sim.live.bytes(11,4,arg)
   sim.refresh()
  "expand":
   if sim.stats[10]>=384:notify("世界已达 384 格上限")
   else:
    sim.live.bytes(11,5)
    sim.refresh()
    fit()
  "purge":
   sim.live.bytes(11,6)
   sim.step(1)
  "switch":
   if arg==0:
    music_on=!music_on
    music()
   elif arg==1:details=!details
   elif arg==2:auto=!auto
   else:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
   var prefs=ConfigFile.new()
   prefs.set_value("view","sound",music_on)
   prefs.set_value("view","detail",details)
   prefs.set_value("view","auto",auto)
   prefs.save("user://settings.ini")
  "folder":OS.shell_open(ProjectSettings.globalize_path("user://"))
 dirty=true

func world(p):return focus+(p-field.view)/unit
func outside_panel(p):
 if dialog!="" or stage!="game":return false
 if tab in [5,6] and !immersive and p.x>27 and p.x<701 and p.y>=370 and p.y<=749:return false
 if immersive:return true
 if tab==9 and inspect_phase>=0 and Rect2(24,466,336,286).has_point(p):return false
 if tab==10 and imperial_open:return p.x<board_edge and p.y>100 and p.y<791
 if tab==10 and city_open:return Rect2(0,78,960,734).has_point(p)
 if tab==10 and council_zoom and nation_id:return false
 if tab==10:return p.x<935 and p.y>80 and p.y<812
 if p.y<65 or p.y>834:return false
 return p.x<[1440,959,948,948,872,736,736,386,386,934][tab]

func paint(p):
 var q=world(p)
 if tab==10 and !immersive:
  if city_open:return
  if royal_open():
   royal_hit(p)
   return
  if imperial_open:
   choose_site(q)
   dirty=true
   return
  pick_realm(q)
  return
 if !brush and tab in [0,9] and !immersive:
  var site=field.village.pointing_at(p)
  if site>=0:
   town_id=int(field.village.buildings[site])
   open_tab(9)
   return
 if brush>=7:
  var result=sim.live.get_data(10,brush,q.x*1000,q.y*1000,radius)
  if result.size() and result[0]>0:
   notify("已引入"+FORMS[brush-7]+"    /    个体 %d"%result[0])
  else:notify("未能引入，请选择"+habitat(brush-7)+"并检查群落容量")
  sim.refresh()
  dirty=true
 elif brush:
  sim.live.bytes(10,brush,q.x*1000,q.y*1000,radius)
  sim.refresh()
  dirty=true
 else:
  target=int(sim.live.get_data(5,q.x*1000,q.y*1000,maxf(540,16000/unit))[0])
  pin=false
  if target:
   specimen=sim.live.get_data(6,target)
   tab=2
   layer=0
   dirty=true
  else:
   specimen.clear()
   if tab in [2,3,4]:tab=0

var contacts={}
var contact_start=Vector2.ZERO
var gesture=false
var touch_move=false
func _notification(what):
 if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  contacts.clear()
  dragging=false
  rotating=false
  if what==NOTIFICATION_APPLICATION_PAUSED and stage=="game":
   paused=true
   batch=0

func touch_input(e):
 if e is InputEventScreenTouch:
  if e.pressed:
   if contacts.is_empty():
    contact_start=e.position
    gesture=false
    touch_move=false
    pointer=contact_start
   else:gesture=true
   contacts[e.index]=e.position
  else:
   if !contacts.has(e.index):return
   contacts.erase(e.index)
   if contacts.is_empty() and !gesture and !touch_move and !e.canceled and contact_start.distance_to(e.position)<19:
    var tap=InputEventMouseButton.new()
    tap.button_index=MOUSE_BUTTON_LEFT
    tap.position=contact_start
    tap.pressed=true
    _input(tap)
    tap.pressed=false
    _input(tap)
   pointer=Vector2(-20,-20)
  return
 if !contacts.has(e.index):return
 var prior=contacts[e.index]
 contacts[e.index]=e.position
 if contacts.size()==2 and outside_panel(contact_start):
  var other=contacts.values()[1 if contacts.keys()[0]==e.index else 0]
  if royal_open() and !immersive:
   scene_orbit(0,prior.distance_to(other)/maxf(1.,e.position.distance_to(other)))
   return
  if city_open and !immersive:
   model_view.orbit(0,prior.distance_to(other)/maxf(1.,e.position.distance_to(other)))
   return
  var anchor=world((prior+other)*.5)
  unit=clampf(unit*e.position.distance_to(other)/maxf(1.,prior.distance_to(other)),600./sim.stats[10],460.)
  focus+=(anchor-world((e.position+other)*.5))
 elif contacts.size()==1 and !gesture:
  if !touch_move and contact_start.distance_to(e.position)<12:return
  touch_move=true
  if dialog=="atlas" and Rect2(1065,176,268,210).has_point(contact_start):
   fauna.angle+=(e.position.x-prior.x)*.018
   return
  if !outside_panel(contact_start):return
  if royal_open() and !immersive:
   scene_orbit((prior.x-e.position.x)*.006)
   return
  if city_open and !immersive:
   model_view.orbit((prior.x-e.position.x)*.006)
   return
  if brush>0 and brush<7:
   if outside_panel(e.position):paint(e.position)
   return
  focus-=(e.position-prior)/unit
 else:return
 focus=focus.clamp(Vector2.ZERO,Vector2.ONE*sim.stats[10])
 pin=false
 dirty=true

func _input(e):
 if e is InputEventScreenTouch or e is InputEventScreenDrag:
  touch_input(e)
  return
 if e is InputEventKey and e.pressed and !e.echo:
  if e.keycode==KEY_N and stage=="game" and dialog in ["","atlas"]:
   immersive=false
   dispatch("animals")
   return
  if e.keycode==KEY_B and stage=="game" and dialog in ["","atlas"]:
   immersive=false
   dispatch("back" if dialog=="atlas" else "atlas")
   return
  if e.keycode==KEY_ESCAPE:
   if dialog!="":dispatch("back")
   elif relocating>=0:relocating=-1
   elif imperial_open and stage=="game":dispatch("map")
   elif city_open and stage=="game":dispatch("map")
   elif tab==10 and council_zoom and stage=="game":council_zoom=false
   elif tab==9 and inspect_phase>=0:inspect_phase=-1
   elif immersive:immersive=false
   elif tab and stage=="game":open_tab(0)
   elif stage=="game":dispatch("home")
   elif sim.stats.size():stage="game"
   return
  if new_seed:
   if e.keycode>=KEY_0 and e.keycode<=KEY_9:seed_id=(seed_id*10+e.keycode-KEY_0)%10000000
   if e.keycode==KEY_BACKSPACE:seed_id=int(seed_id/10)
   if e.keycode==KEY_ENTER:new_seed=false
   return
  if e.keycode in [KEY_UP,KEY_DOWN] and hits.size():
   keyboard=posmod(keyboard+(1 if e.keycode==KEY_DOWN else -1),hits.size())
   return
  if e.keycode==KEY_ENTER and keyboard>=0 and keyboard<hits.size():
   dispatch(hits[keyboard][1])
   return
  if dialog!="" or stage!="game":return
  if e.keycode==KEY_R:dispatch("map" if royal_open() else "royal:4")
  if e.keycode==KEY_E:dispatch("map" if imperial_open else "empire")
  if e.keycode==KEY_V:
   if city_open:dispatch("map")
   else:dispatch("city")
  if e.keycode==KEY_K:
   immersive=false
   open_tab(0 if tab==10 else 10)
  if e.keycode==KEY_C:
   immersive=false
   open_tab(0 if tab==9 else 9)
  if e.keycode==KEY_SPACE:dispatch("pause")
  if e.keycode==KEY_RIGHT:dispatch("day")
  if e.keycode==KEY_F:
   if royal_open():reset_stage()
   elif imperial_open:empire_fit()
   elif tab==10:strategic_fit()
   else:fit()
   dirty=true
  if e.keycode==KEY_TAB:
   immersive=!immersive
   dirty=true
  if e.keycode>=KEY_1 and e.keycode<=KEY_9:
   immersive=false
   open_tab(e.keycode-KEY_1)
 if e is InputEventMouseMotion:
  pointer=e.position
  keyboard=-1
  if rotating and dialog=="atlas":
   fauna.angle+=e.relative.x*.018
   return
  if dragging:
   if pointer.distance_to(down)>4:moved=true
   if moved:
    if royal_open() and !immersive:scene_orbit(-e.relative.x*.006)
    elif city_open and !immersive:model_view.orbit(-e.relative.x*.006)
    elif brush and brush<7 and outside_panel(pointer):paint(pointer)
    else:
     focus-=e.relative/unit
     focus=focus.clamp(Vector2.ZERO,Vector2.ONE*sim.stats[10])
     pin=false
     dirty=true
 if e is InputEventMouseButton:
  pointer=e.position
  if !e.pressed:
   if e.button_index==MOUSE_BUTTON_LEFT:
    rotating=false
    if dragging and !moved and outside_panel(pointer):paint(pointer)
    dragging=false
   return
  if e.button_index==MOUSE_BUTTON_RIGHT:
   brush=0
   pin=false
   return
  if e.button_index==MOUSE_BUTTON_LEFT:
   for hit in hits:
    if hit[0].has_point(pointer):
     dispatch(hit[1])
     return
   if dialog=="atlas" and chosen_form>=12 and Rect2(1065,176,268,210).has_point(pointer):
    rotating=true
    return
   if outside_panel(pointer):
    down=pointer
    dragging=true
    moved=false
  if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and outside_panel(pointer):
   if royal_open() and !immersive:
    scene_orbit(0,.9 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.1)
    return
   if city_open and !immersive:
    model_view.orbit(0,.9 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.1)
    return
   var anchor=world(pointer)
   unit=clampf(unit*(1.25 if e.button_index==MOUSE_BUTTON_WHEEL_UP else .8),600./sim.stats[10],460.)
   focus+=(anchor-world(pointer))
   focus=focus.clamp(Vector2.ZERO,Vector2.ONE*sim.stats[10])
   pin=false
   dirty=true
var drums=AudioStreamPlayer.new()
func percussion():
 var sound=AudioStreamWAV.new()
 sound.format=AudioStreamWAV.FORMAT_16_BITS
 sound.mix_rate=22050
 sound.loop_mode=AudioStreamWAV.LOOP_FORWARD
 sound.loop_end=22050*4
 var buffer=PackedByteArray()
 buffer.resize(sound.loop_end*2)
 var pattern=[1.,0.,.22,0.,.62,0.,.38,.21,1.,0.,0.,.36,.8,.24,.42,0.]
 for i in sound.loop_end:
  var s=i/22050.
  var u=fmod(s,.25)
  var value=sin(TAU*(65.*u+1.3*(1.-exp(-u*31.))))*exp(-u*19.)*pattern[int(s*4.)]
  buffer.encode_s16(i*2,int(6800*value))
 sound.data=buffer
 return sound

func music():
 if !music_on:
  player.stop()
  return
 if !player.stream:
  var audio=AudioStreamWAV.new()
  audio.format=AudioStreamWAV.FORMAT_16_BITS
  audio.mix_rate=22050
  audio.loop_mode=AudioStreamWAV.LOOP_FORWARD
  audio.loop_end=22050*16
  var bytes=PackedByteArray()
  bytes.resize(audio.loop_end*2)
  for i in audio.loop_end:
   var t=i/22050.
   var n=int(t/2.)
   var f=[220,330,440,494,392,330,294,247][n]
   var a=fmod(t,2.)
   var val=(sin(TAU*55*t)+sin(TAU*110*t))*.035*(1.-cos(t*PI/4.))+sin(TAU*f*t)*.10*sin(PI*a*.5)*exp(-a)
   bytes.encode_s16(i*2,int(32000*val))
  audio.data=bytes
  player.stream=audio
 player.play()

