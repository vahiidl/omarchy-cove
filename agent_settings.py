"""Optional stdio MCP server. Only expose selected scalar settings and group labels."""
import json
from pathlib import Path
import sys

from desktop_settings import catalog, STATE

VERSIONS=("2025-11-25","2025-06-18","2025-03-26","2024-11-05")
KEYS=("appearance","dockPosition","dockSize","dockScope","glass","barStyle","rounding","border","saverAfter","lockAfter")
TOOLS={"cove_preferences":"Read saved desktop appearance, Dock and idle choices.",
       "omarchy_groups":"List the installed Omarchy menu groups."}


def result(method,params):
    if method=="initialize":
        version=params.get("protocolVersion")
        return {"protocolVersion":version if version in VERSIONS else VERSIONS[0],
                "capabilities":{"tools":{}},
                "serverInfo":{"name":"cove","version":json.loads(Path(__file__).with_name("manifest.json").read_bytes())["version"]}}
    if method=="ping": return {}
    if method=="tools/list":
        return {"tools":[{"name":name,"description":doc,
                          "inputSchema":{"type":"object","properties":{},"additionalProperties":False},
                          "annotations":{"readOnlyHint":True}} for name,doc in TOOLS.items()]}
    if method!="tools/call": raise LookupError()
    name=params.get("name")
    if name not in TOOLS or params.get("arguments",{})!={}: raise ValueError()
    if name=="omarchy_groups":
        data={route:r["title"] for route,r in catalog().items()}
    else:
        stored=json.loads((STATE/"cove/settings.json").read_bytes())
        data={k:stored[k] for k in KEYS if type(stored.get(k)) in (int,float,bool)}
    return {"content":[{"type":"text","text":json.dumps(data)}]}


def handle(request):
    if not isinstance(request,dict) or "id" not in request: return None
    reply={"jsonrpc":"2.0","id":request["id"]}
    try:
        reply["result"]=result(request.get("method"),request.get("params") or {})
    except LookupError:
        reply["error"]={"code":-32601,"message":"Unknown method"}
    except (OSError,json.JSONDecodeError):
        reply["result"]={"isError":True,"content":[{"type":"text","text":"Settings unavailable"}]}
    except (ValueError,TypeError,AttributeError):
        reply["error"]={"code":-32602,"message":"Invalid tool or arguments"}
    return reply


if __name__=="__main__":
    for line in sys.stdin:
        try:
            response=handle(json.loads(line))
        except ValueError:
            response={"jsonrpc":"2.0","id":None,"error":{"code":-32700,"message":"Invalid JSON"}}
        if response: print(json.dumps(response),flush=True)
