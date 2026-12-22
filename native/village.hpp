#pragma once
#include <algorithm>
#include <array>

namespace pelagia {
constexpr int maxVillages=32, maxStructures=16, districtRadius=7;
enum Site {Fire,Workshop,Hut,Hall,Field,Granary,Council};
struct Structure {int kind,x,y; float growth;};
struct Goal {int site,knowledge,wood,cooperation,population,food,harvests;};
constexpr std::array<Goal,5> goals={{
    {Workshop, 8, 3, 0, 2,0,0},
    {Hut,     18, 6, 0, 2,0,0},
    {Hall,    32, 8,20, 5,0,0},
    {Field,   52, 9,20, 5,2,0},
    {Council, 80,12,60, 8,5,2}
}};

// Fixed-width, pointer-free PEL4 record. Persist stores and the physical sites
// without changing the legacy ecology's State, Body, or Clade layout.
struct Village {
    int id,x,y,stage,priority,founded,changed;
    int people,adults,tools,harvests,meals;
    float wood,food,knowledge,cooperation;
    int used;
    std::array<Structure,maxStructures> sites;

    int count(int kind)const{
        int n=0;
        for(int i=0;i<used;i++)n+=sites[i].kind==kind;
        return n;
    }
    int beds()const{return 5*count(Hut);}
    float crop()const{
        float ripe=0;
        for(int i=0;i<used;i++)if(sites[i].kind==Field)ripe=std::max(ripe,sites[i].growth);
        return ripe;
    }
    struct Roles {int gatherers,builders,farmers;};
    Roles jobs()const{
        // Allocate the available adult labour pool once. Before fields exist,
        // food-first communities gather more and devote less time to crafts.
        int farmers=count(Field)?std::max(1,adults/(priority==2?2:priority==1?6:4)):0;
        farmers=std::min(adults,farmers);
        int available=adults-farmers;
        int builders=available>1?std::max(1,available*(priority==1?6:priority==2?2:4)/10):0;
        return {available-builders,builders,farmers};
    }
    float progress()const{
        if(stage>=int(goals.size()))return 1;
        auto& g=goals[stage];
        if(adults<2)return 0;
        float p=std::min({1.f,knowledge/g.knowledge,wood/g.wood,float(people)/g.population});
        if(g.cooperation)p=std::min(p,cooperation/g.cooperation);
        if(g.food)p=std::min(p,food/g.food);
        if(g.harvests)p=std::min(p,float(harvests)/g.harvests);
        return p;
    }
};
// Assign the same labour quotas used by labor() to adults in stable ID order.
// This is ephemeral display state. Culling must not change an assignment.
struct Roster {
    Village::Roles remaining{};
    int axes=0;
    struct Job {int role; bool equipped;};
    Job take(int age){
        if(age<45)return {0,false};
        if(remaining.gatherers){
            remaining.gatherers--;
            bool equipped=axes>0;
            if(equipped)axes--;
            return {1,equipped};
        }
        if(remaining.builders){
            remaining.builders--;
            return {2,false};
        }
        if(remaining.farmers)remaining.farmers--;
        return {3,false};
    }
};
}
