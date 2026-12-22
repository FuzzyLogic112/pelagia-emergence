// Realm succession and connected suburb. Included once in namespace pelagia.
static CityYield cityYield(const Court& h){
    CityYield out;
    int pending[49]={24},end=1;out.served[24]=1;
    for(int i=0;i<end;i++){
        int p=pending[i];
        for(int d:{-7,-1,1,7}){
            int q=p+d;
            if(q<0||q>=49||abs(p%7-q%7)>1||out.served[q]||!h.plan[q])continue;
            out.served[q]=1;
            if(h.plan[q]==1)pending[end++]=q;
        }
    }
    for(int j=0;j<49;j++){
        if(h.plan[j]==5)out.served[j]=1; // Passive curtain walls
        if(!out.served[j]||h.plan[j]<2||h.plan[j]>6)continue;
        out.online++;
        switch(h.plan[j]){
        case 2:out.beds+=4;break;
        case 3:out.farms++;break;
        case 4:out.shops++;break;
        case 5:out.defense++;break;
        case 6:out.defense+=4;break;
        }
    }
    out.defense=min(out.defense,24);
    return out;
}
bool Ocean::validCourt(const Nation& n)const{
    auto& h=n.court;
    if(h.house<0||h.house>8||h.serial<0||h.serial>10000000||(!h.house)!=(!h.serial)||
       h.reign<0||h.reign>=36||h.heir<0||h.heir>3||h.trait<0||h.trait>3||
       h.mandate<0||h.mandate>100||h.dispute<0||h.dispute>5||
       h.incident<0||h.incident>4||h.deadline<0||h.deadline>4||(!h.incident)!=(!h.deadline)||
       h.next<1||h.next>14||h.cycle<0||h.cycle>s.tick/day||
       h.stance<0||h.stance>2||(h.stance&&!enemy(n.id))||
       (!h.house&&(h.reign||h.heir||h.trait||h.incident||h.dispute||h.cycle)))return false;
    for(int i=0;i<49;i++)if(i==24?h.plan[i]!=7:h.plan[i]<0||h.plan[i]>6)return false;
    return true;
}
void Ocean::succession(Nation& n){
    auto& h=n.court;
    int role=h.heir;
    h.serial++;h.trait=role;h.reign=0;h.heir=0;
    if(role&&h.mandate>=35){
        h.mandate=min(100,h.mandate+8);log(41,n.id,role);
    }else{
        h.dispute=5;h.mandate=max(0,h.mandate-20);log(42,n.id);
    }
}
int Ocean::decree(int id,int op,int a,int b){
    auto n=government(id);
    if(!n||op<0||op>6)return -1;
    auto& v=capital(id);auto& h=n->court;
    auto pay=[&](int g,int wood,int food){
        if(n->coins<g||v.wood<wood||v.food<food)return false;
        n->coins-=g;v.wood-=wood;v.food-=food;return true;
    };
    if(op==5){
        if(a<0||a>=49||a==24||b<0||b>6)return -2;
        if((b&&h.plan[a])||(!b&&!h.plan[a]))return -3;
        constexpr int gold[]={0,1,4,5,6,2,7},wood[]={0,1,3,3,4,2,6};
        if(!pay(gold[b],wood[b],0))return -4;
        h.plan[a]=b;log(48,id,b);return 1;
    }
    if(op==4){
        if(!enemy(id)||a<0||a>2||a==h.stance)return -5;
        if(a==2&&none_of(n->empire.march.begin(),n->empire.march.end(),[](int m){return m>0;}))return -6;
        if(a&&!pay(a==2?6:3,a==2?5:1,0))return -4;
        h.stance=a;log(49,id,a);return 1;
    }
    if(op==0){
        if(h.house||a<1||a>8)return -1;
        h.house=a;h.serial=1;log(39,id,a);return 1;
    }
    if(!h.house)return -1;
    if(op==1){
        if(h.dispute||a<1||a>3||h.heir==a)return -1;
        if(!pay(5,0,0))return -4;
        h.heir=a;log(40,id,a);
    }else if(op==2){
        if(!h.incident||a<0||a>1||b!=h.cycle)return -7;
        switch(h.incident){
        case 1: // drought
            if(!a){if(!pay(5,0,0))return -4;v.food=min(100.f,v.food+9);}
            else v.food=max(0.f,v.food-4);
            break;
        case 2: // displaced families
            if(!a){
                if(bodies.size()+3>maxPop||species.size()>=maxClades)return -8;
                if(!pay(0,0,6))return -4;
                for(int i=0;i<3;i++)spawn(Human,v.x+.5f,v.y+.5f,Migrated);
            }else n->coins+=3;
            break;
        case 3: // treasury panic
            if(!a){if(!pay(8,0,0))return -4;n->order=min(100.f,n->order+10);}
            else n->coins+=9;
            break;
        case 4: // flooding at the gates
            if(!a){if(!pay(0,5,0))return -4;v.food=min(100.f,v.food+6);}
            else v.wood=max(0.f,v.wood-3);
            break;
        }
        h.mandate=clamp(h.mandate+(a?-8:8),0,100);
        log(46,id,h.incident);h.incident=h.deadline=0;
    }else if(op==3){
        if(!h.dispute)return -1;
        if(!pay(12,0,6))return -4;
        h.dispute=0;h.mandate=55;n->order=min(100.f,n->order+6);log(43,id);
    }else{
        if(h.dispute||!h.heir||h.reign<12)return -9;
        succession(*n);
    }
    return 1;
}
void Ocean::royalDay(Nation& n){
    auto& h=n.court;auto& v=capital(n.id);
    auto y=cityYield(h);
    n.coins+=1.2f*y.shops;
    if(y.farms)v.food=min(100.f,v.food+1.25f*y.farms);
    if(!h.house)return;
    if(h.trait==1)v.food=min(100.f,v.food+1.5f);
    if(h.trait==2)n.coins+=1.5f;
    if(h.dispute){
        n.order=max(0.f,n.order-4);n.army=max(0.f,n.army-1);
        if(--h.dispute==0){
            h.house=h.house%8+1;h.serial=1;h.reign=h.trait=h.heir=0;
            h.mandate=45;n.coins*=.7f;log(44,n.id,h.house);
        }
    }else{
        if(v.food<4||n.order<25)h.mandate=max(0,h.mandate-2);
        if(++h.reign==36)succession(n);
    }
    if(h.incident&&--h.deadline==0){
        switch(h.incident){
        case 1:v.food=max(0.f,v.food-12);break;
        case 2:n.order=max(0.f,n.order-10);break;
        case 3:n.coins=max(0.f,n.coins-12);break;
        case 4:v.wood=max(0.f,v.wood-8);break;
        }
        h.mandate=max(0,h.mandate-12);log(47,n.id,h.incident);h.incident=0;
    }
    if(--h.next==0){
        h.next=14;h.incident=1+h.cycle++%4;h.deadline=4;log(45,n.id,h.incident);
    }
}
