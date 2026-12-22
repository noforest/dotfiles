#!/usr/bin/env bash
# One way backup of ~/Documents to Google Drive: Drive is made identical to the
# local folder, deletions included. Not the two way sync-gdrive-enseirb.
#
# Because deletions travel, a machine just reinstalled under the same hostname
# would empty its own backup before the files are copied back. Hence:
#   - an empty source is refused;
#   - a run that deletes more than MAX_DELETE files stops there;
#   - whatever a run deletes or replaces on Drive is moved to
#     <host>_old/<date>/, next to the backup. Never emptied: do it by hand.
#
#   MAX_DELETE=5000 backup-to-gdrive.sh     after a big cleanup of ~/Documents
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
MAX_DELETE="${MAX_DELETE:-500}"

# Optional local overrides: SRC1, SRC2, BASE_REMOTE, MAX_DELETE
[ -r "$CONF_DIR/config" ] && . "$CONF_DIR/config"

HOST="$(hostname)"                                # machine name
DEST="$BASE_REMOTE/$HOST"                         # main remote folder
OLD="$BASE_REMOTE/${HOST}_old/$(date +%F_%H%M%S)" # what this run replaces

# Started by a timer, nobody reads stderr: a failure is also sent to the desktop.
fail() {
    echo "backup-to-gdrive: $*" >&2
    command -v notify-send >/dev/null && notify-send -u critical "backup-to-gdrive" "$*" 2>/dev/null
    exit 1
}

[ -r "$FILTERS" ] || fail "missing filters file: $FILTERS (copy examples/backup-to-gdrive.filters from the repository and adapt it)"

# === SYNCHRONISATION ===
backup() {  # backup <source> <name on Drive> [rclone options]
    local src=$1 name=$2; shift 2
    [ -n "$(ls -A "$src" 2>/dev/null)" ] || fail "$src is empty or missing, nothing sent"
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
        "$DEST/$name" \
        || fail "the backup of $src failed or stopped at $MAX_DELETE deletions, run it by hand to see why"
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
