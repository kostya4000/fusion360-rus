#!/usr/bin/env bash
# Install the Russian localization (ru-RU) into Fusion 360 running under Wine.
# Only adds new locale folders; never modifies Autodesk's original files.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$REPO_DIR/ru-RU"
ACTION="install"
ROOT=""
PREFIX="${WINEPREFIX:-}"
FORCE=0

usage() {
    cat <<'EOF'
Usage: ./install-linux.sh [options]

Installs the Russian localization (ru-RU) into Fusion 360 under Wine.

Options:
  --prefix DIR     Wine prefix with Fusion 360 (e.g. ~/fusion-wine)
  --root DIR       Fusion production/<version> directory or its parent
  --uninstall      Remove the Russian localization
  --force          Continue even if Fusion 360 is running
  -h, --help       Show this help

Auto-detected Wine prefixes (when --prefix/--root are not given):
  ~/fusion-wine, ~/.fusion360-ubuntu/prefix, ~/.wine,
  ~/.autodesk_fusion/protonprefix/pfx, $WINEPREFIX
EOF
}

die() { echo "Error: $*" >&2; exit 1; }

while [ "$#" -gt 0 ]; do
    case "$1" in
        --prefix)
            [ "$#" -ge 2 ] || die "--prefix requires a directory"
            PREFIX="$2"; shift 2 ;;
        --prefix=*) PREFIX="${1#*=}"; shift ;;
        --root)
            [ "$#" -ge 2 ] || die "--root requires a directory"
            ROOT="$2"; shift 2 ;;
        --root=*) ROOT="${1#*=}"; shift ;;
        --uninstall) ACTION="uninstall"; shift ;;
        --force) FORCE=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage; exit 2 ;;
    esac
done

# Pick the newest version directory containing Fusion360.exe and StringTable.
newest_version_in_prod() {
    local prod="$1"
    local best="" best_mtime=0 d exe mtime
    [ -d "$prod" ] || return 0
    shopt -s nullglob
    for d in "$prod"/*/; do
        d="${d%/}"
        exe="$d/Fusion360.exe"
        [ -f "$exe" ] || continue
        [ -d "$d/StringTable" ] || continue
        mtime="$(stat -c %Y "$exe" 2>/dev/null || echo 0)"
        if [ "$mtime" -ge "$best_mtime" ]; then
            best_mtime="$mtime"
            best="$d"
        fi
    done
    shopt -u nullglob
    [ -n "$best" ] && printf '%s\n' "$best"
}

resolve_root_arg() {
    local given="$1"
    [ -d "$given" ] || die "Directory not found: $given"
    if [ -f "$given/Fusion360.exe" ] && [ -d "$given/StringTable" ]; then
        printf '%s\n' "$given"
        return 0
    fi
    local found
    found="$(newest_version_in_prod "$given")" || true
    if [ -n "${found:-}" ]; then
        printf '%s\n' "$found"
        return 0
    fi
    die "Could not find Fusion360.exe + StringTable in: $given"
}

find_root_in_prefix() {
    local prefix="$1"
    [ -d "$prefix/drive_c" ] || return 0
    local prod found d
    local -a prod_dirs=()
    shopt -s nullglob
    for d in "$prefix"/drive_c/users/*/AppData/Local/Autodesk/webdeploy/production; do
        prod_dirs+=("$d")
    done
    shopt -u nullglob
    prod_dirs+=(
        "$prefix/drive_c/Program Files/Autodesk/webdeploy/production"
        "$prefix/drive_c/Program Files (x86)/Autodesk/webdeploy/production"
        "$prefix/drive_c/ProgramData/Autodesk/webdeploy/production"
        "$prefix/drive_c/Autodesk/webdeploy/production"
    )
    for prod in "${prod_dirs[@]}"; do
        found="$(newest_version_in_prod "$prod")" || true
        if [ -n "${found:-}" ]; then
            printf '%s\n' "$found"
            return 0
        fi
    done
    # Fallback: bounded search for webdeploy/production inside drive_c.
    while IFS= read -r -d '' prod; do
        found="$(newest_version_in_prod "$prod")" || true
        if [ -n "${found:-}" ]; then
            printf '%s\n' "$found"
            return 0
        fi
    done < <(find "$prefix/drive_c" -maxdepth 7 -type d -path '*/Autodesk/webdeploy/production' -print0 2>/dev/null)
}

if [ -n "$ROOT" ]; then
    ROOT="$(resolve_root_arg "$ROOT")"
