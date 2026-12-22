// Verify the byte protocol without Godot's renderer.
const fs=require("fs");
const assert=require("node:assert/strict");
global.window=global;
global.fetch=async()=>({arrayBuffer:async()=>fs.readFileSync("build/web/ocean.wasm")});
require("./runtime.js");
oceanReady.then(()=>{
 const raw=(op,a=0,b=0,c=0,d=0,blob="")=>Pelagia.request(0,op,a,b,c,d,blob);
 const q=(...args)=>Array.from(new Float32Array(raw(...args).buffer));
 const old=fs.readFileSync("tools/legacy.pel2");
 assert.equal(raw(13,0,0,0,0,old.toString("base64"))[0],1);
 assert.equal(q(2)[1],14);
 const prev=fs.readFileSync("tools/legacy010.pel3");
 assert.equal(raw(13,0,0,0,0,prev.toString("base64"))[0],1);
 assert.equal(q(2)[0],24);
 assert.equal(q(2)[1],10);
 const recent=fs.readFileSync("tools/legacy011.pel3");
 assert.equal(raw(13,0,0,0,0,recent.toString("base64"))[0],1);
 assert.deepEqual(q(20),[11,5,24]);
 const migrated=Buffer.from(raw(12));
 assert.equal(migrated.subarray(0,4).toString(),"PEL8");
 assert.equal(raw(13,0,0,0,0,migrated.toString("base64"))[0],1);
 assert.deepEqual(Buffer.from(raw(12)),migrated);
 const civic=fs.readFileSync("tools/legacy012.pel4");
 assert.equal(raw(13,0,0,0,0,civic.toString("base64"))[0],1);
 assert.equal(q(21)[3],5);
 q(0,104729,48,2,6);
 assert.equal(q(25).length,72);
 assert.equal(q(26).length,24);
 assert.equal(raw(28).length,4096);
 assert.equal(q(27,1,2,2)[0],1);
 assert.equal(q(27,1,6,2)[0],1);
 assert.equal(q(27,1,3,2)[0],1);
 assert.equal(q(27,1,4,3)[0],1);
 assert.equal(q(27,1,5,3)[0],1);
 assert.equal(q(27,1,4,3)[0],-11);
 const treaties=Buffer.from(raw(12));
 q(1,120);
 const advanced=Buffer.from(raw(12));
 assert.equal(raw(13,0,0,0,0,treaties.toString("base64"))[0],1);
 q(1,120);
 assert.deepEqual(Buffer.from(raw(12)),advanced);
 console.log('PASS PEL4 migration, commerce, alliance, truce, deterministic PEL8');
 const realms=fs.readFileSync("tools/legacy013.pel5");
 assert.equal(raw(13,0,0,0,0,realms.toString("base64"))[0],1);
 assert.equal(q(30,1)[0],0);
 assert.equal(q(26)[2],1);
 assert.equal(q(31,1,0)[0],1);
 assert.equal(q(31,1,2)[0],-2);
 assert.equal(q(31,1,5,2)[0],1);
 const town=Buffer.from(raw(12));
 q(1,36);
 assert.equal(q(30,1)[0],1);
 const city=Buffer.from(raw(12));
 assert.equal(raw(13,0,0,0,0,town.toString("base64"))[0],1);
 q(1,36);
 assert.deepEqual(Buffer.from(raw(12)),city);
 console.log('PASS PEL5 migration and PEL8 city construction');
 const base=fs.readFileSync("tools/legacy014.pel6");
 assert.equal(raw(13,0,0,0,0,base.toString('base64'))[0],1);
 assert.equal(q(30,1)[5],1);assert.equal(q(32,1,2)[3],1);
 assert.deepEqual(q(33,1).slice(11,15),[0,1,2,3]);
 q(0,104729,48,2,6);
 const [x,y]=q(36,1,-1);
 assert.equal(q(34,1,1,x,y)[0],1);
 assert.equal(q(34,1,1,x,y)[0],-4);
 assert.equal(q(34,1,5,0)[0],1);
 assert.equal(q(34,1,6,1)[0],1);
 assert.equal(q(34,1,9,0,2)[0],1);
 assert.equal(q(27,1,4,2)[0],1);
 assert.equal(q(34,1,7,1)[0],1);
 const launch=Buffer.from(raw(12));
 q(1,24);assert.equal(q(33,1)[16],13);
 assert.equal(q(35)[7],1);assert.equal(q(35)[8],2);
 const plan=Buffer.from(raw(12));
 assert.equal(raw(13,0,0,0,0,launch.toString('base64'))[0],1);
 q(1,24);assert.deepEqual(Buffer.from(raw(12)),plan);
 console.log("PASS PEL6 migration, province, estates, march and deterministic PEL8");
 const kingdom=fs.readFileSync('tools/legacy015.pel7');
 assert.equal(raw(13,0,0,0,0,kingdom.toString('base64'))[0],1);
 assert.equal(q(33,1)[16],7);assert.equal(q(38,1,4,2)[0],1);
 q(0,104729,48,2,6);
 assert.equal(q(38,1,0,1)[0],1);assert.equal(q(38,1,1,2)[0],1);
 assert.equal(q(38,1,5,3,3)[0],1);assert.equal(q(37,1)[14],0);
 assert.equal(q(38,1,5,10,1)[0],1);assert.equal(q(37,1)[14],1.25);
 q(1,48);assert.equal(q(37,1)[7],1);
 const urgent=Buffer.from(raw(12));
 const resolve=()=>{assert.equal(q(38,1,2,0,1)[0],1);q(1,96);assert.equal(q(38,1,6)[0],1);return Buffer.from(raw(12))};
 const second=resolve();
 assert.equal(raw(13,0,0,0,0,urgent.toString('base64'))[0],1);
 assert.deepEqual(resolve(),second);
 console.log('PASS PEL7 migration, urban plan, inheritance and PEL8 replay');
 const reached=[];
 for(let mode=0;mode<3;mode++){
  q(0,104729,12,1,4);
  assert.equal(q(21).length,24);
  assert.equal(q(23,1,mode)[0],1);
  const times=[];
  let current=0;
  for(let day=1;day<=120;day++){
   q(1,12);
   const t=q(21);
   assert(t[18]===mode && t[14]+t[15]+t[16]===t[5]);
   if(t[3]>current){
    current=t[3];
    times.push(day);
   }
   if(current===5)break;
  }
  reached.push(times.at(-1));
  const t=q(21),sites=q(22),workers=q(24);
  assert.equal(times.length,5);
  assert.equal(workers.length,4*t[4]);
  for(let role=1;role<=3;role++){
   assert.equal(workers.filter((e,i)=>i%4===2&&e===role).length,t[13+role]);
  }
  assert(t[13]>=2 && t[6]>0 && t[8]>0);
  for(let k=0;k<=6;k++)assert(sites.some((e,i)=>i%5===1&&e===k));
  const save=Buffer.from(raw(12)).toString("base64");
  q(10,4,16000,16000,13);
  assert.equal(q(21).length,0);
  assert.equal(q(22).length,0);
  assert.equal(raw(13,0,0,0,0,save)[0],1);
  assert.deepEqual(q(21),t);
  assert.deepEqual(q(22),sites);
  assert.deepEqual(q(24),workers);
  console.log("Civilization",mode,"days",times,"residents",t[4],"harvests",t[13],"meals",t[21]);
 }
 assert(new Set(reached).size===3);
 console.log("PASS PEL4, civilization, workers, sites, harvests and flood");
 q(0,104729,12,1,4);
 assert.deepEqual(q(20),[6,6,0]);
 for(let day=0;day<60;day++){
  q(1,12);
  if(q(20)[0]>=10&&q(20)[2]>0)break;
 }
 console.log("Human study at step",q(2)[0],q(20));
 assert(q(20)[0]>=10&&q(20)[2]>0);
 q(0,104729,1,1);
 const stages=new Map();
 for(let d=1;d<=1500;d++){
  q(1,12);
  const villages=q(21);
  for(let row=0;row<villages.length;row+=24){
   const stage=villages[row+3];
   if(!stages.has(stage))stages.set(stage,d);
  }
 }
 console.log("Sole founder, civilization milestones within 1500 days",Object.fromEntries(stages));
 const count=q(18);
 assert.equal(count.length,144);
 const totals=[];
 for(let i=0;i<24;i++){
  totals.push(count[i*6+1]);
  assert.equal(count[i*6+4],0);
  if(count[i*6]>0){
   const id=q(5,0,0,0,-1-i)[0];
   assert.equal(q(6,id).at(-1),i);
  }
 }
 assert(count[23*6+2]>0 && count[23*6+3]>0);
 console.log("WebAssembly natural human first tick",count[23*6+2]);
 console.log("WebAssembly / single founder / 18000 steps / cumulative",totals);
 const snapshot=Buffer.from(raw(12)).toString("base64");
 q(10,3,16000,16000,5);
 for(let i=0;i<24;i++){
  if(i===14){
   assert.equal(q(10,30,16000,16000,1)[0],0);
   q(10,2,16000,16000,5);
  }
  const id=q(10,7+i,16000,16000,1)[0];
  assert.equal(q(6,id).at(-1),i);
 }
 assert.equal(raw(13,0,0,0,0,snapshot)[0],1);
 assert.deepEqual(q(18),count);
 console.log("PASS legacy, census, placement, details, snapshot");
});
