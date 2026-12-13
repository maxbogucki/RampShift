"""Smoke test the actual macOS launcher PATH without opening the user's browser."""
from pathlib import Path
import subprocess,sys,urllib.request,urllib.error,re
base=Path(__file__).resolve().parent.parent
opener=urllib.request.build_opener(urllib.request.ProxyHandler({}))
proc=subprocess.Popen([sys.executable,"serve.py"],cwd=base,stdout=subprocess.PIPE,text=True)
try:
    first=proc.stdout.readline()
    url=re.search(r"http://127\.0\.0\.1:[0-9]+/",first).group(0)
    for name,mime in [("","text/html"),("index.wasm","application/wasm"),("index.pck","application/octet-stream"),("index.js","javascript")]:
        with opener.open(url+name,timeout=5) as r:
            size=len(r.read())
            if mime not in r.headers["Content-Type"] or size!=(base/"build"/(name or "index.html")).stat().st_size:
                raise RuntimeError("Response mismatch "+name)
            print("PASS",name or "index.html",size,mime)
    for name in ["serve.py",".tools/g","../shift.gd","index.%2F..%2Fshift.gd"]:
        try:
            opener.open(url+name,timeout=4)
            raise RuntimeError("Access outside game "+name)
        except urllib.error.HTTPError as e:
            if e.code!=404: raise
    print("PASS source and tools not served")
finally:
    proc.terminate()
    proc.wait(timeout=5)
