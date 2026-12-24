#!/usr/bin/env bash
# Fennec 94 ISO Builder (Artix Linux OpenRC / NoSystemD)
# 1. Downloads and extracts official Pale Moon Linux GTK3 SSE2 if missing
# 2. Runs privileged artixlinux/artixlinux:latest Docker container with artools-iso
# 3. Builds the fennec94 OpenRC ISO and copies the resulting .iso to the current directory

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT_DIR="$(pwd)"
PROFILE_NAME="fennec94"
INIT_SYSTEM="openrc"
PROFILE_DIR="${SCRIPT_DIR}/${PROFILE_NAME}"
AIROOT="${PROFILE_DIR}/airootfs"
PALEMOON_DIR="${AIROOT}/opt/palemoon"
PALEMOON_URL="${PALEMOON_URL:-https://www.palemoon.org/download.php?mirror=us&bits=64&type=linuxgtk3}"
DOCKER_IMAGE="${DOCKER_IMAGE:-artixlinux/artixlinux:latest}"
ARTOOLS_WORK_DIR="${ARTOOLS_WORK_DIR:-/tmp/artools-work}"

log() {
    printf '\033[1;34m[Fennec 94]\033[0m %s\n' "$*"
}

err() {
    printf '\033[1;31m[Fennec 94 ERROR]\033[0m %s\n' "$*" >&2
    exit 1
}

# 1. Ensure Pale Moon Linux GTK3 SSE2 is present in fennec94/airootfs/opt/palemoon/
ensure_palemoon() {
    mkdir -p "${PALEMOON_DIR}"

    # Check if directory is empty (ignoring .gitkeep) or missing the palemoon binary
    local non_keep
    non_keep="$(find "${PALEMOON_DIR}" -mindepth 1 -maxdepth 1 ! -name '.gitkeep' | head -n 1 || true)"

    if [ -z "${non_keep}" ] || [ ! -x "${PALEMOON_DIR}/palemoon" ]; then
        command -v curl >/dev/null 2>&1 || err "curl is required to download Pale Moon."
        command -v tar >/dev/null 2>&1 || err "tar is required to extract Pale Moon."

        local tmp_tar
        tmp_tar="$(mktemp /tmp/palemoon-gtk3-sse2.XXXXXX.tar.xz)"
        trap 'rm -f "${tmp_tar}"' EXIT

        log "Downloading official Pale Moon Linux GTK3 SSE2 tarball..."
        curl -fL -A "Mozilla/5.0" "${PALEMOON_URL}" -o "${tmp_tar}"

        log "Extracting Pale Moon into ${PALEMOON_DIR}..."
        find "${PALEMOON_DIR}" -mindepth 1 ! -name '.gitkeep' -delete
        tar -xJf "${tmp_tar}" -C "${PALEMOON_DIR}" --strip-components=1
        rm -f "${tmp_tar}"
        trap - EXIT
    else
        log "Pale Moon already present in ${PALEMOON_DIR}, skipping download."
    fi

    # Ensure icons and telemetry/auto-update disablement prefs are present
    # Note: /usr/bin/palemoon symlink is created inside the chroot via /root/customize_airootfs.sh
    # to avoid broken absolute symlinks during buildiso Copying [root-overlay].
    rm -f "${AIROOT}/usr/bin/palemoon"

    for sz in 16 32 48 128; do
        if [ -f "${PALEMOON_DIR}/browser/chrome/icons/default/default${sz}.png" ]; then
            mkdir -p "${AIROOT}/usr/share/icons/hicolor/${sz}x${sz}/apps"
            cp -f "${PALEMOON_DIR}/browser/chrome/icons/default/default${sz}.png" \
                  "${AIROOT}/usr/share/icons/hicolor/${sz}x${sz}/apps/palemoon.png"
        fi
    done

    local skel_userjs="${AIROOT}/etc/skel/.moonchild productions/pale moon/default/user.js"
    if [ -f "${skel_userjs}" ]; then
        mkdir -p "${PALEMOON_DIR}/defaults/profile" "${PALEMOON_DIR}/defaults/pref"
        cp -f "${skel_userjs}" "${PALEMOON_DIR}/defaults/profile/user.js"
        sed 's/^user_pref(/pref(/' "${skel_userjs}" > "${PALEMOON_DIR}/defaults/pref/fennec94-prefs.js"
    fi
}

