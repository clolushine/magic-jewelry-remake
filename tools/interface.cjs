const {createCanvas,GlobalFonts}=require('@napi-rs/canvas'),fs=require('fs')
const dir=__dirname+(fs.existsSync(__dirname+'/../project.godot')?'/../assets/generated/ui/':'/../game/assets/generated/ui/')
fs.mkdirSync(dir,{recursive:true})
for (const [file,key] of [['msyhbd.ttc','CN'],['meiryob.ttc','JP'],['malgunbd.ttf','KR'],['segoeuib.ttf','UI'],['georgiab.ttf','Logo'],['msjhbd.ttc','TC']])GlobalFonts.registerFromPath('C:/Windows/Fonts/'+file,key)
let c,g
function begin(w,h,r=6){c=createCanvas(w*r,h*r);g=c.getContext('2d');g.scale(r,r)}
function save(n){fs.writeFileSync(dir+n+'.png',c.toBuffer('image/png'))}
const gold='#ffc66b',white='#fff2bf',cyan='#82fcff',rose='#ff618e'
function grad(y,h,...colors){let f=g.createLinearGradient(0,y,0,y+h);colors.forEach((v,i)=>f.addColorStop(i/(colors.length-1),v));return f}
function path(ps,color,w=0){g.beginPath();for(let i=0;i<ps.length;i+=2)g.lineTo(ps[i],ps[i+1]);if(w){g.strokeStyle=color;g.lineWidth=w;g.stroke()}else{g.closePath();g.fillStyle=color;g.fill()}}
function diamond(x,y,r,col){path([x,y-r,x+r,y,x,y+r,x-r,y],col)}
function star(x,y,r,col){path([x,y-r,x+.12*r,y-r*.18,x+r*.76,y,x+.12*r,y+r*.18,x,y+r,x-.12*r,y+r*.18,x-r*.76,y,x-.12*r,y-r*.18],col)}
function oct(x,y,w,h,b,col){path([x+b,y,x+w-b,y,x+w,y+b,x+w,y+h-b,x+w-b,y+h,x+b,y+h,x,y+h-b,x,y+b],col)}
function gem(x,y,r){
 g.save();g.translate(x,y);g.scale(r/10,r/10)
 path([-11,-3,-6,-9,6,-9,11,-3,0,10],gold)
 path([-10,-3,-5.6,-8,5.6,-8,10,-3,0,8.9],'#d21366')
 path([-10,-3,10,-3,0,9],'#850444');path([-10,-3,-4,-3,0,9],'#ff2b78');path([-4,-3,4,-3,0,9],'#f50850')
 path([0,9,4,-3,10,-3],'#ad0054');path([-10,-3,-5.6,-8,-4,-3],'#ff94b4');path([-4,-3,0,-8,4,-3],'#ff9aa6')
 path([0,-8,5.6,-8,4,-3],'#ff3664');path([5.6,-8,10,-3,4,-3],'#fa82ad')
 path([-10,-3,-5.6,-8,5.6,-8,10,-3,-10,-3,0,9,10,-3],white,.3);star(-5,-5,3,'#fff');g.restore()
}
function panel(w,h,sel=false){
 let b=Math.min(h*.29,6),metal=grad(0,h,white,gold,'#9a4826','#fff4b1','#d97d39')
 oct(0,0,w,h,b,'#150921');oct(.35,.35,w-.7,h-.7,b,metal)
 oct(1,1,w-2,h-2,b-.4,sel?'#ff739b':'#30214d')
 oct(1.5,1.5,w-3,h-3,b-.6,sel?grad(0,h,'#db2867','#951342','#500834'):grad(0,h,'#2b1b48','#0b0822','#130d2d'))
 for(let j of [1,-1]){let x=j>0?0:w
 path([x+j*.7,h/2,x+j*3.4,h/2-3,x+j*6.4,h/2,x+j*3.4,h/2+3],metal)
 diamond(x+j*3.4,h/2,1.9,sel?'#ff2864':'#09a0bb');diamond(x+j*3,h/2-.35,.65,white)}
}
let seed=9843;function rnd(){return (seed=seed*16807%2147483647)/2147483647}
begin(256,240)
g.fillStyle=grad(0,240,'#04051b','#131146','#391963','#843b8a','#141332');g.fillRect(0,0,256,240)
for(let i=0;i<780;i++){let x=rnd()*256,y=rnd()*240;diamond(x,y,rnd()*.37+.05,['#fff7b8','#9872cc','#67d8fc'][i%3]);if(i%25==0)star(x,y,rnd()*1.6+.6,white)}
for(let r of [68,69,81,99,101,126,143]){
 g.strokeStyle='#edb8ff35';g.lineWidth=.19;g.beginPath();g.arc(128,115,r,0,7);g.stroke()
 for(let i=0;i<36;i++)diamond(128+Math.sin(i*Math.PI/18)*r,115+Math.cos(i*Math.PI/18)*r,i%3==0?.87:.34,'#e5c4fc85')
}
function crystal(x,y,w,h,slant,id){
 let colors=[['#130d38','#2b1c70','#4832a0','#9353fa','#de99ff'],['#080e34','#132660','#165aa4','#32b0f4','#9bfffa'],['#220829','#511143','#971855','#e4318a','#ffa6d1']][id]
 g.save();g.translate(x,y);g.transform(1,0,slant,1,0,0)
 path([0,0,-w,h*.23,-w,h,w,h,w,h*.19],colors[1]);path([0,0,-w,h*.23,-w*.19,h*.34],colors[3]);path([0,0,w,h*.19,-w*.19,h*.34],colors[2]);path([-w*.19,h*.34,w,h*.19,w,h],colors[0]);path([-w,h*.23,-w*.19,h*.34,-w,h*.94],colors[2]);path([-w,h*.23,0,0,w,h*.19,-w*.19,h*.34,-w,h*.23],colors[4],.35)
 path([0,0,-w*.19,h*.34,w,h],colors[3],.25);path([-w,h*.23,-w,h],colors[3],.28);star(0,0,1.45,white);g.restore()
}
for(const side of [1,-1]){
 g.save();if(side<0){g.translate(256,0);g.scale(-1,1)}
 for(let i=0;i<14;i++){let x=rnd()*65;crystal(x,84+x*1.3+50*rnd(),6+9*rnd(),174,-rnd()*.33,i%2)}
 for(let [x,y,w,a,k] of [[13,93,12,.14,1],[37,117,13,-.2,0],[4,151,15,.32,2],[54,166,11,-.38,1],[31,185,13,.06,2],[70,208,10,-.45,0],[9,198,13,.04,0]])crystal(x,y+rnd()*10,w,165,a,k)
 g.restore()
}
g.fillStyle=grad(184,56,'#08062100','#08051ecf','#05051b');g.fillRect(0,184,256,56)
save('night')
begin(208,67)
for(let sign of [-1,1]){g.save();g.translate(104,16);g.scale(sign,1)
 for(let i=0;i<4;i++)path([13-i,-1+i*2,72-i*13,-1+i*2,63-i*13,.1+i*2,12-i,.1+i*2],i%2?gold:white)
 path([0,9,25,-4,47,-4],gold,.38);diamond(48,-4,1,gold)
 path([0,61-16,74,61-16,86,56-16],gold,.45);diamond(87,39,1.2,white);g.restore()}
