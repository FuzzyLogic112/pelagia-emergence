extends SceneTree
var app
func _initialize():call_deferred("run")
func shot(n):
 for i in 4:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://../docs/"+n+".png")
func run():
 app=load("res://main.tscn").instantiate()
 app.test_run=true
 app.sim.folder="user://preview_"
 root.add_child(app)
 await shot("home")
 app.dispatch("new")
 await shot("new")
 app.dispatch("start")
 app.paused=true
 await shot("shelf")
 app.dispatch("count:10000")
 app.dispatch("start",true)
 app.paused=true
 app.sim.step(72)
 await shot("ocean")
 app.dispatch("fit")
 await shot("all")
 print("GPU: ",RenderingServer.get_video_adapter_name()," DRAWN ",app.field.mesh.visible_instance_count)
 app.paused=false
 var start=Time.get_ticks_usec()
 for i in 180:await process_frame
 print("180 frames wall FPS ",180000000./(Time.get_ticks_usec()-start)," N=",app.sim.stats[1]," visible ",app.field.mesh.visible_instance_count)
 app.paused=true
 app.dispatch("locate")
 app.unit=150.
 app.follow()
 app.dirty=true
 await shot("anatomy")
 print("CLOSE ",app.focus," ",app.field.mesh.visible_instance_count," sprite ",app.field.mesh.get_instance_transform_2d(0)," bounds ",app.field.mesh.get_aabb())
 for tab in [3,4,5,6,7,1]:
  app.dispatch("tab:"+str(tab))
  await shot("tab"+str(tab))
 app.dispatch("tab:8")
 app.dispatch("fork")
 app.dispatch("tune:0")
 app.dispatch("shock:1")
 app.sim.step(96)
 app.dirty=true
 app.ttl=0
 await shot("lab")
 print("FINISHED ",app.sim.stats)
 quit()


