"""Read-only Linux process measurements. No paths, window names or command lines in output."""
import argparse
import json
import os
from pathlib import Path
import re
import time


def memory(proc):
    try:
        lines=(proc/"smaps_rollup").read_text().splitlines()
        return next(round(int(line.split()[1])/1024,2) for line in lines if line.startswith("Pss:"))
    except (OSError,StopIteration):
        return None


def engines(proc):
    counters={}
    try:
        for fd in (proc/"fdinfo").iterdir():
            try:
                fields=dict(line.split(":",1) for line in fd.read_text().splitlines() if ":" in line)
            except OSError:
                continue
            if "drm-client-id" not in fields:
                continue
            # Multiple FDs can describe the same client. Count each engine once.
            for name,value in fields.items():
                if name.startswith("drm-engine-") and re.fullmatch(r"\s*\d+ ns",value):
                    key=(fields.get("drm-pdev"),fields["drm-client-id"],name)
                    counters[key]=int(value.split()[0])
    except OSError:
        return {}
    return counters


def discharge():
    try:
        batteries=[p for p in Path("/sys/class/power_supply").iterdir()
                   if (p/"type").read_text().strip()=="Battery" and (p/"status").read_text().strip()=="Discharging"]
        if batteries:
            return sum(int((p/"power_now").read_text()) for p in batteries)/1e6
    except (ValueError,OSError):
        pass
    return None


def sample(proc):
    fields=(proc/"stat").read_text().rsplit(")",1)[1].split()
    return dict(start=fields[19],cpu=(int(fields[11])+int(fields[12]))/os.sysconf("SC_CLK_TCK"),
                rss=int(fields[21])*os.sysconf("SC_PAGE_SIZE")/1048576,pss=memory(proc),
                gpu=engines(proc),watts=discharge(),time=time.monotonic())


def compare(a,b):
    if a["start"]!=b["start"]:
        raise ValueError("The sampled process changed")
    seconds=b["time"]-a["time"]
    keys=a["gpu"].keys() & b["gpu"].keys()
    ns=sum(max(0,b["gpu"][k]-a["gpu"][k]) for k in keys)
    return dict(seconds=round(seconds,2),cpu_one_core_percent=round(100*(b["cpu"]-a["cpu"])/seconds,2),
                rss_mib=round(b["rss"],2),rss_delta_mib=round(b["rss"]-a["rss"],2),
                pss_mib=b["pss"],pss_start_mib=a["pss"],
                drm_engine_ms_per_second=round(ns/1e6/seconds,2) if keys else None,
                battery_discharge_watts=b["watts"])


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pid",type=int,required=True)
    parser.add_argument("--seconds",type=int,default=30)
    args=parser.parse_args()
    proc=Path("/proc")/str(args.pid)
    if not 1<=args.seconds<=86400 or not proc.exists() or proc.stat().st_uid!=os.getuid():
        parser.error("Choose a running process of your own and a sample of 1–86400 seconds.")
    try:
        first=sample(proc)
        time.sleep(args.seconds)
        print(json.dumps(compare(first,sample(proc)),indent=2))
    except (OSError,ValueError):
        raise SystemExit("Unable to read a stable process sample. Check that the shell is still running.")
