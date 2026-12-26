#!/usr/bin/env python3
"""imgbatch: gpt-image through the OpenAI Batch API, at half price, with results within 24 h.

    python3 tools/imgbatch.py submit <jobs.json> [--dry]   upload the refs, build the JSONL, start the batch
    python3 tools/imgbatch.py status                       every unfetched batch: state, counts, rate and ETA
    python3 tools/imgbatch.py fetch [<batch_id>]           save the finished images, print the cost, record the times
    python3 tools/imgbatch.py selftest

jobs.json:

    {
      "model": "gpt-image-2.6-sunburst",
      "out_dir": "textures-src/scenes",
      "prefix": "<the style-reference clause, for edits>",
      "suffix": "<style or style_prop from art/textures.json, VERBATIM>",
      "defaults": {"size": "1024x1024", "quality": "high", "background": "opaque"},
      "jobs": [
        {"name": "scrapyard-gate", "prompt": "...", "refs": ["textures-src/_x/ref.png"], "n": 2}
      ]
    }

A job with refs may also name a "mask": a PNG the size of its first ref, opaque where the edit keeps the
image and transparent where it paints, uploaded like a ref.

Every prompt is sent as prefix + prompt + suffix, joined by blank lines. Paths are relative to the
repo root, a leading textures-src/ meaning env TEXTURES_SRC (tools/env.py). A job's own keys override "defaults". The output is <out_dir>/<name>.png, or
<name>-1.png, <name>-2.png, ... when n > 1.

The API's rules, enforced here because a bad line otherwise turns up in the error file a day later:
  * ONE model and ONE endpoint per batch. Jobs with refs go to /v1/images/edits and jobs without
    to /v1/images/generations, so a jobs file must not mix the two.
  * Sizes are multiples of 16 per edge, max edge 3840, aspect within 3:1, and 655,360-8,294,400
    pixels in total. The MCP servers' 1K cap does not apply here.

Each ref is uploaded ONCE (Files API, purpose "vision") and named by file_id on every line. Inlined
base64 would fill the 200 MB input cap at about 40 2K refs. The manifest for each batch goes to
textures-src/_batches/<batch_id>.json, and one without "fetched" is still owed. A fetched manifest also
keeps the batch's stage timestamps ("times") and "wait_s", submit to done: OpenAI shows no queue depth
and no ETA, so those records are the only measure of the real wait. See docs/3d-textures.md, *Batch*.
"""
import base64
import json
import re
import sys
import time
from pathlib import Path

from env import path

# a leading textures-src/ (or other shorthand folder name) resolves to its env dir, so job files keep them
BATCHES = path("textures-src/_batches")
# $ per 1M tokens at batch rates: half the synchronous $5 text in, $8 image in, $10 text out, $30 image out
PRICE = {
    "txt_in": 2.5,
    "img_in": 4.0,
    "txt_out": 5.0,
    "img_out": 15.0,
}
# the request keys a job may set; anything else is a typo the API would only reject a day later
KEYS = {"size", "quality", "background", "n", "output_format", "output_compression"}
QUALITIES = {"low", "medium", "high", "xhigh", "max", "auto"}
NAME = re.compile(r"^[a-z0-9][a-z0-9_-]*$")


def size_error(size):
    """None when the gpt-image size rules accept `size`, else the reason they don't."""
    if size == "auto":
        return None
    m = re.fullmatch(r"(\d+)x(\d+)", size)
    if not m:
        return "not WxH"
    w, h = int(m[1]), int(m[2])
    if w % 16 or h % 16:
        return "edges must be multiples of 16"
    if max(w, h) > 3840:
        return "max edge is 3840"
    if max(w, h) > 3 * min(w, h):
        return "aspect beyond 3:1"
    if not 655_360 <= w * h <= 8_294_400:
        return "total pixels outside 655,360-8,294,400"
    return None


def params(spec, job):
    """The request keys for one job: png by default, then the file's defaults, then the job's own."""
    return {"output_format": "png", **spec.get("defaults", {}), **{k: v for k, v in job.items() if k in KEYS}}


def targets(spec, job, n):
    """The files one job's n images are saved to."""
    ext = params(spec, job)["output_format"].replace("jpeg", "jpg")
    out = path(spec["out_dir"])
    if n == 1:
        return [out / f"{job['name']}.{ext}"]
    return [out / f"{job['name']}-{k}.{ext}" for k in range(1, n + 1)]


def endpoint(spec):
    """The one endpoint this file's jobs go to; exits if they mix edits and generations."""
    kinds = {bool(j.get("refs")) for j in spec["jobs"]}
    if len(kinds) != 1:
        sys.exit("one batch takes one endpoint: put the jobs with refs and the jobs without in separate files")
    return "/v1/images/edits" if kinds.pop() else "/v1/images/generations"


