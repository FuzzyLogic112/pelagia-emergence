extends SceneTree
func _initialize():call_deferred("test")
func test():
 for n in DirAccess.get_files_at("res://"):
  if !n.ends_with(".glb"):continue
  var node=load("res://"+n).instantiate()
  root.add_child(node)
  var bounds
  for m in node.find_children("*","MeshInstance3D",true,false):
   var box=m.global_transform*m.mesh.get_aabb()
   bounds=box if bounds==null else bounds.merge(box)
  var live
  for m in node.find_children("*","MeshInstance3D",true,false):
   var b=m.bake_mesh_from_current_skeleton_pose() if m.skin else m.mesh
   if b:
    var box=m.global_transform*b.get_aabb()
    live=box if live==null else live.merge(box)
  print(n," ",bounds,"  animated ",live)
  if n=="Adventurer.glb":
   var sk=node.find_children("*","Skeleton3D",true,false)[0]
   for i in sk.get_bone_count():
    if sk.get_bone_name(i) in ["UpperArm.L","LowerArm.L","UpperLeg.L","Foot.L","Head","Hand.L","Hips"]:
     print(sk.get_bone_name(i)," ",(sk.global_transform*sk.get_bone_global_rest(i)).origin)
  node.free()
 quit()
