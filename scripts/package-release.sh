#!/bin/sh
set -eu

# Package a Marrow release tarball and update checksums.txt.
#
# Usage:
#   scripts/package-release.sh [--target <target>] [--out <dir>] [--binary <path>] [--version <ver>]

TARGET=""
OUT_DIR="dist"
BINARY=""
VERSION=""

usage() {
    cat <<'EOF'
Usage: scripts/package-release.sh [options]

Options:
  --target <target>   Target triple (darwin-arm64, darwin-x86_64, linux-x86_64, linux-arm64)
  --out <dir>         Output directory for archive and checksums.txt (default: dist)
  --binary <path>     Use an existing marrow binary instead of building from source
  --version <ver>     Expected version (without leading 'v')
  -h, --help          Show this help message
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --target)
            [ $# -ge 2 ] || { echo "error: --target requires a value" >&2; exit 1; }
            TARGET="$2"
            shift 2
            ;;
        --out)
            [ $# -ge 2 ] || { echo "error: --out requires a value" >&2; exit 1; }
            OUT_DIR="$2"
            shift 2
            ;;
        --binary)
            [ $# -ge 2 ] || { echo "error: --binary requires a value" >&2; exit 1; }
            BINARY="$2"
            shift 2
            ;;
        --version)
            [ $# -ge 2 ] || { echo "error: --version requires a value" >&2; exit 1; }
            VERSION="$2"
            shift 2
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "error: unknown option: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
done

detect_target() {
    os="$(uname -s)"
    arch="$(uname -m)"
    case "$os" in
        Darwin) os_part="darwin" ;;
        Linux) os_part="linux" ;;
        *)
            echo "error: unsupported OS: $os" >&2
            exit 1
            ;;
    esac
    case "$arch" in
        arm64|aarch64) arch_part="arm64" ;;
        x86_64|amd64) arch_part="x86_64" ;;
        *)
            echo "error: unsupported architecture: $arch" >&2
            exit 1
            ;;
    esac
    printf '%s-%s\n' "$os_part" "$arch_part"
}

sha256_file() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | awk '{print $1}'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$1" | awk '{print $1}'
    else
        echo "error: neither sha256sum nor shasum found" >&2
        exit 1
    fi
}

if [ -z "$TARGET" ]; then
    TARGET="$(detect_target)"
fi

case "$TARGET" in
    darwin-arm64|darwin-x86_64|linux-x86_64|linux-arm64) ;;
    *)
        echo "error: invalid target '$TARGET' (expected darwin-arm64, darwin-x86_64, linux-x86_64, or linux-arm64)" >&2
        exit 1
        ;;
esac

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/marrow-pkg.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT HUP INT TERM

STAGE_DIR="$TMP_DIR/stage"
mkdir -p "$STAGE_DIR"

if [ -n "$BINARY" ]; then
    [ -f "$BINARY" ] || { echo "error: binary not found: $BINARY" >&2; exit 1; }
    cp "$BINARY" "$STAGE_DIR/marrow"
else
    command -v blood >/dev/null 2>&1 || { echo "error: blood compiler not found on PATH" >&2; exit 1; }
    echo "Building marrow release binary for $TARGET..."
    blood build --release --opt 3 --lto full -o "$STAGE_DIR/marrow"
fi

chmod 755 "$STAGE_DIR/marrow"

BIN_VERSION="$("$STAGE_DIR/marrow" --version | tr -d '\r\n')"
BIN_VERSION="${BIN_VERSION#v}"
if [ -z "$BIN_VERSION" ]; then
    echo "error: could not determine version from marrow --version" >&2
    exit 1
fi

if [ -n "$VERSION" ]; then
    EXPECTED="${VERSION#v}"
    if [ "$BIN_VERSION" != "$EXPECTED" ]; then
        echo "error: binary version ($BIN_VERSION) does not match expected version ($EXPECTED)" >&2
        exit 1
    fi
    VERSION="$EXPECTED"
else
    VERSION="$BIN_VERSION"
fi

mkdir -p "$OUT_DIR"
ARCHIVE_NAME="marrow-${VERSION}-${TARGET}.tar.gz"
ARCHIVE_PATH="$OUT_DIR/$ARCHIVE_NAME"

tar -czf "$ARCHIVE_PATH" -C "$STAGE_DIR" marrow

CHECKSUMS_PATH="$OUT_DIR/checksums.txt"
HASH="$(sha256_file "$ARCHIVE_PATH")"
CHECKSUMS_TMP="$TMP_DIR/checksums.txt"

if [ -f "$CHECKSUMS_PATH" ]; then
    awk -v fname="$ARCHIVE_NAME" '$2 != fname { print }' "$CHECKSUMS_PATH" > "$CHECKSUMS_TMP"
else
    : > "$CHECKSUMS_TMP"
fi
printf '%s  %s\n' "$HASH" "$ARCHIVE_NAME" >> "$CHECKSUMS_TMP"
LC_ALL=C sort -k2,2 "$CHECKSUMS_TMP" > "$CHECKSUMS_PATH"

echo "Packaged $ARCHIVE_PATH"
echo "SHA-256: $HASH"