def problem(spec, job, names):
    """Why the API would reject `job` or its output would overwrite a file; None when it is fine."""
    p = params(spec, job)
    if not NAME.match(job.get("name", "")):
        return "bad name: lowercase letters, digits, - and _"
    if job["name"] in names:
        return "duplicate name"
    if not job.get("prompt"):
        return "no prompt"
    bad = (set(job) - KEYS - {"name", "prompt", "refs", "mask"}) | (set(spec.get("defaults", {})) - KEYS)
    if bad:
        return f"unknown keys {sorted(bad)}"
    if p.get("quality", "auto") not in QUALITIES:
        return f"bad quality {p['quality']!r}"
    missing = [r for r in [*job.get("refs", []), *([job["mask"]] if "mask" in job else [])] if not path(r).is_file()]
    if missing:
        return f"missing refs {missing}"
    taken = [str(f) for f in targets(spec, job, p.get("n", 1)) if f.exists()]
    if taken:
        return f"would overwrite {taken}"
    return size_error(p.get("size", "auto"))


def check(spec):
    """Exit on the first job the API would reject, or whose output file already exists."""
    names = set()
    for j in spec["jobs"]:
        why = problem(spec, j, names)
        if why:
            sys.exit(f"job {j.get('name')!r}: {why}")
        names.add(j["name"])


def line(spec, job, url, ids):
    """One JSONL request line; refs become file_id references through `ids`."""
    prompt = "\n\n".join(x for x in (spec.get("prefix"), job["prompt"], spec.get("suffix")) if x)
    body = {
        "model": spec["model"],
        "prompt": prompt,
        "moderation": "low",
        **params(spec, job),
    }
    if job.get("refs"):
        body["images"] = [{"file_id": ids[r]} for r in job["refs"]]
    if job.get("mask"):
        body["mask"] = {"file_id": ids[job["mask"]]}
    return {
        "custom_id": job["name"],
        "method": "POST",
        "url": url,
        "body": body,
    }


def cost(u):
    """$ for one line's usage at batch rates: the MCP server's formula at half price."""
    if not u:
        return 0.0
    d = u.get("input_tokens_details") or {}
    od = u.get("output_tokens_details") or {}
    img_in = d.get("image_tokens", 0)
    txt_in = d.get("text_tokens", u["input_tokens"] - img_in)
    img_out = od.get("image_tokens", u["output_tokens"])
    txt_out = od.get("text_tokens", 0)
    return (txt_in * PRICE["txt_in"] + img_in * PRICE["img_in"] + txt_out * PRICE["txt_out"] + img_out * PRICE["img_out"]) / 1e6


def clock(t):
    """`HH:MM:SS` local time for a unix timestamp."""
    return time.strftime("%H:%M:%S", time.localtime(t))


def pending():
    """(path, manifest) for every batch not yet fetched."""
    out = []
    for f in sorted(BATCHES.glob("*.json")):
        m = json.loads(f.read_text())
        if "fetched" not in m:
            out.append((f, m))
    return out


def submit(jobs, dry):
    """Validate a jobs file, upload its refs and JSONL, start the batch and write its manifest."""
    spec = json.loads(path(jobs).read_text())
    url = endpoint(spec)
    check(spec)
    refs = sorted({r for j in spec["jobs"] for r in [*j.get("refs", []), *([j["mask"]] if "mask" in j else [])]})
    if dry:
        ids = {r: f"file-DRY-{r}" for r in refs}
        for j in spec["jobs"]:
            print(json.dumps(line(spec, j, url, ids), indent=2))
        return
    from openai import OpenAI
    client = OpenAI()
    ids = {r: client.files.create(file=(Path(r).name, path(r).read_bytes()), purpose="vision").id for r in refs}
    jsonl = "\n".join(json.dumps(line(spec, j, url, ids)) for j in spec["jobs"]).encode()
    inp = client.files.create(file=("batch.jsonl", jsonl), purpose="batch")
    b = client.batches.create(
        input_file_id=inp.id,
        endpoint=url,
        completion_window="24h",
        metadata={"jobs": Path(jobs).name[:512]},
    )
    BATCHES.mkdir(parents=True, exist_ok=True)
    manifest = {
        "batch_id": b.id,
        "submitted": time.strftime("%Y-%m-%d %H:%M:%S"),
        "endpoint": url,
        "input_file_id": inp.id,
        "ref_file_ids": ids,
        "spec": spec,
    }
    (BATCHES / f"{b.id}.json").write_text(json.dumps(manifest, indent=2))
    print(f"{b.id} {b.status}: {len(spec['jobs'])} jobs -> {url}, {spec['model']}")


