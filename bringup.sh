#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd -- "$repo_dir"

usage() {
  cat <<'HELP'
Usage: ./bringup.sh [start|stop|restart|status|logs|build|rebuild]

  start    Prepare desktop display access and start the full stack (default).
  stop     Stop and remove the stack container.
  restart  Restart the stack with fresh display authorization.
  status   Show container status.
  logs     Follow stack logs; Ctrl+C exits logs and leaves the stack running.
  build    Build the image without starting the robot driver.
  rebuild  Build the image and recreate the stack container.

Starts the Kinova hardware driver, controllers, MoveIt 2 and RViz 2.
Run from your desktop session. Stop any other driver using this arm first.
Startup may initialize the gripper. No arm motion goals are submitted.
HELP
}

if (( $# > 1 )); then
  usage >&2
  exit 2
fi

action="${1:-start}"
case "$action" in
  -h|--help|help) usage; exit 0 ;;
  start|stop|restart|status|logs|build|rebuild) ;;
  *) usage >&2; exit 2 ;;
esac

command -v docker >/dev/null || { echo 'Docker is not installed.' >&2; exit 1; }
docker compose version >/dev/null
docker info >/dev/null 2>&1 || {
  echo 'Cannot access Docker. Check that the daemon is running and your user has access.' >&2
  exit 1
}

prepare_runtime() {
  [[ -d /dev/bus/usb ]] || { echo '/dev/bus/usb is unavailable.' >&2; exit 1; }
  [[ -d /dev/dri ]] || { echo '/dev/dri is unavailable for RViz graphics.' >&2; exit 1; }
  local vendor_file found=false
  for vendor_file in /sys/bus/usb/devices/*/idVendor; do
    if [[ -r "$vendor_file" ]] && [[ "$(< "$vendor_file")" == 22cd ]]; then
      found=true
      break
    fi
  done
  if [[ "$found" != true ]]; then
    echo 'No Kinova USB device detected. Power on the arm and connect its USB cable.' >&2
    exit 1
  fi
  export JACO_XAUTHORITY="${JACO_XAUTHORITY:-/tmp/jaco.xauth}"
  "$repo_dir/docker/prepare-display.sh"
  docker compose config --quiet
}

case "$action" in
  start)
    prepare_runtime
    docker compose up -d
    ;;
  restart)
    prepare_runtime
    docker compose up -d --force-recreate
    ;;
  rebuild)
    prepare_runtime
    docker compose build
    docker compose up -d --force-recreate
    ;;
  stop) docker compose down; exit 0 ;;
  status) docker compose ps -a; exit 0 ;;
  logs) exec docker compose logs -f --tail 100 ;;
  build) docker compose build; exit 0 ;;
esac

docker compose ps
echo 'Stack started. Hardware readiness must be confirmed from feedback or logs.'
echo "Logs: $repo_dir/bringup.sh logs"
echo "Stop: $repo_dir/bringup.sh stop"
