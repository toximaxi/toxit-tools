#!/bin/bash

set -o pipefail

TARGET="$1"
shift
SOURCES=("$@")

if [ -z "$TARGET" ] || [ ${#SOURCES[@]} -eq 0 ]; then
    echo "Usage: $0 <target_dir> <source1> <source2> ..."
    exit 1
fi

LOGDIR="$TARGET/logs"
mkdir -p "$LOGDIR"

TOTAL_START=$(date +%s)
TOTAL_BYTES=0
SUMMARY_LOG="$LOGDIR/summary.log"

human_size() {
    local BYTES=$1
    if [ "$BYTES" -lt 1073741824 ]; then
        awk "BEGIN {printf \"%.2f MB\", $BYTES/1024/1024}"
    else
        awk "BEGIN {printf \"%.2f GB\", $BYTES/1024/1024/1024}"
    fi
}

echo "Backup started: $(date)" >> "$SUMMARY_LOG"
echo "----------------------------------------" >> "$SUMMARY_LOG"

for SRC in "${SOURCES[@]}"; do
    NAME=$(basename "$SRC")
    LOGFILE="$LOGDIR/${NAME}.log"

    DATESTR=$(date +"%Y-%m-%d %H:%M:%S")
    START=$(date +%s)

    {
        echo "----------------------------------------"
        echo "$DATESTR"
        echo "Source: $SRC"
        echo "Target: $TARGET"
        echo ""
        echo "Rsync output:"
    } >> "$LOGFILE"

    # Run rsync and log at the same time.
    RSYNC_OUTPUT=$(rsync -avh --stats "$SRC" "$TARGET" 2>&1 | tee -a "$LOGFILE")
    RSYNC_EXIT=$?

    END=$(date +%s)
    ELAPSED=$((END - START))

    if [ $RSYNC_EXIT -ne 0 ]; then
        echo "ERROR: rsync failed for $SRC (exit code $RSYNC_EXIT)" | tee -a "$LOGFILE" "$SUMMARY_LOG"
        continue
    fi

    SIZE_BYTES=$(echo "$RSYNC_OUTPUT" | grep "Total transferred file size" | awk '{print $5}')
    SIZE_BYTES=${SIZE_BYTES:-0}
    TOTAL_BYTES=$((TOTAL_BYTES + SIZE_BYTES))

    SIZE_HUMAN=$(human_size "$SIZE_BYTES")

    {
        echo ""
        echo "Transferred: $SIZE_HUMAN"
        echo "Elapsed: ${ELAPSED}s"
        echo "----------------------------------------"
        echo ""
    } >> "$LOGFILE"

    echo "$NAME: $SIZE_HUMAN in ${ELAPSED}s" >> "$SUMMARY_LOG"

done

TOTAL_END=$(date +%s)
TOTAL_ELAPSED=$((TOTAL_END - TOTAL_START))
TOTAL_HUMAN=$(human_size "$TOTAL_BYTES")

{
    echo "----------------------------------------"
    echo "Backup completed: $(date)"
    echo "Total transferred: $TOTAL_HUMAN"
    echo "Total time: ${TOTAL_ELAPSED}s"
    echo "----------------------------------------"
    echo ""
} >> "$SUMMARY_LOG"

echo "Backup completed."
echo "Total transferred: $TOTAL_HUMAN"
echo "Total time: ${TOTAL_ELAPSED}s"
echo "Summary log: $SUMMARY_LOG"