gem(104,16,15)
g.textAlign='center';g.lineJoin='round'
for(let [v,font,y,h,w] of [['宝石方块重制版','CN',42,17,154],['MAGIC JEWELRY','Logo',61,18,199]]){
 g.font='bold '+h+'px '+font
 for(let k=2;k>=0;k--){
 g.strokeStyle=k?'#80153e':'#260b31';g.lineWidth=1.15;g.strokeText(v,104,y+k,w)
 g.fillStyle=k?'#9c3b37':grad(y-h*.84,h*.9,'#fff9d8','#ffea90','#ffb742','#bd6021','#ffeb95')
 g.fillText(v,104,y+k,w)}
}
for(let x of [31,177]){star(x,34,4,white);diamond(x,34,1,gold)}
save('logo')
for(let [name,w,h,sel] of [['box',102,62],['menu',116,18],['focus',116,18,true],['card',166,134],['score',64,83],['track',34,14],['active',34,14,true],['action',76,16],['accept',76,16,true],['next',27,55],['chain',36,26],['slim',86,12],['row',69,14],['chosen',69,14,true]]){
 begin(w,h);panel(w,h,sel)
 if(name=='score')for(let y of [28,55]){path([6,y,58,y],gold,.22);diamond(32,y,1,gold)}
 if(name=='box'||name=='card'){for(let y of [5,h-5]){path([11,y,w-11,y],gold,.25);diamond(w/2,y,2,gold);diamond(w/2,y,1.25,rose)}}
 save(name)
}
begin(108,7);oct(0,0,108,7,3.5,gold);oct(.6,.6,106.8,5.8,2.9,'#170d32');for(let x of [4,104])gem(x,3.6,2.9);save('rail')
begin(94,3)
for(let i=0;i<70;i++){let x=i*94/70;g.fillStyle=grad(0,3,'#fffcc5','#55f4ec','#0097b4');g.fillRect(x,0,1.15,3)}
save('fill')
begin(12*9,13);g.font='bold 11px UI';g.textAlign='center';g.fillStyle=grad(1,11,'#fff','#ffefbb','#ffcc72')
for(let i=0;i<12;i++)g.fillText('0123456789×/'[i],i*9+4.5,10.5);save('numbers')
const rows=fs.readFileSync(__dirname+'/ui.tsv','utf8').replace(/^\uFEFF/,'').trim().split(/\r?\n/).map(s=>s.split('|'))
const spec=[[90,8],[90,8],[47,7],[91,8],[91,8],[91,8],[49,6.5],[49,6.5],[49,6.5],[17,5],[29,5.6],[78,5.6],[86,10],[86,10],[86,9],[74,7],[74,7],[75,6.4],[50,6],[55,6],[162,6],[45,6.4],[45,6.4],[131,6.4],[140,7],[140,6.4],[140,6.4],[140,6.4],[140,6.4],[106,6],[66,5.4],[66,5.4],[45,6.9]]
spec.push([20,5],[84,8],[54,7],[54,7],[110,7],[40,7],[40,7],[40,7])
spec.push([54,7],[54,7],[65,7])
spec.push([145,6.4],[145,6.4],[145,6.4])
spec.push([85,7],[85,7],[85,7])
const titles=['All Kinds of Everything','Joyful China Festival','Descendants of the Dragon','Rise from Your Grave','Jägerchor','Moonlight on the Colorado','Greensleeves','Speak Softly Love']
for(let k=0;k<10;k++){
 begin(192,14*(rows.length+8),5)
 function word(i,v,w,h,face){
  g.font='bold '+h+'px '+face
  g.fillStyle='#fff';g.textAlign='center';g.textBaseline='alphabetic'
  let m=g.measureText(v)
  let y=14*i+7+(m.actualBoundingBoxAscent-m.actualBoundingBoxDescent)/2
  if(face==='TC'){g.strokeStyle='#fff';g.lineWidth=.4;g.strokeText(v,96,y,w)}
  g.fillText(v,96,y,w)
 }
 rows.forEach(([id,...texts],i)=>{if(texts.length!=10)throw Error(id);word(i,texts[k],...spec[i],['CN','UI','JP','KR','UI','UI','UI','UI','TC','UI'][k])})
 titles.forEach((n,i)=>word(rows.length+i,k==0&&i==1?'欢乐中国节':k==0&&i==2?'龙的传人':k==8&&i==1?'歡樂中國節':k==8&&i==2?'龍的傳人':n,127,8,k===0?'CN':k===8?'TC':'UI'))
 save('words'+k)
}


begin(36*9,36)
for(let i=0;i<9;i++){
 g.save();g.translate(36*i,0);panel(36,36,i==5)
 g.translate(18,18);g.lineJoin='round';g.lineCap='round'
 if(i<3||i==5){
  g.rotate([Math.PI/2,-Math.PI/2,0,0,0,0][i])
  path([-7,-3,0,4,7,-3],white,2.1)
  if(i==5)path([-7,7,7,7],white,2)
 }else if(i==3||i==4||i==7){
  if(i==3)g.scale(-1,1)
  g.strokeStyle=white;g.lineWidth=2;g.beginPath();g.arc(0,0,7,.4,5.8);g.stroke()
  path([2,-3,8,-1,9,-8],white)
  if(i==7)diamond(0,0,2,rose)
 }else if(i==6){for(let x of [-4,4])path([x,-6,x,6],white,3)}
 else {path([-8,-1,0,-8,8,-1,6,-1,6,7,2,7,2,1,-2,1,-2,7,-6,7,-6,-1],white)}
 g.restore()
}
save('pad')
