#!/usr/bin/env python3
"""Run a batch of Gemini image prompts through the user's real Chrome (browse CLI).

Usage: python3 tools/gemini_run.py jobs.json [tab_id]
jobs.json: [{"name": "items_01", "prompt": "...", "new_chat": false}, ...]
Each output is saved as <name>.b64 (a base64 PNG captured from the generated image element)
inside browse's temp file root. Work is logged to cc_gen_log.json in that folder.
"""
from __future__ import annotations
import json, os, subprocess, sys, time

SEL = 'div[contenteditable="true"][role="textbox"]'
URL = "https://gemini.google.com/app"

def browse(*args, timeout=180):
    p = subprocess.run(["browse", *args], capture_output=True, text=True, timeout=timeout)
    return p.stdout, p.stderr, p.returncode

def bjson(*args, timeout=180):
    out, err, rc = browse(*args, timeout=timeout)
    out = out.strip()
    if out.startswith("tab:"):
        out = out.split("\n", 1)[1].strip() if "\n" in out else ""
    try:
        return json.loads(out)
    except Exception:
        return {"_raw": out, "_err": err, "_rc": rc}

def ev(tab, expr, timeout=120):
    r = bjson("eval", "--tab", str(tab), expr, timeout=timeout)
    return r.get("value") if isinstance(r, dict) else r

def fresh(tab):
    browse("navigate", URL, "--tab", str(tab), "--timeout", "60000", timeout=90)
    time.sleep(4.5)

COUNT_EXPR = 'JSON.stringify([...document.querySelectorAll("img")].filter(i=>i.src.startsWith("blob:")&&i.naturalWidth>200).length)'
DIM_EXPR = '''JSON.stringify((()=>{const ims=[...document.querySelectorAll("img")].filter(i=>i.src.startsWith("blob:")&&i.naturalWidth>200);const im=ims[ims.length-1];const body=document.body.innerText||"";const err=/(Something went wrong|can't help with that|try again later|rate limit|reached the limit|too many requests)/i.exec(body);return {n:ims.length,w:im?im.naturalWidth:0,h:im?im.naturalHeight:0,err:err?err[0]:"",tail:body.slice(-160)};})())'''

EXTRACT = r'''
const len = await page.evaluate(() => {
  const ims = [...document.querySelectorAll("img")].filter(i => i.src.startsWith("blob:") && i.naturalWidth > 200);
  const im = ims[ims.length - 1];
  const c = document.createElement("canvas"); c.width = im.naturalWidth; c.height = im.naturalHeight;
  c.getContext("2d").drawImage(im, 0, 0);
  window.__ccArt = c.toDataURL("image/png").split(",")[1];
  return window.__ccArt.length;
});
const chunks = [];
for (let i = 0; i < len; i += 60000) chunks.push(await page.evaluate(`window.__ccArt.slice(${i}, ${i + 60000})`));
const b64 = chunks.join("");
files.write("__NAME__.b64", b64);
await page.evaluate("window.__ccArt = null; true");
return {len: b64.length, path: files.path("__NAME__.b64")};
'''

def main():
    jobs = json.load(open(sys.argv[1]))
    tab = sys.argv[2] if len(sys.argv) > 2 else "1470024769"
    log_path = os.path.join("/private/var/folders/hv/2lpb4rtj629980lj7fcy92040000gn/T", "cc_gen_log.json")
    log = []
    print(f"running {len(jobs)} jobs on tab {tab} ...", flush=True)
    if not os.environ.get("GEMINI_NO_FRESH"):
        fresh(tab)
    for ji, job in enumerate(jobs):
        if job.get("new_chat") and ji > 0:
            fresh(tab)
        t0 = time.time()
        res = {"name": job["name"], "ok": False}
        try:
            before_s = ev(tab, COUNT_EXPR)
            before = int(json.loads(before_s)) if before_s not in (None, "") else 0
            out, err, rc = browse("fill", "--tab", str(tab), "--selector", SEL, "--value", job["prompt"], "--submit", "--timeout", "30000", timeout=60)
            if '"submitted": true' not in out and '"submitted":true' not in out:
                res["fill_out"] = out[-400:]
                res["fill_err"] = err[-300:]
            dims = None
            for k in range(100):
                time.sleep(1.8)
                ds = ev(tab, DIM_EXPR, timeout=30)
                try:
                    dims = json.loads(ds)
                except Exception:
                    dims = {"raw": str(ds)[:200]}
                    continue
                if dims.get("n", 0) > before and dims.get("w", 0) > 200:
                    break
                if dims.get("err"):
                    break
            if dims and dims.get("n", 0) > before and dims.get("w", 0) > 200:
                time.sleep(3.0)
                code = EXTRACT.replace("__NAME__", job["name"])
                out, err, rc = browse("execute", "--tab", str(tab), "--timeoutMs", "120000", "--code", code, timeout=150)
                try:
                    ex = json.loads(out.split("\n", 1)[1].strip() if out.startswith("tab:") else out)
                    res.update({"ok": True, "w": dims.get("w"), "h": dims.get("h"), "b64len": ex.get("len"), "path": ex.get("path")})
                except Exception:
                    res["extract_out"] = out[-500:]
            else:
                res["dims"] = dims
        except Exception as e:
            res["error"] = str(e)
        res["secs"] = round(time.time() - t0, 1)
        log.append(res)
        try:
            json.dump(log, open(log_path, "w"), indent=1)
        except Exception:
            pass
        print(json.dumps(res), flush=True)

if __name__ == "__main__":
    main()
