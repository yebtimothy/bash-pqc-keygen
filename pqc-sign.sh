#!/usr/bin/env bash
set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0;37m'

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PQC_TOOL="${SCRIPT_DIR}/pqc-tool"

if [[ ! -f "$PQC_TOOL" ]]; then
    log_info "pqc-tool helper binary not found. Compiling..."
    if ! (cd "$SCRIPT_DIR" && go build -o pqc-tool ./cmd/pqc-tool); then
        log_error "Failed to compile pqc-tool binary."
        exit 1
    fi
fi

usage() {
    echo "pqc-sign: Sign files and verify signatures using NIST ML-DSA-65"
    echo ""
    echo "Usage:"
    echo "  $0 sign --key PRIVATE_KEY_FILE --file TARGET_FILE --out SIGNATURE_FILE"
    echo "  $0 verify --key PUBLIC_KEY_FILE --file TARGET_FILE --sig SIGNATURE_FILE"
    echo ""
    echo "Options:"
    echo "  -h, --help    Show help information"
    exit 1
}

if [[ $# -lt 1 ]]; then
    usage
fi

SUBCOMMAND="$1"
shift

KEY=""
FILE=""
OUT_OR_SIG=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --key)
            KEY="$2"
            shift 2
            ;;
        --file)
            FILE="$2"
            shift 2
            ;;
        --out|--sig)
            OUT_OR_SIG="$2"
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

if [[ -z "$KEY" || -z "$FILE" || -z "$OUT_OR_SIG" ]]; then
    log_error "Missing required arguments."
    usage
fi

case "$SUBCOMMAND" in
    sign)
        log_info "Signing file '${FILE}' using private key '${KEY}'..."
        if "$PQC_TOOL" sign --key="$KEY" --file="$FILE" --out="$OUT_OR_SIG"; then
            log_success "File signed successfully. Signature saved to ${OUT_OR_SIG}"
        else
            log_error "Signing failed."
            exit 1
        fi
        ;;
    verify)
        log_info "Verifying signature '${OUT_OR_SIG}' for file '${FILE}'..."
        if "$PQC_TOOL" verify --key="$KEY" --file="$FILE" --sig="$OUT_OR_SIG"; then
            log_success "Signature is VALID."
        else
            log_error "Signature is INVALID or verification failed."
            exit 1
        fi
        ;;
    *)
        log_error "Unknown command: ${SUBCOMMAND}. Must be 'sign' or 'verify'."
        usage
        ;;
esac
