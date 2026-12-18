// Native pixels, left-facing, explicit strike and support poses. Run from repository root.
import {canvas,palette} from '../burnt/arsonist/px.mjs'
const pal={...palette,K:'251f35',p:'482949',P:'673e71',V:'955592',B:'cb78ad',L:'ffbaba',z:'26363f',Z:'325764',c:'438783',C:'73caba',T:'bcf9d8',D:'31443b',G:'536745',J:'899953',N:'c6c169',U:'9f7960',M:'dcac7c',S:'f3d49b'}
const newpic=(w,h,b=null)=>canvas(w,h,b,pal), path='assets/custom/'
function oval(a,c,x,y,w,h){
 for(let j=-h;j<=h;j++){const r=Math.round(w*Math.sqrt(1-(j/(h+.18))**2));a.l(c,x-r,y+j,x+r,y+j)}
}
function cap(a,x,y,w,h,big=false){
 const {poly,l}=a
 oval(a,'K',x,y,w,Math.floor(h*.42))
 oval(a,big?'Z':'P',x,y,w-2,Math.floor(h*.42)-1)
 for(let j=-w+3;j<w-2;j+=big?4:3)l(big?'C':'B',x+Math.round(j*.54),y,x+j,y+Math.round((w-Math.abs(j))*.21))
 for(let i=0;i<h;i++){
  const r=Math.round((w-1)*Math.sqrt(1-(i/h)**1.45))
  const u=y-i
  l('K',x-r-1,u,x+r+1,u)
  if(i<h-1){
   l('p',x-r,u,x+r,u)
   l('P',x-r,u,x+Math.round(r*.66),u)
   if(i>=2)l('V',x-r+1,u,x+Math.round(r*.28),u)
   if(i>h*.55)l('B',x-r+2,u,x-Math.floor(r*.17),u)
  }
 }
 l(big?'T':'L',x-w+2,y,x-2,y-2,x+w-2,y)
 l(big?'c':'V',x-w+3,y+1,x-2,y-1,x+w-3,y+1)
 for(let i=0;i<(big?14:3);i++){
  const X=x+Math.round(w*[-.53,.31,.67,-.18,.12,-.75,.46,-.41,.8,-.3,.16,.58,-.6,.05][i])
  const Y=y-Math.round(h*[.48,.58,.3,.75,.29,.26,.41,.27,.18,.58,.78,.17,.32,.4][i])
  const b=big?2+i%3:1
  oval(a,'P',X,Y+1,b,b-1);oval(a,i%2?'B':'L',X,Y,b,b-1)
 }
}
function mushroom(a,row,f,b){
 const {poly,l,tile}=a
 const walk=row==1, hit=row==(b?6:5),cast=row>=2&&!hit
 const stride=walk?[0,1,2,1,0,-1,-2,-1][f]:0
 const sink=hit?(b?[2,4,0,4,8,12,16,19]:[1,0,2,4,6,6,6,6])[f]:0
 const thrust=cast?(b?[0,-1,-2,-3,4,3,1,0]:[0,-1,-2,3,1,0,0,0])[f]:0
 const x=(b?48:16)-thrust, y=(b?39:13)+sink+(walk?Math.abs(stride):cast?thrust:[0,-1,-1,0][f%4])
 const base=b?93:34
 for(const side of [1,-1]){
  const u=x+side*(b?11:4),ankle=(b?48:16)+side*(b?12:4)+stride*side*(b?2:1)
  const v=base-(walk&&side*stride>0?Math.abs(stride):0)
  const w=b?7:2
  poly('K',u-w,y+5,u+w,y+5,ankle+w,v,ankle-w-2,v,ankle-w-2,v-2,ankle-w,v-4)
  l('U',ankle-w,v-2,ankle+w-1,v-2);l('M',ankle-w-1,v-1,ankle,v-1)
  if(b)for(let j=0;j<3;j++)tile(ankle-6+j*4,v-4,['UUd','MMU','SUd'])
 }
 for(const s of [-1,1]){
  const u=x+s*(b?14:5), v=y+(b?19:7),w=b?6:2
  const t=cast&&row==2&&s<0?thrust:0
  const bend=u+s*(b?14:6),end=bend+s*(b?3:1)-t,ey=v+(b?17:6)-Math.abs(t)*(b?4:2)-(cast&&row!=2?Math.abs(thrust)*2:0)+s*stride
  poly('K',u,v-w,bend,v,end+w,ey,end-w,ey,bend-s*w,v+w,u,v+w)
  l('U',u,v,bend,v+1,end,ey-1)
  l('M',u,v-1,bend,v,end+1,ey-2)
  for(const i of [-1,1])l('d',end,ey-2,end+i*w,ey+1,end+i*w,ey+3)
  if(b){l('q',bend+1,v+1,end+1,ey-1);l('d',bend+2,v+2,end+2,ey-1);l('U',bend-1,v+3,end-2,ey);l('S',end-2,ey,end-5,ey+2)}
 }
 const w=b?19:7
 poly('K',x-w,y,x+w,y,x+w-2,y+9,x+w,base-6,x,base-4,x-w-1,base-7,x-w+2,y+8)
 poly('U',x-w+1,y,x+w-1,y,x+w-4,y+8,x+w-2,base-8,x,base-6,x-w+1,base-8,x-w+3,y+8)
 poly('M',x-w+3,y+3,x+2,y+3,x+3,base-9,x-w+2,base-8)
 const slam=b&&row==5?[0,1,2,2,-2,-1,0,0][f]:0
 cap(a,x,y,b?43+slam:13,b?32-slam:10,b)
 const face=y+(b?14:6)
 if(b){
  for(const u of [x-13,x+2]){
   l('d',u,face+3,u+3,face+5,u+8,face+4)
   l('U',u-1,face+6,u+3,face+8,u+7,face+7)
   l('S',u,face+1,u+4,face-1,u+7,face-1)
   if(!hit&&!(row==5&&f>=2&&f<=4))tile(u+2,face+2,['KKKK','KCTK','KcCK','dKKd'])
  }
  l('d',x-8,face+10,x-3,face+12,x+3,face+10)
  for(let i=-3;i<=3;i++){
   const v=base-14-Math.abs(i)*2+stride
   cap(a,x+i*6,v,6,5)
   l('C',x+i*6,v+2,x+i*6-1,v+5)
  }
 }else for(let u of [x-4,x+1])tile(u,face,hit?['kk']:['kk','kW','kk'])
 if(cast&&row!=2)for(let i=0;i<7;i++)a.p(b?'T':'L',(5+i*13+f*3)%a.w,(i*3+9-f+a.h)%a.h)
}
function bug(a,row,f){
 const {l,poly,tile}=a,hit=row==5
 const y=hit?[12,13,15,17,18,18,18,18][f]:[12,11,10,11,12,13,13,12][f]
 const x= row>=2&&!hit?[9,10,11,6,7,8,9,9][f]:9
 const h=hit?2:[8,5,1,5,10,6,-1,4][f]
 const flare=row==3&&f>=2&&f<5
 for(const dir of [-1,1]){
  let u=x+4+dir*(11-Math.abs(h>>1)),v=y-h
  poly('Z',x+3,y,u-2,v,u,v-2,u+2,v-1,u+1,v+2,x+5,y+2)
  l('T',x+4,y-1,u,v-1,u+1,v)
  l('c',x+5,y,u,v+1)
 }
 oval(a,'K',x+9,y+3,7,5)
 oval(a,flare?'W':'F',x+10,y+3,5,4)
 oval(a,flare?'E':'Y',x+11,y+2,4,3)
 l('W',x+10,y+1,x+13,y+1)
 for(let j=0;j<3;j++)l('k',x-1+3*j,y+4,x-3+4*j,y+7-(f+j)%2,x-4+4*j,y+7-(f+j)%2)
 oval(a,'K',x+3,y+1,5,5)
 l('c',x,y-3,x+4,y-3,x+6,y-1)
 l('k',x,y,x-3,y-5,x-5,y-5)
 tile(x-5,y-2,['..kkkk.','.kZcczk','kCczzkk','kTTkYkk','kCckkkk','.kkkkk.'])
 if(flare)for(let i=0;i<4;i++)l('W',x+9+i*2,y-4,x+8+i*3,y-6-i%2)
}
function pike(a,row,f){
 const {l,poly,tile}=a,die=row==6,cast=row>1&&!die
 const coil=[
  [0,1,2,1,0,-1,-2,-1],[0,4,9,5,0,-5,-9,-4],
  [0,-4,-7,-9,9,5,3,0],[0,2,3,4,-3,-2,-1,0],
  [0,3,7,11,-12,-7,-3,0],[0,1,2,3,6,3,1,0],
  [3,1,-5,-3,-1,0,0,0],[0,4,8,-8,-4,0,0,0]]
 const curl=coil[row][f]
 const y=die?34+f:34+Math.round(curl*.32)
 const x=cast?[9,12,14,15,2,4,6,8][f]:9
 const t=34-curl+(die?f:0),u=91-Math.abs(curl)
 const jaw=row==4?0:row==5?[1,4,7,8,8,5,2,1][f]:cast?[1,3,5,9,1,0,0,1][f]:1
 poly('k',u-5,t,u+7,t-10,109,t-13,104,t,109,t+14,u+8,t+10)
 poly('G',u-4,t,u+7,t-8,107,t-11,102,t,107,t+12,u+9,t+9)
 for(let i=-2;i<=2;i++)l('J',u,t,104,t+4*i)
 poly('k',48,y-12,64,y-24,78,y-22,75,y-13,89,t-6,u,t+3,68,y)
 poly('G',51,y-11,65,y-22,76,y-21,74,y-12,84,t-5,74,y-3)
 for(let i=0;i<5;i++)l('J',59+4*i,y-12,65+3*i,y-21)
 poly('k',x,y+1,x+17,y-4,x+26,y-14,51,y-17,67,y-13,u,t-4,u+2,t+5,66,y+12,43,y+17,x+15,y+14,x,y+11+jaw)
 poly('G',x+2,y+2,x+18,y-3,x+26,y-12,51,y-15,67,y-11,u,t-3,u,t+3,65,y+10,43,y+15,x+15,y+12,x+2,y+10+jaw)
 poly('J',x+3,y+3,x+25,y-5,50,y-9,70,y-6,u,t,66,y+8,41,y+13,x+3,y+8+jaw)
 poly('N',x+2,y+8+jaw,41,y+9,66,y+5,u,t+2,65,y+10,43,y+15,x+15,y+12,x+2,y+10+jaw)
 poly('k',x+1,y+5,x+25,y+4,x+1,y+7+jaw)
 for(let i=0;i<5;i++)l('W',x+3+4*i,y+5,x+3+4*i,y+6+(jaw>4?2:0))
 l('D',x+28,y-7,x+32,y+4,x+28,y+10)
 l('N',x+29,y-7,x+33,y+4,x+29,y+10)
 for(let i=0;i<23;i++){
  let X=47+i*13%29,Y=y-8+i*5%14
  l(i%2?'N':'G',X,Y,X+2,Y)
 }
 for(let i=0;i<6;i++)tile(34+5*i,y-18+Math.abs(i-3),['.D.J.','DGJGD','GJGGG'])
 l('q',56,y-10,53,y-5,55,y-3,51,y+4);l('N',57,y-10,54,y-5,56,y-3,52,y+4)
 poly('k',42,y+6,54,y+8,65,y+17-Math.round(curl/2),51,y+15)
 for(let j=0;j<3;j++)l('G',45,y+7,53+j*4,y+15-Math.round(curl/2))
 oval(a,'k',x+21,y-4,5,4);oval(a,die?'D':'N',x+21,y-4,4,3);oval(a,die?'G':'I',x+20,y-4,3,2)
 if(!die)l('W',x+18,y-5,x+20,y-5)
 l('q',x+15,y-6,x+19,y+2)
 for(let i=0;i<5;i++)tile(x+4+i*6,y+11+(i==0?jaw:1),['kHk.','kIk.','kHkH','.kHk'])
}
const preview=newpic(896,810,'37463d')
let top=0
for(let [id,w,h,fn] of [['mushroomer',32,36,mushroom],['firefly',28,26,bug],['boss_pike',112,64,pike],['boss_mushroom',96,96,mushroom]]){
 const big=w>50,sheet=newpic(w*8,h*(big?8:6))
 for(let row=0;row<(big?8:6);row++)for(let f=0;f<8;f++){
  const a=newpic(w,h);fn(a,row,f,big);sheet.blit(a,f*w,row*h)
  let i=[1,2,3].indexOf(row)
  if(i>=0)preview.blit(a,f*112,top+i*h,1)
 }
 top+=h*3;sheet.png(path+'actors/'+id+'.png')
}
const song=newpic(20,20)
oval(song,'k',10,13,4,5);oval(song,'I',10,13,3,4);cap(song,10,9,9,7)
for(let i=0;i<song.data.length;i+=4){
 let v=Math.max(...song.data.slice(i,i+3))
 song.data.fill(v,i,i+3)
}
song.png(path+'props/song_cap.png')
for(let [i,id] of ['scorched_key','violet_spore','amber_light','pike_hook','mother_pearl'].entries()){
 let a=newpic(32,32),{poly,l,tile}=a
 if(!i){
  poly('K',4,24,20,8,24,12,9,27,4,27)
  for(let j of [0,5])poly('k',5+j,24-j,9+j,21-j,14+j,26-j,10+j,29-j)
  l('t',5,25,20,10);l('l',7,24,20,11);l('w',9,24,11,26);l('w',14,19,16,21)
  for(let [r,c] of [[7,'k'],[6,'w'],[5,'F'],[4,'d'],[3,'k']])oval(a,c,21,10,r,r)
  l('W',16,9,18,6,21,5)
 }else if(i==3){
  for(let j=-2;j<=2;j++)l(Math.abs(j)==2?'k':j==0?'I':'H',21+j,7,21+j,21,17+j,26,11+j,26,8+j,22,8+j,15)
  poly('k',5,19,9,11,13,19);l('I',8,17,9,14,11,17)
  oval(a,'k',21,7,5,4);oval(a,'g',21,7,4,3);oval(a,'d',21,7,2,2)
  l('N',20,14,16,12,15,7);l('G',18,13,16,19)
 }else{
  const colors=i==1?'KpPVBL':i==2?'kdwFYW':'kzZcCT'
  for(let j=0;j<6;j++)oval(a,colors[j],16-Math.floor(j/2),17-j,11-j,11-j)
  tile(9,10,['..WW','.WEW','WEW.','WW..'])
  if(i==1)for(let j=0;j<7;j++)oval(a,'L',4+(j*7)%25,3+(j*11)%26,1,1)
  if(i==2)for(let j of [0,1,2])l('d',15+j,16,11,12,11,18,16,21,20,17,20,11,17,15)
  if(i==4)for(let j=0;j<4;j++)l('T',15,21,10+j*4,24,7+j*6,28)
 }
 preview.blit(a,i*110,top,2);a.png(path+'redesign/items/'+id+'.png')
}
const young=newpic(320,144)
for(let row=0;row<6;row++)for(let f=0;f<8;f++){
 const a=newpic(40,24),{poly,l,tile}=a
 const d=row===5?Math.min(f,5):row===1?[0,3,5,2,0,-3,-5,-2][f]:[0,1,2,1,0,-1,-2,-1][f]
 const x=row>=2&&row<5?[5,6,8,1,3,4,5,5][f]:5,y=12+Math.round(d/2)
 poly('k',25,y,37,6-d,35,12-d,37,18-d)
 poly('J',27,y,36,8-d,34,12-d,36,16-d)
 poly('k',x,y,x+9,y-6,21,y-6,31,12-d,20,y+6,x+1,y+4)
 poly('G',x+2,y+1,x+9,y-5,21,y-5,30,12-d,20,y+5,x+2,y+3)
 poly('N',x+2,y+2,20,y+2,28,12-d,20,y+5,x+2,y+3)
 tile(x+6,y-4,['.kkk.','kYNJk','kWkkk','.kkk.'])
 for(let i=0;i<4;i++)l('J',17+i*2,y-2,16+i*2,y)
 l('k',x,y+2,x+6,y+2)
 young.blit(a,f*40,row*24)
 if(row==1)preview.blit(a,112*f,765,1)
}
young.png(path+'actors/pike_fry.png')
preview.png('art/native-production/grove/poses.png')
