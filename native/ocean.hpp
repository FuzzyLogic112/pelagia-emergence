#pragma once
#include <cstddef>
#include <array>
#include <cstdint>
#include <vector>
#include "village.hpp"
#include "nation.hpp"

namespace pelagia {
using Bytes = std::vector<uint8_t>;
constexpr int chunk=32, maxSide=12*chunk, maxPop=120000, maxClades=32768;
enum Trait {Size, Fins, Shell, Vision, Green, Jaw, Gut, Warmth, Hue, Segments, Slender, Fertility, Investment, Social, Leech, Tail, Mutation, Symmetry, Traits};
// Stable values shared with the atlas, shader and PEL3 files.
enum Form {Sail, Fan, Pike, Hook, Snail, Medusa, Coral, Ray, Worm, Shrimp, Anemone, Squid,
           Frog, Crab, Stegosaurus, Trex, Stag, Horse, Bull, Alpaca, Fox, Wolf, Husky, Human, Forms};
enum Origin {Founder, Introduced, Migrated, Diverged, Transformed};
enum Signal {Food, Threat, Kin, Heat, Fuel, Bearing, SignalIn, Bias, Speed, Turn, Attack, Flee, Breed, Call, Hidden, Nodes=24};
struct Edge {int from,to; float w;};
struct Genome {
    float g[Traits];
    int nodes, edges;
    Edge net[44];
};
struct Body {
    int id, clade, generation, age, children;
    float x,y,dir,energy,activity[Nodes];
    Genome dna;
};
struct Cell {float depth, alga, mineral, debris, temp, flowX, flowY;};
struct Clade {int parent, created, extinct, alive, total; float ancestor[Traits]; int form, origin;};
struct Event {int time, what, a,b;};
struct Link {int predator, prey, type, count;};
struct Sample {int time, alive, richness, generation; float food, heat, green, shell;};
struct State {
    uint32_t rng, seed;
    int side, tick, lastId, deaths, generation, splits, topology, predations, crosses;
    float temperature, mutation, nutrients, light, climate, current;
    int shock, duration;
};
struct Action {int other, mate; float out[Nodes];};
struct Pose {float x,y,dir;};
class Ocean {
    State s{};
    std::vector<Cell> sea;
    std::vector<Body> bodies;
    std::vector<Clade> species;
    std::vector<Link> links;
    std::vector<Event> events;
    std::vector<Sample> history;
    std::vector<int> head,next;
    std::vector<uint8_t> anchored;
    std::vector<Action> decisions;
    std::vector<Pose> previous;
    int lastVillage=0;
    std::vector<Village> villages;
    // Derived indices, rebuilt on load. Districts are flood filled over grass.
    std::vector<uint8_t> district;
    std::vector<int> humans,founders;
    Village* villageAt(int cell);
    void mapDistricts();
    bool mapDistrict(int,bool);
    void censusVillages(bool discover,bool work);
    void refreshVillages();
    void labor(Village&);
    bool build(Village&,int kind);
    void tend(Village&);
    std::vector<Nation> nations;
    std::vector<Treaty> treaties;
    Bytes territory;
    std::array<int,maxVillages> land{};
    // Rebuilt after terrain changes, never serialized.
    std::vector<std::vector<int>> paths;
    void roads(bool report=false);
    int beds(const Village&);
    float capacity(const Treaty&);
    int commission(int id,int kind,int partner);
    void cityDay(Nation&,Village&);
    using Lanes=std::array<std::vector<int>,4>;
    std::vector<Lanes> lanes;
    std::vector<int> roadTree(int);
    void provinceRoutes();
    int siteCheck(const Nation&,int,int)const;
    int imperial(int,int,int,int);
    void provinceDay(Nation&);
    void royalDay(Nation&);
    int decree(int,int,int,int);
    void succession(Nation&);
    bool validCourt(const Nation&)const;
    void imperialAI(Nation&);
    void victory(Nation&,Nation&);
    int enemy(int)const;
    int distanceToWar(int);
    bool validEmpire(const Nation&)const;
    void strategicStart();
    void syncNations();
    void mapTerritory();
    bool validNations()const;
    Nation* government(int id);
    Village& capital(int id);
    Treaty* pact(int a,int b);
    bool fighting(int id)const;
    void govern();
    void commerce(Treaty&);
    void campaign(Treaty&);
    void settle(Treaty&,int winner,int initiator);
    void diplomacy(Nation&);
    void research(Nation&,float points);
    int command(int id,int action,int target,bool player);
    float blend=1.f;
    Pose pose(const Body& p) const;
    bool import_studio(const uint8_t*,size_t);
    float random();
    int index(float x,float y) const;
    void expand(int side);
    void spawn(int type, float x=-1,float y=-1,int origin=Founder);
    void assign(Body&,int parent,int form,int origin);
    int evolve_form(const Body&,float rate);
    void log(int kind,int a=0,int b=0);
    void interaction(int a,int b,int type);
    void mutate(Body&);
    void sense(int i);
    void updateSea();
    void step();
    void sample();
    bool restore(const uint8_t*,size_t);
    Bytes snapshot() const;
public:
    Bytes query(int op,int a=0,int b=0,int c=0,int d=0,const uint8_t* input=nullptr,size_t len=0);
    const State& state() const{return s;}
    const auto& population() const{return bodies;}
    const auto& clades() const{return species;}
    bool parallel=true;
};
}
