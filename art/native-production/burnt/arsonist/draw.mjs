// Scorched Ward • original 64×72 pixel animation. Node 22+.
import {canvas} from './px.mjs';
import {keys} from './keys.mjs';
import {fileURLToPath} from 'node:url';
const out=fileURLToPath(new URL('../../../../assets/custom/actors/',import.meta.url));
const round=Math.round;
const bottles=[[
      '.....tk....','....kgwk...','....oIHk...','...kHlsAk..','..kIAYFFsk.',
      '.kHEFWWYFak','.kIFYWYFfak','.kHFYYFfRsk','..kaFffRsk.','...kAHjak..','....kkko...'],
 ['...........','...kkkk..tk','..kIHHlkgwk','.kHEYFWHHk.','kIAYWYFsk..','kAFYWFfrk..','kHFYYFfRk..','kaFffRrsk..','.kaAwask...','..kkkkk....','...........'],
 ['...........','...kkkkk...','..kIEHYHk..','.kIoAYYYsk.','.kHFFWYFsk.','.kaFYYFFrk.','.kaAFffRsak', '...kkHHkk..','.....Hwk...','.....kgk...','......k....'],
 ['...........','...kkk.....','..kIHHkk...','.kEAYFfrk..','.kIYWYYFRk.','.kaFYWWFsk.','.krFFYFFHk.','..kkRFrsAHk','....kkk.kgt','.........kb','...........']]
