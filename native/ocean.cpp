#include "ocean.hpp"
#include <algorithm>
#include <cmath>
#include <cstring>
#include <numeric>
#include <queue>
#ifdef _WIN32
#include <execution>
#endif
namespace pelagia {
using namespace std;
static float unit(float x){return clamp(x,0.f,1.f);}
static float sq(float x){return x*x;}
static float squash(float x){return x/(1.f+abs(x));}
static bool habitat(int form,const Cell& cell){
    if(form<Frog)return cell.depth>0;
    if(form<Stegosaurus)return cell.depth<=.45f;
    return cell.depth==0;
}
static bool hunter(int form){
    return form==Frog||form==Trex||form==Fox||form==Wolf||form==Husky;
}
float Ocean::random(){
    auto& x=s.rng;
    x^=x<<13; x^=x>>17; x^=x<<5;
    return (x>>8)*(1.f/16777216);
}
int Ocean::index(float x,float y)const{
    return clamp(int(y),0,s.side-1)*s.side+clamp(int(x),0,s.side-1);
}
void Ocean::log(int kind,int a,int b){
    if(events.size()>=4096) events.erase(events.begin(),events.begin()+256);
    events.push_back({s.tick,kind,a,b});
}
void Ocean::expand(int side){
    if(side<=s.side||side>maxSide)return;
    vector<Cell> grid(side*side);
    float offset=(s.seed%317)*.11f;
    for(int y=0;y<side;y++)for(int x=0;x<side;x++){
        Cell& c=grid[y*side+x];
        if(x<s.side&&y<s.side){c=sea[index(x,y)];continue;}
        float u=x*.095f+offset, v=y*.095f-offset;
        float ridge=sin(u+1.6f*sin(v*.8f))+.78f*cos(v+sin(u))+.34f*sin(u*3+v*2);
        // Secondary ridges break up deep basins, leaving shorelines even in a single chunk.
        float coast=sin(2.8f*u+5.f)+cos(3.2f*v);
        c.depth=unit(.24f+.33f*ridge+.29f*coast);
        if(c.depth>0)c.depth=max(c.depth,.02f);
        c.mineral=.85f+.3f*cos(2*u-v);
        c.alga=c.depth>0?.35f+.28f*sin(u*1.4f+v):.68f+.24f*cos(2*v-u);
        c.debris=.1f;
        c.flowX=.009f*cos(v);c.flowY=.009f*sin(u);
        c.temp=c.depth?s.temperature+7-14*c.depth:s.temperature+3;
    }
    sea.swap(grid);s.side=side;
    log(0,side);
}
static int legacy_form(const float* g){
    return g[Leech]>.72f?Hook:g[Jaw]>.61f?Pike:g[Green]>.65f?Sail:Fan;
}
void Ocean::assign(Body& p,int parent,int form,int origin){
    Clade cl{parent,s.tick,-1,0,0,{},form,origin};
    copy_n(p.dna.g,Traits,cl.ancestor);
    species.push_back(cl);p.clade=int(species.size());
    if(parent){s.splits++;log(1,p.clade,parent);}
    if(origin==Transformed)log(7,form,p.clade);
}
void Ocean::spawn(int type,float x,float y,int origin){
    if(type<0||type>=Forms||bodies.size()>=maxPop)return;
    Body p{};
    if(x<0){
        for(int t=0;t<64;t++){
            x=random()*s.side;y=random()*s.side;
            auto& site=sea[index(x,y)];
            if(habitat(type,site)&&(type!=Sail||site.depth<.52f))break;
        }
        if(!habitat(type,sea[index(x,y)])){
            auto site=find_if(sea.begin(),sea.end(),[type](const Cell& c){return habitat(type,c);});
            if(site==sea.end())return;
            int k=int(site-sea.begin());
            x=k%s.side+.5f;y=k/s.side+.5f;
        }
    }
    if(!habitat(type,sea[index(x,y)]))return;
    p.x=x;p.y=y;p.dir=random()*6.283f;p.energy=.8f+random()*.6f;
    p.id=++s.lastId;p.generation=1;
    auto& n=p.dna;
    for(int i=0;i<Traits;i++)n.g[i]=.46f+.32f*sin(float(type*17+i*3))+.18f*(random()-.5f);
    constexpr float hues[Forms]={.32f,.51f,.59f,.92f,.09f,.72f,.03f,.54f,.11f,.015f,.84f,.64f,
                                 .27f,.04f,.22f,.02f,.08f,.09f,.07f,.12f,.055f,.60f,.54f,.10f};
    n.g[Hue]=hues[type]+.04f*random();
    n.g[Green]=type==0?.92f:type==1?.45f:.12f;
    n.g[Jaw]=type==2?.96f:type==3?.54f:.12f;
    n.g[Leech]=type==3?.87f:.12f;
    n.g[Gut]=type==1?.88f:.31f;
    n.g[Warmth]=.43f+random()*.16f;
    if(type>=Frog){
        n.g[Green]=0;n.g[Gut]=.72f;n.g[Vision]=.64f;
        n.g[Jaw]=hunter(type)?.75f:.15f;
        if(type>=Stag)n.g[Investment]=.68f;
    }
    switch(type){
    case Snail:n.g[Shell]=.91f;n.g[Gut]=.76f;break;
    case Medusa:n.g[Fins]=.8f;n.g[Gut]=.7f;break;
    case Coral:n.g[Green]=.87f;n.g[Social]=.84f;break;
    case Ray:n.g[Fins]=.93f;n.g[Gut]=.83f;break;
    case Worm:n.g[Gut]=.96f;n.g[Segments]=.88f;break;
    case Shrimp:n.g[Jaw]=.76f;n.g[Shell]=.67f;break;
    case Anemone:n.g[Green]=.43f;n.g[Jaw]=.69f;break;
    case Squid:n.g[Jaw]=.86f;n.g[Vision]=.87f;n.g[Tail]=.97f;break;
    case Frog:n.g[Size]=.31f;n.g[Fins]=.79f;break;
    case Crab:n.g[Size]=.37f;n.g[Shell]=.87f;n.g[Gut]=.92f;break;
    case Stegosaurus:n.g[Size]=.97f;n.g[Shell]=.95f;break;
    case Trex:n.g[Size]=.99f;n.g[Jaw]=.97f;break;
    case Stag:n.g[Vision]=.93f;break;
    case Horse:n.g[Slender]=.86f;n.g[Social]=.7f;break;
    case Bull:n.g[Size]=.87f;n.g[Shell]=.81f;n.g[Social]=.79f;break;
    case Alpaca:n.g[Warmth]=.36f;n.g[Gut]=.93f;break;
    case Fox:n.g[Size]=.46f;n.g[Vision]=.89f;break;
    case Wolf:n.g[Social]=.88f;n.g[Jaw]=.84f;break;
    case Husky:n.g[Social]=.82f;n.g[Warmth]=.37f;break;
    case Human:n.g[Social]=.97f;n.g[Vision]=.87f;n.g[Investment]=.9f;break;
    }
    n.nodes=Hidden+2;
    auto add=[&](int a,int b,float w){n.net[n.edges++]={a,b,w+.28f*(random()-.5f)};};
    add(Bias,Speed,.6f);add(Food,Speed,-.9f);add(Fuel,Speed,-.23f);
    add(Bearing,Turn,1.9f);add(Threat,Flee,1.3f);add(Flee,Speed,1.1f);
    add(Fuel,Attack,-.8f);add(Bias,Attack,n.g[Jaw]*2.4f);
    add(Fuel,Breed,1.4f);add(Heat,Breed,-.43f);add(Kin,Call,1.2f);
    add(SignalIn,Hidden,.77f);add(Hidden,Hidden,.9f);add(Hidden,Turn,.4f);
    add(Heat,Hidden+1,.77f);add(Hidden+1,Speed,.72f);add(Threat,Call,1.5f);
    int base=0;
    for(int i=0;i<int(species.size());i++)
        if(species[i].origin==origin&&species[i].extinct<0&&species[i].form==type){base=i+1;break;}
    if(!base&&species.size()<maxClades)assign(p,0,type,origin);
    else if(base)p.clade=base;
    else return;
    auto& cl=species[p.clade-1];cl.alive++;cl.total++;
    bodies.push_back(p);
    previous.push_back({p.x,p.y,p.dir});
}
// Game morphologies, not a phylogenetic tree. A hatchling must be able to
// survive at its birthplace, so crossing the coast requires an intermediate.
int Ocean::evolve_form(const Body& p,float rate){
    int old=species[p.clade-1].form;
    if(rate<=0||random()>=(old<Frog?.035f:.085f)*rate)return old;
    static constexpr int adjacent[Forms][4]={
        {Fan,Snail,Coral,Ray},{Sail,Medusa,Frog,Worm},{Hook,Ray,Shrimp,Squid},
        {Pike,Worm,Anemone,Squid},{Sail,Crab,Worm,Shrimp},{Fan,Hook,Anemone,Squid},
        {Sail,Snail,Fan,Anemone},{Frog,Fan,Pike,Squid},{Fan,Hook,Crab,Shrimp},
        {Pike,Snail,Crab,Anemone},{Coral,Medusa,Hook,Shrimp},{Pike,Medusa,Ray,Hook},
        {Crab,Stag,Fox,Trex},{Frog,Stegosaurus,Bull,Alpaca},
        {Trex,Bull,Stag,Horse},{Stegosaurus,Fox,Wolf,Stag},
        {Horse,Bull,Alpaca,Fox},{Stag,Alpaca,Husky,Bull},
        {Stag,Horse,Stegosaurus,Alpaca},{Bull,Stag,Horse,Human},
        {Wolf,Husky,Stag,Human},{Fox,Husky,Trex,Human},
        {Wolf,Fox,Horse,Human},{Alpaca,Husky,Stag,Fox}
    };
    const float* g=p.dna.g;
    const auto& c=sea[index(p.x,p.y)];
    const float scores[Forms]={
        g[Green]*(1-c.depth),g[Gut]*c.alga,g[Jaw]*g[Vision],g[Leech],
        g[Shell]*g[Gut],g[Symmetry]*c.depth,g[Green]*c.mineral,g[Fins]*g[Tail],
        g[Gut]*unit(c.debris+c.depth),g[Shell]*g[Jaw],g[Jaw]*(1-g[Fins]),g[Tail]*g[Vision],
        g[Fins]*(1-c.depth),g[Shell]*g[Gut],g[Size]*g[Shell],g[Size]*g[Jaw],
        g[Vision]*c.alga,g[Slender]*c.alga,g[Size]*c.alga,(1-g[Warmth])*g[Gut],
        g[Vision]*g[Jaw],g[Social]*g[Jaw],g[Social]*(1-g[Warmth]),g[Social]*g[Investment]
    };
    float total=0;
    for(int form:adjacent[old])if(habitat(form,c))total+=.09f+scores[form];
    if(!total)return old;
    float draw=random()*total;
    for(int form:adjacent[old])if(habitat(form,c)&&(draw-=.09f+scores[form])<=0)return form;
    return old;
}
void Ocean::mutate(Body& p){
    auto& n=p.dna;
    float rate=s.mutation*(.55f+n.g[Mutation]);
    for(float& g:n.g)if(random()<.16f*rate)g=unit(g+.35f*(random()-.5f));
    for(int i=0;i<n.edges;i++)if(random()<.12f*rate)
        n.net[i].w=clamp(n.net[i].w+.8f*(random()-.5f),-4.f,4.f);
    if(random()<.07f*rate&&n.nodes<Nodes&&n.edges<44){
        auto& e=n.net[int(random()*n.edges)];
        n.net[n.edges++]={n.nodes,e.to,e.w};e.to=n.nodes++;e.w=1;
        s.topology++;
    }else if(random()<.11f*rate&&n.edges<44){
        n.net[n.edges++]={int(random()*n.nodes),Speed+int(random()*(n.nodes-Speed)),random()*2-1};
        s.topology++;
    }else if(random()<.05f*rate&&n.edges>8){
        int k=int(random()*n.edges);n.net[k]=n.net[--n.edges];n.net[n.edges]={};s.topology++;
    }
    float delta=0;
    auto& ancestor=species[p.clade-1];
    for(int i=0;i<Traits;i++)delta+=sq(n.g[i]-ancestor.ancestor[i]);
    if(species.size()>=maxClades)return;
    int form=evolve_form(p,rate);
    if(form!=ancestor.form){
        // Bias the new organ toward its function, preserving variation between siblings.
        constexpr int organ[Forms]={Green,Gut,Jaw,Leech,Shell,Symmetry,Green,Fins,Gut,Shell,Jaw,Vision,
                                    Fins,Shell,Shell,Jaw,Vision,Slender,Size,Gut,Vision,Jaw,Social,Social};
        float& trait=n.g[organ[form]];
        trait+=.38f*(1-trait);
        if(form>=Frog){
            n.g[Gut]+=.25f*(1-n.g[Gut]);
            if(hunter(form))n.g[Jaw]+=.40f*(1-n.g[Jaw]);
            else n.g[Jaw]*=.45f;
        }
        assign(p,p.clade,form,Transformed);
    }
    else if(delta>.38f)assign(p,p.clade,form,Diverged);
}
void Ocean::updateSea(){
    s.light=.12f+.88f*max(0.f,sin((s.tick%12+1)*.523599f));
    float anomaly=s.shock==1?-13.f:s.shock==2?13.f:0;
    s.climate=s.temperature+anomaly+4.f*sin(s.tick*.00873f);
    for(auto& c:sea){
        // The biomass channel stores grass on dry land, algae elsewhere.
        c.temp=c.depth?s.climate+7-14*c.depth:s.climate+3;
        float decay=.023f*c.debris;
        c.debris-=decay;
        float growth=min(c.mineral,(1.f-c.alga)*.065f*s.light*(1.1f-.65f*c.depth)*unit(1.f-abs(c.temp-20)*.032f));
        c.alga=unit(c.alga+growth+(s.shock==3&&c.depth?.08f:0));
        c.mineral=clamp(c.mineral+decay-growth+(s.shock==4?-.08f:.009f*s.nutrients),0.f,1.5f);
    }
    if(s.duration>0&&!--s.duration){log(4,s.shock);s.shock=0;}
}
// Nothing is written to the shared world until every sensory job has completed.
void Ocean::sense(int i){
    const Body& p=bodies[i];const auto& n=p.dna;auto g=n.g;
    const int form=species[p.clade-1].form;
    auto& a=decisions[i];a.other=a.mate=-1;
    auto v=a.out;
    fill_n(v,Nodes,0.f);
    int k=index(p.x,p.y);
    const auto& c=sea[k];
    float nearest=sq(.45f+g[Vision]*1.55f+(form==Wolf?1.38f:form==Squid?.75f:form==Anemone?.68f:form>=Stag?.50f:0.f)),kin=nearest;
    float dx=0,dy=0, danger=0,signal=0;
    const auto target_food=[form](const Cell& cell){
        if(form==Worm||form==Shrimp||form==Crab||form==Trex||form==Wolf||form==Husky)
            return cell.debris+.24f*cell.alga;
        if(form==Frog||form==Fox)return cell.debris+.65f*cell.alga;
        if(form==Sail)return cell.mineral*(1-cell.depth);
        return cell.alga;
    };
    float best=target_food(c);
    int reach=form==Squid||form==Wolf?3:form==Anemone||form>=Stag||g[Vision]>.42f?2:1;
    int left=max(0,int(p.x)-reach), right=min(s.side-1,int(p.x)+reach);
    for(int y=max(0,int(p.y)-reach);y<=min(s.side-1,int(p.y)+reach);y++)
    for(int x=left;x<=right;x++){
        int cell=y*s.side+x;
        if(!habitat(form,sea[cell]))continue;
        if(target_food(sea[cell])>best){
            best=target_food(sea[cell]);dx=x+.5f-p.x;dy=y+.5f-p.y;
        }
        int budget=24;
        for(int j=head[cell];j>=0&&budget--;j=next[j]){
            if(i==j)continue;
            const auto& q=bodies[j];
            float dd=sq(p.x-q.x)+sq(p.y-q.y);
            if(p.clade==q.clade){
                if(dd<kin){a.mate=j;kin=dd;signal=q.activity[Call];}
            }else if(dd<nearest&&(form<Frog||species[q.clade-1].form!=form)){
                nearest=dd;a.other=j;danger=q.dna.g[Jaw]*(1-g[Shell]);
            }
        }
    }
    bool chase=form==Pike||form==Hook||form==Squid||form==Shrimp||hunter(form);
    if(a.other>=0&&(chase||(form<Frog&&g[Jaw]>.48f)||danger>.36f)){
        const auto& q=bodies[a.other];dx=q.x-p.x;dy=q.y-p.y;
        if(!chase&&danger>.36f&&(form>=Frog||g[Jaw]<.48f)){dx=-dx;dy=-dy;}
    }else if(a.mate>=0&&g[Social]>.58f&&kin>.25f){
        dx=bodies[a.mate].x-p.x;dy=bodies[a.mate].y-p.y;
    }
    v[Food]=unit(target_food(c));v[Threat]=danger;v[Kin]=a.mate>=0?1.f:0.f;
    v[Heat]=abs(c.temp-g[Warmth]*36)*.055f;v[Fuel]=p.energy-.7f;
    if(form>=Stag)v[Heat]*=(form==Alpaca||form==Husky)&&c.temp<18?.32f:.72f;
    v[Bearing]=squash(dy*cos(p.dir)-dx*sin(p.dir));v[SignalIn]=signal;v[Bias]=1.f;
    for(int j=0;j<n.edges;j++){
        auto& e=n.net[j];
        v[e.to]+=e.w*(e.from<Speed?v[e.from]:p.activity[e.from]);
    }
    for(int j=Speed;j<n.nodes;j++)v[j]=squash(v[j]);
}
void Ocean::interaction(int a,int b,int type){
    for(auto it=links.rbegin();it!=links.rend();++it)
        if(it->predator==a&&it->prey==b&&it->type==type){it->count++;return;}
    if(links.size()>=512)links.erase(links.begin(),links.begin()+64);
    links.push_back({a,b,type,1});
}
Pose Ocean::pose(const Body& p)const{
    auto i=size_t(&p-bodies.data());
    if(blend>=1||i>=previous.size())return {p.x,p.y,p.dir};
    const Pose& old=previous[i];
    return {old.x+blend*(p.x-old.x),old.y+blend*(p.y-old.y),old.dir+blend*(p.dir-old.dir)};
}
Village* Ocean::villageAt(int cell){
    return district.empty()||!district[cell]?nullptr:&villages[district[cell]-1];
}
void Ocean::mapDistricts(){
    if(villages.empty()){district.clear();return;}
    district.assign(sea.size(),0);
    for(int i=0;i<int(villages.size());i++)mapDistrict(i,false);
}
// Examine only this candidate's footprint, even on a highly fragmented coast.
bool Ocean::mapDistrict(int i,bool founding){
    constexpr int diameter=2*districtRadius+1;
    array<int,diameter*diameter> queue;
    auto& town=villages[i];
    int first=0,last=0,near=0;
    auto visit=[&](int x,int y){
        if(x<0||y<0||x>=s.side||y>=s.side||sq(x-town.x)+sq(y-town.y)>sq(districtRadius))return;
        int k=x+y*s.side;
        if(!district[k]&&!sea[k].depth){
            district[k]=uint8_t(i+1);
            queue[last++]=k;
            if(founding)near+=abs(founders[k]);
        }
    };
    visit(town.x,town.y);
    while(first<last){
        int k=queue[first++],x=k%s.side,y=k/s.side;
        visit(x-1,y);visit(x+1,y);visit(x,y-1);visit(x,y+1);
    }
    if(founding&&near<3){
        for(int n=0;n<last;n++)district[queue[n]]=0;
        return false;
    }
    return true;
}
// Fixed order keeps layouts and replay deterministic even after map expansion.
bool Ocean::build(Village& town,int kind){
    if(town.used>=maxStructures)return false;
    constexpr int plots[][2]={{2,0},{-2,0},{0,-2},{-2,2},{2,2},{0,2},{-2,-2},{2,-2},
                              {-4,0},{4,0},{0,-4},{0,4},{-4,2},{-4,-2},{4,2},{4,-2},
                              {-2,4},{2,4},{-2,-4},{2,-4},{-4,-4},{4,-4},{-4,4},{4,4}};
    for(auto& p:plots){
        int x=town.x+p[0],y=town.y+p[1];
        if(x<0||x>=s.side||y<0||y>=s.side||villageAt(y*s.side+x)!=&town)continue;
        bool free=true;
        for(int i=0;i<town.used;i++)if(town.sites[i].x==x&&town.sites[i].y==y)free=false;
        if(!free)continue;
        town.sites[town.used++]={kind,x,y,kind==Field?0.f:1.f};
        return true;
    }
    return false;
}
void Ocean::labor(Village& town){
    auto jobs=town.jobs();
    if(!town.adults)return;
    // Rotate collection sites. Vegetation is removed from the very same
    // biomass the grazers eat. A depleted district cannot finance new huts.
    int gathered=0;
    int rounds=min(30,jobs.gatherers*2);
    float yield=0;
    for(int n=0;n<121&&gathered<rounds;n++){
        int q=(s.tick/12*17+n*37)%121;
        int x=town.x+q%11-5,y=town.y+q/11-5;
        if(x<0||x>=s.side||y<0||y>=s.side||villageAt(y*s.side+x)!=&town)continue;
        auto& cell=sea[y*s.side+x];
        if(cell.alga<=.2f)continue;
        float take=min(cell.alga-.18f,.3f+(gathered<2*town.tools?.18f:0.f));
        cell.alga-=take;yield+=take;gathered++;
    }
    float lumber=town.priority==1?.80f:town.priority==2?.34f:.61f;
    town.wood=min(120.f,town.wood+yield*lumber);
    town.food=min(town.count(Granary)?100.f:25.f,town.food+yield*(1-lumber));
    float study=.37f*sqrt(float(min(20,town.adults)))+.24f*min(6,jobs.builders);
    if(town.count(Hall))study*=1.3f;
    town.knowledge=min(100.f,town.knowledge+study);
    if(town.adults>=2)town.cooperation=min(100.f,town.cooperation+.21f*min(town.adults,10));
    if(!jobs.builders)return;

    // When land is flooded, knowledge survives locally. Replace lost
    // infrastructure with actual wood and labour before expanding further.
    for(int i=0;i<town.stage;i++){
        auto& g=goals[i];
        if(town.count(g.site))continue;
        if(town.wood>=g.wood&&build(town,g.site))town.wood-=g.wood;
        return;
    }
    if(town.stage<5&&town.progress()>=1){
        auto& g=goals[town.stage];
        if(build(town,g.site)){
            town.wood-=g.wood;town.food-=g.food;
            town.stage++;town.changed=s.tick;
            if(town.stage==1)town.tools=1;
            log(8,town.stage,town.id);
        }
        return;
    }
    // Invest surpluses in additional tools, houses and fields. Leave
    // enough materials for the next community project.
    float spare=town.wood-(town.stage<5?goals[town.stage].wood:0);
    if(town.stage>=4&&!town.count(Granary)&&town.wood>=4&&build(town,Granary))town.wood-=4;
    else if(town.stage>=1&&town.tools<min(16,jobs.gatherers)&&spare>=1){
        town.tools++;town.wood--;
    }else if(town.stage>=2&&town.count(Hut)<6&&beds(town)<town.people&&spare>=6&&build(town,Hut))town.wood-=6;
    else if(town.stage>=4&&town.count(Field)<min(4,jobs.farmers)&&spare>=5&&build(town,Field))town.wood-=5;
}
void Ocean::tend(Village& town){
    if(town.stage<4)return;
    int fields=town.count(Field),farmers=town.jobs().farmers;
    if(!fields||!farmers)return;
    auto state=town.stage==5?government(town.id):nullptr;
    const bool irrigated=state&&state->knows(Irrigation);
    const float harvest=(state&&state->knows(Agronomy)?15.f:12.f)+(state?state->levels[1]*3.f:0.f);
    for(int n=0;n<town.used;n++){
        auto& b=town.sites[n];
        if(b.kind!=Field)continue;
        auto& cell=sea[b.y*s.side+b.x];
        float climate=unit(1.f-abs(cell.temp-21)*(irrigated?.045f:.06f));
        float care=unit(float(farmers)/fields);
        float delta=min(cell.mineral*(irrigated?.9f:.5f),.034f*s.light*climate*care);
        cell.mineral-=delta*(irrigated?.35f:.5f);
        b.growth+=delta;
        if(b.growth>=1){
            b.growth=0;
            town.harvests++;
            town.food=min(town.count(Granary)?100.f:25.f,town.food+harvest);
        }
    }
}
void Ocean::refreshVillages(){
    humans.clear();
    for(int i=0;i<int(bodies.size());i++)
        if(bodies[i].energy>0&&species[bodies[i].clade-1].form==Human&&!sea[index(bodies[i].x,bodies[i].y)].depth)
            humans.push_back(i);
    mapDistricts();
    for(auto& town:villages){
        int keep=0;
        for(int i=0;i<town.used;i++){
            auto& b=town.sites[i];
            if(villageAt(b.y*s.side+b.x)==&town)town.sites[keep++]=b;
        }
        town.used=keep;
    }
    censusVillages(true,false);
    roads(true);mapTerritory();
}
void Ocean::censusVillages(bool discover,bool work){
    if(discover&&humans.size()>=3&&villages.size()<maxVillages){
        // Local density test on grass. One pass per occupied cell even if
        // thousands of people occupy the same square.
        founders.assign(sea.size(),0);
        for(int i:humans)founders[index(bodies[i].x,bodies[i].y)]++;
        for(int i:humans){
            auto& p=bodies[i];
            int x=int(p.x),y=int(p.y),site=y*s.side+x;
            if(founders[site]<=0||villageAt(site))continue;
            founders[site]*=-1;
            int total=0,sx=0,sy=0;
            for(int v=max(0,y-5);v<=min(s.side-1,y+5);v++)
            for(int u=max(0,x-5);u<=min(s.side-1,x+5);u++){
                int n=abs(founders[v*s.side+u]);
                if(!n||sq(v-y)+sq(u-x)>30)continue;
                total+=n;sx+=n*u;sy+=n*v;
            }
            if(total<3)continue;
            int cx=(sx+total/2)/total,cy=(sy+total/2)/total;
            if(sea[cy*s.side+cx].depth){cx=x;cy=y;}
            bool crowded=false;
            for(auto& town:villages)if(sq(town.x-cx)+sq(town.y-cy)<=sq(2*districtRadius))crowded=true;
            if(crowded)continue;
            Village v{};v.id=lastVillage+1;v.x=cx;v.y=cy;v.founded=v.changed=s.tick;
            v.sites[v.used++]={Fire,cx,cy,1.f};
            villages.push_back(v);
            if(district.empty())district.assign(sea.size(),0);
            if(!mapDistrict(int(villages.size())-1,true)){villages.pop_back();continue;}
            lastVillage=v.id;log(8,0,v.id);
            if(villages.size()==maxVillages)break;
        }
    }
    if(villages.empty()){district.clear();syncNations();return;}
    for(auto& town:villages)town.people=town.adults=0;
    for(int i:humans){
        auto& p=bodies[i];
        if(auto town=villageAt(index(p.x,p.y))){
            town->people++;town->adults+=p.age>=45;
        }
    }
    auto end=remove_if(villages.begin(),villages.end(),[&](const Village& v){
        if(v.people>0)return false;
        log(9,v.stage,v.id);return true;
    });
    bool abandoned=end!=villages.end();
    if(abandoned){villages.erase(end,villages.end());mapDistricts();}
    if(work)for(auto& town:villages)labor(town);
    if(work||discover||abandoned)syncNations();
    if(work&&!nations.empty())govern();
}
#include "court.hpp"
#include "city.hpp"
#include "empire.hpp"
#include "strategy.hpp"
void Ocean::step(){
    s.tick++;updateSea();
    for(auto& town:villages)tend(town);
    int count=int(bodies.size());
    head.assign(sea.size(),-1);next.resize(count);decisions.resize(count);
    anchored.assign(sea.size(),0);
    for(int i=0;i<count;i++){
        auto& p=bodies[i];int k=index(p.x,p.y);next[i]=head[k];head[k]=i;
        int form=species[p.clade-1].form;
        if(form==Coral||form==Anemone)anchored[k]=1;
    }
#ifdef _WIN32
    if(parallel&&count>=2000){
        array<int,32> jobs; iota(jobs.begin(),jobs.end(),0);
        for_each(execution::par,jobs.begin(),jobs.end(),[&](int part){
            for(int i=count*part/32;i<count*(part+1)/32;i++)sense(i);
        });
    }else
#endif
    for(int i=0;i<count;i++)sense(i);

    previous.resize(count);
    int capacity=min(maxPop,int(sea.size()*1.5));
    for(int i=0;i<count;i++){
        Body& p=bodies[i];
        previous[i]={p.x,p.y,p.dir};
        if(p.energy<=0)continue;
        auto g=p.dna.g;auto& a=decisions[i];auto v=p.activity;
        copy_n(a.out,Nodes,v);
        auto& c=sea[index(p.x,p.y)];
        const int form=species[p.clade-1].form;
        if(!habitat(form,c)){p.energy=0;continue;}
        auto town=form==Human?villageAt(index(p.x,p.y)):nullptr;
        p.age++;
        bool group=a.mate>=0&&bodies[a.mate].energy>0;
        float growth=unit(p.age/45.f);
        float speed=(.074f+.067f*g[Fins]+.04f*g[Tail]+.023f*g[Slender])*(1-.4f*g[Shell])*(1+v[Speed]+.5f*v[Flee]);
        const bool rooted=form==Coral||form==Anemone;
        float drift=s.current,turn=1,filter=1,scavenge=1,photosynthesis=1,upkeep=0;
        if(form>=Frog){
            photosynthesis=drift=0;
            if(form>=Stegosaurus&&!hunter(form))scavenge=0;
        }
        switch(form){
        case Sail:speed*=.72f;photosynthesis=1.21f;drift*=1.6f;break;
        case Fan:filter=1.22f+.12f*drift;upkeep=.003f;break;
        case Pike:speed*=a.other>=0?1.48f:1.06f;turn=.78f;filter=.63f;break;
        case Hook:speed*=a.other>=0?1.12f:.76f;filter=.83f;break;
        case Snail:speed*=.33f;drift*=.07f;filter=1.46f;upkeep=.006f;break;
        case Medusa:speed*=p.age%9<2?1.5f:.12f;drift*=2.7f;filter=1.15f;break;
        case Coral:
            speed=drift=turn=0;photosynthesis=1.72f;filter=.65f;
            if(s.shock!=4)c.mineral=min(1.5f,c.mineral+.031f*s.nutrients*(1-c.depth));
            break;
        case Ray:speed*=1.34f;turn=.57f;filter=1.21f;scavenge=.48f;break;
        case Worm:speed*=.59f;drift*=.15f;scavenge=2.55f;filter=.85f;break;
        case Shrimp:
            speed*=.82f;scavenge=1.52f;upkeep=.006f;
            filter=.46f;photosynthesis=.24f;break;
        case Anemone:speed=drift=turn=0;filter=.9f;upkeep=.002f;break;
        case Squid:speed*=a.other>=0&&p.age%7<2?2.85f:.72f;upkeep=.004f;break;
        case Frog:speed*=p.age%7<2?2.7f:.32f;scavenge=1.56f;filter=.89f;break;
        case Crab:speed*=.62f;scavenge=2.75f;filter=.92f;break;
        case Stegosaurus:speed*=.59f;filter=1.48f;upkeep=.005f;break;
        case Trex:speed*=a.other>=0&&p.age%6<2?2.2f:.74f;scavenge=2.3f;filter=0;break;
        case Stag:speed*=v[Threat]>.28f?1.82f:1.04f;turn=1.31f;filter=1.24f;break;
        case Horse:speed*=1.53f;turn=.78f;filter=1.36f;break;
        case Bull:speed*=.78f;filter=1.37f;break;
        case Alpaca:speed*=.83f;filter=1.28f;upkeep=-.003f;break;
        case Fox:turn=1.43f;scavenge=1.64f;filter=.94f;break;
        case Wolf:
            speed*=a.other>=0?(group?1.65f:1.43f):.71f;
            turn=1.38f;scavenge=2.48f;filter=0;
            break;
        case Husky:speed*=1.16f;scavenge=2.21f;filter=.53f;break;
        case Human:
            speed*=.88f;scavenge=1.35f;
            filter=group?1.26f+.36f*g[Social]:1.05f;
            break;
        }
        p.dir+=turn*(.63f*v[Turn]+.22f*(random()-.5f));
        if(town){
            // People still follow their own foraging network in the interior.
            // On the edge of the district turn back towards a home plot.
            float dx=town->x+.5f-p.x,dy=town->y+.5f-p.y;
            if(dx*dx+dy*dy>sq(5.4f)){
                auto& b=town->sites[p.id%town->used];
                p.dir=atan2(b.y+.5f-p.y,b.x+.5f-p.x);
            }
        }
        float x=p.x+speed*cos(p.dir)+drift*c.flowX,y=p.y+speed*sin(p.dir)+drift*c.flowY;
        if(x<0||y<0||x>=s.side||y>=s.side||!habitat(form,sea[index(x,y)])||
           (town&&villageAt(index(x,y))!=town))p.dir+=2.54f;
        else {p.x=x;p.y=y;}
        float cost=.010f+.004f*(g[Size]+g[Vision]+g[Shell]+g[Fins]+g[Segments]+g[Jaw])+.00012f*p.dna.edges
            +.048f*speed+.045f*v[Heat]*v[Heat]+.00012f*max(0,p.age-270);
        cost=cost*(rooted?.72f:1.f)+upkeep;
        if(form==Wolf&&a.other<0)cost*=.65f;
        if(town){
            // Beds reduce exposure and metabolic cost in proportion to coverage.
            float sheltered=unit(float(beds(*town))/max(1,town->people));
            cost*=1-.32f*sheltered;
            // Shared grain funds emergency rations. The council additionally
            // makes young residents eligible for food earlier than adults.
            float hungry=town->count(Council)&&p.age<=45?1.15f:.65f;
            // When houses stand empty the council can provision young
            // families from the granary. The birth itself still requires
            // a living parent, energy, maturity and its own neural choice.
            if(town->stage==5&&town->people<beds(*town)&&p.age>55&&
               town->food>4&&town->count(Granary)&&town->count(Council))hungry=1.76f;
            if(town->count(Hall)&&p.energy<hungry&&town->food>=.38f){
                town->food-=.38f;town->meals++;p.energy+=.38f;
            }
        }
        float algae=min(c.alga,filter*.058f*(1-.75f*g[Jaw])*(.55f+g[Gut]));
        float meal=min(c.debris,scavenge*.065f*g[Gut]);
        float photo=min(c.mineral,photosynthesis*.10f*g[Green]*s.light*(1-.54f*c.depth));
        c.mineral-=photo;c.alga-=algae;c.debris-=meal;
        p.energy+=photo+.9f*algae+.84f*meal-cost;
        c.mineral=min(1.5f,c.mineral+cost*.37f);
        // Adults provision nearby young from their own reserves. Humans also
        // pool surpluses with hungry adults of the same lineage.
        if(form>=Stag&&group&&p.age>=45&&p.energy>1.0f){
            auto& kin=bodies[a.mate];
            if((kin.age<45||form==Human)&&kin.energy<p.energy-.15f){
                float gift=(p.energy-kin.energy)*(.05f+.10f*g[Investment]);
                p.energy-=gift;kin.energy+=gift;
                if(town&&villageAt(index(kin.x,kin.y))==town)
                    town->cooperation=min(100.f,town->cooperation+.07f);
                interaction(p.clade,kin.clade,2);
            }
        }
        if(a.other>=0){
            Body& q=bodies[a.other];
            float range=sq(p.x-q.x)+sq(p.y-q.y);
            float reach=form==Anemone?1.16f:form==Medusa?.71f:form==Trex?.79f:hunter(form)?.51f:form==Shrimp?.35f:.26f;
            if(q.energy>0&&range<reach&&habitat(form,sea[index(q.x,q.y)])){
                int prey=species[q.clade-1].form;
                float armor=unit(q.dna.g[Shell]+(prey==Snail||prey==Stegosaurus?.46f:prey==Shrimp||prey==Crab?.15f:
                                 prey==Bull&&decisions[a.other].mate>=0?.30f:0.f));
                bool armed=form==Pike||form==Squid||form==Shrimp||form==Medusa||form==Anemone||hunter(form);
                if(form==Hook||(form<Frog&&g[Leech]>.72f)){
                    float take=min(q.energy,(form==Hook?.076f:.053f)*(1-.6f*armor));
                    p.energy+=take*.85f;q.energy-=take;interaction(p.clade,q.clade,1);
                }else if(form==Anemone||form==Medusa||(form==Wolf&&p.energy<1.3f)||
                         ((armed||(form<Frog&&g[Jaw]>.4f))&&v[Attack]>(armed?-.08f:.16f))){
                    float force=form==Medusa?.041f:form==Anemone?.098f:.05f+.22f*g[Jaw];
                    if(prey==Human)if(auto v=villageAt(index(q.x,q.y)))if(auto n=government(v->id)){
                        float coverage=unit(n->army/max(1,v->people)*2.f);
                        force*=1.f-coverage*(n->knows(Fortification)?.96f:.8f);
                    }
                    if(form==Pike)force*=1.32f;
                    if(form==Shrimp){armor*=.64f;force*=.84f;}
                    if(form==Trex){armor*=.61f;force*=1.73f;}
                    if(form==Wolf){armor*=.73f;force*=1.35f;}
                    if((form==Wolf||form==Husky)&&group)force*=1.48f;
                    float bite=min(q.energy,force*(1-.82f*armor)*(.52f+.48f*growth));
                    q.energy-=bite;p.energy+=bite*.74f;c.debris+=bite*.26f;
                    interaction(p.clade,q.clade,0);if(q.energy<=0)s.predations++;
                }else if(form<Frog&&g[Social]+q.dna.g[Social]>1.04f&&g[Green]+q.dna.g[Green]>.55f){
                    float gift=(p.energy-q.energy)*.06f;
                    p.energy-=gift;q.energy+=gift;interaction(p.clade,q.clade,2);
                }else if(c.alga<.04f)interaction(p.clade,q.clade,3);
            }
        }
        p.energy=min(p.energy,3.f);
        if(p.age>360+int(g[Shell]*150))p.energy=0;
        if(p.energy>1.42f+.32f*g[Investment]&&p.age>(form>=Stag?45:24)+int(48*(1-g[Fertility]))&&
            v[Breed]>-.12f&&int(bodies.size())<capacity&&random()<.14f){
            Body child{};
            child.clade=p.clade;child.generation=p.generation+1;
            child.x=p.x;child.y=p.y;child.dir=random()*6.283f;
            if(rooted){
                float bx=p.x+1.18f*cos(child.dir),by=p.y+1.18f*sin(child.dir);
                if(bx<0||by<0||bx>=s.side||by>=s.side)continue;
                int site=index(bx,by);
                if(anchored[site]||!sea[site].depth||(form==Coral&&sea[site].depth>.55f))continue;
                anchored[site]=1;
                child.x=bx;child.y=by;
            }
            child.id=++s.lastId;
            child.energy=(form>=Stag?.68f:.56f)+.38f*g[Investment];p.energy-=child.energy+.12f;p.children++;
            child.dna=p.dna;
            if(a.mate>=0&&bodies[a.mate].age>30&&bodies[a.mate].energy>0&&random()<.53f){
                auto& m=bodies[a.mate];
                for(int j=0;j<Traits;j++)if(random()<.5f)child.dna.g[j]=m.dna.g[j];
                child.generation=max(child.generation,m.generation+1);s.crosses++;
            }
            mutate(child);
            auto& cl=species[child.clade-1];cl.alive++;cl.total++;
            s.generation=max(s.generation,child.generation);
            previous.push_back({child.x,child.y,child.dir});
            bodies.push_back(child);
        }
    }
    humans.clear();
    size_t survivors=0;
    for(size_t i=0;i<bodies.size();i++){
        auto& p=bodies[i];
        if(p.energy>0){
            if(species[p.clade-1].form==Human)humans.push_back(int(survivors));
            if(i!=survivors){previous[survivors]=previous[i];bodies[survivors]=p;}
            survivors++;continue;
        }
        auto& cl=species[p.clade-1];s.deaths++;
        if(--cl.alive==0){cl.extinct=s.tick;log(2,p.clade);}
        auto& c=sea[index(p.x,p.y)];c.debris=min(4.f,c.debris+.27f+.12f*p.dna.g[Size]);
    }
    previous.resize(survivors);bodies.resize(survivors);
    bool combat=false;
    for(auto& t:treaties){
        int elapsed=s.tick-t.since;
        if(t.status==Truce&&elapsed>=truceTicks)t.change(Neutral,s.tick);
        if(t.status==War&&elapsed%day==0){campaign(t);combat=true;}
    }
    censusVillages(s.tick%12==0,s.tick%12==0);
    if(combat&&s.tick%day)mapTerritory();
    if(s.tick%12==0)sample();
}
void Ocean::sample(){
    Sample h{s.tick,int(bodies.size()),0,s.generation,0,s.climate,0,0};
    for(auto& a:species)h.richness+=a.alive>0;
    for(auto& c:sea)h.food+=c.alga;
    h.food/=sea.size();
    for(auto& p:bodies){h.green+=p.dna.g[Green];h.shell+=p.dna.g[Shell];}
    h.green/=max(1,h.alive);h.shell/=max(1,h.alive);
    if(history.size()==4096){
        for(int i=1;i<1024;i++)history[i]=history[i*2];
        history.erase(history.begin()+1024,history.begin()+2048);
    }
    history.push_back(h);
}
// Little-endian 32-bit fields only. Keep the snapshot independent of heap addresses.
static uint32_t check(const uint8_t* p,size_t n){
    uint32_t hash=2166136261u;
    while(n--)hash=(hash^*p++)*16777619u;
    return hash;
}
Bytes Ocean::snapshot()const{
    Bytes out;
    auto append=[&](const void* data,size_t len){
        if(!len)return;
        size_t k=out.size();out.resize(k+len);memcpy(out.data()+k,data,len);
    };
    auto write=[&](const auto& v){
        uint32_t n=uint32_t(v.size());append(&n,4);append(v.data(),n*sizeof(v[0]));
    };
    out.reserve(128+bodies.size()*sizeof(Body)+sea.size()*sizeof(Cell));
    append("PEL8",4);append(&s,sizeof(s));write(sea);write(bodies);write(species);
    write(history);write(events);write(links);
    append(&lastVillage,4);write(villages);write(nations);write(treaties);
    uint32_t crc=check(out.data(),out.size());append(&crc,4);
    return out;
}
bool Ocean::restore(const uint8_t* p,size_t len){
    if(!p||len<sizeof(State)+8||len>128*1024*1024)return false;
    uint32_t crc;memcpy(&crc,p+len-4,4);
    const bool old=memcmp(p,"PEL2",4)==0;
    const bool royalSave=memcmp(p,"PEL8",4)==0;
    const bool imperialSave=royalSave||memcmp(p,"PEL7",4)==0;
    const bool urban=imperialSave||memcmp(p,"PEL6",4)==0;
    const bool strategic=urban||memcmp(p,"PEL5",4)==0;
    const bool civil=strategic||memcmp(p,"PEL4",4)==0;
    if(check(p,len-4)!=crc||(!old&&!civil&&memcmp(p,"PEL3",4)))return false;
    auto end=p+len-4;p+=4;
    auto read=[&](void* ptr,size_t n){
        if(n>size_t(end-p))return false;
        if(n)memcpy(ptr,p,n);p+=n;return true;
    };
    auto vector_in=[&](auto& v,uint32_t limit){
        uint32_t size;
        if(!read(&size,4)||size>limit)return false;
        v.resize(size);return read(v.data(),size*sizeof(v[0]));
    };
    Ocean w;auto& st=w.s;
    if(!read(&st,sizeof(st))||st.side<chunk||st.side>maxSide||st.side%chunk||st.tick<0||
        !vector_in(w.sea,maxSide*maxSide)||int(w.sea.size())!=st.side*st.side||
        !vector_in(w.bodies,maxPop))return false;
    if(old){
        uint32_t count;
        if(!read(&count,4)||count>maxClades)return false;
        w.species.resize(count);
        for(auto& k:w.species){
            if(!read(&k,offsetof(Clade,form)))return false;
            k.form=legacy_form(k.ancestor);k.origin=Migrated;
        }
    }else if(!vector_in(w.species,maxClades))return false;
    if(!vector_in(w.history,4096)||!vector_in(w.events,4096)||!vector_in(w.links,512))return false;
    if(civil){
        if(!read(&w.lastVillage,4)||w.lastVillage<0||w.lastVillage>16000000||
           !vector_in(w.villages,maxVillages))return false;
        int prior=0;
        for(const auto& v:w.villages){
            if(v.id<=prior||v.id>w.lastVillage||v.x<0||v.x>=st.side||v.y<0||v.y>=st.side||
               v.stage<0||v.stage>5||v.priority<0||v.priority>2||v.founded<0||v.changed<v.founded||v.changed>st.tick||
               v.people<1||v.people>maxPop||v.adults<0||v.adults>v.people||v.tools<0||v.tools>16||
               v.harvests<0||v.meals<0||v.used<1||v.used>maxStructures||
               !(v.wood>=0&&v.wood<=120&&v.food>=0&&v.food<=100&&v.knowledge>=0&&v.knowledge<=100&&
                 v.cooperation>=0&&v.cooperation<=100))return false;
            prior=v.id;
        }
        w.mapDistricts();
        for(auto& v:w.villages){
            if(v.sites[0].kind!=Fire||v.sites[0].x!=v.x||v.sites[0].y!=v.y)return false;
            for(int j=0;j<v.used;j++){
                auto& z=v.sites[j];
                if(z.kind<Fire||z.kind>Council||z.x<0||z.x>=st.side||z.y<0||z.y>=st.side||
                   !(z.growth>=0&&z.growth<=1)||w.villageAt(z.y*st.side+z.x)!=&v)return false;
            }
        }
    }
    if(strategic){
        auto records=[&](auto& rows,uint32_t limit,size_t prefix){
            if(royalSave)return vector_in(rows,limit);
            if(urban)prefix=sizeof(rows[0])==sizeof(Nation)?
                (imperialSave?offsetof(Nation,court):offsetof(Nation,empire)):sizeof(Treaty);
            uint32_t count;
            if(!read(&count,4)||count>limit)return false;
            rows.resize(count);
            for(auto& row:rows)if(!read(&row,prefix))return false;
            return true;
        };
        if(!records(w.nations,maxVillages,offsetof(Nation,levels))||
           !records(w.treaties,maxVillages*(maxVillages-1)/2,offsetof(Treaty,paved))||!w.validNations())return false;
    }
    if(p!=end)return false;
    int id=0;
    for(auto& k:w.species){
        if(k.parent<0||k.parent>id++||k.form<0||k.form>=Forms||k.origin<0||k.origin>Transformed)return false;
    }
    for(auto& b:w.bodies){
        auto& n=b.dna;
        if(b.clade<1||b.clade>int(w.species.size())||!(b.x>=0&&b.x<st.side&&b.y>=0&&b.y<st.side)||
            n.nodes<Hidden||n.nodes>Nodes||n.edges<1||n.edges>44)return false;
        for(float g:n.g)if(!(g>=0&&g<=1))return false;
        for(int j=0;j<n.edges;j++){
            Edge e=n.net[j];if(e.from<0||e.from>=n.nodes||e.to<Speed||e.to>=n.nodes)return false;
        }
    }
    if(strategic){w.roads();w.mapTerritory();}
    else if(civil)w.syncNations();
    for(auto& b:w.bodies)w.previous.push_back({b.x,b.y,b.dir});
    w.parallel=parallel;*this=std::move(w);return true;
}
// Transfer a Studio census. Rebuild the neural circuit and start a fresh lineage
// record, keeping living families distinct even if they share a feeding strategy.
bool Ocean::import_studio(const uint8_t* input,size_t bytes){
    if(!input||bytes<32||bytes%4||bytes>1024*1024)return false;
    vector<float> z(bytes/4);memcpy(z.data(),input,bytes);
    for(float v:z)if(!isfinite(v)||abs(v)>200000000)return false;
    int w=int(z[0]),h=int(z[1]),n=int(z[2]);
    if(w<1||w>64||h<1||h>64||n<0||n>512||int(z.size())!=8+2*w*h+n*(7+Traits))return false;
    Ocean o;o.parallel=parallel;o.s.seed=o.s.rng=max(1,int(z[3]));
    o.s.temperature=o.s.climate=clamp(z[4],-10.f,45.f);
    o.s.tick=clamp(int(z[5]),0,10000000);o.s.mutation=clamp(z[6],0.f,5.f);
    o.s.nutrients=clamp(z[7],0.f,6.f);o.s.light=o.s.current=1;
    int side=chunk*((max(w,h)+chunk-1)/chunk);
    o.expand(side);
    int left=(side-w)/2,top=(side-h)/2;
    for(auto& c:o.sea)c.depth=c.alga=0;
    int j=8;
    for(int y=0;y<h;y++)for(int x=0;x<w;x++){
        auto& c=o.sea[o.index(x+left,y+top)];
        c.depth=unit(z[j++]);c.alga=unit(z[j++]);
    }
    vector<int> ids;
    vector<Body> imported;
    for(int i=0;i<n;i++,j+=7+Traits){
        float x=z[j]+left,y=z[j+1]+top;
        if(x<0||y<0||x>=side||y>=side)return false;
        auto& c=o.sea[o.index(x,y)];
        if(c.depth==0)c.depth=.17f;
        o.spawn(z[j+7+Jaw]>.62f?2:z[j+7+Green]>.62f?0:1,x,y);
        auto& p=o.bodies.back();
        int family=int(z[j+2]);auto it=find(ids.begin(),ids.end(),family);
        p.clade=1+int(it-ids.begin());if(it==ids.end())ids.push_back(family);
        p.generation=clamp(int(z[j+3]),1,10000000);
        o.s.generation=max(o.s.generation,p.generation);
        p.dir=z[j+4];p.energy=clamp(z[j+5],.01f,3.f);p.age=clamp(int(z[j+6]),0,340);
        for(int k=0;k<Traits;k++)p.dna.g[k]=unit(z[j+7+k]);
        o.previous.back()={x,y,p.dir};imported.push_back(p);
    }
    o.species.clear();o.bodies.swap(imported);
    for(auto& p:o.bodies){
        if(p.clade>int(o.species.size()))o.assign(p,0,legacy_form(p.dna.g),Migrated);
        auto& family=o.species[p.clade-1];family.alive++;family.total++;
    }
    o.sample();*this=std::move(o);return true;
}
Bytes Ocean::query(int op,int a,int b,int c,int d,const uint8_t* input,size_t len){
    if(op==12)return snapshot();
    if(op==13)return {uint8_t(restore(input,len))};
    if(op==17)return {uint8_t(import_studio(input,len))};
    if(!s.side&&op!=0)return {};
    vector<float> f;
    auto put=[&](auto... args){(f.push_back(float(args)),...);};
    switch(op){
    case 0:{
        bool threaded=parallel;*this=Ocean{};parallel=threaded;
        s.seed=s.rng=max(1,a);s.temperature=s.climate=18;s.light=s.nutrients=s.mutation=s.current=1;s.generation=1;
        expand(clamp(c,d==6?2:1,12)*chunk);
        int n=clamp(b,1,min(int(sea.size()*1.5),maxPop));
        bodies.reserve(n);
        if(d==6){strategicStart();sample();break;}
        // Grassland study. Seed a connected meadow at the camera, keeping
        // the rest of this world's seeded geography and normal mutation rules.
        if(d==4){
            float mid=s.side*.5f;
            for(int y=-7;y<7;y++)for(int x=-8;x<8;x++){
                if(sq((x+.5f)/8)+sq((y+.5f)/7)>1)continue;
                auto& cell=sea[index(mid+x,mid+y)];
                cell.depth=0;cell.alga=.81f;cell.temp=s.climate+3;
            }
            for(int i=0;i<6;i++)spawn(Human,mid+(i%3-1)*2.4f,mid+(i/3-.5f)*2.4f);
            for(int i=0;i<3;i++){
                spawn(Stag,mid+(i-1)*3.f,mid-3.35f);
                spawn(Alpaca,mid+(i-1)*3.f,mid+3.35f);
            }
            refreshVillages();
            sample();break;
        }
        // Keep a single founding sail. Mixed communities seed the coasts and
        // grasslands too, with one animal for every three marine founders.
        for(int i=0;i<n;i++)spawn(i%4==3?Frog+(i/4)%(Forms-Frog):(i-i/4)%4);
        refreshVillages();
        sample();break;
    }
    case 1: for(int i=0;i<clamp(a,0,4096);i++)step();break;
    case 2:{
        int alive=0;for(auto& k:species)alive+=k.alive>0;
        put(s.tick,bodies.size(),alive,s.generation,s.lastId,s.deaths,s.splits,s.topology,s.predations,s.crosses,
            s.side,s.seed,s.temperature,s.mutation,s.nutrients,s.current,s.light,s.climate,s.shock,s.duration,history.size(),species.size());
        break;
    }
    case 24: // ID, settlement, occupation, equipped gatherer
    case 3:{ // 2D transform, color, custom data. Camera bounds in thousandths of a tile.
        if(op==3)f.reserve(bodies.size()*16);
        else if(villages.empty())break;
        array<Roster,maxVillages> roster;
        for(size_t i=0;i<villages.size();i++)roster[i]={villages[i].jobs(),villages[i].tools};
        for(auto& p:bodies){
            int form=species[p.clade-1].form;
            float gear=0;
            if(form==Human&&p.energy>0&&!villages.empty()){
                int i=district[index(p.x,p.y)]-1;
                if(i>=0){
                    auto job=roster[i].take(p.age);
                    if(op==24)put(p.id,villages[i].id,job.role,job.equipped);
                    if(job.equipped)gear=2;
                    else if(job.role==2&&villages[i].stage>=1)gear=4;
                    else if(job.role==3)gear=6;
                }
            }
            if(op==24||(c>0&&(abs(p.x*1000-a)>c+1000||abs(p.y*1000-b)>d+1000)))continue;
            auto g=p.dna.g;
            auto pos=pose(p);
            float r=(.49f+.61f*g[Size])*(.68f+.32f*unit(p.age/45.f)),u=cos(pos.dir)*r,v=sin(pos.dir)*r;
            float packed=(form+.1f+.8f*g[Symmetry])/float(Forms);
            float vertical=u;
            if(form>=Frog){
                vertical=1.55f*r;u=u<0?-vertical:vertical;v=0;
            }
            put(u,-v,0,pos.x,v,vertical,0,pos.y,g[Hue],g[Slender],g[Shell],g[Green],g[Segments]+gear,g[Fins],g[Tail],packed);
        }break;
    }
    case 4:{
        Bytes pixels;pixels.reserve(sea.size()*4);
        for(auto& cell:sea){
            pixels.push_back(uint8_t(255*cell.depth));pixels.push_back(uint8_t(255*unit(cell.alga)));
            pixels.push_back(uint8_t(255*unit(cell.temp/40)));pixels.push_back(uint8_t(255*unit(cell.mineral/1.5f)));
        }
        return pixels;
    }
    case 5:{
        int id=0;float best=c<=0?1e10f:sq(c*.001f);
        for(auto& p:bodies){
            if(d>0&&p.clade!=d)continue;
            if(d<0&&species[p.clade-1].form!=-1-d)continue;
            auto pos=pose(p);
            float ds=sq(pos.x-.001f*a)+sq(pos.y-.001f*b);if(ds<best){id=p.id;best=ds;}
        }
        put(id);break;
    }
    case 6:
        for(auto& p:bodies)if(p.id==a){
            auto& n=p.dna;
            auto pos=pose(p);
            put(p.id,p.clade,p.generation,p.age,p.children,pos.x,pos.y,pos.dir,p.energy,n.nodes,n.edges);
            for(float g:n.g)put(g);
            for(int j=0;j<n.nodes;j++)put(p.activity[j]);
            for(int j=0;j<n.edges;j++)put(n.net[j].from,n.net[j].to,n.net[j].w);
            put(species[p.clade-1].form);
            break;
        }break;
    case 7:
        for(auto& k:species)put(k.parent,k.created,k.extinct,k.alive,k.total,k.ancestor[Hue],k.ancestor[Green],k.ancestor[Jaw]);
        break;
    case 8:
        for(auto& h:history)put(h.time,h.alive,h.richness,h.generation,h.food,h.heat,h.green,h.shell);
        break;
    case 9: for(auto& k:links)put(k.predator,k.prey,k.type,k.count);break;
    case 10:{ // brush: food, grassland, shoal, trench, mineral, cull, introduce
        float x=b*.001f,y=c*.001f;
        if(x<0||y<0||x>=s.side||y>=s.side)break;
        float radius=clamp(d,1,15);
        for(int j=max(0,int(y-radius));j<=min(s.side-1,int(y+radius));j++)
        for(int i=max(0,int(x-radius));i<=min(s.side-1,int(x+radius));i++){
            if(sq(i+.5f-x)+sq(j+.5f-y)>radius*radius)continue;
            auto& cell=sea[index(i,j)];
            if(a==1)cell.alga=1;
            if(a==2){cell.depth=0;cell.alga=.78f;cell.temp=s.climate+3;}
            if(a==3)cell.depth=.18f;
            if(a==4)cell.depth=.95f;
            if(a==5)cell.mineral=1.5f;
        }
        if(a==6)for(auto& p:bodies)if(sq(p.x-x)+sq(p.y-y)<radius*radius)p.energy=0;
        if(a>=7&&a<7+Forms){
            auto before=bodies.size();spawn(a-7,x,y,Introduced);
            put(bodies.size()>before?bodies.back().id:0);
        }
        if((a>=2&&a<=4)||a==6||a==7+Human)refreshVillages();
        break;
    }
    case 11:
        if(a==0)s.temperature=clamp(b*.1f,-10.f,45.f);
        if(a==1)s.mutation=clamp(b*.1f,0.f,5.f);
        if(a==2)s.nutrients=clamp(b*.1f,0.f,6.f);
        if(a==3)s.current=clamp(b*.1f,0.f,8.f);
        if(a==4){s.shock=clamp(b,0,4);s.duration=60;log(3,s.shock);}
        if(a==5){expand(s.side+chunk);mapDistricts();roads();mapTerritory();}
        if(a==6){for(auto& p:bodies)if(random()<.8f)p.energy=0;log(5);refreshVillages();}
        break;
    case 14:for(auto& e:events)put(e.time,e.what,e.a,e.b);break;
    case 18:{ // Atlas: population, cumulative births, first structural mutation,
              // number of transitions, direct introductions, founding/imported.
        struct Record {int alive=0,total=0,first=-1,changed=0,placed=0,seeded=0;};
        array<Record,Forms> records{};
        for(const auto& k:species){
            auto& r=records[k.form];r.alive+=k.alive;r.total+=k.total;
            if(k.origin==Transformed){if(r.first<0)r.first=k.created;r.changed++;}
            if(k.origin==Introduced)r.placed++;
            if(k.origin==Founder||k.origin==Migrated)r.seeded++;
        }
        for(auto& r:records)put(r.alive,r.total,r.first,r.changed,r.placed,r.seeded);
        break;
    }
    case 19:for(auto& k:species)put(k.form);break;
    case 20:{
        int humans=0,young=0,shared=0;
        for(const auto& p:bodies)if(species[p.clade-1].form==Human){
            humans++;young+=p.age<45;
        }
        for(auto& k:links)if(k.type==2&&k.predator==k.prey&&k.predator>0&&k.predator<=int(species.size())
            &&species[k.predator-1].form==Human)shared+=k.count;
        put(humans,young,shared);break;
    }
    case 21:
        for(auto& v:villages){
            auto jobs=v.jobs();
            put(v.id,v.x+.5f,v.y+.5f,v.stage,v.people,v.adults,v.tools,v.count(Hut),v.count(Field),
                v.wood,v.food,v.knowledge,v.cooperation,v.harvests,jobs.gatherers,jobs.builders,jobs.farmers,
                v.progress(),v.priority,v.founded,v.changed,v.meals,beds(v),v.crop());
        }
        break;
    case 22:
        for(auto& v:villages)for(int i=0;i<v.used;i++){
            auto& z=v.sites[i];
            put(v.id,z.kind,z.x+.5f,z.y+.5f,z.growth);
        }
        break;
    case 23:
        for(auto& v:villages)if(v.id==a&&b>=0&&b<=2){v.priority=b;put(1);break;}
        break;
    case 25:
        for(size_t i=0;i<nations.size();i++){
            auto& n=nations[i];auto& v=capital(n.id);
            float points=n.project<0?0:n.invested[n.project];
            put(n.id,v.x+.5f,v.y+.5f,v.people,n.coins,v.food,v.wood,n.army,n.order,n.influence,
                n.radius(),points,n.technologies,n.project,points/researchCost(n.project),n.focus,
                n.volume,n.wins,n.losses,n.founded,n.income,n.balance,n.fatigue,land[i]);
        }
        break;
    case 26:
        for(auto& t:treaties)put(t.first,t.second,t.status,t.relation,t.volume,t.score,t.since,
            t.status==Truce?max(0,truceTicks-(s.tick-t.since)):0);
        break;
    case 27:put(command(a,b,c,true));break;
    case 28:return territory.empty()?Bytes(sea.size(),0):territory;
    case 30:{
        auto n=government(a);if(!n)break;
        auto& v=capital(a);auto roles=v.jobs();
        int guards=min(v.adults,int(n->army/4));
        int merchants=min(v.adults-guards,n->levels[2]*2+int(n->volume>=1));
        int artisans=min(v.adults-guards-merchants,roles.builders);
        for(int k:n->levels)put(k);
        put(n->projectSite,n->daysLeft,beds(v),roles.builders,v.adults-guards-merchants-artisans,
            artisans,merchants,guards,v.people-v.adults);
        for(int k=0;k<5;k++){auto q=quote(*n,k);put(q.gold,q.wood,q.days);}
        break;
    }
    case 31:put(commission(a,b,c));break;
    case 32:
        for(size_t i=0;i<treaties.size();i++){
            auto& t=treaties[i];auto& path=paths[i];
            if(a&&(!t.other(a)||(b&&b!=t.other(a))))continue;
            if(!a&&t.status==Neutral)continue;
            int length=routeLength(path,s.side);
            auto q=paving(max(length,0));
            put(t.first,t.second,length,t.paved,t.closed,capacity(t),t.foodFlow,t.woodFlow,q.gold,q.wood);
            size_t mark=f.size();put(0);
            for(size_t j=0;j<path.size();j++){
                if(j&&j+1<path.size()&&path[j]-path[j-1]==path[j+1]-path[j])continue;
                put(path[j]%s.side+.5f,path[j]/s.side+.5f);
                f[mark]++;
            }
        }
        break;
    case 33:{
        auto n=government(a);if(!n)break;
        auto& e=n->empire;
        put(e.active,e.law,e.lord,e.resistance,e.tribute,enemy(a),distanceToWar(a));
        for(int k:e.favor)put(k);
        for(int k:e.plots)put(k);
        for(int k:e.march)put(k);
        break;
    }
    case 34:put(imperial(a,b,c,d));break;
    case 35:
        for(size_t i=0;i<nations.size();i++){
            auto& n=nations[i];
            for(int j=0;j<4;j++){
                auto& p=n.empire.towns[j];if(!p.level)continue;
                auto& path=lanes[i][j];
                put(n.id,j,p.x,p.y,p.kind,p.level,p.loyalty,p.paved,p.age,routeLength(path,s.side),path.size());
                for(int point:path)put(point%s.side+.5f,point/s.side+.5f);
            }
        }
        break;
    case 37:{
        auto n=government(a);if(!n)break;
        auto& h=n->court;auto y=cityYield(h);
        put(h.house,h.serial,h.reign,h.heir,h.trait,h.mandate,h.dispute,
            h.incident,h.deadline,h.next,h.cycle,h.stance,
            y.online,y.beds,y.farms*1.25f,y.shops*1.2f,y.defense*.5f);
        for(auto k:h.plan)put(k);
        for(auto k:y.served)put(k);
        break;
    }
    case 38:put(decree(a,b,c,d));break;
    case 36:{
        auto n=government(a);if(!n)break;
        if(b>=0){put(siteCheck(*n,b,c));break;}
        auto& home=capital(a);
        auto parent=roadTree(home.y*s.side+home.x);
        // One high-value site per octant, with stable tie-breaking.
        int best[8]={},cell[8]={};
        for(int k=0;k<int(parent.size());k++){
            if(parent[k]<0)continue;
            int x=k%s.side,y=k/s.side;
            if(siteCheck(*n,x,y)!=1)continue;
            int dx=x-home.x,dy=y-home.y;
            int sector=(dx<0)*4+(dy<0)*2+(abs(dx)<abs(dy));
            int score=400-abs(100-dx*dx-dy*dy);
            if(score>best[sector]){best[sector]=score;cell[sector]=k;}
        }
        for(int i=0;i<8;i++)if(best[i])put(cell[i]%s.side,cell[i]/s.side);
        break;
    }
    case 29:
        for(auto& n:nations){put(n.manual);for(auto p:n.invested)put(p);}
        break;
    case 16:blend=unit(a*.001f);break;
    case 15:
        for(auto& p:bodies)if(p.id==a&&b>=0&&b<Traits){p.dna.g[b]=unit(c*.01f);log(6,a,b);break;}
        break;
    }
    Bytes result(f.size()*4);
    if(!f.empty())memcpy(result.data(),f.data(),result.size());
    return result;
}
} // namespace pelagia