def status():
    """Print the state of every unfetched batch."""
    from openai import OpenAI
    client = OpenAI()
    rows = pending()
    if not rows:
        print("no unfetched batches")
    for _, m in rows:
        b = client.batches.retrieve(m["batch_id"])
        c = b.request_counts
        line = f"{m['batch_id']} {b.status}: {c.completed}/{c.total} done, {c.failed} failed; submitted {m['submitted']}"
        # rate since work started, and the finish it implies; "in_progress" includes queue time OpenAI does not show
        if b.status == "in_progress" and c.completed:
            rate = c.completed / max(time.time() - b.in_progress_at, 1)
            line += f"; {rate * 60:.1f}/min, ETA ~{clock(time.time() + (c.total - c.completed - c.failed) / rate)}"
        print(f"{line} -> {m['spec']['out_dir']}")


def fetch(batch_id):
    """Save the images of every finished batch (or just `batch_id`), report failures and cost, delete the uploads."""
    from openai import OpenAI
    client = OpenAI()
    rows = [(f, m) for f, m in pending() if batch_id in (None, m["batch_id"])]
    if not rows:
        print("no unfetched batches" + (f" with id {batch_id}" if batch_id else ""))
    for f, m in rows:
        b = client.batches.retrieve(m["batch_id"])
        if b.status not in ("completed", "expired", "cancelled"):
            print(f"{m['batch_id']} still {b.status}")
            continue
        spec = m["spec"]
        jobs = {j["name"]: j for j in spec["jobs"]}
        path(spec["out_dir"]).mkdir(parents=True, exist_ok=True)
        total = 0.0
        # the output file holds one line per SUCCESSFUL request, in no particular order
        for raw in (client.files.content(b.output_file_id).text.splitlines() if b.output_file_id else []):
            r = json.loads(raw)
            body = r["response"]["body"]
            if r["response"]["status_code"] != 200:
                print(f"FAILED {r['custom_id']}: {body.get('error')}")
                continue
            for t, d in zip(targets(spec, jobs[r["custom_id"]], len(body["data"])), body["data"]):
                if t.exists():
                    print(f"  exists, not overwritten: {t}")
                    continue
                t.write_bytes(base64.b64decode(d["b64_json"]))
            c = cost(body.get("usage"))
            total += c
            print(f"  {r['custom_id']}: {len(body['data'])} image(s), ${c:.4f}")
        # failed and expired requests are in a separate error file
        for raw in (client.files.content(b.error_file_id).text.splitlines() if b.error_file_id else []):
            r = json.loads(raw)
            # external data: an error line carries its reason in either place
            err = r.get("error") or ((r.get("response") or {}).get("body") or {}).get("error")
            print(f"FAILED {r['custom_id']}: {err}")
        for fid in [m["input_file_id"], *m["ref_file_ids"].values()]:
            client.files.delete(fid)
        m["fetched"] = time.strftime("%Y-%m-%d %H:%M:%S")
        m["status"] = b.status
        record_times(m, b)
        m["cost_usd"] = round(total, 4)
        f.write_text(json.dumps(m, indent=2))
        print(f"{m['batch_id']} {b.status}: ${total:.4f} at batch rates -> {spec['out_dir']}")


def record_times(m, b):
    """Keep the batch's stage timestamps and its submit-to-done wait in the manifest."""
    stages = ["created", "in_progress", "finalizing", "completed", "expired", "cancelled"]
    m["times"] = {k: clock(getattr(b, f"{k}_at")) for k in stages if getattr(b, f"{k}_at", None)}
    end = b.completed_at or b.expired_at or b.cancelled_at
    m["wait_s"] = end - b.created_at
    print(f"  waited {m['wait_s']} s: " + ", ".join(f"{k} {v}" for k, v in m["times"].items()))


def selftest():
    """Assert the size rules and the batch-rate cost."""
    assert size_error("2048x1280") is None
    assert size_error("1024x1024") is None
    assert size_error("auto") is None
    assert size_error("2050x1280") == "edges must be multiples of 16"
    assert size_error("4096x2048") == "max edge is 3840"
    assert size_error("3072x960") == "aspect beyond 3:1"
    assert size_error("512x512") == "total pixels outside 655,360-8,294,400"
    # a 2048x1280 high scene edit: 1,664 out, 1,104 image in, 250 text in -> $0.060 sync, half in batch
    u = {
        "input_tokens": 1354,
        "input_tokens_details": {"image_tokens": 1104, "text_tokens": 250},
        "output_tokens": 1664,
    }
    assert abs(cost(u) - 0.0300) < 0.0001, cost(u)
    print("ok")


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["submit"] and len(a) in (2, 3):
        submit(a[1], a[2:] == ["--dry"])
    elif a == ["status"]:
        status()
    elif a[:1] == ["fetch"] and len(a) <= 2:
        fetch(a[1] if len(a) == 2 else None)
    elif a == ["selftest"]:
        selftest()
    else:
        sys.exit(__doc__)
