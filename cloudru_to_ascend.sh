#!/bin/bash
set -euo pipefail

DEST_ROOT=/data/cloudru-runs
HOST=159.138.21.126
USER=cloudru
WORK=/tmp/cloudru-transfer
mkdir -p "$WORK"
chmod 700 "$WORK"

python3 - <<'PY'
import base64, os, pathlib
parts = []
for i in range(20):
    v = os.environ.get("CLOUDRU_KEY_B64_%02d" % i)
    if not v:
        break
    parts.append(v)
if not parts:
    raise SystemExit("no key chunks in environment")
raw = base64.b64decode("".join(parts))
p = pathlib.Path("/tmp/cloudru-transfer/id_cloudru")
p.write_bytes(raw)
p.chmod(0o600)
print("KEY_BYTES=%d" % len(raw))
PY

SSH_OPTS=(-i "$WORK/id_cloudru" -o BatchMode=yes -o IdentitiesOnly=yes
  -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$WORK/known_hosts"
  -o ConnectTimeout=30 -o ServerAliveInterval=30 -o ServerAliveCountMax=10
  -o ControlMaster=auto -o ControlPath="$WORK/cm-%r@%h:%p" -o ControlPersist=600)
SSH=(ssh "${SSH_OPTS[@]}" "$USER@$HOST")

remote() { "${SSH[@]}" "$@"; }

remote "id; df -h $DEST_ROOT | tail -1"

pairs=(
  "/home/jovyan/xandi281/kimi-recsys-mac|jovyan/kimi-recsys-mac"
  "/home/jovyan/xandi281/kimi-recsys-corrected|jovyan/kimi-recsys-corrected"
  "/workspace-SR006.nfs3/xandi281/kimi-recsys-corrected|nfs3/kimi-recsys-corrected"
)

for pair in "${pairs[@]}"; do
  src="${pair%%|*}"
  rel="${pair##*|}"
  dst="$DEST_ROOT/$rel"
  echo "=== SOURCE $src"
  echo "=== DEST   $dst"
  test -d "$src" || { echo "MISSING SOURCE $src"; exit 2; }

  echo "--- manifest $(date -u +%FT%TZ)"
  ( cd "$src" && find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 -r sha256sum > SHA256SUMS )
  echo "manifest_bytes=$(stat -c %s "$src/SHA256SUMS") files=$(wc -l < "$src/SHA256SUMS")"

  remote "mkdir -p '$dst' '$dst/.done'"

  mapfile -d '' entries < <(cd "$src" && find . -mindepth 1 -maxdepth 1 -print0 | sort -z)
  for entry in "${entries[@]}"; do
    base="${entry#./}"
    if remote "test -f '$dst/.done/$base'"; then
      echo "SKIP $base"
      continue
    fi
    size=$(du -sb "$src/$base" | cut -f1)
    echo "START $base bytes=$size $(date -u +%FT%TZ)"
    ok=0
    for attempt in 1 2 3; do
      if tar -C "$src" --no-same-owner -cf - -- "$base" | remote "tar -C '$dst' --no-same-owner -xf -"; then
        ok=1
        break
      fi
      echo "RETRY $base attempt=$attempt rc=$?"
      sleep 10
    done
    if [ "$ok" -ne 1 ]; then
      echo "FAILED $base"
      exit 3
    fi
    remote "touch '$dst/.done/$base'"
    echo "DONE $base $(date -u +%FT%TZ)"
  done

  echo "--- verify $rel $(date -u +%FT%TZ)"
  remote "cd '$dst' && sha256sum -c SHA256SUMS > .verify.log 2>&1; rc=\$?; tail -n 3 .verify.log; echo VERIFY_RC=\$rc; exit \$rc"
  remote "rm -rf '$dst/.done'"
  echo "=== VERIFIED $rel"
done

echo "TRANSFER_RESULT=OK $(date -u +%FT%TZ)"
