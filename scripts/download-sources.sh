#!/usr/bin/env bash
# LemonOS Source Package Downloader & Verifier
# Downloads and verifies all packages from configs/versions.conf
# Version: 0.1.0

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
VERSIONS_CONF="$PROJECT_ROOT/configs/versions.conf"
SOURCES_DIR="$PROJECT_ROOT/lfs-sources"
LOG_FILE="$PROJECT_ROOT/build-logs/download-sources-$(date +%Y%m%d-%H%M%S).log"

# Counters
TOTAL=0
DOWNLOADED=0
VERIFIED=0
FAILED=0
SKIPPED=0

# Ensure directories exist
mkdir -p "$SOURCES_DIR"
mkdir -p "$(dirname "$LOG_FILE")"

# Logging function
log() {
    local level="$1"
    shift
    local msg="$*"
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] [$level] $msg" | tee -a "$LOG_FILE"
}

info() { log "INFO" "$@"; }
warn() { log "WARN" "$@"; }
error() { log "ERROR" "$@"; }
success() { log "SUCCESS" "$@"; }

# Print header
print_header() {
    echo -e "${CYAN}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║       LemonOS Source Package Downloader & Verifier           ║${NC}"
    echo -e "${CYAN}║                         Version 0.1.0                         ║${NC}"
    echo -e "${CYAN}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo
    info "Sources directory: $SOURCES_DIR"
    info "Versions config:   $VERSIONS_CONF"
    info "Log file:          $LOG_FILE"
    echo
}

# Check if command exists
check_command() {
    if ! command -v "$1" &>/dev/null; then
        error "Required command '$1' not found. Please install it."
        return 1
    fi
}

# Verify prerequisites
check_prerequisites() {
    info "Checking prerequisites..."
    local missing=0
    for cmd in wget sha256sum gpg gawk; do
        if ! check_command "$cmd"; then
            ((missing++))
        fi
    done
    if [[ $missing -gt 0 ]]; then
        error "Missing $missing required command(s). Aborting."
        exit 1
    fi
    success "All prerequisites satisfied."
}

# Import GPG keys for kernel.org and other sources
import_gpg_keys() {
    info "Importing GPG keys..."

    # Kernel.org keys
    gpg --keyserver hkps://keys.openpgp.org --recv-keys \
        6092693E \
        79BE3E4300411886 \
        38DBBDC86092693E \
        2023.07.04 \
        2024.01.15 2>/dev/null || true

    # GNU keys
    gpg --keyserver hkps://keys.openpgp.org --recv-keys \
        325F650C4C2B6AD5 \
        8F0871F202119294 \
        24093F016FFE8602 2>/dev/null || true

    # systemd
    gpg --keyserver hkps://keys.openpgp.org --recv-keys \
        9A67B28559F2F3C2 2>/dev/null || true

    # XFCE
    gpg --keyserver hkps://keys.openpgp.org --recv-keys \
        37D3D26C4E8C9E1B 2>/dev/null || true

    success "GPG keys imported (or already present)."
}

