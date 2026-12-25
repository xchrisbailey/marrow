#!/bin/sh
set -eu

# Marrow installer
#
# Installs the latest (or pinned) Marrow release binary, adds it to PATH,
# and configures shell completions for zsh, bash, or fish.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/xchrisbailey/marrow/main/install.sh | sh
#   sh install.sh [options]

REPO="${MARROW_REPO:-xchrisbailey/marrow}"
API_URL="${MARROW_API_URL:-https://api.github.com}"
REQ_VERSION="${MARROW_VERSION:-latest}"
MARROW_HOME="${MARROW_HOME:-$HOME/.marrow}"
INSTALL_DIR="${MARROW_INSTALL_DIR:-$MARROW_HOME/bin}"
COMPLETIONS_DIR="$MARROW_HOME/completions"
NO_MODIFY_PATH="${MARROW_NO_MODIFY_PATH:-0}"
NO_COMPLETIONS="${MARROW_NO_COMPLETIONS:-0}"
SHELL_OVERRIDE="${MARROW_SHELL:-}"
LOCAL_ARCHIVE="${MARROW_LOCAL_ARCHIVE:-}"
LOCAL_CHECKSUMS="${MARROW_LOCAL_CHECKSUMS:-}"
TOKEN="${MARROW_GITHUB_TOKEN:-${GITHUB_TOKEN:-${GH_TOKEN:-}}}"

MARKER_BEGIN="# >>> marrow initialize >>>"
MARKER_END="# <<< marrow initialize <<<"

usage() {
    cat <<'EOF'
Usage: install.sh [options]

Options:
  --version <ver>       Install a specific version (e.g. v0.3.0 or 0.3.0; default: latest)
  --dir <path>          Install binary into <path> (default: ~/.marrow/bin)
  --shell <name>        Override shell detection (zsh, bash, fish, sh)
  --no-modify-path      Do not edit shell profile files to update PATH
  --no-completions      Do not install or configure shell completions
  -h, --help            Show this help message

Environment variables:
  MARROW_HOME           Base Marrow directory (default: ~/.marrow)
  MARROW_INSTALL_DIR    Binary install directory (default: $MARROW_HOME/bin)
  MARROW_VERSION        Version to install (default: latest)
  MARROW_SHELL          Override detected shell name
  MARROW_NO_MODIFY_PATH Set to 1 to skip PATH configuration
  MARROW_NO_COMPLETIONS Set to 1 to skip shell completions
  MARROW_REPO           GitHub repository (default: xchrisbailey/marrow)
  GITHUB_TOKEN          GitHub token for private repositories (also GH_TOKEN, MARROW_GITHUB_TOKEN)
EOF
}

say() {
    printf '%s\n' "$*"
}

warn() {
    printf 'warning: %s\n' "$*" >&2
}

err() {
    printf 'error: %s\n' "$*" >&2
    exit 1
}

while [ $# -gt 0 ]; do
    case "$1" in
        --version)
            [ $# -ge 2 ] || err "--version requires a value"
            REQ_VERSION="$2"
            shift 2
            ;;
        --dir)
            [ $# -ge 2 ] || err "--dir requires a value"
            INSTALL_DIR="$2"
            shift 2
            ;;
        --shell)
            [ $# -ge 2 ] || err "--shell requires a value"
            SHELL_OVERRIDE="$2"
            shift 2
            ;;
        --no-modify-path)
            NO_MODIFY_PATH=1
            shift
            ;;
        --no-completions)
            NO_COMPLETIONS=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            err "unknown option: $1 (run with --help for usage)"
            ;;
    esac
done

case "$NO_MODIFY_PATH" in
    1|true|yes) MODIFY_PATH=0 ;;
    *) MODIFY_PATH=1 ;;
esac

case "$NO_COMPLETIONS" in
    1|true|yes) INSTALL_COMPLETIONS=0 ;;
    *) INSTALL_COMPLETIONS=1 ;;
esac

detect_target() {
    os="$(uname -s)"
    arch="$(uname -m)"
    case "$os" in
        Darwin) os_part="darwin" ;;
        Linux) os_part="linux" ;;
        *) err "unsupported operating system: $os (supported: macOS, Linux)" ;;
    esac
    case "$arch" in
        arm64|aarch64) arch_part="arm64" ;;
        x86_64|amd64) arch_part="x86_64" ;;
        *) err "unsupported architecture: $arch (supported: arm64, x86_64)" ;;
    esac
    printf '%s-%s\n' "$os_part" "$arch_part"
}

