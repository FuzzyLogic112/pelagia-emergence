// Ocean method definitions included once from ocean.cpp, within namespace pelagia.
void Ocean::strategicStart(){
    // Keep the ecology active while leaving several generations for the
    // strategy game before new large predator lineages dominate the map.
    s.mutation=.3f;
    const int mid=s.side/2;
    const int centers[3][2]={{mid-12,mid-9},{mid+11,mid-9},{mid,mid+11}};
    const float phase=(s.seed%173)*.033f;
    // Join the high ground around the towns, preserving the original seeded
    // ridges outside the gulf and creating inlets along its coastline.
    for(int y=mid-32;y<mid+32;y++)for(int x=mid-32;x<mid+32;x++){
        float u=x-mid+.5f,v=y-mid+.5f;
        auto& cell=sea[y*s.side+x];
        float coast=sqrt(sq(u)+sq(v))-22+3.5f*sin(v*.28f+phase)+2*cos(u*.43f-v*.18f);
        for(auto& p:centers)coast=min(coast,sqrt(sq(x-p[0])+sq(y-p[1]))-8.5f);
        float blend=unit((max(abs(u),abs(v))-26)*.18f);
        cell.depth=unit(coast*.15f)*(1-blend)+blend*cell.depth;
        if(cell.depth>0)cell.depth=max(.02f,cell.depth);
        cell.temp=cell.depth?s.temperature+7-14*cell.depth:s.temperature+3;
        if(!cell.depth)cell.alga=.77f+.16f*cos(u*.39f+sin(v*.31f)+phase);
    }
    for(auto& p:centers){
        Village v{};
        v.id=++lastVillage;v.x=p[0];v.y=p[1];v.stage=5;
        v.knowledge=94;v.cooperation=85;v.tools=6;v.harvests=5;
        v.food=v.id==1?74.f:v.id==2?39.f:51.f;
        v.wood=v.id==1?24.f:v.id==2?62.f:38.f;
        v.sites[v.used++]={Fire,v.x,v.y,1};
        villages.push_back(v);log(8,5,v.id);
    }
    mapDistricts();
    for(auto& v:villages){
        for(int site:{Workshop,Hut,Hall,Field,Council,Granary,Hut,Field,Hut,Field,Hut,Field})
            build(v,site);
        for(int i=0;i<v.used;i++)if(v.sites[i].kind==Field)
            v.sites[i].growth=.07f*i;
        for(int i=0;i<16+v.id;i++){
            spawn(Human,v.x-2.f+random()*5,v.y-2.f+random()*5);
            bodies.back().age=24+(i*19)%204;
        }
    }
    refreshVillages();
    for(auto& n:nations){
        n.focus=n.project=n.id-1;
        n.coins=n.lastCoins=n.id==1?48.f:n.id==2?40.f:36.f;
        n.army=n.id==1?15.f:n.id==2?13.f:19.f;
        n.influence=n.id==1?57.f:n.id==2?51.f:55.f;
    }
    pact(1,2)->relation=32;
    pact(1,3)->relation=-16;
    pact(2,3)->relation=8;
    mapTerritory();
}
Nation* Ocean::government(int id){
    for(auto& n:nations)if(n.id==id)return &n;
    return nullptr;
}
Village& Ocean::capital(int id){
    // syncNations and validNations enforce the foreign key before any lookup.
    return *find_if(villages.begin(),villages.end(),[&](auto& v){return v.id==id;});
}
Treaty* Ocean::pact(int a,int b){
    for(auto& t:treaties)if(t.other(a)==b)return &t;
    return nullptr;
}
bool Ocean::fighting(int id)const{
    for(auto& t:treaties)if(t.status==War&&t.other(id))return true;
    return false;
}
static bool sovereign(const Village& v){return v.stage==5&&v.count(Council);}
void Ocean::syncNations(){
    bool changed=false;
    auto lost=remove_if(nations.begin(),nations.end(),[&](auto& n){
        for(auto& v:villages)if(v.id==n.id&&sovereign(v))return false;
        log(11,n.id);changed=true;return true;
    });
    nations.erase(lost,nations.end());
    for(auto& v:villages)if(sovereign(v)&&!government(v.id)){
        Nation n{};
        n.id=v.id;n.founded=s.tick;
        n.coins=n.lastCoins=4.f+.32f*min(v.adults,30)+.08f*v.wood;
        n.lastFood=v.food;
        n.army=min(20.f,.60f*v.adults+.32f*v.tools);
        n.order=40.f+.40f*v.cooperation;
        n.influence=18.f+min(24,v.people)+.08f*v.knowledge;
        n.project=(n.id-1)%3;
        nations.push_back(n);log(10,n.id);changed=true;
    }
    if(!changed)return;
    sort(nations.begin(),nations.end(),[](auto& a,auto& b){return a.id<b.id;});
    // Recreate foreign keys in canonical order, even when a council is rebuilt.
    vector<Treaty> nextPairs;
    for(size_t i=0;i<nations.size();i++)for(size_t j=i+1;j<nations.size();j++){
        int a=nations[i].id,b=nations[j].id;
        if(auto t=pact(a,b))nextPairs.push_back(*t);
        else{
            int mood=int((s.seed+uint32_t(a)*107u+uint32_t(b)*31u)%57)-20;
            nextPairs.push_back({a,b,Neutral,s.tick,0,float(mood),0,0});
        }
    }
    treaties.swap(nextPairs);
    for(auto& n:nations){
        if(!government(n.empire.lord)){n.empire.lord=n.empire.resistance=0;n.empire.tribute=0;}
        if(!enemy(n.id)){n.empire.march={};n.court.stance=0;}
    }
    roads();mapTerritory();
}
bool Ocean::validNations()const{
    size_t row=0;
    for(auto& v:villages)if(sovereign(v)){
        if(row>=nations.size())return false;
        auto& n=nations[row++];
        if(!validCourt(n)||!validEmpire(n)||n.id!=v.id||n.founded<v.changed||n.founded>s.tick||n.focus<0||n.focus>Defense||
           n.manual<0||n.manual>1||n.technologies<0||n.technologies>=1<<TechCount||
           n.project< -1||n.project>=TechCount||n.wins<0||n.losses<0||n.wins>s.tick||n.losses>s.tick||
           !(n.coins>=0&&isfinite(n.coins)&&n.army>=0&&n.army<=100&&n.order>=0&&n.order<=100&&
             n.influence>=0&&n.influence<=100&&n.fatigue>=0&&n.fatigue<=100&&n.volume>=0&&isfinite(n.volume)&&
             n.lastCoins>=0&&isfinite(n.lastCoins)&&n.lastFood>=0&&n.lastFood<=100&&
             isfinite(n.income)&&abs(n.balance)<=100))return false;
        if(n.projectSite<0||n.projectSite>5||n.daysLeft<0||(!n.daysLeft)!=(!n.projectSite))return false;
        for(int k=0;k<5;k++){
            if(n.levels[k]<0||n.levels[k]>(k==4?1:2))return false;
            if(n.projectSite==k+1&&(n.levels[k]==(k==4?1:2)||n.daysLeft>quote(n,k).days))return false;
            if(k<4&&(n.levels[4]||n.projectSite==5)&&!n.levels[k])return false;
        }
        if(n.project<0?n.technologies!=63:(!n.eligible(n.project)||n.knows(n.project)))return false;
        for(int k=0;k<TechCount;k++){
            float p=n.invested[k];
            if(!(p>=0&&p<=researchCost(k))||(p>0&&!n.eligible(k))||n.knows(k)!=(p==researchCost(k)))return false;
        }
    }
    if(row!=nations.size())return false;
    row=0;
    array<bool,maxVillages> engaged{};
    for(size_t i=0;i<nations.size();i++)for(size_t j=i+1;j<nations.size();j++){
        if(row>=treaties.size())return false;
        auto& t=treaties[row++];
        if(t.first!=nations[i].id||t.second!=nations[j].id||t.status<0||t.status>Truce||
           t.since<max(nations[i].founded,nations[j].founded)||t.since>s.tick||
           !(abs(t.relation)<=100&&abs(t.score)<=100&&t.volume>=0&&isfinite(t.volume)))return false;
        if(t.paved<0||t.paved>1||(t.closed&&(!t.other(t.closed)||(t.status!=Trade&&t.status!=Alliance)))||
           !(abs(t.foodFlow)<=100&&abs(t.woodFlow)<=120))return false;
        if(t.status==War){
            if(engaged[i]||engaged[j]||!t.other(t.aggressor)||s.tick-t.since>=campaignLimit)return false;
            engaged[i]=engaged[j]=true;
        }else if(t.aggressor||t.score!=0||(t.status==Truce&&s.tick-t.since>=truceTicks))return false;
    }
    return row==treaties.size();
}

