import hashlib, json, pathlib, subprocess, tempfile, urllib.parse
root=pathlib.Path(__file__).resolve().parent.parent
tracks=json.loads((root/"Scripts/vocal-catalog.json").read_text())
out=root/"Resources"; out.mkdir(exist_ok=True)
with tempfile.TemporaryDirectory() as tmp:
    for t in tracks:
        name=t["file"]
        h=hashlib.md5(name.encode()).hexdigest()
        url=f"https://upload.wikimedia.org/wikipedia/commons/{h[0]}/{h[:2]}/{urllib.parse.quote(name)}"
        src=pathlib.Path(tmp)/name
        dest=out/f"vocal-{t['id']}.m4a"
        subprocess.run(["curl","--fail","--location","--retry","3","--max-time","120","-A","ViePNPiano/2.4 (educational open audio; github.com/nguyendp911/ViePNLIVEStudio)","-o",str(src),url],check=True)
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-i",str(src),"-map","0:a:0","-vn","-c:a","aac","-b:a","160k",str(dest)],check=True)
        subprocess.run(["ffprobe","-v","error","-show_entries","format=duration","-of","default=noprint_wrappers=1",str(dest)],check=True)
        print("Bundled",t["title"],dest.stat().st_size,flush=True)
(out/"Vocal-Credits.txt").write_text("\n\n".join(f"{t['title']}\n{t['artist']}\n{t['license']}\n{t['source']}\n{t['licenseURL']}\nChange: AAC conversion only." for t in tracks),encoding="utf-8")
