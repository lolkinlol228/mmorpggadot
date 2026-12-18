// Integer pixels only. No texture transforms or antialiasing.
import {deflateSync,crc32} from 'node:zlib';
import {writeFileSync} from 'node:fs';
export const palette={
 k:'191922',o:'24212b',x:'15151b',j:'302d39',s:'42404d',m:'575566',h:'757383',i:'9895a0',
 b:'3b2927',d:'583832',w:'80503a',t:'b47749',g:'e2a659',l:'fbd688',
 u:'34212b',v:'5c2d32',r:'8b3b30',R:'b94b2a',f:'e25c25',F:'ff9434',Y:'ffcc54',W:'fff2b5',E:'fffdf0',
 a:'37404c',A:'566270',H:'86919a',I:'bab9ae',q:'715054',n:'9f6a54'
};
export function canvas(w=64,h=72,bg=null,ink=palette){
 const colors=Object.fromEntries(Object.entries(ink).map(([k,v])=>[k,Buffer.from(v+'ff','hex')]));
 const data=Buffer.alloc(w*h*4);
 if(bg)data.fill(Buffer.from(bg+'ff','hex'));
 function p(c,x,y){
   if(x>=0&&y>=0&&x<w&&y<h)colors[c].copy(data,(x+w*y)*4);
 }
 function l(c,...a){
   for(let i=0;i<a.length-2;i+=2){
    let [x,y,u,v]=a.slice(i,i+4),n=Math.max(Math.abs(u-x),Math.abs(v-y))||1;
    for(let t=0;t<=n;t++)p(c,x+Math.round((u-x)*t/n),y+Math.round((v-y)*t/n));
   }
 }
 function poly(c,...a){
   let v=a.filter((_,i)=>i%2);
   for(let y=Math.min(...v);y<=Math.max(...v);y++){
    let cuts=[];
    for(let i=0;i<a.length;i+=2){
     let [x1,y1]=a.slice(i,i+2),[x2,y2]=a.slice((i+2)%a.length,(i+2)%a.length+2);
     if((y1>y)!=(y2>y))cuts.push(x1+(x2-x1)*(y-y1)/(y2-y1))
    }
    cuts.sort((a,b)=>a-b);
    for(let i=0;i<cuts.length;i+=2)for(let x=Math.ceil(cuts[i]);x<=cuts[i+1];x++)p(c,x,y);
   }
   l(c,...a,...a.slice(0,2))
 }
 function tile(x,y,lines){for(const row of lines){for(let i=0;i<row.length;i++)if(row[i]!='.')p(row[i],x+i,y);y++}}
 function blit(src,x,y,z=1){
   for(let i=0;i<src.w*src.h;i++)if(src.data[i*4+3])
   for(let r=0;r<z;r++)for(let s=0;s<z;s++)src.data.copy(data,4*(x+i%src.w*z+r+(y+Math.floor(i/src.w)*z+s)*w),4*i,4*i+4)
 }
 function png(path){
  const n=x=>{let b=Buffer.alloc(4);b.writeUInt32BE(x);return b};
  const chunk=(s,b)=>{let v=Buffer.concat([Buffer.from(s),b]);return Buffer.concat([n(b.length),v,n(crc32(v))])};
  const raw=Buffer.alloc((w*4+1)*h);
  for(let y=0;y<h;y++)data.copy(raw,1+(1+4*w)*y,y*4*w,(y+1)*4*w);
  writeFileSync(path,Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',Buffer.concat([n(w),n(h),Buffer.from([8,6,0,0,0])])),chunk('IDAT',deflateSync(raw)),chunk('IEND',Buffer.alloc(0))]));
 }
 return {p,l,poly,tile,blit,png,data,w,h}
}
