param(
 [Parameter(Mandatory=$true)][string]$Baseline,
 [string]$Project=(Resolve-Path "$PSScriptRoot/../..").Path,
 [switch]$SpritesOnly
)
# Baseline содержит assets/custom до преобразования. Повторный запуск не накапливает коррекцию.
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies @('System.Drawing.Common','System.Drawing.Primitives','System.Private.Windows.GdiPlus','System.Private.Windows.Core','System.Runtime','System.Collections') -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Collections.Generic;
public class GameArtStyle {
 static Color[] palette;
 static Dictionary<int,Color> cache=new Dictionary<int,Color>();
 public static void Configure(string[] colors){palette=new Color[colors.Length];for(int i=0;i<colors.Length;i++)palette[i]=ColorTranslator.FromHtml(colors[i]);cache.Clear();}
 static Color Nearest(Color c){
  int key=c.ToArgb()&0xffffff;Color result;
  if(cache.TryGetValue(key,out result))return Color.FromArgb(c.A,result);
  int best=int.MaxValue;result=palette[0];
  foreach(Color p in palette){int d=2*(c.R-p.R)*(c.R-p.R)+3*(c.G-p.G)*(c.G-p.G)+(c.B-p.B)*(c.B-p.B);if(d<best){best=d;result=p;}}
  cache[key]=result;return Color.FromArgb(c.A,result);
 }
 static Color Grade(Color c){
  // Глаза героя перекрашиваются по специальному ключу в char_baker.gd.
  if(c.A==0 || (c.R==255&&c.G==0&&c.B==255))return c;
  double l=(c.R*0.21+c.G*0.72+c.B*0.07)/255.0;
  Color tone=l<0.24?Color.FromArgb(43,47,50):Color.FromArgb(190,184,165);
  double k=l<0.24?0.12:0.045;
  return Color.FromArgb(c.A,(int)Math.Round(c.R*(1-k)+tone.R*k),(int)Math.Round(c.G*(1-k)+tone.G*k),(int)Math.Round(c.B*(1-k)+tone.B*k));
 }
 public static void Regrade(string src,string dest){
  using(var image=new Bitmap(src)) using(var output=new Bitmap(image.Width,image.Height,PixelFormat.Format32bppArgb)){
   for(int y=0;y<image.Height;y++)for(int x=0;x<image.Width;x++)output.SetPixel(x,y,Grade(image.GetPixel(x,y)));
   output.Save(dest,ImageFormat.Png);
  }
 }
 public static void Sprite(string source,string dest,int cell,int w,int h){
  using(var atlas=new Bitmap(source)){
   int cw=cell<0?atlas.Width:atlas.Width/3,ch=cell<0?atlas.Height:atlas.Height/3,x0=cell<0?0:(cell%3)*cw,y0=cell<0?0:(cell/3)*ch;
   int l=cw,t=ch,r=0,b=0;
   for(int y=0;y<ch;y++)for(int x=0;x<cw;x++)if(atlas.GetPixel(x0+x,y0+y).A>=160){l=Math.Min(l,x);t=Math.Min(t,y);r=Math.Max(r,x);b=Math.Max(b,y);}
   if(r<=l||b<=t)throw new Exception("Empty atlas cell "+cell);
   using(var output=new Bitmap(w,h,PixelFormat.Format32bppArgb)){
    using(var g=Graphics.FromImage(output)){
     g.Clear(Color.Transparent);g.CompositingMode=CompositingMode.SourceCopy;g.InterpolationMode=InterpolationMode.NearestNeighbor;g.PixelOffsetMode=PixelOffsetMode.Half;
     g.DrawImage(atlas,new Rectangle(3,3,w-6,h-6),new Rectangle(x0+l,y0+t,r-l+1,b-t+1),GraphicsUnit.Pixel);
    }
    for(int y=0;y<h;y++)for(int x=0;x<w;x++){
     Color c=output.GetPixel(x,y);output.SetPixel(x,y,c.A<160?Color.Transparent:Nearest(Color.FromArgb(255,c)));
    }
    output.Save(dest,ImageFormat.Png);
   }
  }
 }
}
'@
$baseCustom=Join-Path $Baseline 'custom'
$settings=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'style.json') -Raw | ConvertFrom-Json
[GameArtStyle]::Configure([string[]]$settings.palette)
$targetCustom=Join-Path $Project 'assets/custom'
if(-not(Test-Path -LiteralPath $baseCustom)){throw 'Нужна отдельная папка исходных ресурсов custom'}
if([IO.Path]::GetFullPath($baseCustom) -eq [IO.Path]::GetFullPath($targetCustom)){throw 'Исходники и результат должны находиться в разных папках'}
$graded=0
if(-not $SpritesOnly){foreach($f in Get-ChildItem -LiteralPath $baseCustom -Filter '*.png' -Recurse){
 if($f.Name -like '*shadow*' -or $f.Name -eq 'water_mask.png'){continue}
 $relative=[IO.Path]::GetRelativePath($baseCustom,$f.FullName)
 $out=Join-Path $targetCustom $relative
 [GameArtStyle]::Regrade($f.FullName,$out)
 $graded++
}}
$sheets=Join-Path $PSScriptRoot 'source'
$specs=@(
 @('pine-clean',-1,'pine'),@('pine-clean',-1,'pine_big'),@('pine-clean',-1,'pine_small'),@('pine-clean',-1,'old_pine'),
 @('nature',1,'birch'),@('nature',2,'oak'),@('nature',3,'rock'),@('nature',4,'vein_iron'),@('nature',5,'vein_coal'),@('nature',6,'vein_rich'),@('nature',7,'herb'),@('nature',8,'flax'),
 @('town',0,'house'),@('town',1,'forge'),@('town',2,'tavern'),@('town',3,'well'),@('town',4,'tower'),@('town',5,'chest'),@('town',6,'stall'),@('town',6,'market_stall'),@('town',7,'cart'),@('town',8,'crate'),
 @('props',0,'bush'),@('props',1,'bush_berry'),@('props',2,'stump'),@('props',2,'birch_done'),@('props',2,'old_pine_done'),@('props',3,'log'),@('props',4,'barrel'),@('props',5,'deadtree'),@('props',6,'pillar'),@('props',7,'pillar_broken'),@('props',8,'anvil'),
 @('utility',0,'lamp'),@('utility',1,'bench'),@('utility',2,'board'),@('utility',3,'fence'),@('utility',3,'fence_long'),@('utility',4,'planter'),@('utility',4,'planter2'),@('utility',5,'sacks'),@('utility',7,'scarecrow'),@('utility',8,'laundry')
)
foreach($s in $specs){
 $name=$s[2];$file=Join-Path $baseCustom "props/$name.png"
 if($name -eq 'oak'){$file=Join-Path $baseCustom 'props/birch.png'}
 $image=[Drawing.Bitmap]::new($file);$w=$image.Width;$h=$image.Height;$image.Dispose()
 [GameArtStyle]::Sprite((Join-Path $sheets "$($s[0]).png"),(Join-Path $targetCustom "props/$name.png"),$s[1],$w,$h)
}
Write-Output "Согласованы цвета $graded PNG. Новых спрайтов окружения $($specs.Count). Геометрия и анимационные сетки сохранены."
