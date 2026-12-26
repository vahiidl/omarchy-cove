"""Measure the isolated Dock process. Input rates do not measure display FPS."""
import subprocess
import math, os, sys, time
from pathlib import Path

proc = Path("/proc")/sys.argv[1]
def sample():
    fields = (proc/"stat").read_text().rsplit(")",1)[1].split()
    return (time.perf_counter(), (int(fields[11])+int(fields[12]))/os.sysconf("SC_CLK_TCK"),
            int(fields[21])*os.sysconf("SC_PAGE_SIZE")/1048576)

def point(x,y=728):
    os.write(3, f"set {x} {y}\n".encode())

seconds = int(os.environ.get("COVE_BENCH_SECONDS","4"))
phases=[("idle",0),("glide",60),("glide",144),("glide",240),("hover",0),("idle-after",0)]
if sys.argv[2]=="cove":
    phases.append(("workspace-10Hz",0))
for state,rate in phases:
    if state=="workspace-10Hz":
        subprocess.run(["quickshell","ipc","-p",Path.home()/"native","call","lab","switchDesktops"],check=True)
    if state=="hover": point(512)
    if state=="idle-after": point(20,20)
    time.sleep(.5)
    begin=sample()
    if rate:
        for i in range(rate*seconds):
            point(round(512+100*math.sin(math.pi*i/rate)))
            time.sleep(max(0,begin[0]+(i+1)/rate-time.perf_counter()))
    else:
        time.sleep(seconds)
    end=sample()
    cpu=100*(end[1]-begin[1])/(end[0]-begin[0])
    print(f"{sys.argv[2]} {state} {rate}Hz   CPU {cpu:.2f}%   RSS {end[2]:.1f}MiB",flush=True)
