#!/bin/bash
# Driver for the PS 9.7.2-2 vs 9.7.4-4 benchmark.
# Usage: ./run_97x.sh <version>:<run> [<version>:<run> ...]   e.g. 9.7.2-2:1 9.7.4-4:3
# Each job runs the 5M set then the 10M set; results go to benchmark_logs_97X/.
cd "$(dirname "$0")" || exit 1
OUT=benchmark_logs_97X
THREADS=1,4,16,32,64,128,256,512
mkdir -p "$OUT"
LOG="$OUT/driver_$(hostname -s).log"
log() { echo "$(date '+%F %T') $*" | tee -a "$LOG"; }

# Wait until no apt/unattended-upgrade activity
while pgrep -f '/usr/bin/unattended-upgrade( |$)' >/dev/null || pgrep -x 'apt|apt-get|dpkg' >/dev/null; do
    log "waiting for apt/unattended-upgrade to finish..."; sleep 60
done

for JOB in "$@"; do
    VER="${JOB%%:*}"; RUN="${JOB##*:}"
    SDIR=$(ls -d ~/servers/Percona-Server-${VER}-Linux.x86_64.glibc2.35-minimal 2>/dev/null)
    [ -d "$SDIR" ] || { log "ERROR: server dir for $VER not found"; exit 1; }
    for SET in "5M 32,12,2" "10M 64,24,4"; do
        read ROWS POOLS <<<"$SET"
        log "START ver=$VER run=$RUN rows=$ROWS pools=$POOLS"
        ./run_all.sh --server-dir="$SDIR" --log-dir="$OUT" --table-rows=$ROWS \
            --pool-size-list=$POOLS --thread-list=$THREADS --runs=1 --run-start=$RUN \
            --thread-pool=1 > "$OUT/console_$(hostname -s)_${VER}_run${RUN}_${ROWS}.log" 2>&1
        log "END   ver=$VER run=$RUN rows=$ROWS rc=$?"
    done
done
log "ALL DONE"
