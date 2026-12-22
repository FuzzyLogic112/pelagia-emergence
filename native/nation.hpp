#pragma once
#include <array>

namespace pelagia {
enum Technology {Agronomy,Coinage,Drill,Irrigation,Markets,Fortification,TechCount};
enum Focus {Prosperity,Science,Defense};
enum Status {Neutral,Trade,Alliance,War,Truce};
constexpr int day=12, truceTicks=12*day, campaignLimit=20*day;
constexpr int researchCost(int project){return project<3?30:60;}

// The PEL7 extension is plain data. Paths are rebuilt from world coordinates.
struct Province {
    int x=0,y=0,kind=0,level=0,loyalty=0,paved=0,age=0;
};
struct Dominion {
    std::array<Province,4> towns{};
    std::array<int,4> favor{65,65,65,65},plots{0,1,2,3};
    std::array<int,3> march{}; // 0 at home, then 1 + distance covered
    int active=0,law=0,lord=0,resistance=0;
    float tribute=0;
};
// PEL6 retains the PEL5 record prefix. Fixed-width, no pointers. The village remains the single
// source of truth for citizens, physical structures, timber and grain.
// PEL8. The suburb is serialized as site types. Road reach is derived.
struct Court {
    int house=0,serial=0,reign=0,heir=0,trait=0,mandate=60,dispute=0;
    int incident=0,deadline=0,next=4,cycle=0,stance=0;
    std::array<int,49> plan{};
    Court(){plan[24]=7;plan[23]=plan[25]=plan[17]=plan[31]=1;}
};
struct CityYield {
    std::array<int,49> served{};
    int online=0,beds=0,farms=0,shops=0,defense=0;
};
struct Nation {
    int id,founded,focus,manual,technologies,project,wins,losses;
    float coins,army,order,influence,fatigue,volume;
    float lastCoins,lastFood,income,balance;
    std::array<float,TechCount> invested;
    std::array<int,5> levels{}; // housing, mills, exchange, citadel, palace
    int projectSite=0,daysLeft=0; // one-based, zero when idle
    Dominion empire{};
    Court court{};
    bool knows(int tech)const{return technologies&(1<<tech);}
    bool eligible(int tech)const{return tech<3||knows(tech-3);}
    float radius()const{return 7.f+levels[4]*2.f+.102f*influence+.026f*order;}
};
struct Treaty {
    int first,second,status,since,aggressor;
    float relation,volume,score;
    int paved=0,closed=0;
    float foodFlow=0,woodFlow=0;
    int other(int id)const{return id==first?second:id==second?first:0;}
    void change(int next,int tick){
        status=next;since=tick;aggressor=0;score=0;
        if(next!=Trade&&next!=Alliance){closed=0;foodFlow=woodFlow=0;}
    }
};
static_assert(offsetof(Nation,empire)==124 && offsetof(Nation,court)==300 && sizeof(Nation)==544 && sizeof(Treaty)==48);
}
