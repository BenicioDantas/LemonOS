#!/usr/bin/env bash
# LemonOS Environment Verification Script
# Verifies host system meets LFS build requirements
# Version: 0.1.0

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Counters
PASS=0
FAIL=0
WARN=0

# Minimum required versions (LFS 12.2 baseline)
declare -A MIN_VERSIONS=(
    ["bash"]="3.2"
    ["binutils"]="2.40"
    ["bison"]="3.8"
    ["bzip2"]="1.0.6"
    ["coreutils"]="9.0"
    ["diffutils"]="3.8"
    ["findutils"]="4.8.0"
    ["gawk"]="5.1.0"
    ["gcc"]="13.2"
    ["gcc_cpp"]="13.2"
    ["glibc"]="2.38"
    ["grep"]="3.7"
    ["gzip"]="1.10"
    ["m4"]="1.4.18"
    ["make"]="4.3"
    ["patch"]="2.7.6"
    ["perl"]="5.34.0"
    ["python3"]="3.10"
    ["sed"]="4.8"
    ["tar"]="1.34"
    ["texinfo"]="7.0"
    ["xz"]="5.2.5"
    ["kernel"]="5.10"
)

# Helper functions
print_header() {
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}  LemonOS Environment Verification      ${NC}"
    echo -e "${BLUE}  Version 0.1.0-alpha                   ${NC}"
    echo -e "${BLUE}========================================${NC}"
    echo
}

print_section() {
    echo -e "${BLUE}--- $1 ---${NC}"
}

check_command() {
    local cmd="$1"
    local min_ver="$2"
    local ver_flag="${3:---version}"
    local ver_regex="${4:-([0-9]+\.[0-9]+(\.[0-9]+)?)}"

    if command -v "$cmd" &>/dev/null; then
        local version_output
        version_output=$($cmd $ver_flag 2>&1 | head -1)
        local version
        version=$(echo "$version_output" | grep -oE "$ver_regex" | head -1)

        if [[ -n "$version" ]]; then
            if version_ge "$version" "$min_ver"; then
                echo -e "  ${GREEN}✓${NC} $cmd: $version (>= $min_ver required)"
                ((PASS++))
                return 0
            else
                echo -e "  ${RED}✗${NC} $cmd: $version (>= $min_ver required)"
                ((FAIL++))
                return 1
            fi
        else
            echo -e "  ${YELLOW}?${NC} $cmd: found but version unknown ($version_output)"
            ((WARN++))
            return 0
        fi
    else
        echo -e "  ${RED}✗${NC} $cmd: NOT FOUND (>= $min_ver required)"
        ((FAIL++))
        return 1
    fi
}

