// Native cel drawings. One character = one pixel. Run with Node 22+.
import {deflateSync,crc32} from 'node:zlib'
import {writeFileSync} from 'node:fs'
const pal = {
 k:'201b24', a:'302a36', b:'443c46', c:'615661', d:'847378', e:'ac9291',
 n:'191f2b', u:'2e3341', v:'454f60', w:'647281', x:'909a9d', y:'bec3b7', z:'f0edd6',
 i:'412822', j:'734430', l:'9d6241', m:'d49762', p:'f2bf84',
 o:'48202a', r:'842e2a', s:'be4931', t:'ed7744',
 g:'623f28', h:'8c5b32', f:'b78243', q:'e1ad57', B:'fbe98c',
}
const W=32,H=38, sheet=Buffer.alloc(W*8*H*6*4)
let C=0,R=0
function pixel(x,y,ch){
 if (ch==='.') return
 if(x<0||y<0||x>=W||y>=H||!pal[ch]) throw Error([C,R,x,y,ch])
 sheet.writeUInt32BE(parseInt(pal[ch]+'ff',16),((y+R*H)*W*8+x+W*C)*4)
}
function draw(x,y,rows){
 rows.split('/').forEach((row,j)=>Array.from(row).forEach((ch,i)=>pixel(x+i,y+j,ch)))
}
function png(buf,w,h,file){
 const u=n=>{let b=Buffer.alloc(4);b.writeUInt32BE(n);return b}
 const chunk=(id,d)=>{let data=Buffer.concat([Buffer.from(id),d]);return Buffer.concat([u(d.length),data,u(crc32(data))])}
 const rows=Array.from({length:h},(_,j)=>Buffer.concat([Buffer.from([0]),buf.subarray(j*w*4,j*w*4+w*4)]))
 writeFileSync(file,Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',Buffer.concat([u(w),u(h),Buffer.from([8,6,0,0,0])])),chunk('IDAT',deflateSync(Buffer.concat(rows))),chunk('IEND',Buffer.alloc(0))]))
}
// Soot-dark cowl, open brow, grey kerchief, tucked vermilion knot.
const head = {
 eye:'....kkkkkk/...kddccbbk/..kdecbbbabk/.kdccbaaababk/.kcbkkkbbcbbk/kckkjlikabbak/kkjjiijikcbak/klzkkljjkbbak/kmljjjlijkbak/kwxyyxwvvikak/kxxwwwvuvvbk/.kwwvvuvvbk/..kuuuurtssk/...krsrorrsrk',
 blink:'....kkkkkk/...kddccbbk/..kdecbbbabk/.kdccbaaababk/.kcbkkkbbcbbk/kckkjlikabbak/kkjjiijikcbak/klkklmjjkbbak/kmljjjlijkbak/kwxyyxwvvikak/kxxwwwvuvvbk/.kwwvvuvvbk/..kuuuurtssk/...krsrorrsrk',
 down:'....kkkkkk/..kkddccbbkk/.kdeccbbbaabk/kdccbbbbabbbk/kcbbabaaabcak/kbakkikkbabak/kkjjiijikcbak/klzklmjjkbbak/kmjjjjlijkbak/kwxyxwvvvbak/kxxwwvvuvbk/.kwwvuuvbk/..kuuuurtssk/...krsrorrsrk',
 back:'.....kkkkk/...kkdcccbk/..kdccccbbbk/.kdcbbaaabcbk/kcbkkkabbbbak/kkiljjkbaaabk/kimljjickaabk/kzklmjlkkbbak/kmjjjlikjbak/kwxyxwwuvvak/kxwwwvvuvbk/.kwvvuuubk/..kuuuurtssk/...krsrorrsrk',
 hit:'.....kkkkkk/...kkdcccbbk/..kdeccbbbabk/.kdcbbbaaaabk/.kcbkkbbccbak/kkkijikkabbak/kljjijljkbabk/kjiklmjjkbbak/kmyyjllikbak/kxxwyxxwvbak/kwvvwwvvubk/.kuuvvuvbk/..kruuurok/...ksrrrok',
}
// Broken dishes over the sack rim, brass hook, stitched patch.
const bag={
 still:'...kkk/..kywwk/.knxuukkk/kwwyxkxywk/kxuvvwxuvk/.kgqqffhgk/..kgfgghk/.khfqffhkk/kffqfhhhgk/kffhggghgk/khhhgffhgk/kghhgjjggk/.kgghhggk/..kkgikk/....kk',
 up:'.....kk/....kywk/.kkknxukkk/kyxwkyukxwk/kxuvvvwxwuk/.kgqffghggk/..kgfgggkk/.khqqffhgk/kffqfhhggk/kffhhghhgk/khhhgffhgk/kghhgggggk/.kkghhggk/...kkkkk',
 tilt:'......kk/...kkkywk/..kwxknxukk/.kkuvwwkxywk/.khffxyuvwk/..kgfqqfhgk/..kgghgggk/.khqffhggk/kfqffhhggk/kffhhhggk/khhgffhgk/khhgjjgk/kghggggk/.kkggkk/...kk',
 flat:'....kk/.kkkywk/kxykvukkk/kuxyxvkywk/.kgfqqfhk/.kghggggk/kffqffhhgk/kffhhghhgk/khhgffhggk/kghhgggggk/.kkghhggk/...kkkkk'
}
// Coat, sash, bag strap, smoke-charred tails. x = centre of belt.
const coat={
 rest:'...kokkkkkk/..ksstrrbbbk/.krrsrrccbbak/.kvgfbcbbbak/kwvvhgbbbaak/kvvuugfbbaak/kuvuabghabbk/.kuuuaaggak/.ksrrsrrrok/.kgqggghggik/.kvuuuuaabbak/kwwvvubabcak/kvvuuaabakbk/kukaan.kak.k/.kk.k...k',
 left:'..kkkkkkkk/.ksstsrbbbk/krssrrccbbak/kwgfbcbbbaak/kvuhgbbbaak/kvvugfbbaak/kuuuaghaabak/.kuuaaggabck/.ksrrssrrrok/.kgqggghggik/kwvuuaabbbaak/kvvvuaabacbak/kuuuaabak.kak/kkn.k.ka...k/...k...k',
 right:'.....kkkkkk/...krrrsccbk/..kssrccbbaak/..kwgfbbbbcak/.kwvvhgbbbak/.kvvuughbaak/.kuvuabggbak/.kuuuaabbgk/.ksrrsrrrok/.kgqggghggik/.kvuuuaabbak/.kvvvubbbcak/kvuuaabaakbk/kuk.kk.ak..k/.k.....k',
 lean:'.kkkkkkk/ksstrcbbkk/krssccbbbak/kwhgbbbbbaak/kvvhgbbbbcck/.kvvufgbbbak/.kuuubghbaak/..kuuabggbbkk/..ksrrssrrrok/..kgqggghggik/..kuuuvaabbbak/..kvvuuaabbacak/..kuuaakaakaak/..kk..k..k..k',
 sink:'....kkkkkk/..kkrcbbbbk/.krrcbbbabak/ksrsghbbbaak/kwvuvghbaabk/kvuuaaghhbak/kssrsrrrrok/kqggghhgggik/kvvuuuabbbbak/kuvuaaakbaak/kkakkkk.kakk/..k......k'
}

// 14 lines from hip to sole, drawn from toe contact through the swing.
const leg={
 brace:'.......kkkk/......kvvvuk/.....kvvvuk/....kvvvvuk/...kvwvvuk/...kvvuuk/...kuuunk/...kbgik/...kjljk/...kjjik/...kjjik/..kjljik/.kjjjjik/.kkkkkkk',
 stand:'..kkkk/.kvvvuk/.kvvuuk/kvvvuuk/kvwvvuk/kvvuuk/.kuuuk/.kgghk/.kjljk/.kjjjk/.kjjik/kjlljk/kljjjk/kkkkkk',
 rear:'kkkk/kvvuk/kvvvuk/kvvvuk/.kvvuk/.kvvvuk/..kuuuk/..kgghik/...kjjik/...kjjik/...kjjjk/..kjlljik/.kjjjjjik/.kkkkkkkk',
 plant:'.........kkk/........kvvuk/......kkvvuk/.....kvvvuk/....kvwvvuk/...kvvvuuk/...kuuuuk/..kghhjk/..kljjk/..kjjik/.kjjjik/klljjk/kjjjik/kkkkkk',
 land:'.....kkkk/....kvvvuk/...kvvvuk/..kvwvvuk/..kvvuuk/..kuuuuk/...kghhk/...kjljk/...kjjik/...kjjik/...kjjik/..kjllik/.kjjjjik/.kkkkkkk',
 pass:'..kkkk/..kvvvk/.kvvvuk/.kvvuuk/kvvvvuk/kvwvuk/.kvvuk/.kuuuk/..kghhk/..kjljk/..kjjik/..kjjik/.kjljjik/.kkkkkkk',
 push:'kkkk/kvvvk/kvvuk/.kvvuk/.kvvvuk/.kvvvuk/..kuuuuk/..kghhjk/...kjljik/....kjjjk/....kjjik/...kjljjk/..kjjjik/..kkkkk',
 drag:'kkkk/kvvuk/kvvvuk/.kvvuk/.kvvuk/.kvvvukk/..kuuughkk/....kghljjk/.....kjjjik/.....kjjik/....kjljk/....kjik/....kkk',
 fold:'...kkk/..kvvvk/.kvvvuk/kvvvvuk/kvwvvukk/kuuuughikk/.kkkghjljjk/....kkjjjik/.....kjjik/....kjljk/....kjik/....kkk',
 knee:'.....kkkk/...kkvvvuk/.kkvvvvuuk/kvwvvuuuk/kvvvuukk/kuuuukk/.kgghhk/..kjljk/...kjjik/....kjjik/...kjljik/..kjjjik/..kkkkk',
 long:'kkk/kvvkk/kvvvuk/.kvvvuk/..kvvvuk/...kuuuuk/....kghhjk/.....kjllik/......kjjjk/.......kjjik/.......kjjjk/......kjljjk/.....kjjjik/.....kkkkk',
 low:'........kkk/.....kkkvvvk/...kkvvvvuuk/.kkvvvuukk/kvwvvvuk/kvvuuuk/.kghhjk/.kjljik/.kjjjik/klljjik/kjjjjik/kkkkkkk',
 down:'.........kkk/.....kkkkvvuk/..kkkvvvvuuk/.kvwvvvuukk/.kvvuukkk/.kghhjk/.kjljik/.kjjjik/klljjik/kjjjjik/kkkkkkk',
}
const dark=s=>s.replace(/[wvughlj]/g,c=>({w:'v',v:'u',u:'n',g:'i',h:'j',l:'j',j:'i'})[c])
// Drawn arms from shoulder through the fist. Ash and snatch use the free hand.
const arm={
 carry:'.....kkk/....kdcak/....kccbak/....kbbak/....kvvuk/....kvvuk/..kkghhuk/.khlljjk/klmllikk/kljjjk/.kkkk',
 rise:'.....kkk/....kdcbk/....kccbak/....kbbaak/..kkkvvuk/kkljghvuk/klmljjuk/kljjkkk/.kkk',
 crook:'.....kkk/....kdcak/kllk kccbk/kmllkkbbuk/kljjkgvvuk/.kighvvuk/..kuvuuk/...kkkk',
 high:'kkk/klmlk/kljjk/kgghk/kvvuk/kwvuk/.kvvuk/.kuvvukk/..kuvvcck/...kbbcdck/....kccbak/.....kkk',
 smash:'........kkk/......kkdcck/....kkvvccbk/.kkkgwvvubbk/klmljgvvukk/kljjjkkkk/.kkk',
 follow:'........kkk/.......kdcbk/......kvcbbk/.....kvvbak/....kvvuk/...kghhuk/..kjljik/.klmljk/.kjjjk/..kkk',
 back:'kkk/kdcbk/kccbak/kbbak/.kvuk/.kvvuk/.kvvuk/..kghhk/..kjljk/..kmllk/..kjjjk/...kkk',
 trail:'kkk/kdcbk/kccbak/.kbbak/.kvvuk/..kvvuk/...kvvuk/....kghhk/....kjljk/....klmlk/....kjjjk/.....kkk',
 guard:'....kkk/...kvvuk/...kvvuk/kk.kvuk/kljkguk/kmlljuk/kljjik/.kkk',
 reach:'.........kkk/.......kkvvuk/....kkkvvvuk/.kkkhhvvvuk/klmlljukk/kljjjk/.kkkk',
 fling:'kk..kk/.klkkmk/klmmljk/.kmmljk/.kljjghk/..kkgvvvk/....kuvwvk/.....kuuvvk/.......kuvvk/........kkk',
 snatch:'..........kkk/........kkvvuk/.....kkkvvvuk/kkk.kghvvvuk/klmmlljukk/..kljjik/.kljkkk/..kk',
 coin:'.......kkk/.....kkvvuk/.kkkghhvvuk/klljjjvvuk/kmmlljukk/kljjikk/.kkk',
 recoil:'kkk/kdcbk/.kccbak/..kbbak/...kvvuk/....kvvuk/.....kgghk/......kjllk/......kmljk/.......kik/........k',
}
// Crowbar drawn in discrete orientations around a leather-wrapped grip.
const bar={
 hit:'.........kk/.....kkkkxk/.kkkkyxxwwk/kyxxwwwkkk/kxkkkkk/kxk/.k',
 slot:'......kk/.....kxk/....kxk/....kxk/...kxk/...kxk/..kxk/..kxk/.kyk/.kykk/..kxyk/...kk',
 low: '..........kn/.........kxk/........kwk/.......kwk/......kxk/.....kxk/....kxk/...kxk/kkkyk/kyyk/kwk/kn',
 flat: '............kk/........kkkkyk/....kkkkyxwwkk/.kkkyxwwkkkk/kyxwkk/kxkk/kwk',
 up:'..kk/.kxyk/kxkkxk/kk..kxk/.....kxk/......kxk/.......kwk/........kwk/.........kwk/..........kwk/...........kk',
 top: '.....kkk/....kxywk/....kxkkk/...kxk/...kxk/..kxk/..kwk/.kwk/.kwk/kwk/kk',
 cock:'.........kkk/.......kkxywk/.....kkxykkk/....kxykk/..kkxyk/.kxwkk/kwkk/kk',
 down: '....kk/...kwk/...kwk/..kwk/..kwk/..kxk/.kxk/.kxk/kyk/kxkk/kxywk/.kkk',
}
function ink(pos,data,tone=false){
 const [x,y,name]=pos
 draw(x,y,(tone?dark(data[name]):data[name]).replaceAll(' ','.'))
}
function actor(far,near,pelvis,body,load,hat,hand,iron,off,extras=[]){
 if (far)ink(far,leg,true)
 if (near)ink(near,leg)
 if (pelvis)draw(...pelvis)
 if (off)ink(off,arm)
 if (load)ink(load,bag)
 if (body){
   ink(body,coat)
   if (body[2]!='sink'){
     const [x,y]=body
     draw(x+10,y+9,body[2]=='lean'?'..krrok/..krssrok/.kbborrrrk/kabakk..kk/.kkbk/...kk':'krrok/krssrk/kbaorrkk/kabakook/.kkak..k/...k')
   }
 }
 if (hat)ink(hat,head)
 if (iron)ink(iron,bar)
 if (hand)ink(hand,arm)
 for(let extra of extras) draw(...extra)
 C++
}
const row = r=>{R=r;C=0}
const planted = [[16,24,'rear'],[5,24,'brace'],null]
const rest = [[10,13,'rest'],[19,9,'still'],[8,2,'eye']]
const grip = [[10,15,'carry'],[3,21,'low']]
const fist = [7,15,'guard']
row(0)
actor(...planted,...rest,...grip,fist)
actor(...planted,[10,13,'right'],[19,8,'still'],[8,1,'eye'],[10,14,'carry'],[3,20,'low'],fist)
actor(...planted,...rest,[10,15,'carry'],[3,21,'low'],[6,15,'guard'])
actor(...planted,[10,14,'rest'],[19,10,'still'],[8,3,'blink'],[10,16,'carry'],[3,22,'low'],[7,16,'guard'])


// Contact – compression – passing – push. Near elbow trails near heel strike.
row(1)
actor([16,24,'long'],[4,24,'plant'],null,[9,13,'left'],[19,9,'tilt'],[7,2,'eye'],[14,15,'back'],[13,20,'down'],[5,15,'guard'])
actor([16,24,'drag'],[8,24,'land'],null,[9,14,'left'],[19,10,'tilt'],[7,3,'down'],[13,16,'back'],[10,22,'slot'],[6,16,'guard'])
actor([11,23,'fold'],[12,24,'pass'],null,[9,13,'rest'],[19,9,'still'],[7,2,'eye'],[9,15,'carry'],[2,21,'low'],[8,15,'guard'])
actor([6,23,'knee'],[15,24,'push'],null,[9,12,'right'],[19,8,'up'],[7,1,'eye'],[8,14,'rise'],[1,18,'low'],[10,15,'guard'])
actor([4,24,'plant'],[16,24,'long'],null,[9,13,'right'],[18,9,'still'],[7,2,'eye'],[8,15,'rise'],[0,19,'low'],[10,15,'guard'])
actor([8,24,'land'],[16,24,'drag'],null,[9,14,'right'],[18,10,'still'],[7,3,'down'],[8,16,'rise'],[1,20,'low'],[10,16,'guard'])
actor([12,24,'pass'],[11,23,'fold'],null,[9,13,'rest'],[19,9,'tilt'],[7,2,'eye'],[10,15,'carry'],[3,21,'low'],[8,15,'guard'])
actor([15,24,'push'],[6,23,'knee'],null,[9,12,'left'],[19,8,'tilt'],[7,1,'eye'],[13,14,'back'],[10,20,'slot'],[6,15,'guard'])

// Lift open, cock the crowbar and snap down on the front leg.
row(2)
actor(...planted,[10,14,'rest'],[19,10,'still'],[8,3,'down'],[10,16,'rise'],[1,21,'flat'],fist)
actor([16,24,'stand'],[6,24,'brace'],null,[10,13,'right'],[20,9,'up'],[9,2,'eye'],[11,14,'crook'],[4,10,'up'],[6,15,'guard'])
actor([17,24,'stand'],[6,24,'brace'],null,[11,12,'right'],[20,9,'still'],[10,1,'back'],[16,6,'high'],[16,1,'cock'],[3,14,'reach'])
actor([14,24,'long'],[4,26,'low'],null,[8,16,'lean'],[18,10,'tilt'],[5,7,'down'],[6,18,'smash'],[0,20,'hit'],[9,19,'guard'])
actor([15,24,'long'],[4,26,'low'],null,[8,16,'lean'],[18,11,'up'],[6,7,'down'],[6,19,'follow'],[2,23,'slot'],[9,19,'guard'])
actor([16,24,'rear'],[4,24,'brace'],null,[9,14,'left'],[19,10,'up'],[7,4,'eye'],[9,16,'carry'],[2,22,'low'],[8,16,'guard'])

// Toss the ash with the free hand, crowbar kept on the near side.
row(3)
actor(...planted,...rest,[14,15,'back'],[12,20,'down'],[8,16,'guard'])
actor([16,24,'rear'],[6,26,'low'],null,[9,16,'lean'],[19,10,'tilt'],[6,6,'down'],[16,17,'trail'],[18,22,'down'],[8,20,'guard'])
actor([16,24,'rear'],[6,24,'brace'],null,[10,14,'rest'],[20,9,'still'],[9,3,'eye'],[16,15,'trail'],[18,20,'down'],[7,15,'guard'],[[6,16,'..kk/.kxxk/kwxywk/kwwvvk']])
actor([14,24,'long'],[4,26,'low'],null,[8,15,'lean'],[18,10,'tilt'],[6,5,'eye'],[15,17,'trail'],[17,22,'down'],[0,11,'fling'])
actor([15,24,'long'],[5,26,'low'],null,[9,15,'left'],[19,10,'tilt'],[7,5,'eye'],[15,16,'trail'],[17,21,'down'],[1,16,'reach'])
actor(...planted,...rest,[12,15,'carry'],[5,21,'low'],[6,16,'guard'])

// Robbery: low grab and immediate withdrawal. Bag tie and brass clasp.
row(4)
actor(...planted,[10,14,'right'],[19,10,'still'],[9,3,'back'],[14,16,'back'],[12,21,'down'],[7,15,'guard'])
actor([16,24,'stand'],[5,26,'low'],null,[10,15,'right'],[19,10,'up'],[9,4,'eye'],[16,16,'trail'],[18,21,'down'],[8,18,'guard'])
actor([16,24,'rear'],[4,26,'low'],null,[9,17,'lean'],[19,11,'tilt'],[6,8,'down'],[16,18,'trail'],[18,23,'down'],[6,20,'guard'])
actor([13,24,'long'],[3,27,'down'],null,[6,17,'lean'],[16,10,'tilt'],[5,8,'down'],[14,18,'recoil'],[18,23,'down'],[0,20,'snatch'])
const purse='..kkk/.kqfhk/..kbk/.kgBhk/kffqggk/khffghk/kghhggk/.kkkkk'
actor([15,24,'long'],[5,26,'low'],null,[9,15,'left'],[19,11,'up'],[7,5,'down'],[16,16,'trail'],[18,21,'down'],[3,17,'coin'],[[1,21,purse]])
actor(...planted,[11,13,'right'],[20,9,'still'],[10,2,'back'],[14,15,'back'],[12,20,'down'],[7,15,'guard'],[[6,20,purse]])


// Hit, stumbling knee, down on both knees, elbow down, still.
row(5)
actor([17,24,'stand'],[5,24,'plant'],null,[11,14,'right'],[21,10,'up'],[12,3,'hit'],[17,16,'recoil'],[20,20,'down'],[4,15,'reach'])
actor([17,24,'rear'],[5,26,'low'],null,[10,17,'sink'],[19,12,'up'],[9,7,'down'],[11,17,'back'],[9,22,'down'],[8,19,'guard'])
const kneel=[7,28,'.....kkkkkkkkkk/...kkvvvuuvvvvuk/..kvvvvuuuuvvvvvk/.kvwwvvuuuuvvvvuk/kvvvvuuuuughhhjjik/kvvvvuunnnghjjljjk/kvuusghhhgggjjjiik/kvuukjjljjjjjiiik/.kuuuiiiiiikkkkk/..kkkkkkkkk']
actor(null,null,kneel,[9,21,'sink'],[18,16,'tilt'],[7,11,'down'],[8,22,'carry'],[0,26,'low'],[5,23,'guard'])
// Sack slips; the crowbar is loose next to the left palm.
const ground=[7,29,'......kkkkkkkkkkkk/....kkccbbbbaabbbakk/...kccbbbbaaaavvvgghk/..kcbbcbabbbaauuvhjlkk/.krrovvuuaakbavvughjljk/kvvukvuuuunkaauughjjjik/kuuvvuggiinkkkkkijjjik/kukkggjjjikk....kkkkk/.kkkkkkkkk']
actor(null,null,ground,[8,24,'sink'],[19,21,'flat'],[4,17,'down'],[9,25,'follow'],null,[3,27,'guard'],[[0,34,'..kkkkkkkkkkkkkk/.kyyyxxxwwwwvvvk/kxkkkkkkkkkkkkk/kk']])
// Side of hood against the cobbles, low folds and broken dishes.
actor(null,null,[9,30,'....kkkkkkkkkkkkkk/...kccbccbbbaabuuggkk/..kdkbbbbbbaaauuvhhllk/.kcbbbaakaabbauvvhjjkk/ksrobbbakaaabauuuhljlk/kroauvvunaaakkkkijjjik/kkuuuunnkkkk....kkkkk/..kkkkkk'],null,null,null,null,null,null,[
 [17,23,'..kkkkkkk/.kfqqffhgkkk/kffhhgghhhywk/khhggghgghxwk/kghgfhhgghvhk/.kkggggghgkk/...kkkkkkk'],
 [2,26,'...kkkkkk/..kddeccbk/.kdccbbbabk/kcbbbabbbbak/kckkacbbbaak/kkmmjkabbak/kjikjjkabak/kmjjjkbrrok/kyxxwwvsrk/kwwwvvook/.kkkkkkk'],
 [9,32,'......kkkkkk/..kkkkvvcccbk/klmlghvvvbbak/kljjjjvvuukk/.kiikkkkkk/..kk'],
 [0,35,'..kkkkkkkkk/.kyyxxwwwwvk/kkk.kkkkkkk'],
 [26,29,'..kkk/kkyxwk/kyxuvk/kuxvkk/.kkk']
])


const output=new URL('../../../../assets/custom/actors/looter.png',import.meta.url)
png(sheet,W*8,H*6,output)


// Side by side: native-time strips and a 3x slow review. No particles, tint or world tween.
if (process.argv.includes('--review')) {
 const {spawnSync}=await import('node:child_process')
 const {fileURLToPath}=await import('node:url')
 const rate=Number(process.argv[process.argv.indexOf('--review')+1])||24
 const width=240,height=88,fps=60,frames=360
 const raw=Buffer.alloc(width*height*frames*4)
 function col(row,t){
   if(row===0)return Math.floor(t*3)%4
   if(row===1)return Math.floor(t*rate)%8
   if(row===5)return t<.15?0:Math.min(4,1+Math.floor((t-.15)/.15))
   const windup=[.45,.55,.60][row-2]
   return t<windup?Math.floor(t/windup*3):Math.min(5,3+Math.floor((t-windup)/.14))
 }
 for(let i=0;i<frames;i++)for(let j=0;j<2;j++)for(let r=0;r<6;r++){
   const t=(i/fps/(j?3:1))%2
   const back=r>1&&r<5&&t>([.45,.55,.60][r-2]+.42)
   const c=back?0:col(r,t)
   for(let y=0;y<44;y++)for(let x=0;x<40;x++){
     const st= x>=4&&x<36&&y>=4&&y<42?sheet.readUInt32BE(4*(W*8*((back?0:r)*H+y-4)+W*c+x-4)):0
     raw.writeUInt32BE(st||(y>41?0x382f2fff:(r+j)%2?0x4c514aff:0x554940ff),4*((i*height+j*44+y)*width+r*40+x))
   }
 }
 const args=['-loglevel','error','-y','-f','rawvideo','-pixel_format','rgba','-video_size',width+'x'+height,'-framerate',String(fps),'-i','pipe:0','-vf','scale=4*iw:4*ih:flags=neighbor,split[a][b];[a]palettegen[p];[b][p]paletteuse=dither=none',fileURLToPath(new URL('review.gif',import.meta.url))]
 const out=spawnSync('ffmpeg',args,{input:raw,windowsHide:true})
 if(out.status)throw Error(String(out.stderr))
}
