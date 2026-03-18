#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KEEP_UP="${KEEP_UP:-0}"

cleanup() {
  if [[ "$KEEP_UP" != "1" ]]; then
    docker compose -f "$ROOT_DIR/docker-compose.yml" down -v >/dev/null 2>&1 || true
  fi
}

wait_for() {
  local url="$1"
  local attempts="${2:-60}"

  for _ in $(seq 1 "$attempts"); do
    if curl -fsS "$url" >/dev/null 2>&1; then
      return 0
    fi
    sleep 1
  done

  echo "timed out waiting for $url" >&2
  return 1
}

assert_json_field() {
  local json="$1"
  local field_path="$2"
  local expected="$3"

  JSON_INPUT="$json" python3 - "$field_path" "$expected" <<'PY'
import json
import os
import sys

path = sys.argv[1].split(".")
expected = sys.argv[2]
data = json.loads(os.environ["JSON_INPUT"])

value = data
for part in path:
    value = value[part]

if str(value) != expected:
    print(f"expected {path}={expected!r}, got {value!r}", file=sys.stderr)
    sys.exit(1)
PY
}

assert_token_count() {
  local expected="$1"
  local stats
  stats="$(curl -fsS http://localhost:3001/stats)"
  assert_json_field "$stats" "issued_tokens" "$expected"
}

trap cleanup EXIT

docker compose -f "$ROOT_DIR/docker-compose.yml" down -v >/dev/null 2>&1 || true
docker compose -f "$ROOT_DIR/docker-compose.yml" up --build -d

wait_for "http://localhost:3001/stats"
wait_for "http://localhost:8001"
wait_for "http://localhost:8000/demo/headers"

first_response="$(curl -fsS http://localhost:8000/demo/headers)"
assert_json_field "$first_response" "authorization" "Bearer demo-token-1"
assert_token_count "1"

second_response="$(curl -fsS http://localhost:8000/demo/headers)"
assert_json_field "$second_response" "authorization" "Bearer demo-token-1"
assert_token_count "1"

sleep 6

third_response="$(curl -fsS http://localhost:8000/demo/headers)"
assert_json_field "$third_response" "authorization" "Bearer demo-token-2"
assert_token_count "2"

curl -fsS http://localhost:8000/demo/unauthorized >/dev/null || true

fourth_response="$(curl -fsS http://localhost:8000/demo/headers)"
assert_json_field "$fourth_response" "authorization" "Bearer demo-token-3"
assert_token_count "3"

echo "verification succeeded"
