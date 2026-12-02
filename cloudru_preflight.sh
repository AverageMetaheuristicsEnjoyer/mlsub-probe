#!/bin/bash
set -uo pipefail
echo "HOST=$(hostname) DATE=$(date -u +%FT%TZ)"
id
for p in /home/jovyan /workspace-SR006.nfs3; do
  echo "--- mount $p"; ls -ld "$p" 2>&1; df -h "$p" 2>&1 | tail -1
done
for p in /home/jovyan/xandi281/kimi-recsys-mac /home/jovyan/xandi281/kimi-recsys-corrected /workspace-SR006.nfs3/xandi281/kimi-recsys-corrected; do
  echo "=== $p"
  if [ -d "$p" ]; then
    du -sb "$p" 2>&1
    echo "files=$(find "$p" -type f 2>/dev/null | wc -l) links=$(find "$p" -type l 2>/dev/null | wc -l)"
  else
    echo MISSING
  fi
done
for t in rsync ssh scp tar sha256sum python3 curl; do printf "%s: " "$t"; command -v "$t" || echo MISSING; done
python3 - <<'PY'
import socket
try:
    s = socket.create_connection(("159.138.21.126", 22), 20)
    s.settimeout(10)
    print("TCP 159.138.21.126:22 OK", s.recv(80))
    s.close()
except Exception as e:
    print("TCP 159.138.21.126:22 ERR", repr(e))
PY
echo PRELIGHT_DONE
