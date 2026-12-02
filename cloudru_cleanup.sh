#!/bin/bash
set -euo pipefail
echo "BEFORE $(date -u +%FT%TZ)"
df -h /home/jovyan /workspace-SR006.nfs3 | tail -n +1
for p in /home/jovyan/xandi281/kimi-recsys-mac /home/jovyan/xandi281/kimi-recsys-corrected /workspace-SR006.nfs3/xandi281/kimi-recsys-corrected; do
  case "$p" in
    /home/jovyan/xandi281/kimi-recsys-mac|/home/jovyan/xandi281/kimi-recsys-corrected|/workspace-SR006.nfs3/xandi281/kimi-recsys-corrected) ;;
    *) echo "REFUSE $p"; exit 2 ;;
  esac
  if [ -d "$p" ]; then
    echo "REMOVING $p bytes=$(du -sb "$p" | cut -f1) files=$(find "$p" -type f | wc -l)"
    rm -rf -- "$p"
    echo "REMOVED $p"
  else
    echo "ALREADY_GONE $p"
  fi
done
echo "AFTER $(date -u +%FT%TZ)"
df -h /home/jovyan /workspace-SR006.nfs3 | tail -n +1
for p in /home/jovyan/xandi281/kimi-recsys-mac /home/jovyan/xandi281/kimi-recsys-corrected /workspace-SR006.nfs3/xandi281/kimi-recsys-corrected; do
  [ -e "$p" ] && { echo "STILL_PRESENT $p"; exit 3; } || echo "GONE $p"
done
echo "CLEANUP_RESULT=OK"
