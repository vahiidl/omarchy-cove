"""Small tolerances for font rasterization, strict page and content bounds."""
from pathlib import Path
import sys
from PIL import Image, ImageChops, ImageStat

def check(folder,baseline):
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
