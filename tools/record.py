"""Film only the isolated Sway gallery. No microphone or desktop access."""
import math
import os
from pathlib import Path
import subprocess as sp
import time

home=Path.home()
if not (str(home).startswith("/tmp/cove-dock.") and os.environ.get("WAYLAND_DISPLAY")=="wayland-1"
        and os.environ["XDG_RUNTIME_DIR"]==str(home/"run")):
    raise SystemExit("Use bash tests/dock-smoke.sh --showcase --video")

def scene(page,dark,center):
    sp.run(["quickshell","ipc","-p",home/"lab","call","gallery","scene",str(page),dark,center],check=True,stdout=sp.DEVNULL)

fps=15
video="media/cove.mp4"
ff=["ffmpeg","-v","error","-y","-filter_threads","1"]
scene(0,"true","true")
time.sleep(.45)
encoder=sp.Popen(ff+["-f","image2pipe","-c:v","ppm","-framerate",str(fps),"-i","-","-an",
                     "-c:v","libx264","-threads","3","-preset","veryfast","-crf","17",
                     "-pix_fmt","yuv420p","-movflags","+faststart",video],stdin=sp.PIPE)
start=time.monotonic()
for frame in range(fps*10):
    t=frame/fps
    if frame==fps: scene(1,"true","false")
    if frame==fps*5: scene(3,"false","false")
    if frame==fps*8: scene(0,"false","true")
    if 1.15<t<4.8:
        x=round(512-161*math.cos(2*math.pi*(t-1.15)/3.65))
        os.write(3,f"set {x} 741\n".encode())
    else:
        os.write(3,b"set 14 437\n")
    time.sleep(max(.012,start+(frame+1)/fps-time.monotonic()))
    sp.run(["grim","-t","ppm","-"],check=True,stdout=encoder.stdin)
encoder.stdin.close()
if encoder.wait(): raise SystemExit("video encoding failed")
sp.run(ff+["-filter_complex_threads","1","-i",video,"-filter_complex",
    "fps=9,scale=800:450:flags=lanczos,split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=3:diff_mode=rectangle",
    "-loop","0","preview.gif"],check=True)
