#!/usr/bin/env python3
"""Stop hook of a modelling worker (docs/jobs/models/settings.json): it can't end its turn while a gated piece is
neither clean twice in a row nor at the round cap. The verdicts are tools/loop/review.py's, never the worker's word.
Exit 0 lets it stop; exit 2 sends it back to work with stderr as the reason. `review.py --ask` allows one stop,
and so does the sixth stop in a row with no new round between."""
import json
import pathlib
import sys

import review

if not review.GATE.exists():
    sys.exit(0)
ask = review.ROOT / "ask"
if ask.exists():
    ask.unlink()
    sys.exit(0)
# a round is running in the background: its end wakes the worker
if review.BUSY.exists() and pathlib.Path("/proc/" + review.BUSY.read_text()).exists():
    sys.exit(0)
gate = json.loads(review.GATE.read_text())
left = [line for done, line in (review.state(k, gate["cap"]) for k in gate["keys"]) if not done]
if not left:
    sys.exit(0)
# five stops in a row without a new round: it is stuck, and holding it only burns money
n = sum(len(review.rounds(k)) for k in gate["keys"])
held = review.ROOT / "held.json"
last = json.loads(held.read_text()) if held.exists() else {}
count = last["count"] + 1 if last.get("rounds") == n else 1
held.write_text(json.dumps({"rounds": n, "count": count}))
if count > 5:
    sys.exit(0)
print("Not finished, keep going:\n" + "\n".join(left) + "\nFix every fault of the last round, then run "
    "tools/loop/review.py <kit> <name> again. If only the controller can unblock you: tools/loop/review.py --ask "
    "\"<question>\", message it, then stop.", file=sys.stderr)
sys.exit(2)
