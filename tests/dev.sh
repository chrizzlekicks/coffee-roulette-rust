#!/usr/bin/env bash
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/bin"
cat > "$tmp/bin/cargo" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$DATABASE_URL|$APP_ENV|$BIND_ADDR|$APP_ORIGIN|$COOKIE_SECRET|$*" > "$TEST_DIR/cargo"
sleep 300 &
echo $! > "$TEST_DIR/cargo-child"
if [[ ${FAIL_CARGO:-} == yes ]]; then
  while [[ ! -f $TEST_DIR/npm-child ]]; do sleep .01; done
  exit 7
fi
wait
STUB
cat > "$tmp/bin/npm" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" > "$TEST_DIR/npm"
sleep 300 &
echo $! > "$TEST_DIR/npm-child"
wait
STUB
chmod +x "$tmp/bin/"*
export PATH="$tmp/bin:$PATH" TEST_DIR="$tmp"
unset DATABASE_URL APP_ENV BIND_ADDR APP_ORIGIN COOKIE_SECRET || true
check_children() {
  for file in "$tmp/cargo-child" "$tmp/npm-child"; do
    pid=$(cat "$file")
    for _ in {1..100}; do
      [[ ! -r /proc/$pid/stat ]] && break
      [[ $(awk '{print $3}' "/proc/$pid/stat" 2>/dev/null || true) == Z ]] && break
      sleep .01
    done
    if [[ -r /proc/$pid/stat ]] && [[ $(awk '{print $3}' "/proc/$pid/stat" 2>/dev/null || true) != Z ]]; then
      echo "child $pid still running" >&2; exit 1
    fi
  done
}
set +e
FAIL_CARGO=yes "$root/bin/dev" > "$tmp/out" 2>&1
status=$?
set -e
[[ $status == 7 ]]
check_children
grep -q '^postgres://postgres:postgres@127.0.0.1:5432/coffee_roulette|development|127.0.0.1:3001|http://localhost:3000|.\+|run -- serve$' "$tmp/cargo"
grep -qx 'run dev' "$tmp/npm"
rm "$tmp/cargo-child" "$tmp/npm-child"
DATABASE_URL=custom-db COOKIE_SECRET=retained APP_ENV=production BIND_ADDR=0.0.0.0:4000 APP_ORIGIN=https://stale.example "$root/bin/dev" > "$tmp/out" 2>&1 &
dev=$!
for _ in {1..200}; do [[ -f $tmp/cargo-child && -f $tmp/npm-child ]] && break; sleep .01; done
[[ -f $tmp/cargo-child && -f $tmp/npm-child ]]
kill -TERM "$dev"
set +e
wait "$dev"
status=$?
set -e
[[ $status == 143 ]]
check_children
grep -qx 'custom-db|development|127.0.0.1:3001|http://localhost:3000|retained|run -- serve' "$tmp/cargo"
grep -qx 'run dev' "$tmp/npm"
echo 'bin/dev tests passed'
