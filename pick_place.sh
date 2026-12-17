#!/usr/bin/env bash
set -euo pipefail
repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd -- "$repo_dir"
if [[ "${1:-}" == --help || "${1:-}" == -h ]]; then
  echo 'Usage: ./pick_place.sh [--check | --execute] [--clear-workspace] [--speed 0.2]'
  echo 'Default: preview the whole sequence without moving the robot.'
  echo '--execute: operator-reviewed execution with modeled wall/table.'
  echo '--clear-workspace: use confirmed real clearance instead of the wall/table requirement.'
  exit 0
fi
# Also prevents concurrent runs from two terminals on this computer.
exec 9>/tmp/jaco-pick-place.lock
flock -n 9 || { echo 'Another pick-and-place runner is active.' >&2; exit 1; }
docker compose cp config/taught_poses.yaml jaco:/tmp/demo_poses.yaml
docker compose cp scripts/pick_place.py jaco:/tmp/pick_place_demo.py
exec docker compose exec jaco /jaco-entrypoint.sh python3 /tmp/pick_place_demo.py --poses /tmp/demo_poses.yaml "$@"
