import {canvas} from '../burnt/arsonist/px.mjs'
import {fileURLToPath} from 'node:url'
const colors={
 k:'1a222c',d:'2c3547',b:'3e5268',c:'57768c',s:'7899a9',h:'a3bbbe',w:'d8dfcf',
 n:'453134',r:'824039',o:'b65634',g:'eb963c',y:'ffdd86',i:'fff4b4',
 z:'162c34',a:'19404b',e:'1c6266',t:'2e8981',u:'52b399',l:'92d9b1',m:'d2dc9b',
 q:'386789',v:'52b0cf',f:'94dfef',p:'e6fcff'
}
const root=fileURLToPath(new URL('../../../assets/custom/actors/',import.meta.url))
const blank=(x,y)=>canvas(x,y,null,colors)
const cr=blank(288,156),sn=blank(320,144),preview=canvas(1280,1200,'63594c')
function draw(out,row,col,img){
 out.blit(img,col*img.w,row*img.h)
 preview.blit(img,col*160,(out===sn?624:0)+row*img.h*4,4)
}
// Height of carapace, elbow, hinge and aperture of the crusher, small claw.
const crab=[
 [[0,16,19,10,17,1,8,13],[-1,16,18,10,16,1,8,12],[-1,16,18,10,16,2,8,12],[0,16,19,10,17,2,8,13]],
 [[0,16,19,10,17,1,8,13],[1,17,19,11,18,1,8,14],[0,18,18,12,17,2,8,13],[-1,17,17,11,16,2,8,12],[0,16,18,10,16,2,8,13],[1,15,19,9,17,2,8,14],[0,15,19,9,17,1,8,13],[-1,15,18,9,16,1,8,12]],
 [[1,18,20,12,18,2,7,14],[0,20,19,14,16,3,7,12],[-1,20,18,15,14,4,8,12],[1,13,17,7,16,0,7,13],[1,14,19,8,18,0,7,14],[0,15,19,10,18,1,8,13]],
 [[2,18,20,13,19,1,9,15],[0,19,18,14,16,2,8,12],[-2,17,17,12,14,4,6,10],[0,13,16,7,13,0,6,13],[2,13,19,7,18,0,8,15],[1,16,19,10,18,1,8,14]],
 [[1,16,18,10,14,5,8,14],[2,15,17,10,13,5,9,15],[1,15,16,10,12,5,9,14],[0,13,16,7,14,0,6,11],[1,14,19,8,17,0,7,14],[0,16,19,10,18,1,8,13]],
 [[-1,20,18,14,15,3,9,12],[1,18,20,13,19,2,8,14],[3,17,21,11,20,1,8,17],[5,16,22,10,21,0,7,19],[6,15,22,9,22,0,7,20]]
]
const guard=[
 '....kkk.....','...kschk....','..kscbck....','..kcbdbk.kk.',
 '.khcbdbkkck.','.kscbkbksck.','khsbbkcscbk.','kscbbbcbbdk.',
 'ksccbcbbbdk.','kcbccbbbddk.','kbbbcbbbdk..','.kbbbdddk...',
 '..kddddk....','...kkkk.....']