// Propagate reach from each capital in 1/100 tiles, strongest first. Diagonal
// travel costs sqrt(2) and cannot bridge two diagonally touching islands.
// Costs only depend on terrain, so a weaker claim never needs to propagate
// through a stronger claim. Ties go to the lower (stable) nation ID.
void Ocean::mapTerritory(){
    if(nations.empty()){territory.clear();return;}
    territory.assign(sea.size(),0);land.fill(0);
    struct Claim {
        int power,row,cell;
        bool operator<(const Claim& b)const{
            if(power!=b.power)return power<b.power;
            return row>b.row;
        }
    };
    priority_queue<Claim> frontier;
    for(int i=0;i<int(nations.size());i++){
        auto& v=capital(nations[i].id);
        frontier.push({int(nations[i].radius()*100),i,v.y*s.side+v.x});
        for(int j=0;j<4;j++){
            auto& p=nations[i].empire.towns[j];
            if(p.level&&!lanes[i][j].empty())frontier.push({450+125*p.level+100*(p.kind==2),i,p.y*s.side+p.x});
        }
    }
    while(!frontier.empty()){
        auto [power,row,k]=frontier.top();frontier.pop();
        if(territory[k])continue;
        territory[k]=uint8_t(row+1);land[row]++;
        if(power<100)continue;
        int x=k%s.side,y=k/s.side;
        for(int dy=-1;dy<=1;dy++)for(int dx=-1;dx<=1;dx++){
            if(x+dx<0||x+dx>=s.side||y+dy<0||y+dy>=s.side)continue;
            int next=k+dy*s.side+dx;
            if(territory[next]||sea[next].depth)continue;
            if(dx&&dy&&(power<141||(sea[k+dx].depth&&sea[k+dy*s.side].depth)))continue;
            frontier.push({power-(dx&&dy?141:100),row,next});
        }
    }
}
int Ocean::command(int id,int action,int target,bool player){
    auto n=government(id);
    if(!n)return -1;
    if(action<0||action>8)return -2;
    if(action==8){n->manual=0;return 1;}
    if(action==0){
        if(target<0||target>Defense)return -2;
        if(n->focus!=target)log(20,id,target);
        n->focus=target;
    }else if(action==1){
        if(target<0||target>=TechCount)return -2;
        if(!n->eligible(target))return -8;
        if(n->knows(target))return -9;
        n->project=target;
    }else{
        auto partner=government(target);
        if(!partner||partner==n)return -3;
        auto& t=*pact(id,target);
        auto& v=capital(id);auto& dest=capital(target);
        if(t.status==Truce&&action!=6)return -11;
        switch(action){
        case 2:
            if(t.status!=Neutral)return -4;
            if(t.relation<0)return -7;
            if(n->coins<5)return -5;
            n->coins-=5;t.change(Trade,s.tick);
            break;
        case 3:
            if(t.status!=Trade)return -4;
            if(t.relation<40)return -7;
            if(n->coins<8)return -5;
            n->coins-=8;t.change(Alliance,s.tick);
            break;
        case 4:
            if(t.status!=Neutral)return -4;
            if(fighting(id)||fighting(target))return -12;
            if(paths[&t-treaties.data()].empty())return -13;
            if(n->army<8)return -10;
            if(n->coins<8)return -5;
            if(v.food<5)return -6;
            n->coins-=8;v.food-=5;
            t.change(War,s.tick);t.aggressor=id;t.relation=min(-40.f,t.relation-45.f);
            t.relation=max(-100.f,t.relation);
            break;
        case 5:
            if(t.status!=War)return -4;
            settle(t,0,id);mapTerritory();break;
        case 6:
            if(t.status==War)return -4;
            if(n->coins<4)return -5;
            if(v.food<4)return -6;
            n->coins-=4;v.food-=4;
            partner->coins+=4;dest.food=min(dest.count(Granary)?100.f:25.f,dest.food+4);
            t.relation=min(100.f,t.relation+12);break;
        case 7:
            if(t.status!=Trade&&t.status!=Alliance)return -4;
            t.relation=max(-100.f,t.relation-(t.status==Alliance?42.f:24.f));
            t.change(Neutral,s.tick);
            break;
        }
        if(action!=5)log(action<5?11+action:12+action,id,target);
    }
    if(player)n->manual=1;
    return 1;
}
void Ocean::research(Nation& n,float points){
    if(n.project<0)return;
    int k=n.project;
    n.invested[k]=min(float(researchCost(k)),n.invested[k]+points);
    if(n.invested[k]<researchCost(k))return;
    n.technologies|=1<<k;
    log(12,n.id,k);
    n.project=-1;
    // Finish the focus branch first, then rotate to the next eligible branch.
    constexpr int priorities[3][6]={{0,3,1,4,2,5},{1,4,0,3,2,5},{2,5,0,3,1,4}};
    for(int p:priorities[n.focus])if(!n.knows(p)&&n.eligible(p)){
        n.project=p;break;
    }
}
void Ocean::commerce(Treaty& t){
    auto& a=*government(t.first);auto& b=*government(t.second);
    auto& v=capital(t.first);auto& w=capital(t.second);
    // Each leg pays the exporter from the importer's treasury. The remaining
    // local services are taxable even when both granaries are already full.
    float capacity=this->capacity(t);
    t.foodFlow=t.woodFlow=0;
    if(capacity<=0)return;
    float food=v.food,wood=v.wood;
    auto exchange=[&](float& x,float& y,float price){
        float& seller=x>y?a.coins:b.coins;
        float& buyer=x>y?b.coins:a.coins;
        float quantity=min({capacity,abs(x-y)*.2f,buyer/price});
        float delta=x>y?quantity:-quantity;
        x-=delta;y+=delta;
        float payment=min(buyer,price*quantity);
        seller+=payment;buyer-=payment;
        return payment;
    };
    float volume=exchange(v.food,w.food,.6f)+exchange(v.wood,w.wood,.8f)+capacity*.45f;
    t.foodFlow=food-v.food;t.woodFlow=wood-v.wood;
    t.volume+=volume;
    for(auto n:{&a,&b}){
        n->volume+=volume;
        n->coins+=volume*(n->knows(Markets)?.38f:.21f);
    }
    t.relation=min(100.f,t.relation+.65f+.5f*volume);
}
void Ocean::settle(Treaty& t,int winner,int initiator){
    if(winner){
        auto& a=*government(winner);auto& b=*government(t.other(winner));
        auto& v=capital(a.id);auto& w=capital(b.id);
        victory(a,b);
        a.wins++;b.losses++;
        float indemnity=min(18.f,b.coins*.35f);
        a.coins+=indemnity;b.coins-=indemnity;
        float levy=min({12.f,w.food*.3f,100.f-v.food});
        w.food-=levy;v.food+=levy;
        a.influence=min(100.f,a.influence+17);b.influence=max(0.f,b.influence-19);
        a.order=min(100.f,a.order+5);b.order=max(0.f,b.order-12);
        log(17,a.id,b.id);
    }else log(16,initiator,t.other(initiator));
    for(int id:{t.first,t.second}){
        auto& n=*government(id);
        n.empire.march={};n.court.stance=0;
        if(winner&&n.court.house)n.court.mandate=clamp(n.court.mandate+(id==winner?8:-10),0,100);
    }
    t.relation=winner?-45.f:-18.f;
    t.change(Truce,s.tick);
}
void Ocean::campaign(Treaty& t){
    if(paths[&t-treaties.data()].empty()){settle(t,0,t.aggressor);return;}
    auto& a=*government(t.first);auto& b=*government(t.second);
    auto strength=[&](Nation& n){
        float support=0;
        for(auto& p:treaties)if(p.status==Alliance&&p.other(n.id)){
            int ally=p.other(n.id);
            auto other=pact(ally,t.other(n.id));
            if(other->status!=Alliance&&!fighting(ally))
                support+=.27f*government(ally)->army;
        }
        auto& e=n.empire;
        float bonus=0;
        int length=distanceToWar(n.id);
        auto& food=capital(n.id).food;
        int deployed=0;
        for(int k=0;k<3;k++)if(e.march[k]){
            auto& m=e.march[k];
            if(n.army<2*++deployed||food<upkeepFood[k]){
                m=0;log(34,n.id,k);continue;
            }
            food-=upkeepFood[k];
            m=min(length+1,m+stride[k]);
            // Foot troops hold ground, cavalry charge en route, archers excel at siege.
            bonus+=k==0?4.f:k==1?(m>length?2.f:5.f):(m>length?8.f:1.f);
        }
        if(e.law==2)bonus+=.18f*n.army;
        if(n.id!=t.aggressor)for(int j=0;j<4;j++){
            auto& p=e.towns[j];
            if(p.kind==2&&p.level&&!lanes[&n-nations.data()][j].empty())bonus+=p.level*2.f;
        }
        if(n.id!=t.aggressor)bonus+=.5f*cityYield(n.court).defense;
        if(n.court.trait==3)bonus+=3;
        if(n.court.stance==1)bonus+=2;
        if(n.court.stance==2)bonus+=any_of(e.march.begin(),e.march.end(),[&](int m){return m>length;})?9:1;
        float force=n.army+min(support,12.f)+bonus;
        if(n.court.dispute)force*=.68f;
        force*=.55f+.005f*n.order-.003f*n.fatigue;
        if(n.id!=t.aggressor)force*=(n.knows(Fortification)?1.45f:1.07f)+.12f*n.levels[3];
        return force;
    };
    float x=strength(a),y=strength(b);
    float lead=clamp((x-y)/(4+x+y),-1.f,1.f);
    t.score=clamp(t.score+lead*37.f,-100.f,100.f);
    auto losses=[&](Nation& n,float pressure,float edge){
        auto& v=capital(n.id);
        float cost=1.5f+.045f*n.army,rations=1.f+.04f*n.army;
        bool unpaid=n.coins<cost||v.food<rations;
        n.coins=max(0.f,n.coins-cost);v.food=max(0.f,v.food-rations);
        n.army=max(0.f,n.army-.32f-(n.court.stance==1?.034f:.050f)*pressure-(unpaid?1.6f:0.f));
        n.fatigue=min(100.f,n.fatigue+3.f+(unpaid?5.f:0.f));
        n.order=max(0.f,n.order-.55f-(unpaid?2.3f:0.f));
        n.influence=clamp(n.influence+2.8f*edge,0.f,100.f);
    };
    losses(a,y,lead);losses(b,x,-lead);
    if(abs(t.score)>=95||s.tick-t.since>=campaignLimit||a.army<1||b.army<1||
       a.order<10||b.order<10||a.fatigue>=100||b.fatigue>=100){
        bool brokenA=a.army<1||a.order<10||a.fatigue>=100;
        bool brokenB=b.army<1||b.order<10||b.fatigue>=100;
        int winner=brokenA!=brokenB?(brokenA?b.id:a.id):abs(t.score)<12?0:t.score>0?a.id:b.id;
        settle(t,winner,t.aggressor);
    }
}
void Ocean::diplomacy(Nation& n){
    if(n.manual||s.tick-n.founded<5*day)return;
    if((s.tick/day+n.id)%5)return;
    auto& v=capital(n.id);
    int preference=(n.id-1)%3;
    int policy=(v.food<6||n.coins<4)?Prosperity:fighting(n.id)?Defense:
        preference==Science&&n.project<0?Prosperity:preference;
    if(n.focus!=policy)command(n.id,0,policy,false);
    for(auto& t:treaties)if(int id=t.other(n.id)){
        auto& b=*government(id);
        if(t.status==War){
            // Governments with no public mandate for another battle will seek
            // terms, even before military defeat is inevitable.
            if(n.order<25||(n.fatigue>66&&abs(t.score)<28))
                if(command(n.id,5,id,false)>0)return;
            continue;
        }
        if(t.status==Neutral&&t.relation<=-12&&policy==Defense&&
           n.army>=b.army*.89f&&n.fatigue<16&&n.coins>14&&v.food>10){
            if(command(n.id,4,id,false)>0)return;
        }
        if(t.status==Alliance&&capital(id).food<7&&v.food>16&&n.coins>10){
            if(command(n.id,6,id,false)>0)return;
        }
        // A defeated cabinet can invest in reconciliation instead of
        // returning to war on the first day of every expired armistice.
        if(t.status==Truce&&n.losses>n.wins&&t.relation<0&&n.coins>18&&v.food>28){
            if(command(n.id,6,id,false)>0)return;
        }
        if(b.manual||s.tick-t.since<5*day)continue;
        if(t.status==Trade&&t.relation>=40&&n.coins>14){
            if(command(n.id,3,id,false)>0)return;
        }
        if(t.status==Neutral&&t.relation>=0&&n.coins>10){
            if(command(n.id,2,id,false)>0)return;
        }
        if(t.status==Neutral&&t.relation<0&&t.relation>=-12&&policy!=Defense&&n.coins>15&&v.food>15){
            if(command(n.id,6,id,false)>0)return;
        }
    }
}
void Ocean::govern(){
    for(auto& n:nations){cityDay(n,capital(n.id));provinceDay(n);royalDay(n);}
    for(auto& t:treaties){
        if(t.status==Trade||t.status==Alliance)commerce(t);
        else if(t.status==Truce)t.relation=min(100.f,t.relation+1.f);
        else if(t.status==Neutral){
            // Pressures at a shared frontier only affect unprotected borders.
            auto& a=capital(t.first);auto& b=capital(t.second);
            float distance=sqrt(sq(a.x-b.x)+sq(a.y-b.y));
            auto& left=*government(t.first);auto& right=*government(t.second);
            float pressure=unit((left.radius()+right.radius()-distance)*.12f);
            float drift=(left.focus==Defense||right.focus==Defense)?-.41f*pressure:.28f;
            t.relation=clamp(t.relation+drift,-100.f,100.f);
        }
    }
    for(size_t i=0;i<nations.size();i++){
        auto& n=nations[i];auto& v=capital(n.id);
        bool conflict=fighting(n.id),poor=v.food<min(10.f,.32f*v.people);
        // Local taxes depend on actual residents and administered farmland.
        float workers=float(min(34,v.adults));
        float tax=(.15f*workers+.0022f*min(650,land[i]))*(.5f+n.order*.005f);
        tax*=1.f+.1f*n.levels[2]+.15f*n.levels[4]+.24f*n.knows(Coinage)+.25f*(n.focus==Prosperity);
        if(n.empire.active)tax*=.8f+.003f*n.empire.favor[1];
        if(poor)tax*=.5f;
        float upkeep=.052f*n.army;
        bool shortfall=n.coins+tax<upkeep;
        n.coins=max(0.f,n.coins+tax-upkeep);
        if(!conflict)n.fatigue=max(0.f,n.fatigue-1.7f);
        float morale=45.f+.35f*v.cooperation+min(16.f,v.food*.4f)-n.fatigue*.5f;
        if(poor)morale-=42;
        if(shortfall)morale-=15;
        n.order=clamp(n.order+.08f*(morale-n.order),0.f,100.f);
        // An army needs adults, tools, timber and a solvent treasury.
        float ceiling=workers*(n.focus==Defense?1.33f:.76f)+.45f*v.tools;
        if(n.army>ceiling||shortfall||poor)n.army=max(0.f,n.army-.38f);
        else{
            float rate=(n.focus==Defense?1.55f:.60f)*(n.knows(Drill)?1.45f:1.f);
            if(conflict)rate*=.4f;
            float train=min({rate,ceiling-n.army,v.wood*2,n.coins,v.food});
            n.army+=train;n.coins-=train;v.wood-=train*.5f;v.food-=train*.25f;
        }
        if(n.project>=0&&v.adults){
            float spending=n.focus==Science?1.15f:.45f;
            float paid=min(spending,n.coins);
            n.coins-=paid;
            float points=(.9f+sqrt(workers)*.25f)*(1.f+.87f*paid);
            if(poor||conflict)points*=.65f;
            research(n,points);
        }
        float reach=8.f+.32f*n.order+.44f*workers+.20f*n.army+min(12.f,.2f*n.coins);
        if(n.focus==Prosperity)reach+=5;
        n.influence=clamp(n.influence+.045f*(reach-n.influence),0.f,100.f);
    }
    for(auto& n:nations)diplomacy(n);
    if(any_of(nations.begin(),nations.end(),[](auto& n){return n.empire.active;}))
        for(auto& n:nations)imperialAI(n);
    for(auto& n:nations){
        auto& v=capital(n.id);
        n.income=n.coins-n.lastCoins;n.lastCoins=n.coins;
        n.balance=v.food-n.lastFood;n.lastFood=v.food;
    }
    mapTerritory();
}
