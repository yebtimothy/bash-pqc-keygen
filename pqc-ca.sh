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
    echo "pqc-ca: Post-Quantum local Certificate Authority manager"
    echo ""
    echo "Usage:"
    echo "  $0 init-ca --out CA_PREFIX --subject \"CA COMMON NAME\""
    echo "  $0 sign --pub CLIENT_PUBKEY --ca-cert CA_CERT --ca-key CA_KEY --out CERT_OUT --subject \"CLIENT COMMON NAME\""
    echo "  $0 verify --cert CLIENT_CERT --ca-cert CA_CERT"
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

OUT=""
SUBJECT=""
PUB=""
CA_CERT=""
CA_KEY=""
CERT=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --out)
            OUT="$2"
            shift 2
            ;;
        --subject)
            SUBJECT="$2"
            shift 2
            ;;
        --pub)
            PUB="$2"
            shift 2
            ;;
        --ca-cert)
            CA_CERT="$2"
            shift 2
            ;;
        --ca-key)
            CA_KEY="$2"
            shift 2
            ;;
        --cert)
            CERT="$2"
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

case "$SUBCOMMAND" in
    init-ca)
        if [[ -z "$OUT" || -z "$SUBJECT" ]]; then
            log_error "Missing required flags: --out and --subject are required for init-ca."
            usage
        fi
        log_info "Initializing Root CA key pair at '${OUT}.key' and '${OUT}.pub'..."
        if ! "$PQC_TOOL" keygen --type="mldsa65" --out="$OUT"; then
            log_error "CA key pair generation failed."
            exit 1
        fi
        log_info "Creating self-signed root CA certificate at '${OUT}.crt'..."
        if ! "$PQC_TOOL" gencert --subject="$SUBJECT" --key="${OUT}.key" --out="${OUT}.crt"; then
            log_error "CA certificate generation failed."
            exit 1
        fi
        log_success "Post-Quantum Root CA successfully initialized:"
        echo "  Private key: ${OUT}.key"
        echo "  Public key:  ${OUT}.pub"
        echo "  Certificate: ${OUT}.crt (Self-Signed)"
        ;;

    sign)
        if [[ -z "$PUB" || -z "$CA_CERT" || -z "$CA_KEY" || -z "$OUT" || -z "$SUBJECT" ]]; then
            log_error "Missing required flags: --pub, --ca-cert, --ca-key, --out, and --subject are required for sign."
            usage
        fi
        log_info "Signing public key '${PUB}' using CA key '${CA_KEY}'..."
        if ! "$PQC_TOOL" gencert --subject="$SUBJECT" --pub="$PUB" --ca-cert="$CA_CERT" --ca-key="$CA_KEY" --out="$OUT"; then
            log_error "Signing failed."
            exit 1
        fi
        ;;

    verify)
        if [[ -z "$CERT" || -z "$CA_CERT" ]]; then
            log_error "Missing required flags: --cert and --ca-cert are required for verify."
            usage
        fi
        log_info "Verifying certificate '${CERT}' against CA certificate '${CA_CERT}'..."
        if "$PQC_TOOL" verifycert --cert="$CERT" --ca-cert="$CA_CERT"; then
            log_success "Certificate validation SUCCESSFUL."
        else
            log_error "Certificate validation FAILED."
            exit 1
        fi
        ;;

    *)
        log_error "Unknown command: ${SUBCOMMAND}. Must be 'init-ca', 'sign', or 'verify'."
        usage
        ;;
esac
