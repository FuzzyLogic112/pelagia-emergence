extends SceneTree
func _initialize():call_deferred("run")
func run():
 var a=load("res://main.tscn").instantiate()
 a.test_run=true
 root.add_child(a)
 a.dispatch("start")
 a.paused=true
 a.dispatch("animals")
 for i in 15:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://../docs/terrestrial.png")
 for i in 4:a.dispatch("turn:1")
 for i in 5:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://../docs/rotated.png")
 quit()
