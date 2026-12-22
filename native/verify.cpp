#include "ocean.hpp"
#include <cassert>
#include <chrono>
#include <iostream>
#include <cmath>
#include <fstream>
#include <cstring>
using namespace pelagia;
using namespace std;
static vector<float> unpack(const Bytes& out){
    vector<float> v(out.size()/4);
    if(!out.empty())memcpy(v.data(),out.data(),out.size());
    return v;
}
static void check_land(){
    Ocean mixed;mixed.query(0,104729,1600,3);
    auto census=unpack(mixed.query(18));
    for(int k=Frog;k<Forms;k++)assert(census[k*6+5]&&census[k*6]>0);
    auto map=mixed.query(4);
    int land=0;
    for(size_t i=0;i<map.size();i+=4)land+=map[i]==0;
    assert(land>0&&land<96*96);
    mixed.query(11,4,1);
    mixed.query(1,360);
    assert(mixed.population().size()>=500);
    for(auto& p:mixed.population()){
        int form=mixed.clades()[p.clade-1].form;
        int depth=map[4*(96*int(p.y)+int(p.x))];
        if(form>=Stegosaurus)assert(depth==0);
        else if(form>=Frog)assert(depth<=int(255*.45f));
        else assert(depth>0);
    }
    Ocean study;study.query(0,104729,12,1,4);
    assert(unpack(study.query(20))==vector<float>({6,6,0}));
    auto group=unpack(study.query(20));
    for(int day=0;day<60&&!(group[0]>=10&&group[2]>0);day++){
        study.query(1,12);
        group=unpack(study.query(20));
    }
    assert(group[0]>=10&&group[1]>0&&group[2]>0);
    cout<<"PASS human study tick "<<study.state().tick<<": "<<group[0]<<" humans, "<<group[1]<<" young, "<<group[2]<<" transfers"<<endl;
    Ocean village;village.query(0,104729,1,1);
    village.query(11,1,0);
    village.query(10,2,16000,16000,12);
    for(int i=0;i<6;i++)assert(unpack(village.query(10,7+Human,10000+i*2400,16000,1))[0]>0);
    int family=village.population().back().clade;
    village.query(1,180);
    auto ledger=unpack(village.query(9));
    int gifts=0;
    for(size_t i=0;i<ledger.size();i+=4)
        if(ledger[i]==family&&ledger[i+1]==family&&ledger[i+2]==2)gifts+=int(ledger[i+3]);
    auto& humans=village.clades()[family-1];
    cout<<"PASS mixed founders and habitat at step 360 after cold shock, "<<mixed.population().size()
        <<" survivors; human settlement at step 180: "<<humans.total-6<<" births, "<<humans.alive
        <<" living, "<<gifts<<" resource transfers"<<endl;
    assert(gifts>0&&humans.total>6&&humans.alive>0);
}
static void check_forms(){
    Ocean old;ifstream in("tools/legacy.pel2",ios::binary);
    Bytes data((istreambuf_iterator<char>(in)),{});
    assert(!data.empty()&&old.query(13,0,0,0,0,data.data(),data.size())[0]);
    assert(old.state().tick==12&&old.population().size()==14&&old.clades().size()==4);
    assert(old.query(12)[3]=='8');
    ifstream prev("tools/legacy010.pel3",ios::binary);
    Bytes older((istreambuf_iterator<char>(prev)),{});
    assert(old.query(13,0,0,0,0,older.data(),older.size())[0]);
    assert(old.state().tick==24&&old.query(21).empty()&&old.query(12)[3]=='8');
    Ocean o;o.query(0,4848,1,1);
    o.query(11,1,0);
    o.query(1,300);
    assert(o.clades().size()==1&&o.clades()[0].form==Sail);
    o.query(10,3,16000,10000,7);
    o.query(10,2,16000,22000,7);
    assert(unpack(o.query(10,7+Human,16000,10000,1))[0]==0);
    assert(unpack(o.query(10,7+Sail,16000,22000,1))[0]==0);
    o.query(10,4,3000,3000,2);
    for(int i:{Frog,Crab}){
        assert(unpack(o.query(10,7+i,3000,3000,1))[0]==0);
        assert(unpack(o.query(10,7+i,16000,10000,1))[0]>0);
    }
    for(int i=0;i<Forms;i++){
        int pos=(12+i%4*2)*1000,y=(8+i/4*2+(i>=Frog?6:0))*1000;
        auto id=unpack(o.query(10,7+i,pos,y,1))[0];
        assert(id>0&&unpack(o.query(6,int(id))).back()==i);
        int near=int(unpack(o.query(5,pos,y,0,-1-i))[0]);
        assert(near>0&&unpack(o.query(6,near)).back()==i);
    }
    auto frames=unpack(o.query(3));
    assert(frames.size()==16*o.population().size());
    for(size_t j=0;j<o.population().size();j++){
        auto& p=o.population()[j];
        int form=o.clades()[p.clade-1].form;
        auto record=frames.data()+j*16;
        assert(int(record[15]*float(Forms))==form);
        if(form>=Frog){
            assert(record[1]==0&&record[4]==0&&record[5]==abs(record[0]));
            assert((record[0]<0)==(cos(p.dir)<0));
        }
    }
    auto census=unpack(o.query(18));
    for(int i=0;i<Forms;i++)assert(census[i*6+3]==0&&census[i*6+4]>0);
    auto snap=o.query(12);
    assert(old.query(13,0,0,0,0,snap.data(),snap.size())[0]);
    assert(old.query(18)==o.query(18));
    old.query(1,35);o.query(1,35);assert(old.query(12)==o.query(12));
    cout<<"PASS PEL2 and PEL3 migration, zero mutation, habitat checks, "<<Forms<<" spawn/locate/draw, history and replay"<<endl;
    array<int,Forms> bred{};
    bool human=false;
    for(int seed:{104729,7216,4848}){
        Ocean world;world.query(0,seed,1,1);
        assert(world.clades().size()==1&&world.clades().front().form==Sail);
        int peak=0,day=0;
        for(int j=1;j<=1500;j++){
            world.query(1,12);
            census=unpack(world.query(18));
            int kinds=0,sum=0;
            for(int i=0;i<Forms;i++){
                int n=int(census[i*6]);sum+=n;kinds+=n>0;
                assert(!census[i*6+4]);
            }
            if(kinds>peak){peak=kinds;day=j;}
            assert(sum==int(world.population().size()));
        }
        cout<<"Seed "<<seed<<", maximum simultaneous forms "<<peak<<" on day "<<day+1
            <<", generation "<<world.state().generation<<" at 18000 ticks"<<endl;
        cout<<"form:alive/births(first step)"<<endl;
        for(int i=0;i<Forms;i++)cout<<i<<":"<<census[6*i]<<"/"<<census[6*i+1]<<"("<<census[6*i+2]<<") ";
        cout<<endl;
        for(auto& k:world.clades()){
            if(k.total>1)bred[k.form]++;
            if(k.form==Human&&k.origin==Transformed&&k.total>1){
                bool report=!human;
                human=true;
                bool shore=false;
                auto* branch=&k;
                if(report)cout<<"Human lineage, terminal to ancestor: ";
                while(branch->parent){
                    if(report)cout<<branch->form<<"@"<<branch->created<<" ";
                    branch=&world.clades()[branch->parent-1];
                    if(branch->form==Frog||branch->form==Crab)shore=true;
                }
                assert(shore&&branch->form==Sail);
                if(report)cout<<branch->form<<"@"<<branch->created<<endl;
            }
        }
    }
    cout<<"Reproducing clades by form: ";for(int n:bred)cout<<n<<" ";cout<<endl;
    for(int n:bred)assert(n>0);
    assert(human);
}
static void verify(int count,int chunks,int ticks,bool serial=false){
    Ocean o;o.parallel=!serial;
    o.query(0,104729,count,chunks);
    assert(o.population().size()==count);
    auto start=chrono::steady_clock::now();
    int lo=count,hi=count;
    for(int j=0;j<ticks;j++){
        o.query(1,1);
        int n=int(o.population().size());
        hi=max(n,hi);lo=min(n,lo);
    }
    auto t=chrono::duration<double>(chrono::steady_clock::now()-start).count();
    auto s=o.state();
    int living=0;for(auto& k:o.clades())living+=k.alive;
    for(auto& b:o.population())assert(isfinite(b.energy)&&b.energy>0);
    cout<<count<<" start, "<<ticks<<" steps, "<<t<<" seconds, "<<ticks/t<<" ticks/s, living "<<living<<" range "<<lo<<"-"<<hi<<" gen "<<s.generation<<" born "<<s.lastId<<" deaths "<<s.deaths<<" speciation "<<s.splits<<" neural edits "<<s.topology<<" predations "<<s.predations<<" crossover "<<s.crosses<<endl;
    assert(living==int(o.population().size())&&s.lastId-s.deaths==living);
}
static void check_roles(Ocean& study,const vector<float>& v){
    auto roster=unpack(study.query(24)),poses=unpack(study.query(3)),cropped=unpack(study.query(3,13000,16000,1000,2000));
    assert(roster.size()==4*v[4]);
    int at=0,visible=0,axes=0;
    int jobs[4]{};
    for(int i=0;i<int(study.population().size());i++){
        auto& p=study.population()[i];
        int gear=0;
        if(at<int(roster.size())&&roster[at]==p.id){
            assert(roster[at+1]==v[0]);
            int role=int(roster[at+2]);
            assert(role>=0&&role<=3&&(role==0)==(p.age<45));
            jobs[role]++;
            if(roster[at+3]){assert(role==1);gear=2;axes++;}
            else if(role==2&&v[3]>=1)gear=4;
            else if(role==3)gear=6;
            at+=4;
        }
        assert(poses[16*i+12]==p.dna.g[Segments]+gear);
        if(abs(p.x*1000-13000)<=2000&&abs(p.y*1000-16000)<=3000){
            assert(cropped.at(16*visible+12)==poses[16*i+12]);visible++;
        }
    }
    assert(at==int(roster.size())&&visible*16==int(cropped.size()));
    assert(jobs[1]==v[14]&&jobs[2]==v[15]&&jobs[3]==v[16]&&axes==min(v[6],v[14]));
}
static void check_civilization(){
    array<int,3> days{};
    for(int policy=0;policy<3;policy++){
        Ocean study;study.query(0,104729,12,1,4);
        assert(unpack(study.query(23,1,policy))==vector<float>{1});
        assert(study.query(23,1,3).empty()&&study.query(23,9999,0).empty());
        int stage=-1;
        cout<<"Civilization priority "<<policy<<" elapsed days:";
        for(int d=0;d<=120;d++){
            auto v=unpack(study.query(21));
            assert(v.size()>=24&&v.size()%24==0&&v[0]==1&&v[18]==policy);
            assert(v[5]==v[14]+v[15]+v[16]&&v[17]>=0&&v[17]<=1&&v[22]==5*v[7]);
            assert(v[9]>=0&&v[10]>=0&&v[23]>=0&&v[23]<=1);
            check_roles(study,v);
            if(v[3]!=stage){
                assert(v[3]==stage+1&&v[20]==12*d);
                stage++;cout<<" "<<d;
            }
            if(stage==5){
                auto n=unpack(study.query(25));
                assert(n.size()==24&&n[0]==v[0]&&n[3]==v[4]&&n[19]==v[20]);
                days[policy]=d;
                cout<<" | people "<<v[4]<<" tools "<<v[6]<<" huts "<<v[7]<<" fields "<<v[8]
                    <<" harvests "<<v[13]<<" meals "<<v[21]<<endl;
                assert(v[4]>=8&&v[6]>0&&v[7]>0&&v[8]>0&&v[11]>=80&&v[12]>=60&&v[13]>=2&&v[21]>0);
                auto sites=unpack(study.query(22));
                assert(sites.size()%5==0);
                auto cells=study.query(4);
                array<int,7> byKind{};
                for(int n=0;n<int(sites.size());n+=5){
                    if(sites[n]!=1)continue;
                    byKind.at(int(sites[n+1]))++;
                    int k=int(sites[n+2])+int(sites[n+3])*study.state().side;
                    assert(cells[k*4]==0&&sites[n+4]>=0&&sites[n+4]<=1);
                    for(int j=0;j<n;j+=5)assert(sites[n+2]!=sites[j+2]||sites[n+3]!=sites[j+3]);
                }
                for(int count:byKind)assert(count>0);
                assert(byKind[Hut]==v[7]&&byKind[Field]==v[8]);
                int transitions=0;
                auto events=unpack(study.query(14));
                for(int j=0;j<int(events.size());j+=4)
                    if(events[j+1]==8&&events[j+3]==1){assert(events[j+2]==transitions);transitions++;}
                assert(transitions==6);
                break;
            }
            study.query(1,12);
        }
        assert(stage==5);
    }
    assert(days[1]<days[0]&&days[0]<days[2]);

    Ocean study,replay;
    study.query(0,104729,12,1,4);study.query(1,391);
    Bytes file=study.query(12);
    assert(file[3]=='8'&&replay.query(13,0,0,0,0,file.data(),file.size())[0]);
    assert(study.query(21)==replay.query(21)&&study.query(22)==replay.query(22));
    assert(replay.query(12)==file&&replay.query(24)==study.query(24));
    study.query(1,137);replay.query(1,137);
    assert(study.query(12)==replay.query(12));
    auto village=unpack(study.query(21));
    assert(village[3]==5);
    study.query(11,5);
    assert(study.query(22)==replay.query(22));
    replay.query(11,0,-100); // land colder than the crops' minimum temperature
    auto before=unpack(replay.query(21));
    replay.query(1,11); // before the next gathering shift replenishes stores
    auto cold=unpack(replay.query(21));
    assert(cold.size()>=24&&cold[13]==before[13]&&cold[23]==before[23]);
    assert(cold[10]<before[10]&&cold[21]>before[21]);
    cout<<"Food reserve and meals before cold "<<before[10]<<"/"<<before[21]<<" after "<<cold[10]<<"/"<<cold[21]<<endl;
    // Flood all buildings, test immediate removal and abandonment history.
    study.query(10,4,16000,16000,14);
    assert(study.query(21).empty()&&study.query(22).empty());
    auto journal=unpack(study.query(14));
    assert(journal[journal.size()-7]==9&&journal[journal.size()-5]==1&&journal[journal.size()-3]==11);
    // Settlers can found communities in an ordinary world. Distinct
    // settlements have independent leadership choices and stable IDs.
    Ocean settlers;
    settlers.query(0,104729,1,2);
    for(int x:{12,50}){
        settlers.query(10,2,x*1000,15000,9);
        for(int i=-1;i<=1;i++)settlers.query(10,7+Human,(x+i)*1000,15000,1);
    }
    auto villages=unpack(settlers.query(21));
    assert(villages.size()==48&&villages[0]==1&&villages[24]==2);
    settlers.query(23,2,2);
    villages=unpack(settlers.query(21));
    assert(villages[18]==0&&villages[42]==2);
    settlers.query(10,6,12000,15000,9);
    villages=unpack(settlers.query(21));
    assert(villages.size()==24&&villages[0]==2&&villages[18]==2);
    settlers.query(10,6,50000,15000,9);
    assert(settlers.query(22).empty()&&settlers.query(21).empty());
    cout<<"PASS stages, priority, roles, grain consumption, winter, PEL8 replay, flood, extinction and separate camps"<<endl;
}
static void check_borders(Ocean& o){
    auto countries=unpack(o.query(25)),places=unpack(o.query(21));
    auto borders=o.query(28),terrain=o.query(4);
    assert(borders.size()==o.state().side*o.state().side);
    assert(countries.size()%24==0);
    int count=int(countries.size()/24);
    assert(o.query(26).size()==sizeof(float)*8*count*(count-1)/2);
    assert(o.query(29).size()==sizeof(float)*7*count);
    array<int,maxVillages> totals{};
    for(size_t i=0;i<borders.size();i++)if(borders[i]){
        assert(!terrain[4*i]&&borders[i]<=count);
        totals[borders[i]-1]++;
    }
    for(int i=0;i<count;i++){
        auto n=&countries[i*24];
        assert(totals[i]>0&&totals[i]==n[23]);
        assert(borders[int(n[1])+int(n[2])*o.state().side]==i+1);
        assert(n[4]>=0&&n[7]>=0&&n[8]>=0&&n[8]<=100&&n[9]>=0&&n[9]<=100);
        assert(n[14]>=0&&n[14]<=1&&n[22]>=0&&n[22]<=100);
        size_t p=0;
        while(p<places.size()&&places[p]!=n[0])p+=24;
        assert(p<places.size()&&places[p+3]==5&&places[p+4]==n[3]&&places[p+9]==n[6]&&places[p+10]==n[5]);
    }
}
static void check_strategy(){
    Ocean o,copy;
    auto issue=[&](int id,int action,int target,int expected=1){
        Bytes before;
        if(expected<0)before=o.query(12);
        auto result=unpack(o.query(27,id,action,target));
        assert(result.size()==1&&result[0]==expected);
        if(expected<0)assert(before==o.query(12)); // rejected orders are transactional
    };
    auto load=[&](Bytes file){
        assert(copy.query(13,0,0,0,0,file.data(),file.size())[0]);
        assert(copy.query(12)==file&&o.query(28)==copy.query(28)&&o.query(29)==copy.query(29));
    };
    ifstream legacy("tools/legacy012.pel4",ios::binary);
    Bytes v4((istreambuf_iterator<char>(legacy)),{});
    assert(!v4.empty()&&v4[3]=='4'&&o.query(13,0,0,0,0,v4.data(),v4.size())[0]);
    assert(o.state().tick==528&&o.query(25).size()==24*sizeof(float)&&o.query(12)[3]=='8');
    check_borders(o);load(o.query(12));
    o.query(1,35);copy.query(1,35);
    assert(o.query(12)==copy.query(12));
    cout<<"PASS migrated v0.12 PEL4 council to a live nation with deterministic PEL8 continuation"<<endl;

    o.query(0,104729,1,2,6);
    auto initial=unpack(o.query(25)),pairs=unpack(o.query(26));
    assert(initial.size()==72&&pairs.size()==24&&pairs[3]==32&&pairs[11]==-16&&pairs[19]==8);
    assert(o.state().side==64&&o.state().mutation==.3f);
    check_borders(o);load(o.query(12));
    // Malformed records are rejected even when the outer checksum matches.
    for(int mode=0;mode<3;mode++){
        auto file=o.query(12);
        size_t pairOffset=file.size()-4-3*sizeof(Treaty);
        size_t nationOffset=pairOffset-4-3*sizeof(Nation);
        int bad=mode==0?Irrigation:mode==1?0:1;
        size_t offset=mode==0?nationOffset+offsetof(Nation,project):
                      mode==1?nationOffset+offsetof(Nation,id):pairOffset+offsetof(Treaty,second);
        memcpy(file.data()+offset,&bad,sizeof(bad));
        uint32_t checksum=2166136261u;
        for(size_t i=0;i<file.size()-4;i++)checksum=(checksum^file[i])*16777619u;
        memcpy(file.data()+file.size()-4,&checksum,4);
        assert(!copy.query(13,0,0,0,0,file.data(),file.size())[0]&&o.query(12)==copy.query(12));
    }
    issue(0,1,0,-1);issue(1,9,0,-2);issue(1,0,3,-2);issue(1,1,-1,-2);
    issue(1,2,1,-3);issue(1,2,4,-3);issue(1,3,2,-4);issue(1,2,3,-7);
    issue(1,1,Irrigation,-8);issue(1,1,Markets,-8);issue(1,1,Fortification,-8);
    issue(1,2,2);issue(1,3,2,-7);issue(1,6,2);issue(1,3,2);
    auto stocks=unpack(o.query(25));
    assert(stocks[4]==initial[4]-17&&stocks[5]==initial[5]-4);
    assert(stocks[28]==initial[28]+4&&stocks[29]==initial[29]+4);
    assert(unpack(o.query(26))[2]==int(Alliance)&&unpack(o.query(26))[3]==44);
    issue(1,4,2,-4);
    o.query(1,day);
    assert(unpack(o.query(26))[4]>0&&unpack(o.query(25))[16]==unpack(o.query(25))[40]);
    assert(unpack(o.query(25))[20]==unpack(o.query(25))[4]-initial[4]);
    issue(1,7,2);issue(1,7,2,-4);
    assert(unpack(o.query(26))[2]==int(Neutral));
    float agronomy=unpack(o.query(25))[11];
    assert(agronomy>0);
    issue(1,1,Coinage);issue(1,0,Science);o.query(1,day);
    auto projects=unpack(o.query(29));
    assert(projects[0]==1&&projects[1]==agronomy&&projects[2]>0);
    issue(1,1,Agronomy);assert(unpack(o.query(25))[11]==agronomy);
    issue(3,0,Prosperity); // prevent an AI declaration during this experiment
    o.query(1,8*day);issue(1,1,Agronomy,-9);issue(1,1,Irrigation);
    issue(1,8,0);assert(unpack(o.query(29))[0]==0);
    load(o.query(12));
    cout<<"PASS commands, trade volume, treaty dissolution, aid, alliance, policy, project redirection, AI handover and malformed PEL8 rejection"<<endl;

    o.query(0,104729,1,2,6);
    for(int k=0;k<9;k++)issue(3,6,1);
    issue(3,6,1,-5);
    o.query(0,104729,1,2,6);
    for(int k=0;k<9;k++)issue(2,6,1);
    issue(2,6,1,-6);
    o.query(0,104729,1,2,6);o.query(1,5);
    initial=unpack(o.query(25));
    issue(1,0,Prosperity);issue(2,0,Science);issue(3,4,2);
    issue(1,4,2,-12);issue(2,6,3,-4);
    auto mobilized=unpack(o.query(25));
    assert(mobilized[52]==initial[52]-8&&mobilized[53]==initial[53]-5);
    o.query(1,day);
    auto front=unpack(o.query(26));
    assert(front[18]==int(War)&&front[21]<0&&unpack(o.query(25))[46]>0);
    load(o.query(12));
    issue(2,5,3);
    assert(unpack(o.query(26))[23]==truceTicks);
    issue(3,4,2,-11);o.query(1,truceTicks-1);issue(3,4,2,-11);
    o.query(1,1);assert(unpack(o.query(26))[18]==int(Neutral));
    // The other branch fights on. Verify resolution without intervention,
    // military losses, an indemnity, border changes and exact replay.
    auto atWar=copy.query(12);
    assert(o.query(13,0,0,0,0,atWar.data(),atWar.size())[0]);
    while(unpack(o.query(26))[18]==int(War)&&o.state().tick<5+campaignLimit)o.query(1,day);
    auto result=unpack(o.query(25));
    assert(unpack(o.query(26))[18]==int(Truce)&&result[65]==1&&result[42]==1);
    assert(result[71]>initial[71]&&result[47]<initial[47]&&result[31]<initial[31]);
    copy.query(1,o.state().tick-copy.state().tick);
    assert(o.query(12)==copy.query(12)&&o.query(28)==copy.query(28));
    check_borders(o);
    cout<<"PASS wartime branch, exact truce, 1-front limit, sovereignty changes and military losses. Winner territory "
        <<initial[71]<<" -> "<<result[71]<<", loser "<<initial[47]<<" -> "<<result[47]<<endl;
    o.query(11,5);check_borders(o);
    o.query(10,4,43500,23500,9);check_borders(o);
    auto remaining=unpack(o.query(25));
    assert(remaining.size()==48&&remaining[0]==1&&remaining[24]==3&&unpack(o.query(26))[1]==3);
    load(o.query(12));o.query(11,1,10);assert(o.state().mutation==1);
    for(int seed:{104729,1,5,17,29}){
        o.query(0,seed,1,2,6);
        for(int d=1;d<=150;d++){
            o.query(1,day);
            auto rows=unpack(o.query(25));
            assert(rows.size()==72);
            if(d%25==0){check_borders(o);load(o.query(12));}
            if(d==150){
                for(int k:{0,24,48})assert(rows[k+12]==63&&rows[k+13]==-1&&rows[k+16]>0);
                cout<<"150-day simulation seed "<<seed<<" residents "<<rows[3]<<"/"<<rows[27]<<"/"<<rows[51]<<endl;
            }
        }
        auto events=unpack(o.query(14));
        array<int,64> count{};
        for(size_t i=1;i<events.size();i+=4)count.at(int(events[i]))++;
        assert(count[10]==3&&count[12]==18&&count[13]&&count[14]&&count[15]&&(count[16]||count[17]));
    }
    cout<<"PASS expansion, flood, reindexing, AI diplomacy and 6 technologies in 5 long simulations"<<endl;
}
static void check_cities(){
    Ocean o,replay;
    ifstream old("tools/legacy013.pel5",ios::binary);
    Bytes bytes((istreambuf_iterator<char>(old)),{});
    assert(o.query(13,0,0,0,0,bytes.data(),bytes.size())[0]);
    assert(o.query(12)[3]=='8'&&unpack(o.query(26))[2]==1);
    o.query(0,104729,1,2,6);
    auto order=[&](int k,int b=2,int a=1){return unpack(o.query(31,a,k,b))[0];};
    auto route=[&](){return unpack(o.query(32,1,2));};
    auto city=[&](){return unpack(o.query(30,1));};
    auto saved=o.query(12);
    assert(order(5)==-7&&order(4)==-4&&saved==o.query(12));
    assert(unpack(o.query(27,1,2,2))[0]==1);
    assert(route()[2]==23&&route()[5]==1.5f);
    assert(order(5)==1&&route()[5]>2.69f);
    assert(order(0)==1&&city()[6]==3);
    auto mid=o.query(12);
    assert(order(5)==-3&&order(2)==-2&&mid==o.query(12));
    assert(replay.query(13,0,0,0,0,mid.data(),mid.size())[0]);
    replay.query(1,36);o.query(1,36);
    assert(city()[0]==1&&city()[5]==0&&o.query(12)==replay.query(12));
    assert(order(6)==1&&route()[5]==0&&order(7,1,2)==-9);
    float frozen=unpack(o.query(26))[4];
    o.query(1,12);assert(unpack(o.query(26))[4]==frozen&&order(7)==1);
    o.query(10,4,31500,23500,2);
    assert(route()[2]>23&&route()[5]>0&&route()[5]<2.7f);
    for(int y=0;y<65;y+=3)o.query(10,4,31500,y*1000+500,2);
    assert(route()[2]<0&&route()[5]==0);
    o.query(1,12);assert(unpack(o.query(26))[4]==frozen);
    o.query(10,2,31500,23500,4);
    assert(route()[2]==23&&route()[5]>0);
    o.query(1,12);assert(unpack(o.query(26))[4]>frozen);
    cout<<"PASS PEL5, city costs and construction replay, 23-cell route, embargo, reroute, flood, reopening"<<endl;
}
static void check_empire(){
    Ocean o,r;
    auto order=[&](int id,int op,int a=0,int b=0){return unpack(o.query(34,id,op,a,b))[0];};
    auto state=[&](int id){return unpack(o.query(33,id));};
    auto provinces=[&](){return unpack(o.query(35));};
    auto sync=[&](){
        auto save=o.query(12);
        assert(r.query(13,0,0,0,0,save.data(),save.size())[0]&&save==r.query(12));
    };
    ifstream old("tools/legacy014.pel6",ios::binary);
    Bytes file((istreambuf_iterator<char>(old)),{});
    assert(o.query(13,0,0,0,0,file.data(),file.size())[0]);
    assert(unpack(o.query(30,1))[5]==1&&unpack(o.query(32,1,2))[3]==1&&state(1)[11]==0);
    assert(order(1,9,1,2)==-11);
    o.query(0,104729,1,2,6);
    auto initial=o.query(12);
    assert(order(1,0,-1,1)==-2&&order(1,1,20,23)==-4&&order(1,7,0)==-9&&initial==o.query(12));
    assert(order(1,9,0,3)==1&&state(1)[11]==3);
    assert(order(1,1,30,23)==1&&order(1,3)==1&&order(1,5)==1);
    assert(provinces()[5]==2&&provinces()[7]==1);
    o.query(10,4,30500,23500,1);assert(provinces()[9]==-1&&order(1,4)==-7);
    sync();o.query(1,12);r.query(1,12);assert(r.query(12)==o.query(12)&&provinces()[6]==60);
    o.query(10,2,30500,23500,2);assert(provinces()[9]>0);
    assert(order(1,4)==1&&provinces()[6]==90);
    o.query(10,4,30500,23500,1);
    for(int j=0;j<12;j++)o.query(1,12);
    assert(provinces().empty()||provinces()[0]!=1);sync();
    o.query(0,104729,1,2,6);
    assert(order(2,0,53,23)==1&&order(1,6,2)==1);
    assert(unpack(o.query(27,1,4,2))[0]==1);
    for(int k=0;k<3;k++)assert(order(1,7,k)==1);
    o.query(1,24);sync();assert(state(1)[16]==13);
    for(int k=0;k<5;k++){o.query(1,12);r.query(1,12);}
    assert(o.query(12)==r.query(12)&&state(2)[2]==1&&provinces()[0]==1);
    assert(state(1)[16]==0&&state(2)[4]>0&&order(2,10)==-12);
    for(int k=0;k<25;k++)o.query(1,12);
    assert(state(2)[3]>=50&&order(2,10)==1&&state(2)[2]==0);
    sync();
    o.query(0,104729,1,2,6);
    assert(order(1,1,30,23)==1);
    for(int d=0;d<60;d++){o.query(1,12);if(d%10==0)sync();}
    assert(state(2)[0]||state(3)[0]);sync();
    cout<<"PASS PEL6, planning, provincial upgrades, isolation, revolt, field armies, siege, annexation, tribute, independence and replay"<<endl;
}
static void check_royal(){
    Ocean o,r;
    auto h=[&](){return unpack(o.query(37,1));};
    auto act=[&](int op,int a=0,int b=0){return unpack(o.query(38,1,op,a,b))[0];};
    auto tick=[&](int days){for(int i=0;i<days;i++)o.query(1,12);};
    auto sync=[&](){
        auto file=o.query(12);
        assert(r.query(13,0,0,0,0,file.data(),file.size())[0]&&r.query(12)==file);
    };
    ifstream old("tools/legacy015.pel7",ios::binary);
    Bytes bytes((istreambuf_iterator<char>(old)),{});
    assert(o.query(13,0,0,0,0,bytes.data(),bytes.size())[0]);
    assert(unpack(o.query(33,1))[16]==7&&unpack(o.query(35))[7]&&h()[11]==0);
    assert(act(4,2)==1&&h()[11]==2);sync();
    o.query(0,104729,48,2,6);
    auto clean=o.query(12);
    assert(act(5,24,3)==-2&&act(5,49,1)==-2&&act(4,1)==-5&&o.query(12)==clean);
    assert(act(5,3,3)==1&&h()[14]==0&&act(5,10,1)==1&&h()[14]==1.25f);
    assert(act(5,10,0)==1&&h()[14]==0);
    assert(act(5,26,2)==1&&h()[13]==4);
    assert(act(0,2)==1&&act(1,2)==1);tick(4);sync();
    assert(h()[7]==1&&h()[8]==4);
    auto pending=o.query(12);
    assert(act(2,0,0)==-7&&pending==o.query(12));
    assert(act(2,0,1)==1&&h()[5]==68);
    tick(8);assert(act(6)==1&&h()[1]==2&&h()[4]==2);
    tick(6);assert(h()[7]==2);auto pop=o.population().size();
    assert(act(2,0,2)==1&&o.population().size()==pop+3);sync();
    o.query(0,104729,48,2,6);
    assert(act(0,5)==1);tick(36);
    assert(h()[6]==5);sync();
    assert(act(3)==1&&h()[6]==0&&h()[0]==5);
    r.query(1,60);assert(unpack(r.query(37,1))[0]==6);
    cout<<"PASS PEL7, connected city yields, royal succession, migration, crises, civil conflict, coup and siege"<<endl;
}
int main(){
    check_royal();
    check_empire();
    check_cities();
    check_strategy();
    check_civilization();
    check_land();
    check_forms();
    Ocean a,b;a.query(0,4848,3000,3);b.parallel=false;b.query(0,4848,3000,3);
    a.query(1,80);b.query(1,80);
    auto file=a.query(12);
    assert(file==b.query(12));
    b.query(11,0,320);b.query(1,12);
    assert(b.query(12)!=file);
    assert(b.query(13,0,0,0,0,file.data(),file.size())[0]);
    assert(b.query(12)==file);
    file[5]^=9;
    assert(!b.query(13,0,0,0,0,file.data(),file.size())[0]);
    a.query(1,50);b.query(1,50);
    assert(a.query(12)==b.query(12));
    a.query(11,5);assert(a.state().side==128);
    a.query(10,2,16000,16000,3);assert(a.query(4)[(16*128+16)*4]==0);
    cout<<"PASS same-seed serial/parallel, intervention, snapshot replay, corruption rejection, expansion and terrain"<<endl;
    verify(10000,5,240);verify(50000,8,120);verify(1,1,18000);verify(1,1,180000);
}
