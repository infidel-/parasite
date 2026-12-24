#!/bin/bash
# runs one of the headless tests on the test box, yuggoth, never on this machine unless told to (the user, 2026-12-25:
# "let's do the same here for all versions", as in nullstone and bounty). the Makefiles build first, then call this
#
# usage: tools/box.sh tools/test.mjs [--run <id> | --quick | ...]     the bots
#        tools/box.sh tools/tty-test.mjs [--size 80x24 ...]           the terminal version
#        tools/box.sh tools/genrun.mjs [--count N ...]                area generation
#        `make test TEST_HOST=`, or TEST_HOST= in front of this script, runs it on this machine
#
# env has the box's ssh name, its folder and how many bots play at once there (TEST_HOST, TEST_DIR, TEST_WORKERS); the box
# needs only node. each run going at the same time gets a folder of its own there, run-1 to run-6, so a build here changes
# nothing under it. what the bots write into tests/out/ and reports/ comes back, and nothing else does (--report, --raw)
set -uo pipefail
cd "$(dirname "$0")/.."
# a key of env (KEY=value, the value may hold a space)
key() { sed -n "s/^$1=//p" env; }
host=${TEST_HOST-$(key TEST_HOST)}
if [ -z "$host" ]; then
  exec node "$@"
fi
dir=$(key TEST_DIR)
build=$(key BUILD)
if [ -z "$dir" ] || [ -z "$build" ]; then
  echo "env: TEST_DIR or BUILD is empty" >&2
  exit 2
fi

# what each one reads. the installed game's mods and sounds go along (/./ is where their path on the box starts)
game=(tools/env.mjs electron/tty electron/lang tests/saves "$build/./dev" "$build/./resources/app/sound")
case "${1:-}" in
  tools/test.mjs) files=(bin/test.js tests/known.json "${game[@]}") ;;
  tools/tty-test.mjs) files=(bin/tty.js bin/tty-host.js electron/app.html electron/app.css src/_UIState.hx "${game[@]}") ;;
  tools/genrun.mjs) files=(bin/genrun.js) ;;
  *)
    echo "usage: tools/box.sh tools/test.mjs|tools/tty-test.mjs|tools/genrun.mjs [arguments]" >&2
    exit 2 ;;
esac

# the first run folder that nothing here is using, or a wait for the last
for i in 1 2 3 4 5 6; do
  exec 9>"/tmp/parasite-test-$i.lock"
  flock -n 9 && break
done
flock 9
run=$dir/run-$i

# --delete: a fixture, mod or sound that is gone here goes there too (only inside the folders sent whole). a new run
# folder copies the first one's sounds instead of waiting for the network
for try in 1 2; do
  rsync -rtRz --delete --mkpath --copy-dest=../run-1 -e 'ssh -o ConnectTimeout=5' "$1" "${files[@]}" "$host:$run/"
  sent=$?
  # 23: some files weren't read. WSL runs out of memory for C: now and then when several runs send much at once
  [ $sent = 23 ] || break
done
if [ $sent != 0 ]; then
  echo "tests: couldn't send the files to $host, so nothing was tested. to run them on this machine: TEST_HOST= after make, or in front of tools/box.sh" >&2
  exit 2
fi

# a login bash, whatever the box's shell is: that is where its node is on the path. all on one line, as fish there can't read
# the $'\n' that %q makes of a line break. the box stops the run, bots and all (timeout signals its whole group), when its
# stdin closes, which is when this script ends, however it ends
cmd="cd $run && rm -rf tests/out reports && mkdir -p tests/out reports &&"
cmd+=" printf '%s\n' BUILD=\$PWD WORKERS=$(key TEST_WORKERS) > env || exit 2; exec 3<&0;"
cmd+=" timeout 3600 node $(printf '%q ' "$@") < /dev/null & run=\$!;"
cmd+=" { cat <&3; kill \$run; } > /dev/null 2>&1 & watch=\$!;"
cmd+=" wait \$run; code=\$?; kill \$watch; exit \$code"
exec 8> >(exec ssh -o ServerAliveInterval=10 "$host" "bash -lc $(printf %q "$cmd")")
wait $!
code=$?
if [ "$1" = tools/test.mjs ]; then
  # a run whose files didn't come back isn't a good one
  rsync -rtRz "$host:$run/./tests/out" "$host:$run/./reports" . || [ $code != 0 ] || code=2
fi
exit $code
