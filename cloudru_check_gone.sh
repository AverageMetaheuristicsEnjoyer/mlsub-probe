#!/bin/bash
set -uo pipefail
for p in /home/jovyan/xandi281/kimi-recsys-mac /home/jovyan/xandi281/kimi-recsys-corrected /workspace-SR006.nfs3/xandi281/kimi-recsys-corrected; do
  if [ -e "$p" ]; then echo "PRESENT $p"; else echo "GONE $p"; fi
done
df -h /home/jovyan /workspace-SR006.nfs3 | tail -n +1
echo CHECK_DONE
