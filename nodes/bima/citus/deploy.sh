#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

SERVICES=(
  dw-coordinator
  dw-worker-1
  dw-worker-2
  dw-worker-3
  dm-master
  dm-worker-1
  dm-worker-2
  dm-worker-3
)
WAIT_TIMEOUT="${WAIT_TIMEOUT:-180}"

log() {
  printf '[citus] %s\n' "$*"
}

fail() {
  printf '[citus] ERROR: %s\n' "$*" >&2
  exit 1
}

generate_password() {
  if command -v openssl >/dev/null 2>&1; then
    openssl rand -hex 16
  else
    od -An -N16 -tx1 /dev/urandom | tr -d ' \n'
  fi
}

create_env() {
  local image="${CITUS_IMAGE:-}"

  if [ -z "$image" ]; then
    [ -t 0 ] || fail "No .env found and CITUS_IMAGE is not set. Set CITUS_IMAGE to a Citus image and rerun."
    read -r -p "Citus image (for example citusdata/citus:<version>): " image || true
  fi

  [ -n "$image" ] || fail "A Citus image is required."
  case "$image" in
    *CHANGE_ME*|*change-me*|*change_me*)
      fail "The Citus image still looks like a placeholder: $image"
      ;;
  esac

  local dw_password="${DW_POSTGRES_PASSWORD:-$(generate_password)}"
  local dm_password="${DM_POSTGRES_PASSWORD:-$(generate_password)}"
  local tmp
  tmp="$(mktemp)"

  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      CITUS_IMAGE=*) line="CITUS_IMAGE=${image}" ;;
      DW_POSTGRES_PASSWORD=*) line="DW_POSTGRES_PASSWORD=${dw_password}" ;;
      DM_POSTGRES_PASSWORD=*) line="DM_POSTGRES_PASSWORD=${dm_password}" ;;
    esac
    printf '%s\n' "$line" >> "$tmp"
  done < .env.example

  mv "$tmp" .env
  chmod 600 .env
  log "Created .env with generated database passwords."
}

validate_env() {
  local var
  for var in \
    CITUS_IMAGE \
    DW_POSTGRES_USER DW_POSTGRES_PASSWORD DW_POSTGRES_DB \
    DM_POSTGRES_USER DM_POSTGRES_PASSWORD DM_POSTGRES_DB; do
    [ -n "${!var:-}" ] || fail "$var is not set in .env"
    case "${!var}" in
      *CHANGE_ME*|*change-me*|*change_me*)
        fail "$var still contains a placeholder in .env"
        ;;
    esac
  done
}

load_env() {
  [ -f .env ] || create_env

  set -a
  # shellcheck disable=SC1091
  . ./.env
  set +a

  validate_env
}

wait_healthy() {
  local service="$1"
  local start=$SECONDS
  local cid status

  while true; do
    cid="$(docker compose ps -q "$service")"
    if [ -n "$cid" ]; then
      status="$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "$cid" 2>/dev/null || true)"
      case "$status" in
        healthy)
          log "$service is healthy"
          return 0
          ;;
        exited|dead)
          fail "Container $service is $status"
          ;;
      esac
    fi

    if [ $((SECONDS - start)) -ge "$WAIT_TIMEOUT" ]; then
      fail "Timed out after ${WAIT_TIMEOUT}s waiting for $service (last status: ${status:-not created})"
    fi
    sleep 2
  done
}

psql_exec() {
  local coordinator="$1"
  local user="$2"
  local db="$3"
  local sql="$4"

  docker compose exec -T "$coordinator" psql \
    -v ON_ERROR_STOP=1 \
    -U "$user" \
    -d "$db" \
    -Atc "$sql"
}

node_add_function() {
  local coordinator="$1"
  local user="$2"
  local db="$3"
  local fn

  fn="$(psql_exec "$coordinator" "$user" "$db" \
    "SELECT CASE
       WHEN to_regprocedure('citus_add_node(text,integer)') IS NOT NULL THEN 'citus_add_node'
       WHEN to_regprocedure('master_add_node(text,integer)') IS NOT NULL THEN 'master_add_node'
       ELSE ''
     END;")"

  [ -n "$fn" ] || fail "No Citus node-registration function found in $coordinator. Check CITUS_IMAGE."
  printf '%s' "$fn"
}

register_cluster() {
  local coordinator="$1"
  local user="$2"
  local db="$3"
  shift 3
  local workers=("$@")
  local add_fn worker exists

  add_fn="$(node_add_function "$coordinator" "$user" "$db")"

  for worker in "${workers[@]}"; do
    exists="$(psql_exec "$coordinator" "$user" "$db" \
      "SELECT 1 FROM pg_dist_node WHERE nodename = '${worker}' AND nodeport = 5432 LIMIT 1;")"

    if [ "$exists" = "1" ]; then
      log "$worker is already registered with $coordinator"
      continue
    fi

    log "Registering $worker with $coordinator..."
    psql_exec "$coordinator" "$user" "$db" \
      "SELECT ${add_fn}('${worker}', 5432);" >/dev/null
  done
}

show_nodes() {
  local coordinator="$1"
  local user="$2"
  local db="$3"

  log "Registered nodes in $coordinator:"
  docker compose exec -T "$coordinator" psql -U "$user" -d "$db" \
    -c "SELECT nodename, nodeport FROM pg_dist_node ORDER BY nodename;"
}

command -v docker >/dev/null 2>&1 || fail "Docker is not installed. Install Docker Engine and the Compose plugin first."
docker compose version >/dev/null 2>&1 || fail "The Docker Compose plugin is required (docker compose)."
docker info >/dev/null 2>&1 || fail "The Docker daemon is not reachable. Start Docker and check your permissions."

load_env

log "Starting Citus containers..."
docker compose up -d

for service in "${SERVICES[@]}"; do
  wait_healthy "$service"
done

register_cluster \
  dw-coordinator "$DW_POSTGRES_USER" "$DW_POSTGRES_DB" \
  dw-worker-1 dw-worker-2 dw-worker-3

register_cluster \
  dm-master "$DM_POSTGRES_USER" "$DM_POSTGRES_DB" \
  dm-worker-1 dm-worker-2 dm-worker-3

show_nodes dw-coordinator "$DW_POSTGRES_USER" "$DW_POSTGRES_DB"
show_nodes dm-master "$DM_POSTGRES_USER" "$DM_POSTGRES_DB"

log "Citus deployment complete."