const sheet=canvas(512,576), fires=canvas(512,576);
const poses=keys.map((row,r)=>row.map((v,f)=>draw(r,f,v)));
function draw(r,f,[x,y,b,c,legs,torch,hand,tx,ty]){
 const img=canvas(),fx=canvas();
 const {p,l,poly:P,tile}=img;
 const fallen=r==6&&f>=6, hurt=r==6, lifted=r==5&&f>=2&&f<=6||r==7&&f>=3&&f<=4;
 const [ex,ey,hx,hy,ax,ay]=torch,[ax2,ay2,wx,wy]=hand;
 const [kx,ky,fx1,fy1,nx,ny,fx2,fy2]=legs;
 // At the ground the front boot rolls onto the toe at the end of support.
 function leg(u,v,j,k,a,h,front){
  P('k',u-4,v-1,u+3,v,j+3,k,a+2,h-4,a+2,h,a-6,h,a-6,h-2,a-3,h-5,j-3,k);
  P(front?'s':'j',u-3,v,u+2,v,j+2,k,j,k+3,j-2,k);
  l('m',u-2,v,j-2,k-1,j,k-1);
  P('b',j-2,k+1,j+2,k,a+1,h-3,a+1,h-1,a-5,h-1,a-4,h-2,a-2,h-4);
  l(front?'w':'d',j-2,k+1,a-2,h-3,a-4,h-2,a-2,h-2);
  l(front?'t':'w',j-2,k+1,j,k+1);l('d',j-1,k+3,j+1,k+3);
  if(h-k>=8){
   l('d',a+1,h-4,a+1,h-2);l('w',a-2,h-4,a,h-4);
   p('t',a-2,h-4);l('d',a-5,h-2,a-3,h-2);p('w',a-4,h-2)
  }
  l('k',a-6,h,a+2,h);
 }
 function shaft(u,v,j,k,col='t'){
  const side=Math.abs(j-u)>Math.abs(k-v);
  const dx=side?0:1,dy=side?1:0;
  l('k',u+dx,v+dy,j+dx,k+dy);l('b',u-dx,v-dy,j-dx,k-dy);
  l('w',u,v,j,k);l(col,u-dx,v-dy,round((j+u)/2)-dx,round((v+k)/2)-dy)
 }
 function basket(a,h,lit){
  tile(a-3,h-4,lit?[
   '..RRR..','.fYYFf.','oFwYtRo','otfftbo','.wttwb.','.obdbo.','..gto..','..bbk..'
  ]:[
   '..ooo..','.mhhmo.','oigsqso','owttwdo','.Awddo.','.ksamo.','..wtk..','..bbk..'
  ])
 }
 function flame(dst,a,h,v){
  let fire=[
   ['.....R...','....Rf...','....F...r','..rfFf..r','.rfFYF.fr','.fFYWWFF.','rfWYWWYf.','.FYWWYF..','..fYYF...'],
   ['...f.....','...Rf....','.r..FF...','.f..FYf..','rFffYYfR.','.FFYYYFF.','.fYWYWYf.','..FWWWF..','...FYF...'],
   ['......r..','.....rf..','..R.fF...','..FfF....','..FYFf.R.','.fYFYFfF.','.FYWWYYf.','.fYWYWF..','..fFYF...'],
   ['...R.....','....f....','....Fr.f.','..r.FF.R.','..FFYYff.','.fFYYFYf.','.FYWWYYF.','..FWWYF..','...FYF...']
  ][v%4]
  dst.tile(a-4,h-8,fire)
 }
 // The sleeve edge and bent cuff follow the elbow, not a rotated limb.
 function sleeve(a,h,j,k,u,v,front){
  const up=v<k-3, side=Math.abs(v-k)<Math.abs(u-j);
  const back=front?'s':'j',top=front?'h':'m';
  const arm=(a,h,j,k,r,z,col)=>{
   const vertical=Math.abs(k-h)>Math.abs(j-a);
   if(vertical)P(col,a-r,h,a+r,h,j+z,k,j-z,k);
   else P(col,a,h-r,a,h+r,j,k+z,j,k-z)
  }
  arm(a,h,j,k,4,3,'k');arm(j,k,u,v,3,2,'k');
  P('k',j-3,k-2,j-1,k-3,j+2,k-3,j+3,k,j+2,k+3,j-2,k+3,j-3,k+1);
  arm(a,h,j,k,3,2,back);
  l(top,a-2,h-2,j-2,k-1);l('j',a+1,h+1,j+1,k+2);
  arm(j,k,u,v,2,1,'d');
  if(side){
   l('t',j,k-2,u,v-1);l('w',j,k-1,u,v);
   l('b',j,k+1,u,v+1);l('g',j,k-2,j,k);l('k',j,k+1,j,k+2);
  }else{
   l('w',j-1,k,u-1,v);l('b',j+1,k,u+1,v);
   l('t',j-2,k,j+1,k);l('g',j-2,k,j-1,k);
   l('k',j-1,k+(up?-3:3),j+1,k+(up?-3:3))
  }
  if(!front){
   // Mottled orange bounced light along the gauntlet.
   l('w',j-2,k-2,u-2,v-1);l('s',a-2,h-2,j-1,k-2);p('n',u-2,v)
  }
  if(front){
   P('k',a-4,h-3,a,h-5,a+3,h-4,a+5,h-1,a+5,h+2,a+1,h+4,a-4,h+2);
   P('s',a-3,h-3,a,h-4,a+3,h-3,a+4,h,a+2,h+2,a-3,h+1);
   l('m',a-3,h-3,a+1,h-4,a+3,h-2,a+3,h-1);
   l('h',a-3,h-2,a-1,h-3,a+1,h-3);l('w',a-3,h+1,a+1,h+2,a+4,h);
   p('g',a-2,h+1)
  }
 }
 function glove(u,v,open){
  tile(u-3,v-2,open?[
   'k..k..k','dk.ko.b','owbd.wk','.dwddbo','.owwbo.','..oko..'
  ]:['.okkk.','odwdbo','otwwbo','odddko','.okkko'])
 }
 function brand(){
  const ox=hx+round((hx-ax)*0.4),oy=hy+round((hy-ay)*0.4)
  shaft(ax,ay,ox,oy);basket(ax,ay,!fallen);
  if(hurt&&f>=5){
   if(f==5) flame(img,ax,ay-3,0)
   else if(f==6)tile(ax-2,ay-6,['..f..','.fF..','rFYF.','.fR..'])
   else l('f',ax-1,ay-3,ax+1,ay-3)
  }else{
   // The torch stays clear of the border even at the summit of the arc.
   let top=Math.max(9,ay-3)
   if(ay<=12){
    if(ay<10) l('Y',ax,1,ax,ay-4);
    tile(ax-3,Math.max(1,ay-9),['..rfr..','.rfYFr.','fFYWWF.','.FYWYF.','..YYF..'])
   }else flame(img,ax,top,f+r)
  }
  if(!fallen)glove(hx,hy)
 }
 // Rear side: spare tarred torches bound in two loops. 
 function pack(){
  const a=x+11,h=y-9;
  for(let [u,v,j,k] of [[a-1,h-5,b+2,c-3],[a+6,h-7,b+5,c-4],[a+11,h,b+6,c-1]]){
    shaft(u,v,j,k);basket(u,v,false)
  }
  P('b',a-4,h+3,a+9,h+6,a+7,h+11,a-6,h+8);
  l('t',a-4,h+4,a+8,h+7);l('w',a-4,h+7,a+6,h+10)
 }
 function hem(){
  const u=tx,v=ty;
  // Ragged cloth and inverted pleats. Left and right tails have independent breaks.
  P('k',x+4,y-4,x+12,y+1,u-5,v-10,u,v-3,u-3,v-4,u-1,v+1,u-8,v-2,u-10,v+1,u-12,v-1,u-16,v+2,b-8,c+13,b-10,c+7,x-8,y+4);
  P('j',x+6,y-3,x+11,y+2,u-7,v-11,u-2,v-5,u-8,v-7,u-4,v-2,u-10,v-5,u-11,v-1,u-15,v-4,b+1,c+11,b-8,c+8,x-6,y+6);
  P('s',x+8,y+1,x+11,y+5,u-8,v-12,u-5,v-7,u-12,v-13,b+5,c);
  l('m',x+11,y+4,u-7,v-12,u-4,v-6);
  P('o',b,c-2,b+4,c-5,u-7,v-3,u-14,v-6,b+1,c+8);
  l('v',u-4,v-2,u-7,v-4,u-8,v-3);l('r',u-10,v-1,u-10,v-4,u-12,v-6);
  p('f',u-11,v-4);p('R',u-6,v-3);
 }
 function body(){
  P('k',x-8,y+2,x+6,y+1,b+7,c-1,b+5,c+4,b+1,c+10,b-2,c+7,b-6,c+12,b-10,c+10,b-9,c+3,b-7,c-2);
  P('s',x-7,y+3,x+4,y+3,b+4,c,b-5,c,b-6,c-5);
  P('j',x-2,y+3,x+5,y+5,b+6,c-2,b,c+3);
  P('m',x-7,y+4,x-5,y+4,b-4,c-5,b-6,c-4);
  P('j',b-6,c,b+5,c,b+1,c+8,b-2,c+4,b-6,c+10,b-9,c+10);
  P('s',b-6,c+1,b-3,c+2,b-7,c+9,b-9,c+9);
  l('r',b-8,c+9,b-6,c+8,b-5,c+5);p('f',b-7,c+8)
  // cross-body strap, square buckle, second strap and pouch
  l('k',x+4,y+5,b-5,c-1);l('d',x+3,y+5,b-6,c-1);l('t',x+2,y+5,b-7,c-1);
  P('k',b-7,c-3,b+5,c-3,b+5,c+1,b-7,c+1)
  l('w',b-6,c-2,b+4,c-2);l('d',b-7,c-1,b+5,c-1);
  tile(b-6,c-2,['glgt','tbkg','wgtb'])
  tile(b+1,c-1,['.kkk.','otwwk','owgdko','obddko','.kbbo.'])
  // ember red cowl, vent folds and the hanging front panels
  P('k',x-9,y,x-5,y-4,x+6,y-5,x+10,y-1,x+11,y+5,x+5,y+3,x-3,y+10,x-9,y+6)
  P('v',x-8,y,x,y-4,x+6,y-4,x+9,y+1,x+5,y+1,x-3,y+8,x-8,y+5)
  P('r',x-7,y,x+5,y-3,x+7,y,x-3,y+6,x-7,y+4)
  l('n',x-7,y+1,x-4,y+3,x+3,y+1);l('w',x-6,y+5,x-3,y+7,x+2,y+4)
  tile(x-3,y+4,['.gb.','glto','.tb.'])
 }

 function hood(){
  // Offset face underneath a raised seam. White eye sockets stay readable at 1:1.
  const u=x-11,h=y-18;
  tile(u,h,[
   '.......kkkkkkk.......',
   '.....kkhmmmmsjkk.....',
   '....khhhmmsmmssjkk...',
   '...khhmmssjmsssjook..',
   '..kimmsssjjsmmssjok..',
   '..khmssjjoojsmmsjjok.',
   '.khhmsjokkkkosmssjok.',
   '.kimsokxxxxkkojmsjok.',
   'khmskxkooxxxxkosmsjok',
   'kmrkxkbxxxokxxkomsjok',
   'ksrkxxxxxxbkxxkosjjok',
   'kojkxxxxxxxkxkoxsjjok',
   'kooxxoxxxxkxkoxjsjokk',
   '.kkbdxxxxbxkdojssjok.',
   '..kowbbxkxkvojmsjok..',
   '...kdddddvvrsmsjokk..',
   '...kkrrrRrrqssjok....',
   '....kqwrvqssjjok.....',
   '.....kkksssook.......',
   '........kkk..........'])
  if(!hurt||f<4){
   const eye=lifted||r==7&&f==3?9:10;
   l('I',u+4,h+eye,u+4,h+eye+1);
   l('E',u+8,h+eye+1,u+10,h+eye);p('E',u+9,h+eye+1)
   if(lifted){p('E',u+4,h+eye);p('W',u+8,h+eye)}
  }
  if(hurt&&f>=4)l('d',u+8,h+11,u+10,h+11);
  // reflected light on the edge nearest the flame
  if(ax<x&&ay<y+8){
    l('n',u+1,h+8,u+4,h+4,u+6,h+3);p('t',u+2,h+7);p('q',u+3,h+11)
  }
 }
 function collapse(){
   for(let [i,z] of [[2,1],[8,0],[14,2]]){
    shaft(11+i,48+z,37+i,63);basket(11+i,48+z,false)
   }
   P('k',13,60,24,54,37,56,46,60,57,67,57,69,47,68,46,70,27,70,17,68);
   P('j',18,59,27,55,36,57,44,60,54,67,43,64,45,68,27,67);
   P('s',20,59,26,56,35,58,46,63,33,61,27,63);
   l('m',22,57,27,56,34,58);l('w',31,57,33,63,32,68);
   l('r',43,61,49,66,52,66);p('R',48,65);
   P('b',16,60,26,59,23,66,18,67)
   sleeve(23,y,28,66,19,69,true);glove(19,69);
   const h=y-9;
   tile(5,h,[
    '......kkkkk....','....kkhmmsskk..','...khhmmssssjk.',
    '..khmmssjjjssk.','.khmmssjjoojsjk','.kmmssjooojssjk',
    'ksmmsjjokkkosjk','ksssjjokxkkosjk','kqssjokxxkxrjk.',
    'ksjjokxkkxvvvk.','koookxbddvrrok.','.kkbddrrrvvok..',
    '..kkssjjookk...','....kkkkkk.....'])
   brand();
 }
 if(fallen){
   leg(b+3,c,nx,ny,fx2,fy2,true);collapse()
 }else{
   leg(b-4,c,kx,ky,fx1,fy1,false);leg(b+2,c,nx,ny,fx2,fy2,true)
   hem();pack()
   sleeve(x-6,y+3,ex,ey,hx,hy,false);
   body();
   const over=r==4&&f>=4&&f<=5;
   brand()
   hood()
   if(r==2&&f==3)brand()
   sleeve(x+7,y+3,ax2,ay2,wx,wy,true)
   if(r==4&&f<=3){
    tile(wx-5,wy-10,bottles[0])
   }
   glove(wx,wy,lifted||over&&f==4)
   // Small separate fire layer only on the frayed edge of the cape.
   if(!hurt){
    let n=(f+r)%4;

    fx.l('r',tx-14,ty-4,tx-10,ty-1,tx-9,ty-3,tx-5,ty-2,tx-5,ty-4);
    fx.l('F',tx-10,ty-2,tx-7,ty-5);
    flame(fx,tx-5,ty-4,n);
    fx.tile(tx-15,ty-6-n,['.R..','.f..','.FF.','rYFr','fYFF','.fR.']);
    fx.p('Y',tx-4,ty-15+n);
    fx.p('f',tx-8,ty-10-n);
    fx.p('F',tx-2,ty-14-n)
   }
 }
 sheet.blit(img,f*64,r*72);fires.blit(fx,f*64,r*72);
 return [img,fx];
}
// Three short streaks on unused cells of the effect sheet, behind the torch.
// Attack 0 travels over the head to the left. Attack 1 plants the torch.
const arc=canvas()
arc.poly('R',3,24,4,16,8,10,16,6,24,5,15,8,10,14,7,20,5,24)
arc.poly('F',3,21,5,15,8,12,12,10,8,15,6,22)
arc.l('Y',4,22,6,16,8,14)
arc.l('f',18,4,26,3,33,4)
arc.l('F',12,7,14,6)
arc.p('F',10,6);arc.p('Y',15,11);arc.p('f',2,13)
fires.blit(arc,4*64,0)
const sweep=canvas()
sweep.poly('R',4,55,1,46,2,32,4,27,3,42,6,52)
sweep.poly('F',3,52,2,42,4,48,6,53)
sweep.l('f',6,43,6,39);sweep.p('Y',4,50);sweep.p('R',5,33)
fires.blit(sweep,5*64,0)
const slam=canvas()
slam.poly('R',8,68,4,54,5,36,9,19,7,40,9,58)
slam.poly('f',7,63,5,53,6,41,9,60)
slam.l('Y',7,56,8,63);slam.l('F',4,40,4,46);slam.p('F',3,31);slam.p('R',3,56)
fires.blit(slam,6*64,0)
const preview=canvas(8*64*3,8*72*3,'84735d');
for(let r=0;r<8;r++)for(let f=0;f<poses[r].length;f++){
  const [body,fx]=poses[r][f];
  if(r===2&&f===4)preview.blit(arc,f*192,r*216,3)
  if(r===2&&f===5)preview.blit(sweep,f*192,r*216,3)
  if(r===3&&f===4)preview.blit(slam,f*192,r*216,3)
  preview.blit(body,f*192,r*216,3);
  if(r==7||r==5)preview.blit(fx,f*192,r*216,3)
}
preview.png(process.env.TEMP+'/arsonist-review.png');
if(process.argv.includes('--install')){
 const bottle=canvas(44,11)
 bottles.forEach((cel,i)=>bottle.tile(i*11,0,cel));bottle.png(out+'arsonist_bottle.png')
 sheet.png(out+'boss_arsonist.png');fires.png(out+'boss_arsonist_embers.png')
}
