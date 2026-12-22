// Included once, in namespace pelagia. Projects are paid at commitment.
struct Estimate {int gold,wood,days;};
static Estimate quote(const Nation& n,int k){
    if(n.levels[k]>=(k==4?1:2))return {};
    const Estimate base[5]={{8,6,3},{10,8,4},{12,6,4},{14,12,5},{35,24,7}};
    auto q=base[k];
    if(n.levels[k]){q.gold+=8;q.wood+=5;q.days+=2;}
    return q;
}
int Ocean::beds(const Village& v){
    auto n=v.stage==5?government(v.id):nullptr;
    return v.beds()+(n?8*n->levels[0]+cityYield(n->court).beds:0);
}
// One shortest-path tree per origin. Integer edge costs keep ties reproducible.
vector<int> Ocean::roadTree(int start){
    vector<int> parent(sea.size(),-1),dist(sea.size(),100000000);
    parent[start]=start;dist[start]=0;
    using Entry=pair<int,int>;
    priority_queue<Entry,vector<Entry>,greater<Entry>> frontier;
    frontier.push({0,start});
    while(!frontier.empty()){
        auto [cost,p]=frontier.top();frontier.pop();
        if(cost!=dist[p])continue;
        for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++){
            if((!x&&!y)||p%s.side+x<0||p%s.side+x>=s.side)continue;
            int k=p+x+y*s.side;
            if(k<0||k>=int(sea.size())||sea[k].depth)continue;
            if(x&&y&&(sea[p+x].depth||sea[p+y*s.side].depth))continue;
            int d=cost+(x&&y?141:100);
            if(d>=dist[k])continue;
            dist[k]=d;parent[k]=p;frontier.push({d,k});
        }
    }
    return parent;
}
void Ocean::roads(bool report){
    provinceRoutes();
    auto old=std::move(paths);
    paths.clear();paths.resize(treaties.size());
    if(treaties.empty())return;
    vector<int> parent;
    int source=-1;
    for(size_t i=0;i<treaties.size();i++){
        auto& t=treaties[i];
        if(t.first!=source){
            source=t.first;
            auto& v=capital(source);
            int start=v.x+s.side*v.y;
            parent=roadTree(start);
        }
        auto& dest=capital(t.second);
        auto& path=paths[i];
        int p=dest.x+s.side*dest.y;
        if(parent[p]>=0){
            while(true){
                path.push_back(p);
                if(parent[p]==p)break;
                p=parent[p];
            }
            reverse(path.begin(),path.end());
        }
        if(report&&old.size()==paths.size()&&(t.status==Trade||t.status==Alliance)&&path!=old[i]){
            log(path.empty()?25:old[i].empty()?26:27,t.first,t.second);
            if(path.empty())t.foodFlow=t.woodFlow=0;
        }
    }
}
static int routeLength(const vector<int>& path,int side){
    if(path.empty())return -1;
    int length=0;
    for(size_t j=1;j<path.size();j++){
        int step=abs(path[j]-path[j-1]);
        length+=(step==1||step==side)?100:141;
    }
    return (length+99)/100;
}
float Ocean::capacity(const Treaty& t){
    auto& path=paths[&t-treaties.data()];
    if(t.closed||path.empty()||(t.status!=Trade&&t.status!=Alliance))return 0;
    auto& a=*government(t.first);auto& b=*government(t.second);
    float base=(t.status==Alliance?2.5f:1.5f)+a.knows(Markets)+b.knows(Markets)
              +.5f*(a.levels[2]+b.levels[2]);
    if(fighting(a.id)||fighting(b.id))base*=.55f;
    return base*(t.paved?1.8f:1.f)*min(1.f,24.f/routeLength(path,s.side));
}
static Estimate paving(int length){return {4+(length+3)/4,3+(length+4)/5,0};}
int Ocean::commission(int id,int kind,int partner){
    auto n=government(id);
    if(!n||kind<0||kind>7)return -1;
    auto& v=capital(id);
    if(kind<5){
        if(n->projectSite)return -2;
        auto q=quote(*n,kind);
        if(!q.days)return -3;
        if(kind==4){
            for(int k=0;k<4;k++)if(!n->levels[k])return -4;
            if(!n->wins&&none_of(treaties.begin(),treaties.end(),[&](auto& t){
                return t.status==Alliance&&t.other(id);}))return -5;
        }
        if(n->coins<q.gold||v.wood<q.wood)return -6;
        n->coins-=q.gold;v.wood-=q.wood;
        n->projectSite=kind+1;n->daysLeft=q.days;
        log(21,id,kind);
        return 1;
    }
    auto t=pact(id,partner);
    if(!t||id==partner||partner<=0||(t->status!=Trade&&t->status!=Alliance))return -7;
    if(kind==5){
        auto& path=paths[t-treaties.data()];
        if(path.empty()||t->closed)return -8;
        if(t->paved)return -3;
        auto q=paving(routeLength(path,s.side));
        if(n->coins<q.gold||v.wood<q.wood)return -6;
        n->coins-=q.gold;v.wood-=q.wood;t->paved=1;
        log(23,id,partner);
    }else if(kind==6){
        if(t->closed)return -8;
        t->closed=id;t->foodFlow=t->woodFlow=0;
        log(24,id,partner);
    }else{
        if(t->closed!=id)return -9;
        t->closed=0;log(28,id,partner);
    }
    return 1;
}
void Ocean::cityDay(Nation& n,Village& v){
    if(n.projectSite){
        if(v.jobs().builders&&--n.daysLeft==0){
            int k=n.projectSite-1;
            n.levels[k]++;n.projectSite=0;log(22,n.id,k);
        }
    }else if(!n.manual&&n.coins>60&&v.wood>32&&s.tick-n.founded>=30*day&&
             (s.tick/day+n.id)%9==0){
        // Autonomous cities build all districts before adding a second tier.
        for(int level=0;level<2;level++){
            for(int k=0;k<5;k++)if(n.levels[k]==level&&commission(n.id,k,0)>0)return;
        }
    }
}
