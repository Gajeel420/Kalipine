#!/usr/bin/env bash
# Kalipine - Lightweight Mobile Kali ISO Builder
# Builds a Kali Linux Live image with Sxmo UI + NetHunter packages for ARM64
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="/tmp/kali-live-build"
UPSTREAM_REPO="https://gitlab.com/kalilinux/build-scripts/live-build-config.git"
ARCH="${ARCH:-arm64}"
VARIANT="sxmo"

log() { echo "[kalipine] $*"; }
die() { echo "[kalipine] ERROR: $*" >&2; exit 1; }

# ---------------------------------------------------------------------------
# 1. Install build dependencies
# ---------------------------------------------------------------------------
install_deps() {
    log "Installing build dependencies..."
    if ! command -v lb &>/dev/null; then
        sudo apt-get update -qq
        sudo apt-get install -y \
            git live-build simple-cdd cdebootstrap curl \
            debootstrap debian-archive-keyring \
            squashfs-tools xorriso isolinux syslinux-common \
            apt-utils
    else
        log "live-build already installed, skipping."
    fi
}

# ---------------------------------------------------------------------------
# 2. Fetch or update the upstream Kali live-build config
# ---------------------------------------------------------------------------
fetch_upstream() {
    if [[ -d "$BUILD_DIR/.git" ]]; then
        log "Updating existing upstream clone at $BUILD_DIR..."
        git -C "$BUILD_DIR" pull --ff-only origin kali/master || \
            git -C "$BUILD_DIR" fetch origin && git -C "$BUILD_DIR" reset --hard origin/kali/master
    else
        log "Cloning upstream live-build-config to $BUILD_DIR..."
        git clone --depth=1 "$UPSTREAM_REPO" "$BUILD_DIR"
    fi
}

# ---------------------------------------------------------------------------
# 3. Overlay our custom variant and common config onto the upstream clone
# ---------------------------------------------------------------------------
overlay_config() {
    log "Overlaying Kalipine config (variant=$VARIANT)..."

    # Copy our variant package lists and config
    local variant_src="$REPO_DIR/kali-config/variant-$VARIANT"
    local variant_dst="$BUILD_DIR/kali-config/variant-$VARIANT"
    mkdir -p "$variant_dst"
    cp -r "$variant_src/." "$variant_dst/"

    # Merge common hooks/includes on top of upstream common config
    local common_src="$REPO_DIR/kali-config/common"
    local common_dst="$BUILD_DIR/kali-config/common"
    if [[ -d "$common_src/hooks" ]]; then
        mkdir -p "$common_dst/hooks/live"
        cp -r "$common_src/hooks/." "$common_dst/hooks/"
    fi
    if [[ -d "$common_src/includes.chroot" ]]; then
        mkdir -p "$common_dst/includes.chroot"
        cp -r "$common_src/includes.chroot/." "$common_dst/includes.chroot/"
    fi

    # Ensure hook scripts are executable
    find "$common_dst/hooks" -name "*.hook.chroot" -exec chmod +x {} \;
    find "$common_dst/hooks" -name "*.hook.binary" -exec chmod +x {} \;
}

# ---------------------------------------------------------------------------
# 4. Run the build
# ---------------------------------------------------------------------------
run_build() {
    log "Starting Kali Live build (variant=$VARIANT, arch=$ARCH)..."
    cd "$BUILD_DIR"
    ./build.sh \
        --variant "$VARIANT" \
        --arch "$ARCH" \
        --verbose \
        "$@"
}

# ---------------------------------------------------------------------------
# 5. Copy the produced image back to the repo
# ---------------------------------------------------------------------------
collect_image() {
    local images_dir="$BUILD_DIR/images"
    if [[ -d "$images_dir" ]]; then
        mkdir -p "$REPO_DIR/images"
        cp -v "$images_dir"/*.iso "$REPO_DIR/images/" 2>/dev/null || true
        log "Images copied to $REPO_DIR/images/"
        ls -lh "$REPO_DIR/images/"
    else
        log "No images directory found at $images_dir — build may have failed."
    fi
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
main() {
    log "Kalipine build starting (arch=$ARCH, variant=$VARIANT)"
    install_deps
    fetch_upstream
    overlay_config
    run_build "$@"
    collect_image
    log "Done."
}

main "$@"
