#!/bin/bash
set -e

DST=~/webarena-images
BASE_URL="http://metis.lti.cs.cmu.edu/webarena-images"
NUM_CONN=8

cd "$DST"

parallel_download() {
    local url="$1"
    local output="$2"
    local conns="$3"

    if [ -f "$output" ]; then
        echo "  SKIP $output (already exists, $(du -h "$output" | cut -f1))"
        return 0
    fi

    # Get file size
    local size
    size=$(curl -sI "$url" | grep -i content-length | awk "{print \$2}" | tr -d "\r")
    if [ -z "$size" ] || [ "$size" -eq 0 ] 2>/dev/null; then
        echo "  Cannot get file size, falling back to single-connection wget"
        wget -c -O "$output" "$url"
        return
    fi

    echo "  Size: $(numfmt --to=iec "$size"), using $conns connections"
    local chunk=$((size / conns))
    local pids=()

    mkdir -p "${output}.parts"

    for i in $(seq 0 $((conns - 1))); do
        local start=$((i * chunk))
        local end=$(( (i + 1) * chunk - 1 ))
        if [ "$i" -eq $((conns - 1)) ]; then
            end=$((size - 1))
        fi
        local part="${output}.parts/part_${i}"
        if [ -f "$part" ] && [ "$(stat -c%s "$part" 2>/dev/null)" -eq $((end - start + 1)) ]; then
            echo "  Part $i already complete"
            continue
        fi
        curl -s -o "$part" -r "${start}-${end}" "$url" &
        pids+=($!)
    done

    # Monitor progress
    local total_downloaded=0
    local start_time=$(date +%s)
    while true; do
        local running=0
        for pid in "${pids[@]}"; do
            if kill -0 "$pid" 2>/dev/null; then
                running=$((running + 1))
            fi
        done
        [ "$running" -eq 0 ] && break

        total_downloaded=0
        for i in $(seq 0 $((conns - 1))); do
            local part="${output}.parts/part_${i}"
            if [ -f "$part" ]; then
                total_downloaded=$((total_downloaded + $(stat -c%s "$part" 2>/dev/null || echo 0)))
            fi
        done
        local elapsed=$(( $(date +%s) - start_time ))
        if [ "$elapsed" -gt 0 ]; then
            local speed=$((total_downloaded / elapsed))
            local pct=$((total_downloaded * 100 / size))
            local eta="?"
            if [ "$speed" -gt 0 ]; then
                eta=$(( (size - total_downloaded) / speed ))
                eta="$(( eta / 60 ))m$(( eta % 60 ))s"
            fi
            printf "\r  %3d%% | %s / %s | %s/s | ETA %s | %d active    " \
                "$pct" "$(numfmt --to=iec "$total_downloaded")" "$(numfmt --to=iec "$size")" \
                "$(numfmt --to=iec "$speed")" "$eta" "$running"
        fi
        sleep 5
    done
    echo ""

    # Check all parts succeeded
    for pid in "${pids[@]}"; do
        wait "$pid" || { echo "  ERROR: A download chunk failed"; return 1; }
    done

    # Concatenate parts
    echo "  Assembling file..."
    cat "${output}.parts"/part_* > "$output"
    local final_size=$(stat -c%s "$output")
    if [ "$final_size" -ne "$size" ]; then
        echo "  ERROR: Size mismatch (expected $size, got $final_size)"
        rm -f "$output"
        return 1
    fi
    rm -rf "${output}.parts"
    echo "  Done: $(du -h "$output" | cut -f1)"
}

files=(
    "shopping_admin_final_0719.tar"
    "shopping_final_0712.tar"
    "postmill-populated-exposed-withimg.tar"
    "gitlab-populated-final-port8023.tar"
    "wikipedia_en_all_maxi_2022-05.zim"
)

for f in "${files[@]}"; do
    echo "[$(date)] $f"
    parallel_download "$BASE_URL/$f" "$DST/$f" "$NUM_CONN"
done

echo ""
echo "[$(date)] === All downloads complete ==="
ls -lh "$DST"
du -sh "$DST"
