"""Render gallery stills and the Settings walkthrough, and trim the Cove reel for the listing."""
from functools import lru_cache
import json
import math
import os
from pathlib import Path
import subprocess as sp
import sys

import cairo

home = Path.home()
if not (str(home).startswith("/tmp/cove-dock.") and os.environ.get("WAYLAND_DISPLAY") == "wayland-1"
        and os.environ["XDG_RUNTIME_DIR"] == str(home / "run")):
    raise SystemExit("Use bash tests/dock-smoke.sh --showcase --video")

layers = home / "layers"
media = Path("media")
ff = ["ffmpeg", "-v", "error", "-y", "-filter_threads", "2"]
targets = {}
for line in (home / "log").read_text().splitlines():
    if "qml: TARGET " in line:
        scene, name, x, y = line.split("TARGET ")[1].split()
        targets[scene, name] = (float(x), float(y))
    if "qml: DOCK " in line:
        width, height, length, slot, count = map(int, line.split("DOCK ")[1].split())


@lru_cache(maxsize=24)
def layer(name):
    return cairo.ImageSurface.create_from_png(str(layers / (name + ".png")))


def rounded(c, x, y, w, h, r):
    c.new_sub_path()
    for i, (a, b) in enumerate(((w-r, r), (w-r, h-r), (r, h-r), (r, r))):
        c.arc(x+a, y+b, r, (i-1)*math.pi/2, i*math.pi/2)
    c.close_path()


def paint(c, src, x=0, y=0, alpha=1):
    if alpha <= 0:
        return
    c.set_source_surface(layer(src) if isinstance(src, str) else src, x, y)
    c.paint_with_alpha(alpha)


def window(c, src, x, y, radius=18):
    w, h = layer(src).get_width(), layer(src).get_height()
    c.save()
    for i in range(24, 0, -1):
        rounded(c, x-i, y+7-i, w+2*i, h+2*i, radius+i)
        c.set_source_rgba(0.02, 0.03, 0.07, .021*(1-i/25))
        c.fill()
    rounded(c, x, y, w, h, radius)
    c.clip()
    paint(c, src, x, y)
    rounded(c, x, y, w, h, radius)
    c.set_source_rgba(1, 1, 1, .17)
    c.set_line_width(2)
    c.stroke()
    c.restore()


def ease(p):
    p = max(0, min(1, p))
    return p*p*(3-2*p)


def pointer(c, time, points, clicks):
    # The tip follows the coordinates measured from the real QML controls.
    x, y = points[0][1]
    for (a, (x0, y0)), (b, (x1, y1)) in zip(points, points[1:]):
        if time <= b:
            t = ease((time-a)/(b-a))
            x, y = x0+(x1-x0)*t, y0+(y1-y0)*t
            break
    c.save()
    c.translate(x, y)
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    for start in clicks:
        p = (time-start)*4
        if 0 <= p < 1:
            c.arc(0, 0, 5+23*ease(p), 0, math.tau)
            c.set_source_rgba(.15, .55, 1, .8*(1-p))
            c.set_line_width(3)
            c.stroke()
            s = 1-.17*math.sin(math.pi*p)
            c.scale(s, s)
    for dx, dy in [(0, 0), (2, 23), (7.5, 17.5), (12, 27), (16, 25), (11.5, 15.5), (19, 15)]:
        c.line_to(dx, dy)
    c.close_path()
    c.set_line_width(2.6)
    c.set_source_rgb(1, 1, 1)
    c.stroke_preserve()
    c.set_source_rgb(.075, .085, .105)
    c.fill()
    c.restore()


def target(scene, name, origin):
    x, y = targets[scene, name]
    return (x+origin[0], y+origin[1])


def desktop(t, cursor=True):
    frame = cairo.ImageSurface(cairo.FORMAT_RGB24, 1600, 900)
    c = cairo.Context(frame)
    left, right = (144, 78), (1182, 51)
    fade = ease((t-6.55)/.4)-ease((t-8.37)/.4)
    paint(c, still("dark"))
    k = round((t-.38)*60)
    if 0 <= k <= 168:
        paint(c, "wave"+str(k), 0, 900-height)
    else:
        paint(c, "dock-dark", 0, 900-height)
    if 4.12 <= t <= 5.76:
        j = min(18, round(min(t-4.12, 5.76-t)*60))
        paint(c, "slide"+str(j), *right)
    else:
        paint(c, "cc-dark", *right)
    paint(c, still("light"), alpha=fade)
    if cursor:
        park = (362, 664)
        activity, back = (1451, 77), (1234, 78)
        light = target("dark", "appearance0", left)
        dark = target("light", "appearance1", left)
        first = (1600-length)/2+10+slot/2
        last = first+(count-1)*slot
        path = [(0, park), (.38, (first,855)), (3.18, (last,855)), (3.98,activity),
                (4.39,activity), (5.15,back), (5.59,back), (6.42,light), (7.48,light),
                (8.19,dark), (8.87,dark), (9.94,park), (10,park)]
        if .38 <= t <= 3.18:
            u = (1-math.cos(math.pi*(t-.38)/2.8))/2
            path = [(0,(first+(last-first)*u,855))]
        pointer(c,t,path,[4.12,5.46,6.55,8.37])
    return frame