# 2. Build ISO inside privileged Artix Linux Docker container
build_with_docker() {
    command -v docker >/dev/null 2>&1 || err "docker is required to build the Fennec 94 ISO."

    cleanup_artools_work() {
        rm -rf "${ARTOOLS_WORK_DIR}" 2>/dev/null || true
    }
    trap cleanup_artools_work EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM

    rm -rf "${ARTOOLS_WORK_DIR}" 2>/dev/null || true
    mkdir -p "${ARTOOLS_WORK_DIR}"

    log "Pulling ${DOCKER_IMAGE}..."
    docker pull "${DOCKER_IMAGE}"

    log "Starting privileged Docker build for profile '${PROFILE_NAME}' (${INIT_SYSTEM})..."
    docker run --rm --privileged \
        -v "${SCRIPT_DIR}:/src:ro" \
        -v "${OUT_DIR}:/build" \
        -v "${ARTOOLS_WORK_DIR}:/var/lib/artools" \
        -e "PROFILE_NAME=${PROFILE_NAME}" \
        -e "INIT_SYSTEM=${INIT_SYSTEM}" \
        "${DOCKER_IMAGE}" \
        /bin/bash -euo pipefail -c '
            cleanup_container() {
                local dev mp rest
                local mounts=()
                while read -r dev mp rest; do
                    case "${mp}" in
                        /var/lib/artools/*) mounts+=("${mp}") ;;
                    esac
                done < /proc/mounts
                if [ "${#mounts[@]}" -gt 0 ]; then
                    printf "%s\n" "${mounts[@]}" | sort -r | while IFS= read -r mp; do
                        umount -lf "${mp}" 2>/dev/null || true
                    done
                fi
                rm -rf /var/lib/artools/* /var/lib/artools/.[!.]* /var/lib/artools/..?* 2>/dev/null || true
            }
            trap cleanup_container EXIT
            cleanup_container

            echo "=== Configuring fast Americas Artix mirrors and DisableDownloadTimeout ==="
            cat <<"EOF" > /etc/pacman.d/mirrorlist
# Fast Americas Artix Linux mirrors + primary mirror fallback
Server = https://mirror.csclub.uwaterloo.ca/artixlinux/$repo/os/$arch
Server = https://mirrors.ocf.berkeley.edu/artix-linux/$repo/os/$arch
Server = https://mirrors.rit.edu/artixlinux/$repo/os/$arch
Server = https://artixlinux.adu.ar/$repo/os/$arch
Server = https://mirror1.artixlinux.org/repos/$repo/os/$arch
EOF

            if ! grep -Eq "^[[:space:]]*DisableDownloadTimeout([[:space:]]|$)" /etc/pacman.conf; then
                sed -i "/^\[options\]/a DisableDownloadTimeout" /etc/pacman.conf
            fi

            echo "=== Updating Artix container and installing artools-iso ==="
            pacman-key --init
            pacman-key --populate artix
            pacman -Syu --noconfirm artools-iso rsync

            # Also enable DisableDownloadTimeout in artools buildiso pacman configs
            for pac_conf in /usr/share/artools/pacman.conf.d/iso-*.conf; do
                if [ -f "${pac_conf}" ] && ! grep -Eq "^[[:space:]]*DisableDownloadTimeout([[:space:]]|$)" "${pac_conf}"; then
                    sed -i "/^\[options\]/a DisableDownloadTimeout" "${pac_conf}"
                fi
            done

            echo "=== Copying iso-profiles and fennec94 profile ==="
            # Prepare both system and workspace profile directories for artools compatibility
            mkdir -p /root/artools-workspace/iso-profiles /usr/share/artools/iso-profiles
            rsync -a --delete /src/common/ /root/artools-workspace/iso-profiles/common/
            rsync -a --delete "/src/${PROFILE_NAME}/" "/root/artools-workspace/iso-profiles/${PROFILE_NAME}/"
            rsync -a --delete /src/common/ /usr/share/artools/iso-profiles/common/
            rsync -a --delete "/src/${PROFILE_NAME}/" "/usr/share/artools/iso-profiles/${PROFILE_NAME}/"

            # Ensure ISO label/branding are picked up if artools-iso.conf supports overrides
            mkdir -p /root/.config/artools
            if [ -f /etc/artools/artools-iso.conf ]; then
                cp /etc/artools/artools-iso.conf /root/.config/artools/artools-iso.conf
            fi

            cd /root/artools-workspace/iso-profiles

            echo "=== Running full buildiso -p ${PROFILE_NAME} -i ${INIT_SYSTEM} ==="
            buildiso -p "${PROFILE_NAME}" -i "${INIT_SYSTEM}"

            # Check if the final .iso was already generated; if not, run customization hook + explicit -sc and -bc stages
            FOUND_ISOS="$(find /root /var -name "*.iso" 2>/dev/null || true)"
            if [ -z "${FOUND_ISOS}" ]; then
                echo "=== No .iso yet; running rootfs customization hook (if present) and explicit -sc / -bc stages ==="
                ROOTFS_DIR="$(find /var/lib/artools/buildiso/"${PROFILE_NAME}" -maxdepth 3 -type d -name rootfs 2>/dev/null | head -n 1 || true)"
                if [ -n "${ROOTFS_DIR}" ] && [ -x "${ROOTFS_DIR}/root/customize_airootfs.sh" ]; then
                    artix-chroot "${ROOTFS_DIR}" /root/customize_airootfs.sh
                fi

                echo "=== Running buildiso -p ${PROFILE_NAME} -i ${INIT_SYSTEM} -sc ==="
                buildiso -p "${PROFILE_NAME}" -i "${INIT_SYSTEM}" -sc

                echo "=== Running buildiso -p ${PROFILE_NAME} -i ${INIT_SYSTEM} -bc ==="
                buildiso -p "${PROFILE_NAME}" -i "${INIT_SYSTEM}" -bc

                FOUND_ISOS="$(find /root /var -name "*.iso" 2>/dev/null || true)"
            fi

            echo "=== Collecting generated ISO image(s) into /build/ ==="
            if [ -z "${FOUND_ISOS}" ]; then
                echo "ERROR: No .iso file found in /root or /var after all buildiso stages." >&2
                exit 1
            fi

            while IFS= read -r iso; do
                [ -n "${iso}" ] || continue
                cp -v "${iso}" /build/
                if [ -f "${iso}.sha256" ]; then
                    cp -v "${iso}.sha256" /build/
                fi
            done <<< "${FOUND_ISOS}"
        '

    log "Build complete! Resulting ISO file(s) in ${OUT_DIR}:"
    ls -lh "${OUT_DIR}"/*.iso 2>/dev/null || true
}

main() {
    ensure_palemoon
    build_with_docker
}

main "$@"
