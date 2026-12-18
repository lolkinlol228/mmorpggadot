import {canvas} from '../burnt/arsonist/px.mjs'
import {fileURLToPath} from 'node:url'
const dir=fileURLToPath(new URL('../../../assets/custom/props/',import.meta.url))
const ink={k:'191822',d:'2c2935',b:'44414e',s:'64606b',m:'89838a',h:'b5aaa0',
 a:'482d2c',o:'77462e',w:'a36336',c:'cd8743',g:'e8af59',y:'ffdc87',i:'fff6c6',
 r:'772e39',t:'be3937',u:'fa7951',j:'273745',v:'33516a',x:'437590',p:'68b6c6'}
const art=(w,h)=>canvas(w,h,null,ink)
const stand=art(24,32),bells=art(7*24,32),levers=art(3*22,24),channel=art(34,82)
stand.tile(1,2,[
 '...kkk.............','..kmssk............','.kkbbbkkkkkkkkkkk..',
 'kmhmmmmmmmmmmmmsbk.','kscccwwwwwwwwoossk.','kboooooooooooaabbk.',
 '.kkdsbkkkkkkaakkk..','..kwoakkok..kbk....','..kcoakok...ksk....',
 '..kcowok....kkk....','..kcook............','..kwoak............',
 '..kwoak............','..kcoak............','..kcoak............',
 '..kwoak............','..kwoak............','..kwoak............',
 '..kwoak............','..kwoak............','..kwoak............',
 '.kkbbdkk...........','.kmhmsbk...........','..kssbk............',
 '.kkbbdkk...........','kmhmmmssk..........','kssbsbbbk..........',
 '.kbbdddkk..........','..kkkkk............'])
// Each row defines the left and right edge of the casting at this angle.
// The lip and the loose clapper have separate keys.
const shapes=[
 [[-2,2],[-3,3],[-4,4],[-4,4],[-4,4],[-4,4],[-5,5],[-6,6]],
 [[-2,2],[-3,3],[-4,4],[-4,4],[-3,5],[-3,5],[-4,6],[-5,7]],
 [[-2,2],[-3,4],[-3,5],[-3,5],[-3,5],[-2,6],[-3,7],[-4,6]],
 [[-2,2],[-3,4],[-3,5],[-2,6],[-2,6],[-1,7],[-2,7],[-2,6]]]
for(let frame=-3;frame<=3;frame++)for(let flash=0;flash<2;flash++){
 const a=art(24,16),{l,p,tile}=a
 const sign=frame<0?-1:1,n=Math.abs(frame),x=12
 tile(10,0,['.kkk.','kcgok','.kok.'])
 shapes[n].forEach(([left,right],i)=>{
  let lo=x+(sign==1?left:-right),hi=x+(sign==1?right:-left),y=i+3
  l('k',lo,y,hi,y);l(flash?'y':'c',lo+1,y,hi-1,y)
  l(flash?'c':'o',hi-1,y,hi-1,y)
  if(i>0)l(flash?'i':'y',lo+2,y,lo+3,y)
  if(i==3)l(flash?'g':'w',lo+1,y,hi-1,y)
 })
 const dx=[0,1,2,4][n]*sign,cy=10
 for(let i=-6;i<=6;i++){
  let pos=x+dx+i,y=cy-Math.round(i*frame/8)
  if(y<10 && Math.abs(i)<6)l('k',pos,y, pos,10)
  l('k',pos,y-1,pos,y+2)
  if(Math.abs(i)<6){p(flash?'i':i<1?'y':'g',pos,y);p('o',pos,y+1)}
 }
 tile(x+dx-1-sign*[0,1,2,2][n],cy+2,['kkk','kgk','.k.'])
 bells.blit(a,(frame+3)*24,flash*16)
}
for(let dir=-1;dir<=1;dir++){
 const a=art(22,24),{tile,l}=a
 tile(2,14,[
 '....kkkkkkkkkk....','..kkhmssssssmbkk..','.kmmsbbbbbbbbbsbk.',
 'khmsbdddddddddbsbk','ksbbbssssssssbbbbk','kbbkggkbbbbkggkddk',
 'kddkookddddkookddk','.kbbbbbbbbbbbbddk.','..kkkkkkkkkkkkkk..'])
 const x=11+dir*6,y=dir===0?2:4
 for(let j=-2;j<=2;j++)l(['k','h','s','b','k'][j+2],11+j,16,x+j,y+2)
 tile(x-4,y-2,['..kkkkk..','.kuuuutk.','kuyuttttk','kttttttrk','.krrrrrk.','..kkkkk..'])
 tile(7,12,['..kkkk..','.kmsbbk.','kskggkbk','kbkcokdk','.kbdddk.','..kkkk..'])
 levers.blit(a,(dir+1)*22,0)
}
{
 const {l,tile,p,poly:P}=channel
 P('k',1,4,4,1,29,1,32,4,32,77,29,80,4,80,1,77)
 for(let y=3;y<78;y++)l('d',2,y,31,y)
 for(let x of [2,28]){
  for(let y=4;y<76;y+=12){
   for(let j=0;j<4;j++)l(['m','s','s','b'][j],x+j,y,x+j,y+10)
   l('h',x,y,x+2,y);p('b',x+1,y+10)
  }
 }
 for(let y of [2,75]){
  for(let i=0;i<4;i++)l(['m','s','b','d'][i],4,y+i,29,y+i)
  for(let x of [3,26])tile(x,y,['ksssk','shmsb','sbsbb','kbbdk'])
  l('b',16,y,16,y+2)
 }
 for(let y=6;y<76;y++){
  l(y%9===0?'k':'d',6,y,27,y)
  l('k',6,y,7,y);l('j',8,y,8,y)
  if(y%9!==0)p('k',y%18<9?14:21,y)
 }
 for(let y of [6,41])tile(27,y-1,['kkk...','kgyggk','koowwk','.kkk..'])
 l('v',6,6,26,6);l('j',7,7,26,7);l('v',10,7,10,9)
}
const preview=canvas(800,520,'393344')
for(const [name,img,x,y] of [['bell_post',stand,20,24],['mine_bells',bells,122,24],['mine_levers',levers,156,230],['mine_trough',channel,478,170]]){
 preview.blit(img,x,y,4)
 if(process.argv.includes('--install'))img.png(dir+name+'.png')
}
preview.png(process.env.TEMP+'/mine-props.png')