sha256_file() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | awk '{print $1}'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$1" | awk '{print $1}'
    else
        err "neither sha256sum nor shasum is installed; cannot verify download checksum"
    fi
}

to_lower() {
    printf '%s' "$1" | tr '[:upper:]' '[:lower:]'
}

has_downloader() {
    if command -v curl >/dev/null 2>&1 || command -v wget >/dev/null 2>&1; then
        return 0
    fi
    return 1
}

fetch_url() {
    url="$1"
    out_file="$2"
    accept="${3:-}"
    auth_token="${4:-}"

    if command -v curl >/dev/null 2>&1; then
        if [ -n "$auth_token" ] && [ -n "$accept" ]; then
            curl -fsSL -H "Authorization: Bearer $auth_token" -H "Accept: $accept" -H "User-Agent: marrow-installer" -o "$out_file" "$url"
        elif [ -n "$auth_token" ]; then
            curl -fsSL -H "Authorization: Bearer $auth_token" -H "User-Agent: marrow-installer" -o "$out_file" "$url"
        elif [ -n "$accept" ]; then
            curl -fsSL -H "Accept: $accept" -H "User-Agent: marrow-installer" -o "$out_file" "$url"
        else
            curl -fsSL -H "User-Agent: marrow-installer" -o "$out_file" "$url"
        fi
    elif command -v wget >/dev/null 2>&1; then
        if [ -n "$auth_token" ] && [ -n "$accept" ]; then
            wget -qO "$out_file" --header="Authorization: Bearer $auth_token" --header="Accept: $accept" --header="User-Agent: marrow-installer" "$url"
        elif [ -n "$auth_token" ]; then
            wget -qO "$out_file" --header="Authorization: Bearer $auth_token" --header="User-Agent: marrow-installer" "$url"
        elif [ -n "$accept" ]; then
            wget -qO "$out_file" --header="Accept: $accept" --header="User-Agent: marrow-installer" "$url"
        else
            wget -qO "$out_file" --header="User-Agent: marrow-installer" "$url"
        fi
    else
        err "neither curl nor wget is installed"
    fi
}

parse_tag_name() {
    json_file="$1"
    if command -v jq >/dev/null 2>&1; then
        jq -r '.tag_name // empty' "$json_file"
    else
        tr '\n\r' '  ' < "$json_file" \
            | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' \
            | head -n 1
    fi
}

