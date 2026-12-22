#include "ocean.hpp"
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>
#include <cstring>
using namespace godot;
class PelagiaCore final : public RefCounted {
    GDCLASS(PelagiaCore,RefCounted)
    pelagia::Ocean ocean;
protected:
    static void _bind_methods(){
        ClassDB::bind_method(D_METHOD("request","op","a","b","c","d","data"),&PelagiaCore::request);
    }
public:
    PackedByteArray request(int op,int a,int b,int c,int d,PackedByteArray data){
        auto out=ocean.query(op,a,b,c,d,data.ptr(),data.size());
        PackedByteArray res;
        res.resize(out.size());
        if(!out.empty()) std::memcpy(res.ptrw(),out.data(),out.size());
        return res;
    }
};
void init_pelagia(ModuleInitializationLevel level){
    if(level==MODULE_INITIALIZATION_LEVEL_SCENE) GDREGISTER_CLASS(PelagiaCore);
}
void end_pelagia(ModuleInitializationLevel){}
extern "C" GDExtensionBool GDE_EXPORT pelagia_init(GDExtensionInterfaceGetProcAddress p,GDExtensionClassLibraryPtr l,GDExtensionInitialization *i){
    GDExtensionBinding::InitObject binding(p,l,i);
    binding.register_initializer(init_pelagia);
    binding.register_terminator(end_pelagia);
    binding.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
    return binding.init();
}
