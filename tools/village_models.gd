extends SceneTree
func _initialize():call_deferred("preview")
func preview():
 var town=load("res://village.gd").new()
 root.add_child(town)
 for i in 6:await process_frame
 await RenderingServer.frame_post_draw
 var surface=town.sheet.get_texture().get_image()
 for k in 9:
  var used=surface.get_region(town.tile(k)).get_used_rect()
  assert(used.size.x>10 and used.size.y>10)
  print(k," ",used)
 surface.save_png("res://../docs/buildings.png")
 quit()