version_ge() {
    # Returns 0 if $1 >= $2 (version comparison)
    local ver1="$1"
    local ver2="$2"

    # Normalize versions to have same number of components
    local IFS=.
    local i
    local -a v1=($ver1)
    local -a v2=($ver2)

    # Pad shorter array with zeros
    local max_len=${#v1[@]}
    [[ ${#v2[@]} -gt $max_len ]] && max_len=${#v2[@]}

    for ((i=0; i<max_len; i++)); do
        local n1=${v1[i]:-0}
        local n2=${v2[i]:-0}
        if (( n1 > n2 )); then
            return 0
        elif (( n1 < n2 )); then
            return 1
        fi
    done
    return 0
}

check_kernel() {
    local kernel_ver
    kernel_ver=$(uname -r | grep -oE '^[0-9]+\.[0-9]+(\.[0-9]+)?')
    if version_ge "$kernel_ver" "${MIN_VERSIONS[kernel]}"; then
        echo -e "  ${GREEN}✓${NC} Linux kernel: $kernel_ver (>= ${MIN_VERSIONS[kernel]} required)"
        ((PASS++))
    else
        echo -e "  ${RED}✗${NC} Linux kernel: $kernel_ver (>= ${MIN_VERSIONS[kernel]} required)"
        ((FAIL++))
    fi
}

check_glibc() {
    local glibc_ver
    glibc_ver=$(ldd --version 2>&1 | head -1 | grep -oE '[0-9]+\.[0-9]+')
    if [[ -n "$glibc_ver" ]] && version_ge "$glibc_ver" "${MIN_VERSIONS[glibc]}"; then
        echo -e "  ${GREEN}✓${NC} glibc: $glibc_ver (>= ${MIN_VERSIONS[glibc]} required)"
        ((PASS++))
    else
        echo -e "  ${RED}✗${NC} glibc: ${glibc_ver:-unknown} (>= ${MIN_VERSIONS[glibc]} required)"
        ((FAIL++))
    fi
}

check_gcc_cpp() {
    if command -v g++ &>/dev/null; then
        local cpp_ver
        cpp_ver=$(g++ --version 2>&1 | head -1 | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?')
        if [[ -n "$cpp_ver" ]] && version_ge "$cpp_ver" "${MIN_VERSIONS[gcc_cpp]}"; then
            echo -e "  ${GREEN}✓${NC} g++: $cpp_ver (>= ${MIN_VERSIONS[gcc_cpp]} required)"
            ((PASS++))
        else
            echo -e "  ${RED}✗${NC} g++: ${cpp_ver:-unknown} (>= ${MIN_VERSIONS[gcc_cpp]} required)"
            ((FAIL++))
        fi
    else
        echo -e "  ${RED}✗${NC} g++: NOT FOUND (>= ${MIN_VERSIONS[gcc_cpp]} required)"
        ((FAIL++))
    fi
}

check_disk_space() {
    local path="${1:-/}"
    local min_gb="${2:-50}"
    local available_kb
    available_kb=$(df -k "$path" | tail -1 | awk '{print $4}')
    local available_gb=$((available_kb / 1024 / 1024))

    if [[ $available_gb -ge $min_gb ]]; then
        echo -e "  ${GREEN}✓${NC} Disk space: ${available_gb}GB available (>= ${min_gb}GB required)"
        ((PASS++))
    else
        echo -e "  ${RED}✗${NC} Disk space: ${available_gb}GB available (>= ${min_gb}GB required)"
        ((FAIL++))
    fi
}

check_ram() {
    local total_kb
    total_kb=$(grep MemTotal /proc/meminfo | awk '{print $2}')
    local total_gb=$((total_kb / 1024 / 1024))

    if [[ $total_gb -ge 4 ]]; then
        echo -e "  ${GREEN}✓${NC} RAM: ${total_gb}GB (>= 4GB recommended)"
        ((PASS++))
    elif [[ $total_gb -ge 2 ]]; then
        echo -e "  ${YELLOW}⚠${NC} RAM: ${total_gb}GB (>= 4GB recommended, 2GB minimum)"
        ((WARN++))
    else
        echo -e "  ${RED}✗${NC} RAM: ${total_gb}GB (< 2GB minimum)"
        ((FAIL++))
    fi
}

check_cpu_cores() {
    local cores
    cores=$(nproc)
    if [[ $cores -ge 4 ]]; then
        echo -e "  ${GREEN}✓${NC} CPU cores: $cores (>= 4 recommended)"
        ((PASS++))
    elif [[ $cores -ge 2 ]]; then
        echo -e "  ${YELLOW}⚠${NC} CPU cores: $cores (>= 4 recommended, 2 minimum)"
        ((WARN++))
    else
        echo -e "  ${RED}✗${NC} CPU cores: $cores (< 2 minimum)"
        ((FAIL++))
    fi
}

check_architecture() {
    local arch
    arch=$(uname -m)
    if [[ "$arch" == "x86_64" ]]; then
        echo -e "  ${GREEN}✓${NC} Architecture: $arch (x86_64 supported)"
        ((PASS++))
    else
        echo -e "  ${RED}✗${NC} Architecture: $arch (x86_64 required)"
        ((FAIL++))
    fi
}

check_internet() {
    if ping -c 1 -W 2 8.8.8.8 &>/dev/null || ping -c 1 -W 2 1.1.1.1 &>/dev/null; then
        echo -e "  ${GREEN}✓${NC} Internet connectivity: OK"
        ((PASS++))
    else
        echo -e "  ${YELLOW}⚠${NC} Internet connectivity: Not detected (needed for downloading sources)"
        ((WARN++))
    fi
}

check_user_permissions() {
    if [[ $EUID -eq 0 ]]; then
        echo -e "  ${YELLOW}⚠${NC} Running as root (not recommended for LFS build)"
        ((WARN++))
    else
        # Check sudo access
        if sudo -n true 2>/dev/null; then
            echo -e "  ${GREEN}✓${NC} User permissions: sudo available"
            ((PASS++))
        else
            echo -e "  ${YELLOW}⚠${NC} User permissions: sudo may require password"
            ((WARN++))
        fi
    fi
}

check_required_directories() {
    local dirs=("$@")
    for dir in "${dirs[@]}"; do
        if [[ -d "$dir" && -w "$dir" ]]; then
            echo -e "  ${GREEN}✓${NC} Directory: $dir (writable)"
            ((PASS++))
        elif [[ -d "$dir" ]]; then
            echo -e "  ${YELLOW}⚠${NC} Directory: $dir (exists but not writable)"
            ((WARN++))
        else
            echo -e "  ${RED}✗${NC} Directory: $dir (missing)"
            ((FAIL++))
        fi
    done
}

print_summary() {
    echo
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}  Verification Summary                  ${NC}"
    echo -e "${BLUE}========================================${NC}"
    echo -e "  ${GREEN}Passed:${NC}  $PASS"
    echo -e "  ${YELLOW}Warnings:${NC} $WARN"
    echo -e "  ${RED}Failed:${NC}  $FAIL"
    echo

    if [[ $FAIL -eq 0 ]]; then
        echo -e "${GREEN}✓ Environment is ready for LemonOS/LFS build!${NC}"
        return 0
    else
        echo -e "${RED}✗ Environment has $FAIL critical issue(s). Fix before proceeding.${NC}"
        return 1
    fi
}

# Main verification
main() {
    print_header

    print_section "System Information"
    echo "  Hostname: $(hostname)"
    echo "  OS: $(uname -s) $(uname -r)"
    echo "  Architecture: $(uname -m)"
    echo "  User: $(whoami)"
    echo "  Date: $(date)"
    echo

    print_section "Architecture Check"
    check_architecture
    echo

    print_section "Kernel Version"
    check_kernel
    echo

    print_section "Memory & CPU"
    check_ram
    check_cpu_cores
    echo

    print_section "Disk Space"
    check_disk_space "/" 50
    check_disk_space "/tmp" 5
    echo

    print_section "Core Toolchain"
    check_command "bash" "${MIN_VERSIONS[bash]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    check_command "binutils" "${MIN_VERSIONS[binutils]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    check_command "gcc" "${MIN_VERSIONS[gcc]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    check_gcc_cpp
    check_glibc
    check_command "make" "${MIN_VERSIONS[make]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    echo

    print_section "Required Utilities"
    check_command "bison" "${MIN_VERSIONS[bison]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    check_command "bzip2" "${MIN_VERSIONS[bzip2]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    check_command "coreutils" "${MIN_VERSIONS[coreutils]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    check_command "diffutils" "${MIN_VERSIONS[diffutils]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    check_command "findutils" "${MIN_VERSIONS[findutils]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    check_command "gawk" "${MIN_VERSIONS[gawk]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    check_command "grep" "${MIN_VERSIONS[grep]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    check_command "gzip" "${MIN_VERSIONS[gzip]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    check_command "m4" "${MIN_VERSIONS[m4]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    check_command "patch" "${MIN_VERSIONS[patch]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    check_command "perl" "${MIN_VERSIONS[perl]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    check_command "python3" "${MIN_VERSIONS[python3]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    check_command "sed" "${MIN_VERSIONS[sed]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    check_command "tar" "${MIN_VERSIONS[tar]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    check_command "texinfo" "${MIN_VERSIONS[texinfo]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    check_command "xz" "${MIN_VERSIONS[xz]}" "--version" "([0-9]+\.[0-9]+(\.[0-9]+)?)"
    echo

    print_section "Network & Permissions"
    check_internet
    check_user_permissions
    echo

    print_section "Project Directories"
    check_required_directories \
        "$(pwd)/build" \
        "$(pwd)/lfs-sources" \
        "$(pwd)/overlays"
    echo

    print_summary
}

# Run main
main "$@"