else
    declare -a prefixes=()
    [ -n "$PREFIX" ] && prefixes+=("$PREFIX")
    [ -n "${WINEPREFIX:-}" ] && prefixes+=("$WINEPREFIX")
    prefixes+=(
        "$HOME/fusion-wine"
        "$HOME/.fusion360-ubuntu/prefix"
        "$HOME/.wine"
        "$HOME/.autodesk_fusion/protonprefix/pfx"
    )
    declare -a tried=()
    for p in "${prefixes[@]}"; do
        [ -n "$p" ] || continue
        [ -d "$p" ] || continue
        skip=0
        for t in "${tried[@]}"; do
            [ "$t" = "$p" ] && skip=1 && break
        done
        [ "$skip" -eq 1 ] && continue
        tried+=("$p")
        found="$(find_root_in_prefix "$p")" || true
        if [ -n "${found:-}" ]; then
            ROOT="$found"
            break
        fi
    done
    if [ -z "$ROOT" ]; then
        # Last resort: look for common Fusion prefixes under $HOME.
        if [ -n "$PREFIX" ]; then
            die "Fusion 360 not found in prefix: $PREFIX"
        fi
        while IFS= read -r -d '' cfg; do
            p="$(dirname "$(dirname "$(dirname "$(dirname "$cfg")")")")"
            found="$(find_root_in_prefix "$p")" || true
            if [ -n "${found:-}" ]; then
                ROOT="$found"
                break
            fi
        done < <(find "$HOME" -maxdepth 5 -type d -path '*/drive_c/*/Autodesk/webdeploy/production' -print0 2>/dev/null)
    fi
    if [ -z "$ROOT" ]; then
        cat >&2 <<'EOF'
Error: Fusion 360 installation was not found.

Checked typical Wine prefixes (~/fusion-wine, ~/.fusion360-ubuntu/prefix, ~/.wine).
Specify your prefix or the Fusion version directory explicitly, for example:
  ./install-linux.sh --prefix "$HOME/fusion-wine"
  ./install-linux.sh --root "$HOME/fusion-wine/drive_c/Program Files/Autodesk/webdeploy/production/<id>"
EOF
        exit 1
    fi
fi

echo "Fusion install: $ROOT"

if [ "$ACTION" = "install" ] && [ ! -d "$SRC/StringTable" ]; then
    die "Repository is missing $SRC/StringTable"
fi

if [ "$ACTION" = "install" ]; then
    if [ ! -f "$SRC/StringTable/NaFusionUI10.xml" ]; then
        die "Repository localization files look incomplete: $SRC/StringTable"
    fi
fi

if [ "$FORCE" -ne 1 ] && pgrep -f 'Fusion360\.exe' >/dev/null 2>&1; then
    cat >&2 <<'EOF'
Error: Fusion 360 is running. Close it completely and run the installer again
(or use --force if you are sure). The language files are loaded at startup.
EOF
    exit 1
fi

if [ "$ACTION" = "uninstall" ]; then
    rm -rf -- "$ROOT/StringTable/ru-RU"
    rm -rf -- "$ROOT/ru-RU"
    rm -rf -- "$ROOT/Neutron/UI/Base/Resources/Walkthrough/Configs/Strings/ru-RU"
    rm -f -- "$ROOT/Applications/CAM360/translations/russian_ru.xml"
    echo "Russian localization removed from: $ROOT"
    echo "Restart Fusion 360 to return to the original UI."
    exit 0
fi

# 1. Main UI strings (StringTable).
mkdir -p "$ROOT/StringTable"
rm -rf -- "$ROOT/StringTable/ru-RU"
cp -a "$SRC/StringTable" "$ROOT/StringTable/ru-RU"
echo "installed: $ROOT/StringTable/ru-RU"

# 2. Top-level Qt locale folder (English fallbacks). Keep existing one if any.
if [ ! -d "$ROOT/ru-RU" ]; then
    if [ -d "$ROOT/en-US" ]; then
        cp -a "$ROOT/en-US" "$ROOT/ru-RU"
        echo "installed: $ROOT/ru-RU (Qt fallbacks from en-US)"
    else
        mkdir -p "$ROOT/ru-RU"
    fi
fi

# 3. Walkthrough tour strings.
WT_SRC="$SRC/Neutron/UI/Base/Resources/Walkthrough/Configs/Strings/ru-RU/resources.json"
WT_DST_DIR="$ROOT/Neutron/UI/Base/Resources/Walkthrough/Configs/Strings/ru-RU"
if [ -f "$WT_SRC" ]; then
    mkdir -p "$WT_DST_DIR"
    cp -a "$WT_SRC" "$WT_DST_DIR/resources.json"
    echo "installed: $WT_DST_DIR/resources.json"
fi

# 4. Optional CAM360 locale table.
CAM_SRC="$SRC/CAM360/russian_ru.xml"
CAM_DST_DIR="$ROOT/Applications/CAM360/translations"
if [ -f "$CAM_SRC" ] && [ -d "$CAM_DST_DIR" ]; then
    cp -a "$CAM_SRC" "$CAM_DST_DIR/russian_ru.xml"
    echo "installed: $CAM_DST_DIR/russian_ru.xml"
fi

cat <<EOF

Done. Now:
  1. Launch Fusion 360.
  2. Open Preferences -> General -> Language.
  3. Choose "Russian | Русский" (or "Русский | Русский").
  4. Restart Fusion 360.
EOF
