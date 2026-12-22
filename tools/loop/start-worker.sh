#!/bin/bash
# start a worker session in the parasite repo itself (so the repo CLAUDE.md, the memory and the global rules all load)
# on a job's brief, for a controller session to drive (docs/worker-loop.md).
# usage: tools/loop/start-worker.sh <brief> [name]   brief: absolute, or relative to the repo; name default parasite-worker
# loops: tools/loop/worker-restart <name> writes the flag and stops claude, and this starts it again fresh in the same
# pane on the same brief; a plain /exit ends it.
# settings: a settings.json beside the brief is added to the session's (docs/jobs/models: a Stop hook that holds the
# worker until its reviews are clean, and the ponytail plugin off).
# model: MODEL=opus tools/loop/start-worker.sh ... (default sonnet); MODEL=opus tools/loop/worker-restart <name> switches
# it at the restart (the flag carries the model).
REPO=$(readlink -f "$(dirname "$(readlink -f "$0")")/../..")
BRIEF="$1"
[[ "$BRIEF" = /* ]] || BRIEF="$REPO/$BRIEF"
NAME="${2:-parasite-worker}"
MODEL="${MODEL:-sonnet}"
[ -f "$BRIEF" ] || { echo "no brief: $BRIEF"; exit 1; }
cd "$REPO"
FLAG="/tmp/parasite-worker-restart-$NAME"
# review.py and the stop hook keep one gate per worker
export PARASITE_WORKER="$NAME"
SETTINGS=()
[ -f "$(dirname "$BRIEF")/settings.json" ] && SETTINGS=(--settings "$(dirname "$BRIEF")/settings.json")
rm -f "$FLAG"
while :; do
  claude --model "$MODEL" --effort high -n "$NAME" --remote-control "$NAME" "${SETTINGS[@]}" \
    "Read docs/worker-loop.md (section Worker) and '$BRIEF', and follow them. You are the worker; the controller is named in the brief."
  [ -f "$FLAG" ] || break
  M=$(cat "$FLAG")
  [ -n "$M" ] && MODEL="$M"
  rm -f "$FLAG"
  echo "== $NAME: fresh $MODEL session on $BRIEF =="
done
