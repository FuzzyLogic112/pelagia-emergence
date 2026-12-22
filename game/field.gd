extends Node2D
var village=preload("res://village.gd").new()
var ocean=ColorRect.new()
var swarm=MultiMeshInstance2D.new()
var mesh=MultiMesh.new()
var map:ImageTexture
var claims:ImageTexture
var strategy=false
var terrain:Image
var sea=ShaderMaterial.new()
var creature=ShaderMaterial.new()
var previous=-1
var capacity=0
var view=Vector2(720,450)
var points=PackedVector2Array()
var motion=0.
var detail=true

func _ready():
 ocean.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ocean.size=Vector2(1440,900)
 ocean.z_index=-1
 sea.shader=preload("res://ocean.gdshader")
 ocean.material=sea
 add_child(ocean)
 add_child(village)
 creature.shader=preload("res://life.gdshader")
 swarm.material=creature
 mesh.transform_format=MultiMesh.TRANSFORM_2D
 mesh.use_colors=true
 mesh.use_custom_data=true
 mesh.mesh=QuadMesh.new()
 mesh.mesh.size=Vector2.ONE
 mesh.custom_aabb=AABB(Vector3(-1,-1,-1),Vector3(386,386,2))
 swarm.multimesh=mesh
 add_child(swarm)
 for i in 225:points.append(Vector2(fmod(851.12*i,1440.),fmod(93.21*i,900.)))

func animate(time,enable):
 motion=time
 village.time=time
 if !village.buildings.is_empty():village.queue_redraw()
 detail=enable
 sea.set_shader_parameter("detail",enable)
 sea.set_shader_parameter("t",time)
 creature.set_shader_parameter("t",time)
 queue_redraw()

func _draw():
 if !detail:return
 for i in points.size():
  var q=points[i]+Vector2(4.+i%3,-2.-i%6)*motion
  draw_circle(Vector2(fposmod(q.x,1440.),fposmod(q.y,900.)),.5+i%4*.27,Color(.74,.9,.95,.19))

func update(sim,focus,unit,layer,dirty,political=false):
 strategy=political
 swarm.visible=!political or unit>36.
 sea.set_shader_parameter("strategy",political)
 village.sync(sim,focus,unit,view,dirty)
 var side=int(sim.stats[10])
 if political and (dirty or claims==null or claims.get_width()!=side):
  var owners=sim.live.bytes(28)
  owners.resize(side*side)
  var mask=Image.create_from_data(side,side,false,Image.FORMAT_R8,owners)
  if claims==null or claims.get_width()!=side:
   claims=ImageTexture.create_from_image(mask)
   sea.set_shader_parameter("owners",claims)
  else:claims.update(mask)
 if dirty or previous!=side:
  terrain=Image.create_from_data(side,side,false,Image.FORMAT_RGBA8,sim.live.bytes(4))
  if previous!=side:
   map=ImageTexture.create_from_image(terrain)
   previous=side
   sea.set_shader_parameter("habitat",map)
  else:map.update(terrain)
 sea.set_shader_parameter("center",focus)
 sea.set_shader_parameter("side",float(side))
 sea.set_shader_parameter("scale",unit)
 sea.set_shader_parameter("solar",sim.stats[16])
 sea.set_shader_parameter("layer",layer)
 var buffer=sim.live.get_data(3,focus.x*1000,focus.y*1000,720000/unit,450000/unit)
 var n=int(buffer.size()/16)
 if n>capacity or (capacity>128 and n*4<capacity):
  capacity=maxi(64,ceili(n/128.)*128)
  mesh.instance_count=capacity
 buffer.resize(capacity*16)
 mesh.visible_instance_count=n
 mesh.buffer=buffer
 swarm.position=view-focus*unit
 swarm.scale=Vector2.ONE*unit