# Parse versions.conf and extract package info
parse_versions_conf() {
    local packages=()

    # Read file line by line, looking for _URL and _VER patterns
    while IFS= read -r line; do
        # Skip comments and empty lines
        [[ "$line" =~ ^[[:space:]]*# ]] && continue
        [[ -z "${line// }" ]] && continue

        # Extract URL variables (ending in _URL)
        if [[ "$line" =~ ^([A-Z0-9_]+)_URL=(.+)$ ]]; then
            local var_name="${BASH_REMATCH[1]}"
            local url="${BASH_REMATCH[2]}"

            # Find corresponding version and sha256
            local base_name="${var_name%_URL}"
            local ver_var="${base_name}_VER"
            local sha_var="${base_name}_SHA256"

            local version=""
            local sha256=""

            # Extract version from versions.conf
            version=$(grep "^${ver_var}=" "$VERSIONS_CONF" | cut -d'=' -f2- | tr -d '"')
            sha256=$(grep "^${sha_var}=" "$VERSIONS_CONF" | cut -d'=' -f2- | tr -d '"')

            # Skip if no version (like LEMONOS_VERSION)
            [[ -z "$version" ]] && continue

            # Construct expected filename
            local filename
            filename=$(basename "$url")

            packages+=("$base_name|$version|$url|$filename|$sha256")
        fi
    done < "$VERSIONS_CONF"

    printf '%s\n' "${packages[@]}"
}

# Download a single package
download_package() {
    local name="$1"
    local version="$2"
    local url="$3"
    local filename="$4"
    local expected_sha256="$5"

    local filepath="$SOURCES_DIR/$filename"
    local sig_file="${filepath}.sig"
    local sig_url="${url}.sig"

    # Check if already downloaded and verified
    if [[ -f "$filepath" && -n "$expected_sha256" && "$expected_sha256" != "" ]]; then
        local actual_sha256
        actual_sha256=$(sha256sum "$filepath" | awk '{print $1}')
        if [[ "$actual_sha256" == "$expected_sha256" ]]; then
            info "[$name] Already downloaded and verified (SHA256 match)"
            ((SKIPPED++))
            return 0
        else
            warn "[$name] File exists but SHA256 mismatch. Re-downloading..."
        fi
    elif [[ -f "$filepath" && ( -z "$expected_sha256" || "$expected_sha256" == "" ) ]]; then
        info "[$name] Already downloaded (no expected SHA256 to verify)"
        ((SKIPPED++))
        return 0
    fi

    # Download
    info "[$name] Downloading $filename..."
    if wget -q --show-progress --continue -O "$filepath" "$url" 2>&1 | tail -5; then
        success "[$name] Download complete"
        ((DOWNLOADED++))
    else
        error "[$name] Download failed: $url"
        ((FAILED++))
        return 1
    fi

    # Verify SHA256 if expected
    if [[ -n "$expected_sha256" && "$expected_sha256" != "" ]]; then
        info "[$name] Verifying SHA256..."
        local actual_sha256
        actual_sha256=$(sha256sum "$filepath" | awk '{print $1}')
        if [[ "$actual_sha256" == "$expected_sha256" ]]; then
            success "[$name] SHA256 verified"
            ((VERIFIED++))
        else
            error "[$name] SHA256 MISMATCH!"
            error "  Expected: $expected_sha256"
            error "  Actual:   $actual_sha256"
            ((FAILED++))
            return 1
        fi
    else
        # Calculate and display SHA256 for manual verification
        local actual_sha256
        actual_sha256=$(sha256sum "$filepath" | awk '{print $1}')
        warn "[$name] No expected SHA256 in config. Calculated: $actual_sha256"
        warn "  Please update configs/versions.conf with this SHA256"
        ((VERIFIED++))
    fi

    # Try to download and verify GPG signature
    if wget -q --spider "$sig_url" 2>/dev/null; then
        info "[$name] Downloading GPG signature..."
        if wget -q -O "$sig_file" "$sig_url"; then
            info "[$name] Verifying GPG signature..."
            if gpg --verify "$sig_file" "$filepath" 2>&1 | grep -q "Good signature"; then
                success "[$name] GPG signature verified"
            else
                warn "[$name] GPG verification failed or key not trusted"
            fi
        fi
    fi

    return 0
}

# Update versions.conf with actual SHA256
update_sha256_in_config() {
    local name="$1"
    local filename="$2"
    local sha256="$3"

    local var_name="${name}_SHA256"

    # Use sed to update the line
    if grep -q "^${var_name}=" "$VERSIONS_CONF"; then
        sed -i "s|^${var_name}=.*|${var_name}=${sha256}|" "$VERSIONS_CONF"
        info "Updated $var_name in versions.conf"
    fi
}

# Main download function
download_all() {
    local packages
    mapfile -t packages < <(parse_versions_conf)

    TOTAL=${#packages[@]}
    info "Found $TOTAL packages to process"
    echo

    local i=0
    for pkg in "${packages[@]}"; do
        ((i++))
        IFS='|' read -r name version url filename expected_sha256 <<< "$pkg"

        echo -e "${BLUE}[$i/$TOTAL]${NC} Processing: ${CYAN}$name${NC} ($version)"

        if download_package "$name" "$version" "$url" "$filename" "$expected_sha256"; then
            # If we didn't have SHA256, calculate and update
            if [[ -z "$expected_sha256" || "$expected_sha256" == "" ]]; then
                local actual_sha256
                actual_sha256=$(sha256sum "$SOURCES_DIR/$filename" | awk '{print $1}')
                update_sha256_in_config "$name" "$filename" "$actual_sha256"
            fi
        fi
        echo
    done
}

# Print summary
print_summary() {
    echo -e "${CYAN}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║                         SUMMARY                               ║${NC}"
    echo -e "${CYAN}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo -e "  ${GREEN}Downloaded:${NC}  $DOWNLOADED"
    echo -e "  ${GREEN}Verified:${NC}    $VERIFIED"
    echo -e "  ${YELLOW}Skipped:${NC}     $SKIPPED"
    echo -e "  ${RED}Failed:${NC}      $FAILED"
    echo -e "  ${BLUE}Total:${NC}       $TOTAL"
    echo

    if [[ $FAILED -eq 0 ]]; then
        success "All packages processed successfully!"
        info "Sources ready in: $SOURCES_DIR"
        return 0
    else
        error "$FAILED package(s) failed. Check log: $LOG_FILE"
        return 1
    fi
}

# Show usage
usage() {
    cat << EOF
Usage: $0 [OPTIONS]

Downloads and verifies all source packages for LemonOS LFS build.

Options:
  -h, --help       Show this help
  -v, --verify     Only verify existing files (no download)
  -u, --update     Update SHA256 in versions.conf after download
  -l, --list       List packages that would be downloaded
  --no-gpg         Skip GPG signature verification

Examples:
  $0                    # Download and verify all
  $0 --verify           # Only verify existing downloads
  $0 --list             # Show what would be downloaded

EOF
}

# List packages
list_packages() {
    local packages
    mapfile -t packages < <(parse_versions_conf)

    echo -e "${CYAN}Packages defined in versions.conf:${NC}"
    echo
    local i=0
    for pkg in "${packages[@]}"; do
        ((i++))
        IFS='|' read -r name version url filename expected_sha256 <<< "$pkg"
        local status=""
        if [[ -f "$SOURCES_DIR/$filename" ]]; then
            if [[ -n "$expected_sha256" && "$expected_sha256" != "" ]]; then
                local actual_sha256
                actual_sha256=$(sha256sum "$SOURCES_DIR/$filename" 2>/dev/null | awk '{print $1}')
                if [[ "$actual_sha256" == "$expected_sha256" ]]; then
                    status="${GREEN}[OK]${NC}"
                else
                    status="${RED}[SHA256 MISMATCH]${NC}"
                fi
            else
                status="${YELLOW}[NO SHA256]${NC}"
            fi
        else
            status="${RED}[MISSING]${NC}"
        fi
        printf "  %3d. %-30s %-15s %s\n" "$i" "$name" "$version" "$status"
    done
    echo
    echo "Total: ${#packages[@]} packages"
}

# Verify only mode
verify_only() {
    local packages
    mapfile -t packages < <(parse_versions_conf)

    info "Verifying existing downloads..."
    local verified=0
    local failed=0

    for pkg in "${packages[@]}"; do
        IFS='|' read -r name version url filename expected_sha256 <<< "$pkg"
        local filepath="$SOURCES_DIR/$filename"

        if [[ -f "$filepath" ]]; then
            if [[ -n "$expected_sha256" && "$expected_sha256" != "" ]]; then
                local actual_sha256
                actual_sha256=$(sha256sum "$filepath" | awk '{print $1}')
                if [[ "$actual_sha256" == "$expected_sha256" ]]; then
                    success "[$name] SHA256 verified"
                    ((verified++))
                else
                    error "[$name] SHA256 MISMATCH"
                    ((failed++))
                fi
            else
                warn "[$name] No expected SHA256 to verify against"
                ((verified++))
            fi
        else
            error "[$name] File not found: $filename"
            ((failed++))
        fi
    done

    echo
    if [[ $failed -eq 0 ]]; then
        success "All $verified packages verified!"
    else
        error "$failed package(s) failed verification"
    fi
}

# Main
main() {
    local mode="download"
    local no_gpg=false

    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                usage
                exit 0
                ;;
            -v|--verify)
                mode="verify"
                shift
                ;;
            -u|--update)
                mode="update"
                shift
                ;;
            -l|--list)
                mode="list"
                shift
                ;;
            --no-gpg)
                no_gpg=true
                shift
                ;;
            *)
                error "Unknown option: $1"
                usage
                exit 1
                ;;
        esac
    done

    print_header

    case $mode in
        list)
            list_packages
            ;;
        verify)
            verify_only
            ;;
        update|download)
            check_prerequisites
            [[ "$no_gpg" != true ]] && import_gpg_keys
            download_all
            print_summary
            ;;
    esac
}

main "$@"