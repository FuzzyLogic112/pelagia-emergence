extends RefCounted
# The same byte protocol runs through the Windows DLL and the browser module.
var backend
var browser=OS.has_feature("web")
var slot:int

func _init(idx=0):
 slot=idx
 if browser:backend=JavaScriptBridge.get_interface("Pelagia")
 else:backend=ClassDB.instantiate("PelagiaCore")

func bytes(op,a=0,b=0,c=0,d=0,data=PackedByteArray())->PackedByteArray:
 if browser:
  var buf=backend.request(slot,op,int(a),int(b),int(c),int(d),Marshalls.raw_to_base64(data) if data.size() else "")
  return JavaScriptBridge.js_buffer_to_packed_byte_array(buf)
 return backend.request(op,int(a),int(b),int(c),int(d),data)

func get_data(op,a=0,b=0,c=0,d=0)->PackedFloat32Array:
 return bytes(op,a,b,c,d).to_float32_array()

func load_blob(blob):
 return blob is PackedByteArray and blob.size()>8 and bytes(13,0,0,0,0,blob)[0]==1
