#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: $0 <pid> <process-label>" >&2
  exit 2
fi

pid="$1"
process_label="$2"

if [[ ! "$pid" =~ ^[1-9][0-9]*$ ]]; then
  echo "$process_label has an invalid process identifier: $pid" >&2
  exit 1
fi

if ! kill -0 "$pid" 2>/dev/null; then
  exit 0
fi

if ! kill -TERM "$pid" 2>/dev/null && kill -0 "$pid" 2>/dev/null; then
  echo "Failed to send SIGTERM to $process_label process $pid." >&2
  exit 1
fi

for _ in $(seq 1 10); do
  if ! kill -0 "$pid" 2>/dev/null; then
    exit 0
  fi
  sleep 1
done

echo "$process_label process $pid did not stop after SIGTERM; sending SIGKILL." >&2
if ! kill -KILL "$pid" 2>/dev/null && kill -0 "$pid" 2>/dev/null; then
  echo "Failed to send SIGKILL to $process_label process $pid." >&2
  exit 1
fi

for _ in $(seq 1 5); do
  if ! kill -0 "$pid" 2>/dev/null; then
    exit 0
  fi
  sleep 1
done

echo "$process_label process $pid remained alive after SIGKILL." >&2
exit 1
