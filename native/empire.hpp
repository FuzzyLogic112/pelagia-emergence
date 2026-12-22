// Included in ocean.cpp after the shared land navigation helpers.
static constexpr int stride[3]={4,6,3};
static constexpr float upkeepFood[3]={.5f,1.f,.5f};
int Ocean::enemy(int id)const{
    for(auto& t:treaties)if(t.status==War&&t.other(id))return t.other(id);
    return 0;
}
int Ocean::distanceToWar(int id){
    int foe=enemy(id);
    if(!foe)return 0;
    return routeLength(paths[pact(id,foe)-treaties.data()],s.side);
}
bool Ocean::validEmpire(const Nation& n)const{
    auto& e=n.empire;
    if(e.active<0||e.active>1||e.law<0||e.law>3||e.resistance<0||e.resistance>100||
       !(e.tribute>=0&&e.tribute<=3)||e.lord==n.id)return false;
    if(e.lord&&none_of(nations.begin(),nations.end(),[&](auto& l){return l.id==e.lord&&!l.empire.lord;}))return false;
    auto order=e.plots;sort(order.begin(),order.end());
    if(order!=array<int,4>{0,1,2,3})return false;
    for(int f:e.favor)if(f<0||f>100)return false;
    for(int m:e.march)if(m<0||m>2*maxSide*maxSide+1||(m&&!enemy(n.id)))return false;
    for(auto& p:e.towns){
        if(p.level<0||p.level>3||p.kind<0||p.kind>2||p.loyalty<0||p.loyalty>100||
           p.paved<0||p.paved>1||p.age<0||p.age>s.tick/day||
           p.x<0||p.y<0||p.x>=s.side||p.y>=s.side)return false;
        if(!p.level)continue;
        for(auto& other:nations)for(auto& q:other.empire.towns)
            if(&q!=&p&&q.level&&p.x==q.x&&p.y==q.y)return false;
    }
    return true;
}
void Ocean::provinceRoutes(){
    lanes.clear();lanes.resize(nations.size());
    for(size_t i=0;i<nations.size();i++){
        vector<int> parent;
        auto& v=capital(nations[i].id);
        for(int j=0;j<4;j++){
            auto& p=nations[i].empire.towns[j];
            if(!p.level)continue;
            if(parent.empty())parent=roadTree(v.y*s.side+v.x);
            auto& lane=lanes[i][j];
            int target=p.y*s.side+p.x;
            if(parent[target]<0)continue;
            while(true){
                lane.push_back(target);
                if(target==parent[target])break;
                target=parent[target];
            }
            reverse(lane.begin(),lane.end());
        }
    }
}
int Ocean::siteCheck(const Nation& n,int x,int y)const{
    if(x<0||y<0||x>=s.side||y>=s.side||sea[y*s.side+x].depth)return -2;
    if(territory.empty()||territory[y*s.side+x]!=1+(&n-nations.data()))return -3;
    for(auto& v:villages)if(sq(v.x-x)+sq(v.y-y)<64)return -4;
    for(auto& other:nations)for(auto& p:other.empire.towns)
        if(p.level&&sq(p.x-x)+sq(p.y-y)<36)return -4;
    return 1;
}
int Ocean::imperial(int id,int op,int a,int b){
    auto n=government(id);if(!n||op<0||op>10)return -1;
    auto& e=n->empire;auto& v=capital(id);
    auto pay=[&](int gold,int wood,int food){
        if(n->coins<gold||v.wood<wood||v.food<food)return false;
        n->coins-=gold;v.wood-=wood;v.food-=food;return true;
    };
    if(op<=2){
        auto free=find_if(e.towns.begin(),e.towns.end(),[](auto& p){return !p.level;});
        if(free==e.towns.end())return -5;
        int test=siteCheck(*n,a,b);if(test!=1)return test;
        auto tree=roadTree(v.y*s.side+v.x);
        if(tree[b*s.side+a]<0)return -7;
        if(!pay(14,8,6))return -6;
        *free={a,b,op,1,68,0,0};
        log(29,id,op);provinceRoutes();mapTerritory();
    }else if(op<=5){
        if(a<0||a>=4||!e.towns[a].level)return -1;
        auto& p=e.towns[a];
        if(lanes[n-nations.data()][a].empty())return -7;
        if(op==3){
            if(p.level>=3)return -8;
            if(!pay(12*p.level,6*p.level,0))return -6;
            p.level++;log(30,id,p.kind);mapTerritory();
        }else if(op==4){
            if(p.loyalty==100)return -8;
            if(!pay(4,0,6))return -6;
            p.loyalty=min(100,p.loyalty+30);
        }else{
            if(p.paved)return -8;
            if(!pay(8,5,0))return -6;
            p.paved=1;log(31,id,p.kind);
        }
    }else if(op==6){
        if(a<0||a>3||e.law==a)return -1;
        if(!pay(3,0,0))return -6;
        e.law=a;log(32,id,a);
    }else if(op<=8){
        if(a<0||a>=3)return -1;
        if(op==7){
            if(!enemy(id)||e.march[a])return -9;
            if(distanceToWar(id)<1)return -7;
            if(n->army<4*(1+count_if(e.march.begin(),e.march.end(),[](int k){return k>0;})))return -10;
            if(!pay(3,0,2))return -6;
            e.march[a]=1;log(33,id,a);
        }else{
            if(!e.march[a])return -1;
            e.march[a]=0;log(34,id,a);
        }
    }else if(op==9){
        if(a<0||a>=4||b<0||b>=4||a==b)return -1;
        if(n->projectSite)return -11;
        swap(e.plots[a],e.plots[b]);return 1;
    }else{
        if(!e.lord||e.resistance<50)return -12;
        if(!pay(15,0,0))return -6;
        log(37,id,e.lord);e.lord=e.resistance=0;e.tribute=0;
    }
    if(!e.active)e.active=1;
    n->manual=1;
    return 1;
}
// AI uses the same transactions as the player. Only imperial orders activate
// this layer in existing worlds so classic three-city saves retain their pacing.
void Ocean::imperialAI(Nation& n){
    if(n.manual)return;
    auto& v=capital(n.id);
    auto& e=n.empire;
    auto act=[&](int op,int a,int b=0){
        int result=imperial(n.id,op,a,b);n.manual=0;
        return result==1;
    };
    if(fighting(n.id)){
        if(n.coins>15&&v.food>12&&n.army>=6){
            for(int j:{0,1,2})if(!e.march[j]&&act(7,j))return;
        }
        return;
    }
    if((s.tick/day+n.id)%8)return;
    for(int i=0;i<4;i++){
        auto& p=e.towns[i];
        if(p.level&&p.loyalty<45&&v.food>17&&act(4,i))return;
    }
    if(e.lord&&e.resistance>=50&&n.coins>28&&act(10,0))return;
    if(n.coins<30||v.wood<16||v.food<16)return;
    int occupied=count_if(e.towns.begin(),e.towns.end(),[](auto& p){return p.level!=0;});
    if(occupied<4&&s.tick-n.founded>=(10+occupied*16)*day){
        int kind=v.food<30?0:(n.id+occupied)%3;
        for(int radius:{10,8,12})for(int h=0;h<8;h++){
            int k=(h+n.id+occupied)%8;
            int dx[8]={1,1,0,-1,-1,-1,0,1},dy[8]={0,1,1,1,0,-1,-1,-1};
            int r=k%2?radius*3/4:radius;
            int x=v.x+r*dx[k],y=v.y+r*dy[k];
            if(siteCheck(n,x,y)==1&&act(kind,x,y))return;
        }
    }
    for(int i=0;i<4;i++){
        auto& p=e.towns[i];
        if(p.level&&!p.paved&&act(5,i))return;
        if(p.level&&p.level<3&&n.coins>44&&act(3,i))return;
    }
}
// A siege win transfers one developed district and binds the defeated crown.
// Sovereignty is one level deep, so a reversal cannot create tributary cycles.
void Ocean::victory(Nation& a,Nation& b){
    auto& e=a.empire;
    int distance=distanceToWar(a.id);
    if(distance<1||none_of(e.march.begin(),e.march.end(),[&](int m){return m>distance;}))return;
    e.lord=e.resistance=0;e.tribute=0;
    for(auto& n:nations)if(n.empire.lord==b.id)n.empire.lord=a.id;
    auto& old=b.empire;
    old.lord=a.id;old.resistance=0;old.active=1;
    log(35,a.id,b.id);
    auto dest=find_if(e.towns.begin(),e.towns.end(),[](auto& p){return !p.level;});
    auto src=max_element(old.towns.begin(),old.towns.end(),[](auto& p,auto& q){return p.level<q.level;});
    if(dest!=e.towns.end()&&src->level){
        *dest=*src;*src={};dest->loyalty=42;
        provinceRoutes();log(36,a.id,b.id);
    }
}
void Ocean::provinceDay(Nation& n){
    auto& e=n.empire;
    if(!e.active)return;
    auto& v=capital(n.id);
    e.tribute=0;
    if(auto lord=government(e.lord)){
        e.tribute=min(3.f,n.coins*.1f);
        n.coins-=e.tribute;lord->coins+=e.tribute;
        e.resistance=min(100,e.resistance+(n.order<50?6:2));
        if(e.resistance>=100){
            log(37,n.id,e.lord);e.lord=e.resistance=0;
        }
    }
    // Peasantry, guilds, nobility, clergy. Favor changes have concrete costs.
    constexpr int change[4][4]={{2,1,0,0},{-2,3,1,-1},{-2,-1,3,0},{1,-1,-1,3}};
    for(int i=0;i<4;i++){
        int delta=change[e.law][i]+(e.law==0&&e.favor[i]<55?1:0);
        e.favor[i]=clamp(e.favor[i]+delta-(i==0&&v.food<6?3:0),0,100);
    }
    if(e.law==0)v.food=min(100.f,v.food+.8f);
    if(e.law==1)n.coins+=2;
    if(e.law==3)n.order=min(100.f,n.order+1);
    if(*min_element(e.favor.begin(),e.favor.end())<20)n.order=max(0.f,n.order-2);
    auto& roads=lanes[&n-nations.data()];
    for(int j=0;j<4;j++){
        auto& p=e.towns[j];if(!p.level)continue;
        p.age++;
        bool linked=!roads[j].empty();
        int mood=linked?(e.law==3?3:e.law==0?1:-2)+p.paved:-8;
        if(n.fatigue>45||e.favor[0]<20)mood-=3;
        p.loyalty=clamp(p.loyalty+mood,0,100);
        if(!p.loyalty){
            log(38,n.id,p.kind);p={};roads[j].clear();
            n.order=max(0.f,n.order-8);continue;
        }
        if(!linked)continue;
        float value=p.level*(p.paved?1.5f:1.f)*(p.loyalty<30?.5f:1.f);
        if(p.kind==0)v.food=min(100.f,v.food+value*1.6f);
        if(p.kind==1)n.coins+=value*1.4f;
        if(p.kind==2)v.wood=min(120.f,v.wood+value);
    }
}
