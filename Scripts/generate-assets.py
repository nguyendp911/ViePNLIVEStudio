from pathlib import Path
import json, math, struct, wave, zlib
res=Path("Resources")
res.mkdir(exist_ok=True)
with wave.open(str(res/"click.wav"),"wb") as f:
    f.setparams((1,2,22050,0,"NONE","not compressed"))
    frames=[int(25000*math.exp(-55*i/22050)*math.sin(2*math.pi*1500*i/22050)) for i in range(2205)]
    f.writeframes(struct.pack("<"+"h"*len(frames),*frames))
N=1024
pixels=bytearray(bytes((18,23,34))*(N*N))
def rounded(x0,y0,x1,y1,r,color):
    rgb=bytes(color)
    for y in range(y0,y1):
        dy=max(y0+r-y,0,y-(y1-r-1))
        inset=0 if dy==0 else r-int(math.sqrt(max(0,r*r-dy*dy)))
        x=x0+inset; length=x1-inset-x
        if length>0:
            off=(y*N+x)*3
            pixels[off:off+length*3]=rgb*length
rounded(115,150,910,875,98,(230,179,105))
rounded(123,158,902,867,90,(35,46,64))
for i in range(7): rounded(166+i*100,230,263+i*100,793,17,(244,239,229))
for x in [232,332,532,632,732]: rounded(x,230,x+61,571,11,(18,23,34))
rounded(466,230,527,571,11,(230,179,105))
def chunk(name,data):
    return struct.pack(">I",len(data))+name+data+struct.pack(">I",zlib.crc32(name+data)&0xffffffff)
raw=b"".join(b"\0"+pixels[y*N*3:(y+1)*N*3] for y in range(N))
png=b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",N,N,8,2,0,0,0))+chunk(b"IDAT",zlib.compress(raw,9))+chunk(b"IEND",b"")
catalog=res/"Assets.xcassets"
icon=catalog/"AppIcon.appiconset"
icon.mkdir(parents=True,exist_ok=True)
(icon/"AppIcon.png").write_bytes(png)
(icon/"Contents.json").write_text(json.dumps({"images":[{"filename":"AppIcon.png","idiom":"universal","platform":"ios","size":"1024x1024"}],"info":{"author":"xcode","version":1}}))
(catalog/"Contents.json").write_text(json.dumps({"info":{"author":"xcode","version":1}}))
