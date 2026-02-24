#!/bin/bash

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

human_size() {
    local BYTES=$1
    if [ "$BYTES" -lt 1073741824 ]; then
        awk "BEGIN {printf \"%.2f MB\", $BYTES/1024/1024}"
    else
        awk "BEGIN {printf \"%.2f GB\", $BYTES/1024/1024/1024}"
    fi
}

for SRC in "${SOURCES[@]}"; do
    NAME=$(basename "$SRC")
    LOGFILE="$LOGDIR/${NAME}.txt"

    DATESTR=$(date +"%Y-%m-%d %H:%M:%S")
    START=$(date +%s)

    RSYNC_OUTPUT=$(rsync -avh --stats "$SRC" "$TARGET" 2>&1)
    END=$(date +%s)
    ELAPSED=$((END - START))

    SIZE_BYTES=$(echo "$RSYNC_OUTPUT" | grep "Total transferred file size" | awk '{print $5}')
    TOTAL_BYTES=$((TOTAL_BYTES + SIZE_BYTES))

    SIZE_HUMAN=$(human_size "$SIZE_BYTES")

    {
        echo "----------------------------------------"
        echo "$DATESTR"
        echo "Folder: $NAME"
        echo "Transferred: $SIZE_HUMAN"
        echo "Elapsed: ${ELAPSED}s"
        echo ""
        echo "Rsync statistics:"
        echo "$RSYNC_OUTPUT"
        echo "----------------------------------------"
        echo ""
    } >> "$LOGFILE"

done

TOTAL_END=$(date +%s)
TOTAL_ELAPSED=$((TOTAL_END - TOTAL_START))
TOTAL_HUMAN=$(human_size "$TOTAL_BYTES")

echo "----------------------------------------"
echo "Backup completed"
echo "Total transferred: $TOTAL_HUMAN"
echo "Total time: ${TOTAL_ELAPSED}s"
echo "----------------------------------------"