@lru_cache(maxsize=12)
def still(name):
    full = name in ("light","dark")
    frame = cairo.ImageSurface(cairo.FORMAT_RGB24, 1600 if full else 1120, 900 if full else 800)
    c = cairo.Context(frame)
    wall = "arc-dark" if name=="dark" else "lake-wall" if name in ("lake","follow") else "arc-light"
    paint(c, wall, 0 if full else -240, 0 if full else -50)
    if full:
        paint(c, "bar-"+name)
        window(c, name, 144, 78)
        if name=="light":
            paint(c,"dock-light",0,900-height)
            paint(c,"cc-light",1182,51)
    else:
        window(c, name, 150, 58)
    return frame


def preferences(t):
    frame = cairo.ImageSurface(cairo.FORMAT_RGB24,1120,800)
    c = cairo.Context(frame)
    current = "general"
    points = [(0,(265,306))]
    clicks = []
    paint(c,still(current))
    for when, button, after in [
        (.83,"detail26","about"), (2.43,"history0","general"), (3.33,"page3","walls"),
        (4.63,"wall1","draft"), (5.56,"apply","lake"), (6.96,"wall5","follow"),
        (7.93,"apply","walls"), (9.19,"page7","general")
    ]:
        pos = target(current,button,(150,58))
        points.extend([(when-.10,pos),(when+.22,pos)])
        clicks.append(when)
        duration = .32 if button=="apply" else .13
        paint(c,still(after),alpha=ease((t-when)/duration))
        current = after
    points.append((10,points[0][1]))
    pointer(c,t,points,clicks)
    return frame


def render(path, scene, size):
    path.parent.mkdir(exist_ok=True, parents=True)
    cmd = ff+["-f","rawvideo","-pix_fmt","bgr0","-s",size,"-framerate","60","-i","-",
              "-an","-c:v","libx264","-preset","fast","-threads","6","-crf","15",
              "-pix_fmt","yuv420p","-movflags","+faststart",str(path)]
    with sp.Popen(cmd, stdin=sp.PIPE) as encoder:
        for i in range(600):
            frame = scene(i/60)
            encoder.stdin.write(frame.get_data())
        encoder.stdin.close()
    if encoder.returncode:
        raise SystemExit("Encoder failed")
    info = json.loads(sp.check_output(["ffprobe","-v","error","-show_streams","-of","json",str(path)]))
    stream, = info["streams"]
    assert stream["avg_frame_rate"]=="60/1" and stream["nb_frames"]=="600"
    preview(path,scene,size,path.with_suffix(".gif"),500)
    print(f"Rendered {path} with 600 video frames and 500 preview frames",flush=True)


def preview(path, scene, size, gif, frames):
    # GIF stores hundredths of a second. Draw on an exact 20 ms clock
    # instead of dropping every sixth cursor position from the MP4.
    scale = "scale=800:-2:flags=lanczos"
    palette = str(home / "palette.png")
    sp.run(ff+["-i",str(path),"-vf",scale+",palettegen=stats_mode=full",palette],check=True)
    cmd = ff+["-filter_complex_threads","2","-f","rawvideo","-pix_fmt","bgr0","-s",size,
              "-framerate","50","-i","-","-i",palette,"-filter_complex",
              scale+"[v];[v][1:v]paletteuse=dither=bayer:bayer_scale=3:diff_mode=rectangle",
              "-loop","0",str(gif)]
    with sp.Popen(cmd, stdin=sp.PIPE) as encoder:
        for i in range(frames):
            frame = scene(i/50)
            encoder.stdin.write(frame.get_data())
        encoder.stdin.close()
    if encoder.returncode:
        raise SystemExit("Animated preview encoding failed")
    info = json.loads(sp.check_output(["ffprobe","-v","error","-show_streams","-of","json",str(gif)]))
    stream, = info["streams"]
    assert stream["nb_frames"]==str(frames)


def listing():
    # Keep the title, Dock, Activity, appearance switch and wallpaper reveal.
    path = media / "cove-instrumental.mp4"
    cuts = [(0.65,1.27), (1.83,4.00), (5.25,7.23), (9.05,10.64), (11.02,13.89), (14,14.7)]
    keep = "+".join(f"between(t,{a},{b})" for a,b in cuts)
    filters = (f"select='{keep}',setpts=N/60/TB,fps=20,scale=768:-2:flags=lanczos,split[a][b];"
               "[a]palettegen=stats_mode=full[p];"
               "[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle")
    sp.run(ff+["-i",str(path),"-filter_complex_threads","3","-filter_complex",filters,
               "-loop","0","preview.gif"],check=True)
    stream, = json.loads(sp.check_output(["ffprobe","-v","error","-show_streams","-of","json",
                                          "preview.gif"]))["streams"]
    frames = int(stream["nb_frames"])
    assert frames==200 and frames*stream["width"]*stream["height"]<=120_000_000


media.mkdir(exist_ok=True)
for art in ["arc-dark","arc-light","lake"]:
    stem = "lake-wall" if art=="lake" else art
    sp.run(ff+["-i","assets/"+art+".png","-vf","scale=1600:900:flags=lanczos",
               str(layers/(stem+".png"))],check=True)
for file,t in [(media/"dark.jpg",0),(media/"light.jpg",7.5),(Path("preview.jpg"),1.67)]:
    frame = desktop(t,False)
    sp.run(ff+["-f","rawvideo","-pix_fmt","bgr0","-s","1600x900","-i","-","-frames:v","1",
               "-q:v","2",str(file)],input=frame.get_data(),check=True)
if "--video" in sys.argv:
    render(Path("dist/gallery/cove.mp4"),desktop,"1600x900")
    render(media/"settings.mp4",preferences,"1120x800")
if "--video" in sys.argv or "--listing" in sys.argv:
    listing()