for(let r=0;r<6;r++)crab[r].forEach(([y,ex,ey,x,v,j,u,h],f)=>{
 const a=blank(36,26),{l,p,poly:P,tile}=a
 const dying=r==5&&f>1
 // Alternating tripods. The far row disappears under the leading rim.
 for(let i=0;i<6;i++){
  let m=(f+(i%2)*4)%8
  let dx=r==1?[-4,-1,2,4,3,1,-1,-3][m]:0
  let leg=i%3, side=i<3?-1:1
  let root=side<0?14+3*leg:26-leg*2
  let tip=side<0?5+6*leg:31-4*leg
  let ground=25-(2-leg)-(r==1?[0,0,0,0,2,4,4,2][m]:0)
  tip+=dx
  if(dying){tip-=side*f;ground=25}
  let knee=tip-side*2, ky=ground-7+Math.min(y,3)
  P('k',root,14+y,knee,ky-2,knee+side*2,ky,tip,ground,tip-side,ground,tip-side*3,ky+2,root,20+y)
  l('b',root,16+y,knee,ky,knee+side,ky+2,tip-side,ground-2)
  l('s',knee-side*2,ky,knee,ky-1);p('o',knee,ky+1)
 }
 tile(u-5,h-3,['...kkk..','.kkhsck.','kshbbckk','.kkkbcbd','ksccbdkk','.kkkkk..'])
 tile(9,4+y,[
 '.......kkkkkkk........',
 '....kkkshhhssckkk.....',
 '...khhscscsccsccckk...',
 '.kkssccccbccscbbbbck..',
 'khscbcccsccbbbbbbbckk.',
 '.kcbbbccbbbbdcbbbdbbk.',
 'kcbddbbbbbdddbdddbbdkk',
 '.kdddkkdddkddbbddbckk.',
 '.kkkkbbkkkddbbcccbk...',
 '..krrooccbbchsbbdk....',
 '...knroooocbbbbdk.....',
 '....kkrrnnnnddkk......',
 '......kkkkkkkk........'])
 tile(20,2+y,['..kkk....','..kwhk.kk','.khgskkwh','kkcsckksc','khskkdbkk','.kkdbb...'])
 tile(10,8+y,dying?['.kkk..kkk.','kdddkdddbk','.kkk.kkkk.']:['.kkk..kkkk.','kgyikkyigk.','kkgkkkggkk.','.kkk..kkk..'])
 P('k',23,15+y,22,20+y,ex,ey+3,x,v+3,x,v-1,ex,ey-3)
 l('b',21,17+y,ex,ey,x,v);l('s',21,16+y,ex,ey-1,x,v-1)
 tile(ex-2,ey-2,['.kkk.','kshbk','kcbbk','.kdk.'])
 if(j==5)tile(x-5,v-7,guard)
 else{
  // Two hooked jaws and a rust-coloured hinge.
  const t=v-2-j
  P('k',x-7,t+1,x-5,t-2,x-1,t-2,x+4,v-3,x+5,v+1,x+3,v+3,x-4,v+3,x-7,v+1,x-5,v,x-1,v,x-2,t+1)
  P('c',x-6,t,x-4,t-1,x-1,t-1,x+3,v-2,x+1,v-1,x-2,t)
  l('h',x-5,t-1,x-2,t-1);p('w',x-6,t)
  l('s',x-6,v+1,x-2,v+1,x,v);l('b',x-4,v+2,x+2,v+2)
  tile(x-1,v-2,['cccbk','scssdk','bbogbk','bbrrbk','.dddk'])
 }
 draw(cr,r,f,a)
})

