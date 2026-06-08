#!/usr/bin/env bash
set -euo pipefail

# Define colors for logs
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0;37m' # No Color

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Find script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PQC_TOOL="${SCRIPT_DIR}/pqc-tool"

# Check and build helper binary if missing
if [[ ! -f "$PQC_TOOL" ]]; then
    log_info "pqc-tool helper binary not found. Compiling..."
    if ! (cd "$SCRIPT_DIR" && go build -o pqc-tool ./cmd/pqc-tool); then
        log_error "Failed to compile pqc-tool binary. Verify Go toolchain is installed."
        exit 1
    fi
fi

# Help usage
usage() {
    echo "pqc-keygen: Generate NIST-compliant Post-Quantum Cryptographic key pairs"
    echo ""
    echo "Usage: $0 [options]"
    echo "Options:"
    echo "  -t, --type ALGO      Algorithm type: mldsa65 (ML-DSA signatures, default) or mlkem768 (ML-KEM encapsulation)"
    echo "  -o, --out PREFIX     Output keys prefix (default: pqc_key)"
    echo "  -h, --help           Show help information"
    echo ""
    echo "Examples:"
    echo "  $0 --type mldsa65 --out my_ca"
    echo "  $0 -t mlkem768 -o my_kem_key"
    exit 1
}

# Defaults
TYPE="mldsa65"
OUT="pqc_key"

# Parse CLI arguments
while [[ $# -gt 0 ]]; do
    case "$1" in
        -t|--type)
            if [[ -z "${2:-}" ]]; then
                log_error "Missing value for --type option"
                usage
            fi
            TYPE="$2"
            shift 2
            ;;
        -o|--out)
            if [[ -z "${2:-}" ]]; then
                log_error "Missing value for --out option"
                usage
            fi
            OUT="$2"
            shift 2
            ;;
        -h|--help)
            usage
            ;;
        *)
            log_error "Unknown option: $1"
            usage
            ;;
    esac
done

log_info "Generating keypair of type '${TYPE}' with output prefix '${OUT}'..."
if "$PQC_TOOL" keygen --type="$TYPE" --out="$OUT"; then
    log_success "Post-Quantum keys successfully created."
else
    log_error "Key generation failed."
    exit 1
fi