parse_asset_url() {
    json_file="$1"
    asset_name="$2"
    url_kind="$3" # "api" or "browser"

    if command -v jq >/dev/null 2>&1; then
        if [ "$url_kind" = "api" ]; then
            jq -r --arg name "$asset_name" '.assets[]? | select(.name == $name) | .url // empty' "$json_file" | head -n 1
        else
            jq -r --arg name "$asset_name" '.assets[]? | select(.name == $name) | .browser_download_url // empty' "$json_file" | head -n 1
        fi
        return 0
    fi

    # Pure POSIX fallback: scan asset objects inside "assets": [...] tracking brace depth
    awk -v target="$asset_name" -v kind="$url_kind" '
    {
        text = text " " $0
    }
    END {
        idx = index(text, "\"assets\"")
        if (idx == 0) exit 0
        rest = substr(text, idx)
        arr = index(rest, "[")
        if (arr == 0) exit 0
        rest = substr(rest, arr + 1)
        len = length(rest)
        depth = 0
        in_str = 0
        esc = 0
        obj_start = 0
        for (i = 1; i <= len; i++) {
            c = substr(rest, i, 1)
            if (in_str) {
                if (esc) {
                    esc = 0
                } else if (c == "\\") {
                    esc = 1
                } else if (c == "\"") {
                    in_str = 0
                }
                continue
            }
            if (c == "\"") {
                in_str = 1
            } else if (c == "{") {
                if (depth == 0) obj_start = i
                depth++
            } else if (c == "}") {
                depth--
                if (depth == 0 && obj_start > 0) {
                    chunk = substr(rest, obj_start, i - obj_start + 1)
                    if (match(chunk, "\"name\"[[:space:]]*:[[:space:]]*\"" target "\"")) {
                        if (kind == "browser") {
                            if (match(chunk, "\"browser_download_url\"[[:space:]]*:[[:space:]]*\"[^\"]*\"")) {
                                val = substr(chunk, RSTART, RLENGTH)
                                sub(/^.*:[[:space:]]*"/, "", val)
                                sub(/"$/, "", val)
                                print val
                                exit 0
                            }
                        } else {
                            if (match(chunk, "\"url\"[[:space:]]*:[[:space:]]*\"[^\"]*releases/assets/[^\"]*\"")) {
                                val = substr(chunk, RSTART, RLENGTH)
                                sub(/^.*:[[:space:]]*"/, "", val)
                                sub(/"$/, "", val)
                                print val
                                exit 0
                            }
                        }
                    }
                    obj_start = 0
                }
            } else if (c == "]" && depth == 0) {
                break
            }
        }
    }' "$json_file"
}

verify_checksum() {
    archive_file="$1"
    checksums_file="$2"
    archive_name="$3"

    expected="$(awk -v fname="$archive_name" '
        {
            name = $2
            sub(/^\*/, "", name)
            if (name == fname) {
                print $1
                exit 0
            }
        }' "$checksums_file")"

    if [ -z "$expected" ]; then
        err "checksum entry for '$archive_name' not found in checksums.txt"
    fi

    actual="$(sha256_file "$archive_file")"
    expected_lc="$(to_lower "$expected")"
    actual_lc="$(to_lower "$actual")"

    if [ "$actual_lc" != "$expected_lc" ]; then
        err "SHA-256 verification failed for $archive_name (expected $expected_lc, got $actual_lc)"
    fi
    say "Verified SHA-256 for $archive_name"
}

upsert_rc_block() {
    rc_file="$1"
    block_content="$2"

    rc_dir="$(dirname "$rc_file")"
    mkdir -p "$rc_dir"

    block_tmp="$TMP_DIR/rc_block.$$"
    printf '%s\n%s\n%s\n' "$MARKER_BEGIN" "$block_content" "$MARKER_END" > "$block_tmp"

    if [ ! -f "$rc_file" ]; then
        cp "$block_tmp" "$rc_file"
        return 0
    fi

    if grep -F -q "$MARKER_BEGIN" "$rc_file" && grep -F -q "$MARKER_END" "$rc_file"; then
        updated_tmp="$TMP_DIR/rc_updated.$$"
        awk -v begin="$MARKER_BEGIN" -v end="$MARKER_END" -v bfile="$block_tmp" '
            $0 == begin {
                while ((getline line < bfile) > 0) print line
                close(bfile)
                in_block = 1
                next
            }
            $0 == end {
                in_block = 0
                next
            }
            !in_block { print }
        ' "$rc_file" > "$updated_tmp"
        mv "$updated_tmp" "$rc_file"
    else
        # Append with a blank separator line if file is non-empty
        if [ -s "$rc_file" ]; then
            printf '\n' >> "$rc_file"
        fi
        cat "$block_tmp" >> "$rc_file"
    fi
}

detect_shell_name() {
    if [ -n "$SHELL_OVERRIDE" ]; then
        sh_raw="$SHELL_OVERRIDE"
    else
        sh_raw="${SHELL:-}"
    fi
    sh_base="$(basename "$sh_raw" 2>/dev/null || printf '%s' "$sh_raw")"
    case "$sh_base" in
        zsh|bash|fish) printf '%s\n' "$sh_base" ;;
        *) printf 'sh\n' ;;
    esac
}

choose_bash_rc() {
    if [ "$(uname -s)" = "Darwin" ]; then
        if [ -f "$HOME/.bash_profile" ]; then
            printf '%s\n' "$HOME/.bash_profile"
        elif [ -f "$HOME/.bashrc" ]; then
            printf '%s\n' "$HOME/.bashrc"
        else
            printf '%s\n' "$HOME/.bash_profile"
        fi
    else
        printf '%s\n' "$HOME/.bashrc"
    fi
}

quote_sh_double() {
    printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g; s/\$/\\$/g; s/`/\\`/g'
}

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/marrow-install.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT HUP INT TERM

TARGET="$(detect_target)"
ARCHIVE_FILE="$TMP_DIR/marrow.tar.gz"
CHECKSUMS_FILE="$TMP_DIR/checksums.txt"
INSTALLED_VERSION=""

if [ -n "$LOCAL_ARCHIVE" ]; then
    [ -f "$LOCAL_ARCHIVE" ] || err "local archive not found: $LOCAL_ARCHIVE"
    ARCHIVE_NAME="$(basename "$LOCAL_ARCHIVE")"
    cp "$LOCAL_ARCHIVE" "$ARCHIVE_FILE"
    if [ -n "$LOCAL_CHECKSUMS" ]; then
        [ -f "$LOCAL_CHECKSUMS" ] || err "local checksums file not found: $LOCAL_CHECKSUMS"
        cp "$LOCAL_CHECKSUMS" "$CHECKSUMS_FILE"
        verify_checksum "$ARCHIVE_FILE" "$CHECKSUMS_FILE" "$ARCHIVE_NAME"
    fi
else
    has_downloader || err "neither curl nor wget is installed"

    if [ "$REQ_VERSION" = "latest" ] || [ -z "$REQ_VERSION" ]; then
        RELEASE_URL="${API_URL}/repos/${REPO}/releases/latest"
    else
        VER_NO_V="${REQ_VERSION#v}"
        RELEASE_URL="${API_URL}/repos/${REPO}/releases/tags/v${VER_NO_V}"
    fi

    RELEASE_JSON="$TMP_DIR/release.json"
    say "Fetching Marrow release metadata from ${REPO}..."
    if ! fetch_url "$RELEASE_URL" "$RELEASE_JSON" "application/vnd.github+json" "$TOKEN" 2>"$TMP_DIR/fetch.err"; then
        if [ -z "$TOKEN" ] && command -v gh >/dev/null 2>&1; then
            GH_FALLBACK_TOKEN="$(gh auth token 2>/dev/null || true)"
            if [ -n "$GH_FALLBACK_TOKEN" ]; then
                TOKEN="$GH_FALLBACK_TOKEN"
                fetch_url "$RELEASE_URL" "$RELEASE_JSON" "application/vnd.github+json" "$TOKEN" \
                    || err "failed to fetch release metadata from $RELEASE_URL"
            else
                err "failed to fetch release metadata from $RELEASE_URL (if $REPO is private, set GITHUB_TOKEN or GH_TOKEN)"
            fi
        else
            err "failed to fetch release metadata from $RELEASE_URL (if $REPO is private, set GITHUB_TOKEN or GH_TOKEN)"
        fi
    fi

    TAG_NAME="$(parse_tag_name "$RELEASE_JSON")"
    if [ -z "$TAG_NAME" ]; then
        err "could not determine release tag from GitHub API response"
    fi
    VERSION="${TAG_NAME#v}"
    ARCHIVE_NAME="marrow-${VERSION}-${TARGET}.tar.gz"

    if [ -n "$TOKEN" ]; then
        ARCHIVE_URL="$(parse_asset_url "$RELEASE_JSON" "$ARCHIVE_NAME" "api")"
        CHECKSUMS_URL="$(parse_asset_url "$RELEASE_JSON" "checksums.txt" "api")"
        ASSET_ACCEPT="application/octet-stream"
    else
        ARCHIVE_URL="$(parse_asset_url "$RELEASE_JSON" "$ARCHIVE_NAME" "browser")"
        CHECKSUMS_URL="$(parse_asset_url "$RELEASE_JSON" "checksums.txt" "browser")"
        ASSET_ACCEPT=""
    fi

    if [ -z "$ARCHIVE_URL" ]; then
        err "release $TAG_NAME does not contain asset '$ARCHIVE_NAME' for target '$TARGET'"
    fi
    if [ -z "$CHECKSUMS_URL" ]; then
        err "release $TAG_NAME does not contain 'checksums.txt'"
    fi

    say "Downloading ${ARCHIVE_NAME} (${TAG_NAME})..."
    fetch_url "$ARCHIVE_URL" "$ARCHIVE_FILE" "$ASSET_ACCEPT" "$TOKEN" \
        || err "failed to download $ARCHIVE_NAME"
    fetch_url "$CHECKSUMS_URL" "$CHECKSUMS_FILE" "$ASSET_ACCEPT" "$TOKEN" \
        || err "failed to download checksums.txt"

    verify_checksum "$ARCHIVE_FILE" "$CHECKSUMS_FILE" "$ARCHIVE_NAME"
fi

EXTRACT_DIR="$TMP_DIR/extract"
mkdir -p "$EXTRACT_DIR"
tar -xzf "$ARCHIVE_FILE" -C "$EXTRACT_DIR"
[ -f "$EXTRACT_DIR/marrow" ] || err "archive did not contain 'marrow' binary"
chmod 755 "$EXTRACT_DIR/marrow"

mkdir -p "$INSTALL_DIR"
TMP_BIN="$INSTALL_DIR/.marrow.tmp.$$"
cp "$EXTRACT_DIR/marrow" "$TMP_BIN"
chmod 755 "$TMP_BIN"
mv -f "$TMP_BIN" "$INSTALL_DIR/marrow"

BIN_PATH="$INSTALL_DIR/marrow"
INSTALLED_VERSION="$("$BIN_PATH" --version 2>/dev/null | tr -d '\r\n' || printf 'unknown')"
say "Installed marrow ${INSTALLED_VERSION} to ${BIN_PATH}"

SHELL_NAME="$(detect_shell_name)"
RELOAD_HINT=""
COMPLETION_PATH=""
RC_MODIFIED=""
INSTALL_DIR_ESC="$(quote_sh_double "$INSTALL_DIR")"
COMPLETIONS_DIR_ESC="$(quote_sh_double "$COMPLETIONS_DIR")"

if [ "$MODIFY_PATH" -eq 1 ] || [ "$INSTALL_COMPLETIONS" -eq 1 ]; then
    case "$SHELL_NAME" in
        zsh)
            RC_FILE="${ZDOTDIR:-$HOME}/.zshrc"
            BLOCK=""
            if [ "$MODIFY_PATH" -eq 1 ]; then
                BLOCK="export PATH=\"${INSTALL_DIR_ESC}:\$PATH\""
            fi
            if [ "$INSTALL_COMPLETIONS" -eq 1 ]; then
                mkdir -p "$COMPLETIONS_DIR"
                COMPLETION_PATH="$COMPLETIONS_DIR/_marrow"
                "$BIN_PATH" completions zsh > "$COMPLETION_PATH"
                COMP_LINES="fpath=(\"${COMPLETIONS_DIR_ESC}\" \$fpath)
autoload -Uz compinit && compinit"
                if [ -n "$BLOCK" ]; then
                    BLOCK="${BLOCK}
${COMP_LINES}"
                else
                    BLOCK="$COMP_LINES"
                fi
            fi
            upsert_rc_block "$RC_FILE" "$BLOCK"
            RC_MODIFIED="$RC_FILE"
            RELOAD_HINT="source \"$RC_FILE\""
            ;;
        bash)
            RC_FILE="$(choose_bash_rc)"
            BLOCK=""
            if [ "$MODIFY_PATH" -eq 1 ]; then
                BLOCK="export PATH=\"${INSTALL_DIR_ESC}:\$PATH\""
            fi
            if [ "$INSTALL_COMPLETIONS" -eq 1 ]; then
                mkdir -p "$COMPLETIONS_DIR"
                COMPLETION_PATH="$COMPLETIONS_DIR/marrow.bash"
                "$BIN_PATH" completions bash > "$COMPLETION_PATH"
                COMP_LINE="[ -f \"${COMPLETIONS_DIR_ESC}/marrow.bash\" ] && . \"${COMPLETIONS_DIR_ESC}/marrow.bash\""
                if [ -n "$BLOCK" ]; then
                    BLOCK="${BLOCK}
