// 生成 Xing AI 图标：深蓝渐变底 + 白色对话气泡 + 三个点
import { deflateSync } from 'node:zlib';
import { writeFileSync, mkdirSync } from 'node:fs';
import { dirname } from 'node:path';

const S = Number(process.env.ICON_SIZE || 1024);
const px = new Uint8Array(S * S * 4);

const T = (() => { const t = new Uint32Array(256); for (let n=0;n<256;n++){let c=n;for(let k=0;k<8;k++)c=c&1?0xedb88320^(c>>>1):c>>>1;t[n]=c>>>0;} return t; })();
const crc = b => { let c=0xffffffff; for(let i=0;i<b.length;i++)c=T[(c^b[i])&0xff]^(c>>>8); return (c^0xffffffff)>>>0; };
const chunk = (type,data) => { const l=Buffer.alloc(4); l.writeUInt32BE(data.length,0); const body=Buffer.concat([Buffer.from(type,'ascii'),data]); const c=Buffer.alloc(4); c.writeUInt32BE(crc(body),0); return Buffer.concat([l,body,c]); };
const lerp=(a,b,t)=>a+(b-a)*t;
const blend=(x,y,r,g,b,a)=>{
  if(x<0||y<0||x>=S||y>=S) return;
  const i=(y*S+x)*4, sa=a/255, da=px[i+3]/255, oa=sa+da*(1-sa);
  if(oa<=0) return;
  px[i]=Math.round((r*sa+px[i]*da*(1-sa))/oa);
  px[i+1]=Math.round((g*sa+px[i+1]*da*(1-sa))/oa);
  px[i+2]=Math.round((b*sa+px[i+2]*da*(1-sa))/oa);
  px[i+3]=Math.round(oa*255);
};

const sdRoundRect=(x,y,cx,cy,hw,hh,r)=>{
  const qx=Math.abs(x-cx)-hw+r, qy=Math.abs(y-cy)-hh+r;
  return Math.hypot(Math.max(qx,0),Math.max(qy,0)) + Math.min(Math.max(qx,qy),0) - r;
};

// 背景：左上深藏蓝 → 右下亮蓝
for (let y=0;y<S;y++) for (let x=0;x<S;x++){
  const t = Math.min(1, (x/S)*0.45 + (y/S)*0.75);
  const e = t*t*(3-2*t);
  blend(x,y,
    Math.round(lerp(9,29,e)),
    Math.round(lerp(15,64,e)),
    Math.round(lerp(30,150,e)),
    255);
}

// 中心柔光
for (let y=0;y<S;y++) for (let x=0;x<S;x++){
  const dx=(x-S*0.5)/(S*0.62), dy=(y-S*0.44)/(S*0.62), d=Math.sqrt(dx*dx+dy*dy);
  if (d<1) blend(x,y,90,150,255,Math.round(46*(1-d)*(1-d)));
}

const cx=S*0.5, cy=S*0.475, hw=S*0.315, hh=S*0.215, r=S*0.095;

// 气泡主体（白色，带抗锯齿）
for (let y=0;y<S;y++) for (let x=0;x<S;x++){
  const d = sdRoundRect(x+0.5,y+0.5,cx,cy,hw,hh,r);
  if (d < 0.75) {
    const a = d <= -0.5 ? 255 : Math.round(255 * (0.75 - d) / 1.25);
    blend(x,y,255,255,255,a);
  }
}

// 气泡尾巴（左下角小三角）
const tx1=cx-hw*0.72, ty1=cy+hh-2, tx2=cx-hw*0.30, ty2=cy+hh-2, tx3=cx-hw*0.74, ty3=cy+hh+S*0.115;
const sign=(px1,py1,px2,py2,qx,qy)=> (px2-px1)*(qy-py1)-(py2-py1)*(qx-px1);
for (let y=Math.floor(ty1-4); y<Math.ceil(ty3+4); y++){
  for (let x=Math.floor(tx3-4); x<Math.ceil(tx2+4); x++){
    const pxs=x+0.5, pys=y+0.5;
    const d1=sign(tx1,ty1,tx2,ty2,pxs,pys);
    const d2=sign(tx2,ty2,tx3,ty3,pxs,pys);
    const d3=sign(tx3,ty3,tx1,ty1,pxs,pys);
    if ((d1>=0&&d2>=0&&d3>=0) || (d1<=0&&d2<=0&&d3<=0)) blend(x,y,255,255,255,255);
  }
}

// 三个点：用背景色挖空
const dotR = S*0.036;
const dotY = cy;
[-1,0,1].forEach(k=>{
  const dx = cx + k*S*0.115;
  for (let y=Math.floor(dotY-dotR-2); y<Math.ceil(dotY+dotR+2); y++){
    for (let x=Math.floor(dx-dotR-2); x<Math.ceil(dx+dotR+2); x++){
      const d = Math.hypot(x+0.5-dx, y+0.5-dotY) - dotR;
      if (d < 0.75) {
        const a = d <= -0.5 ? 255 : Math.round(255*(0.75-d)/1.25);
        blend(x,y,17,44,110,a);
      }
    }
  }
});

const raw=Buffer.alloc((S*4+1)*S);
for(let y=0;y<S;y++){ raw[y*(S*4+1)]=0; for(let x=0;x<S*4;x++) raw[y*(S*4+1)+1+x]=px[y*S*4+x]; }
const ihdr=Buffer.alloc(13); ihdr.writeUInt32BE(S,0); ihdr.writeUInt32BE(S,4); ihdr[8]=8; ihdr[9]=6;
const png=Buffer.concat([Buffer.from([0x89,0x50,0x4e,0x47,0x0d,0x0a,0x1a,0x0a]),chunk('IHDR',ihdr),chunk('IDAT',deflateSync(raw,{level:9})),chunk('IEND',Buffer.alloc(0))]);
const out=process.argv[2]||'icon.png';
mkdirSync(dirname(out),{recursive:true});
writeFileSync(out,png);
console.log(`icon: ${out} (${png.length} bytes)`);
