#!/usr/bin/env bash
# One way backup of ~/Documents to Google Drive: Drive is made identical to the
# local folder, deletions included. Not the two way sync-gdrive-enseirb.
#
# Because deletions travel, a machine just reinstalled under the same hostname
# would empty its own backup before the files are copied back. Hence:
#   - a system that never sent a backup does not touch one that is already on
#     Drive, and an empty source is refused;
#   - a run that deletes more than MAX_DELETE files stops there, and so does
#     every later one, or each would delete that many again;
#   - whatever a run deletes or replaces on Drive is moved to
#     <host>_old/<date>/, next to the backup. Never emptied: do it by hand.
#
# Naming the limit by hand goes through, once ~/Documents is known to be right.
# Give it more than the number of deletions you expect:
#   MAX_DELETE=500 backup-to-gdrive.sh
#
# A file that becomes excluded is no longer sent, but its copy on Drive stays.
set -uo pipefail

# === CONFIGURATION ===
# Personal paths live outside the repository (see examples/ in the repository).
CONF_DIR="${BACKUP_GDRIVE_CONF_DIR:-$HOME/.config/backup-to-gdrive}"
FILTERS="$CONF_DIR/filters"

SRC1="$HOME/Documents"                            # first source
SRC2=""                                           # second source, optional
BASE_REMOTE="gdrive:_BackupsLinux"                # root on Drive
STATE="$HOME/.local/state/backup-to-gdrive/last"  # ok, or stopped at the limit

# Optional local overrides: SRC1, SRC2, BASE_REMOTE, MAX_DELETE
given="${MAX_DELETE:-}"
MAX_DELETE=500
[ -r "$CONF_DIR/config" ] && . "$CONF_DIR/config"
MAX_DELETE="${given:-$MAX_DELETE}"

HOST="$(hostname)"                                # machine name
DEST="$BASE_REMOTE/$HOST"                         # main remote folder
OLD="$BASE_REMOTE/${HOST}_old/$(date +%F_%H%M%S)" # what this run replaces

# Started by a timer, nobody reads stderr: a failure is also sent to the desktop.
fail() {
    echo "backup-to-gdrive: $*" >&2
    command -v notify-send >/dev/null && notify-send -u critical "backup-to-gdrive" "$*" 2>/dev/null
    exit 1
}

[ -n "$HOST" ] || fail "no hostname, so no folder of its own on Drive"
[ -r "$FILTERS" ] || fail "missing filters file: $FILTERS (copy examples/backup-to-gdrive.filters from the repository and adapt it)"

mkdir -p "$(dirname "$STATE")" || fail "cannot write $STATE"
if [ -z "$given" ] && [ "$(cat "$STATE" 2>/dev/null)" != ok ]; then
    there=$(rclone lsf "$DEST" 2>/dev/null)
    case $? in 0|3) ;; *) fail "cannot read $DEST" ;; esac   # 3: no such folder
    [ -z "$there" ] || fail "$DEST exists, and this system never sent a backup or the last one stopped at the limit. Check that ~/Documents is complete, then run MAX_DELETE=<more than the deletions you expect> backup-to-gdrive.sh"
fi

# === SYNCHRONISATION ===
backup() {  # backup <source> <name on Drive> [rclone options]
    local src=$1 name=$2; shift 2
    [ -n "$(ls -A "$src" 2>/dev/null)" ] || fail "$src is empty or missing, nothing sent"
    # Allowed to go on from here. Written before the transfer: after a first one
    # cut short, what it did send must not pass for the backup of an old system.
    echo ok > "$STATE" || fail "cannot write $STATE"
    rclone sync \
        --verbose \
        --progress \
        --transfers 4 \
        --checkers 8 \
        --copy-links \
        --fast-list \
        --max-delete "$MAX_DELETE" \
        --backup-dir "$OLD/$name" \
        "$@" \
        "$src" \
        "$DEST/$name"
    case $? in
        0) ;;
        # Fatal, the deletion limit among others. The next run would go on
        # deleting, a network error (any other code) is just tried again.
        7) echo stopped > "$STATE"
           fail "the backup of $src stopped, probably at $MAX_DELETE deletions. Check that $src is complete, then run MAX_DELETE=<more than the deletions you expect> backup-to-gdrive.sh" ;;
        *) fail "the backup of $src failed, run it by hand to see why" ;;
    esac
}

# What can be rebuilt or downloaded again, then secrets. data/ is not in the
# list: it may hold the only copy of something. A large one goes in the filters.
exclude=(
    # Editors, logs, temporary files
    "*~" ".vscode*" ".idea/**" "*.log" ".cache/**" "tmp/**" "temp/**"
    "**/video/**" "**/videos/**"
    # Repositories are backed up by pushing them
    ".git/**"
    # Build output
    "*.o" "*.a" "*.so" "*.so.*" "*.out" "*.dot" "*.gcda" "*.gcno" "*.class"
    "build/**" "dist/**" "target/**" "coverage/**" ".gradle/**" "gsl-2.8/**"
    "node_modules/**" "package-lock.json" ".next/**"
    # Python environments and caches
    ".venv/**" "venv/**" "env/**" "site-packages/**" ".tox/**"
    "__pycache__/**" "*.pyc" "*.pyo" ".ipynb_checkpoints/**"
    ".mypy_cache/**" ".pytest_cache/**" ".ruff_cache/**"
    # Machine learning: run logs, arrays, datasets, model weights. Weights worth
    # keeping are put on Drive by hand.
    "wandb/**" "mlruns/**" "lightning_logs/**" "checkpoints/**"
    "*.npy" "*.npz" "*.parquet" "*.h5" "*.hdf5" "*.pkl" "*-ubyte" "*-ubyte.gz"
    "*.pt" "*.pth" "*.ckpt" "*.safetensors" "*.onnx"
    # Secrets: Drive holds them in clear
    ".env" ".env.*" "*.pem" "*.key" "id_rsa*" "id_ed25519*" "id_ecdsa*"
)
options=(--filter-from "$FILTERS")
for pattern in "${exclude[@]}"; do options+=(--exclude "$pattern"); done

backup "$SRC1" Documents "${options[@]}"

# Second source: synced as is, without filters, when it is
# set in the config file. When it is missing, there is simply nothing to do.
[ -z "$SRC2" ] || backup "$SRC2" "$(basename "$SRC2")"