// Nose, crest height, jaw pose, throat, keel, rear bend and taper.
const snake=[
 [[6,3,0,17,12,16,20,26,17,35,19],[6,2,0,17,11,16,20,26,17,36,18],[6,2,1,17,11,16,20,26,17,36,17],[6,3,0,17,12,16,20,26,17,35,18]],
 [[5,4,0,16,13,14,20,24,16,35,20],[5,3,0,17,12,15,20,26,16,36,18],[6,2,0,18,12,17,20,28,16,37,16],[7,2,0,19,12,19,20,30,17,36,14],[7,3,0,19,13,21,19,29,20,35,14],[7,4,0,18,14,22,17,28,20,35,16],[6,5,0,16,15,21,16,26,20,35,18],[5,5,0,15,15,17,19,24,18,35,20]],
 [[8,3,0,18,12,16,20,26,17,35,19],[10,2,1,21,12,17,20,27,17,34,18],[12,1,2,23,12,18,20,28,17,34,16],[1,8,2,14,15,20,20,28,18,37,16],[2,9,0,14,16,19,20,27,17,37,17],[4,5,0,16,13,17,20,26,17,36,19]],
 [[9,5,0,20,14,17,20,27,17,35,17],[13,6,1,24,15,17,20,27,17,33,14],[15,5,2,26,14,18,20,28,17,33,13],[0,6,2,14,12,23,15,30,20,38,18],[1,7,0,15,14,21,18,29,20,37,19],[4,6,0,16,14,18,20,27,18,36,19]],
 [[6,3,0,17,12,16,20,26,17,35,19],[7,2,0,18,11,16,20,26,17,36,18],[8,0,1,19,10,16,20,26,17,36,16],[4,2,2,16,12,16,20,26,17,36,17],[7,1,1,18,11,16,20,26,17,36,18],[7,2,0,17,12,16,20,26,17,35,19]],
 [[10,4,1,22,13,17,20,26,17,35,16],[7,2,2,18,12,17,20,26,17,35,16],[5,8,3,17,16,17,20,26,17,35,18],[4,12,3,15,19,18,20,27,18,35,20],[3,13,3,14,20,19,20,28,19,36,21]],
 [[6,10,0,18,17,19,20,26,16,35,17],[8,17,3,18,21,20,21,27,18,34,13],null,[9,0,2,20,10,18,20,25,20,33,20],[6,1,1,17,11,16,20,26,18,35,20],[5,3,0,16,12,16,20,26,17,35,19]]
]
snake.forEach((row,r)=>row.forEach((pose,f)=>{
 const a=blank(40,24),{tile,l,p,poly:P}=a
 if(pose){
  let [x,y,j,n,h,b,g,c,d,t,v]=pose
  const path=[[t,v,1],[t-4,v+1,2],[c,d,3],[b,g,3],[n,h,3],[x+8,y+6,3]]
  // Fin follows the crest of the last bend.
  if(j!=3 && !(r==6&&f<3)){
   tile(c-3,d-6,['......zz','....zzuz','..zzlutz','.zutuaz.','zeteaz..'])
  }
  for(const rim of [true,false])for(let i=1;i<path.length;i++){
   const [x0,y0,r0]=path[i-1],[x1,y1,r1]=path[i],len=Math.max(Math.abs(x1-x0),Math.abs(y1-y0),1)
   for(let k=0;k<=len;k++){
    let u=Math.round(x0+(x1-x0)*k/len),w=Math.round(y0+(y1-y0)*k/len),rad=Math.round(r0+(r1-r0)*k/len)
    for(let dy=-rad;dy<=rad;dy++)for(let dx=-rad;dx<=rad;dx++){
     let dist=dx*dx+dy*dy
     if(dist>rad*rad+1||!rim&&dist>(rad-.8)**2)continue
     let band=(u+w)%7<2
     p(rim?'z':dy==rad-1||i>=4&&dx==-2?'m':dy<0?(band?'t':'u'):band?'a':'e',u+dx,w+dy)
    }
   }
  }
  if(j!=3)tile(x+3,y,['.......zzz','.....zzluz','...zzutuz','..zltatz','..zeeez','..zaaz'])
  tile(x,y+2,['....zzzzzz','..zzuluttaz','.zluuutttezz','zuttezzzaeuz','zezatyyzteaz','zaeetzgzeaz','zzzzzzzzaz'])
  if(j==3)l('a',x+5,y+6,x+6,y+6)
  else p('z',x+6,y+6)
  if(j==2)tile(x+1,y+7,['zzzzzzzz','zwzrrnz','zwznnz','.znrz','.zmmzzzz','..zzzzzz'])
  else if(j==1)tile(x+1,y+8,['zwznrnzz','..zmmmzz','...zzzz'])
  else tile(x+1,y+8,['zzzzzzzz','.zmmmmz','..zzzz'])
  if(r==4&&f>=1&&f<=4){
   if(f==3){l('p',0,10,5,10);l('v',0,11,5,11);p('f',1,8);p('f',3,13)}
   else tile(x+1,y+7,f==2?['.vvv.','vfpfv','vfvqv','.vqq.']:['.fv','vvq'])
  }
 }
 if(r==6&&f<5){
  const w=[20,21,21,21,22][f]
  l('q',6,w,10,w+1,26,w+1,33,w)
  l('f',8,w,12,w);l('v',24,w,30,w-1)
  if(f==2){l('a',10,20,16,18,23,18,30,20);l('q',13,20,26,20);p('f',19,17)}
  if(f==1||f==3){tile(6,15,['f...','..p.','..f.','...v','...v']);tile(26,14,['....p','..f..','..v..','.v...','v....'])}
 }
 draw(sn,r==6?(f<4?0:2):r,r==6?(f<4?f+4:f+2):f,a)
}))
preview.png(process.env.TEMP+'/lake-review.png')
if(process.argv.includes('--install')){cr.png(root+'crab.png');sn.png(root+'water_snake.png')}
