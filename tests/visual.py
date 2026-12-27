"""Small tolerances for font rasterization, strict page and content bounds."""
from pathlib import Path
import sys
from PIL import Image, ImageChops, ImageStat

def check(folder,baseline):
    # A slow full-size decode used to leave all six built-in tiles empty.
    gallery=Image.open(folder/"library.png").convert("L")
    for x in (267,433,598):
        for y in (222,415):
            tile=gallery.crop((x,y,x+114,y+54))
            assert ImageStat.Stat(tile).stddev[0]>12, ("Blank wallpaper",x,y)
    # Compare each rendered header with its own artwork after changing the
    # selection. A correct label and a nonempty image can still be stale.
    for index,name in enumerate(("gold","lake","coast","arc-light","arc-dark","arc-dark")):
        actual=Image.open(folder/f"selected{index}.png").convert("RGB").crop((246,51,411,154))
        asset=Image.open(Path(__file__).resolve().parents[1]/"assets/previews"/(name+".jpg"))
        expected=asset.resize((183,103)).crop((9,0,174,103))
        sample=ImageChops.difference(actual,expected).crop((10,10,155,93))
        assert max(ImageStat.Stat(sample).mean)<6, ("Stale wallpaper preview",index)
    pages=[]
    for index in range(7):
        name=f"studio{index}.png"
        page=Image.open(folder/name).convert("RGB")
        assert page.size==(752,720), name
        body=page.crop((245,95,734,546))
        assert ImageStat.Stat(body.convert("L")).stddev[0]>10, name
        for other in pages:
            assert ImageStat.Stat(ImageChops.difference(body,other)).rms[0]>15, name
        pages.append(body)
        if baseline:
            ref=Image.open(baseline/name).convert("RGB")
            assert ref.size==page.size and max(ImageStat.Stat(ImageChops.difference(page,ref)).mean)<3, name
    print("Seven distinct Settings pages passed visual checks.")

if __name__=="__main__":
    check(Path(sys.argv[1]),Path(sys.argv[2]) if len(sys.argv)>2 else None)
