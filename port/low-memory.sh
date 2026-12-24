# Apply the new limits once to existing installations. Keep stricter player settings.
cap_graphics_options() {
    file=$1
    keys=$2
    temporary=$(mktemp "game/$file.XXXXXX") || return 1
    if ! awk -F: -v keys="$keys" '
        FNR == NR && $1 ~ keys { cap[$1] = $2 + 0; next }
        FNR == NR { next }
        $1 in cap {
            seen[$1] = 1
            if (($2 + 0) > cap[$1]) { print $1 ":" cap[$1]; next }
        }
        { print }
        END { for (key in cap) if (!(key in seen)) print key ":" cap[key] }
    ' "defaults/$file" "game/$file" > "$temporary"; then
        rm -f "$temporary"
        return 1
    fi
    backup="game/$file.before-low-memory"
    if { [ -f "$backup" ] || cp "game/$file" "$backup"; } &&
            mv -f "$temporary" "game/$file"; then
        return 0
    fi
    rm -f "$temporary"
    return 1
}

if [ ! -f game/.low-memory-v1 ]; then
    cap_graphics_options options.txt '^(renderDistance|simulationDistance)$' &&
        cap_graphics_options horizon-graphics.txt '^(chunkUpdates|uploadBudgetKiB)$' &&
        touch game/.low-memory-v1 || return 1
fi

# The default 26.3 GUI textures and glyph rows need more room than a 3072 atlas.
export HORIZON_ATLAS_MAX="${HORIZON_ATLAS_MAX:-4096}"
export HORIZON_TERRAIN_LITE=1 HORIZON_TERRAIN_SPLIT=1
export HORIZON_ARENA_PAGE_MIB=8 HORIZON_SECTION_STAGING_MIB=1