${COMP_LINE}"
                else
                    BLOCK="$COMP_LINE"
                fi
            fi
            upsert_rc_block "$RC_FILE" "$BLOCK"
            RC_MODIFIED="$RC_FILE"
            RELOAD_HINT="source \"$RC_FILE\""
            ;;
        fish)
            FISH_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/fish"
            if [ "$INSTALL_COMPLETIONS" -eq 1 ]; then
                mkdir -p "$FISH_CONFIG_DIR/completions"
                COMPLETION_PATH="$FISH_CONFIG_DIR/completions/marrow.fish"
                "$BIN_PATH" completions fish > "$COMPLETION_PATH"
            fi
            if [ "$MODIFY_PATH" -eq 1 ]; then
                FISH_CONF_FILE="$FISH_CONFIG_DIR/conf.d/marrow.fish"
                upsert_rc_block "$FISH_CONF_FILE" "fish_add_path -g \"${INSTALL_DIR_ESC}\""
                RC_MODIFIED="$FISH_CONF_FILE"
                RELOAD_HINT="source \"$FISH_CONF_FILE\""
            fi
            ;;
        *)
            if [ "$MODIFY_PATH" -eq 1 ]; then
                RC_FILE="$HOME/.profile"
                upsert_rc_block "$RC_FILE" "export PATH=\"${INSTALL_DIR_ESC}:\$PATH\""
                RC_MODIFIED="$RC_FILE"
                RELOAD_HINT=". \"$RC_FILE\""
            fi
            if [ "$INSTALL_COMPLETIONS" -eq 1 ]; then
                say "Completions: run 'marrow completions bash|zsh|fish' to generate completions for your shell."
            fi
            ;;
    esac
fi

if [ -n "$COMPLETION_PATH" ]; then
    say "Installed ${SHELL_NAME} completions to ${COMPLETION_PATH}"
fi
if [ -n "$RC_MODIFIED" ]; then
    say "Updated ${RC_MODIFIED}"
fi
if [ -n "$RELOAD_HINT" ]; then
    say ""
    say "Restart your shell or run:"
    say "  ${RELOAD_HINT}"
fi
