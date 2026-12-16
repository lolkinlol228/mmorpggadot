extends SceneTree
# 20 px inventory keys. In each pattern # is the outline and * is a bevel.
const METALS=[
 "413833 726254 998978 d0c09f f5dfb3 975e38",
 "2e3237 48515a 737d81 b7bbb2 e5e0cf 99633e",
 "2b3442 475471 8894a7 c5d8de f8f5e5 cca552",
 "202944 2d4673 416cac 62bcd1 ccffff d79855"
]
const KEYS="#sml*g"
const HEAD=[
 [7,0,[
 "...###","..#*lm#..##","..#lmm###gm#","...#mms#gl#",
 "....#sslm#","....#glmm##","...#gl#smmm#","...#m##slmml#",
 "....#..#slml#",".......#sml*#",".......#ml*#","......#ll*#","......#*##",".......#"]],
 [4,0,[
 "..######","##**llll##","#ssmmll*ll##",".###ssmmlllm#","....###mglmlm#",
 "......#gl#slm#",".....#gm##.sll#",".....###...#sl#","...........#sm#","............#l#","............#m#",".............#"]],
 [4,1,[
 ".............##","............#*#","..........##ll#",".........#mll*#","........#mml*#",
 ".......#mml*#","......#smml*#",".....#smml*#","....#gsml*#","...#glml*#","..#g#gl*#","...##gg#",".....#g#","......#"]],
 [4,0,[
 "...........####",".......####ggmg#",".....##lg##..##","....#gl##.....#",
 "...#gm#.......s","...#l#........s","..#gm#........s","..#l#.........s",
 ".#gl#.........s",".#m#.........#g#","#gl#.........#*#","#m##..........#","#gmg#","..##"]],
 [6,0,[
 ".....#####","...##*llml##","..#*lmmmmml#",".#*lm####slm#",".#lm#....#ml#",
 "#lm#.....#ml#","#m#......#ll#","#.......#ll*#","......##ll*#","....##mll*#","..##gmll##",".#gg#s##",".#m###","..#"]],
 [6,0,[
 "....###","...#*ll#","..#*llmm#..##",".#*llmlmm##g#","#*llmlssmgg#",
 "#smlmssgllm#",".#ssmsgmlmlm#","..##sgmsmmll##","...#gm##smll*#","..#gm#..#sl*#","...##....#*#","..........#"]]
]
const IMPACT=[
 ["..####",".#*llm#",".#lmms#",".#mggm#","##sgmm##","#smmmmm#","#smlmml#","#lmlll*#","#****##",".####"],
 ["..###",".#llm#","#lmmsm#","#mmggs#","#m#smms#","#s.#sll#","#..#sll#","....#ml#",".....#l#","......#"],
 ["..#",".#g#....####",".#g#####lll*##",".#gmmlmmml*##",".#gsmmmll##",".#g######","..#"],
 [],
 ["..####",".#lll*#","#mm#slm#","#g#..#lm#","#s#..#lm#",".....#ll#","....#ll*#","...#ll*#","..#*##","..##"],
 ["########","#*lllll#","#mmmmmm#",".#sggm#",".#mggs#","#smmmmm#","#smmlll#","#llll**#","########"]
]
const UP=[
 ["...###","..#*lm##","..#lmmsm##","..#smlgml*#","...#ssgsl*#","....#ms#lm#","....#sb#lm#","....#sb#s#"],
 [".....#####","...##*lll*##","..#llmmgsmlm#",".#lm###s###lm#","#lm#..#s#..#sm#","#m#.........#s#","##...........##"],
 [],[],[],
 [".###########",".#*llllmll*#",".#lmmmgmmml#",".#mmssgssmm#",".#sss###sss#","..###...###"]
]
func paint(img,x,y,rows,colors):
 for j in rows.size():
  for i in rows[j].length():
   var key=rows[j][i]
   if key!=".":img.set_pixel(x+i,y+j,colors[KEYS.find(key)])

func _initialize():
 var sheet=Image.create(120,80,false,Image.FORMAT_RGBA8)
 var hits=Image.create(168,160,false,Image.FORMAT_RGBA8)
 for tier in 4:
  var colors=[]
  for hex in METALS[tier].split(" "):colors.append(Color(hex))
  var wood=Color(["94623f","805036","72452e","493144"][tier])
  for col in 6:
   var a=Image.create(20,20,false,Image.FORMAT_RGBA8)
   var b=Image.create(28,20,false,Image.FORMAT_RGBA8)
   for i in range(1,[14,14,10,9,10,14][col]):
    var y=20-i
    for d in range(-2,2):
     var color=colors[0] if d in [-2,1] else (wood if d==0 else Color("c08b58"))
     if i in [2,6] or (tier>1 and i==7):color=colors[5] if d==-1 else colors[1]
     if y+d<20:a.set_pixel(i,y+d,color)
   paint(a,HEAD[col][0],HEAD[col][1],HEAD[col][2],colors)
   if col==3:
    for i in range(7,12):
     a.set_pixel(6,20-i,wood)
     a.set_pixel(7,20-i,Color("c38b56"))
   else:
    for x in range(1,11 if col==2 else 19):
     var y=7+int(x/5.0) if col!=2 else 8
     for dy in 4:
      var color=[colors[0],Color("c08b58"),wood,colors[0]][dy]
      if x in [1,2,7] or (tier>=2 and x==8):color=colors[5] if dy==1 else colors[1]
      b.set_pixel(x,y+dy,color)
    paint(b,[14,14,7,0,15,13][col],[7,7,6,0,9,7][col],IMPACT[col],colors)
   if not UP[col].is_empty():
    var up=Image.create(28,20,false,Image.FORMAT_RGBA8)
    for y in range(3,20):
     for j in range(4):
      var x=12+j+int((18-y)/5.0)
      var c=[colors[0],Color("c18b5a"),wood,colors[0]][j]
      if y in [6,7,14,18]:c=colors[5] if j==1 else colors[1]
      up.set_pixel(x,y,c)
    paint(up,9,0,UP[col],colors)
    hits.blit_rect(up,Rect2i(0,0,28,20),Vector2i(col*28,80+tier*20))
   sheet.blit_rect(a,Rect2i(0,0,20,20),Vector2i(col*20,tier*20))
   hits.blit_rect(b,Rect2i(0,0,28,20),Vector2i(col*28,tier*20))
 sheet.save_png("res://assets/custom/tools.png")
 hits.save_png("res://assets/custom/work_contact.png")
 quit()
