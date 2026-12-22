#include "ocean.hpp"
namespace {
pelagia::Ocean worlds[2];
pelagia::Bytes input, result;
}
#define API(x) extern "C" __attribute__((export_name(#x)))
API(buffer) uint8_t* buffer(int n){
    input.resize(n);
    return input.data();
}
API(request) uint8_t* request(int world,int op,int a,int b,int c,int d){
    result=worlds[world&1].query(op,a,b,c,d,input.data(),input.size());
    return result.data();
}
API(length) int length(){return int(result.size());}
