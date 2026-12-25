#!/bin/sh
set -eu

# Automated tests for install.sh using a locally packaged Marrow release tarball.

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
INSTALL_SH="$REPO_ROOT/install.sh"
PKG_SH="$REPO_ROOT/scripts/package-release.sh"
BINARY="${1:-$REPO_ROOT/marrow}"

if [ ! -x "$BINARY" ]; then
    echo "error: marrow binary not found or not executable: $BINARY" >&2
    exit 1
fi

WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/marrow-install-test.XXXXXX")"
trap 'rm -rf "$WORK_DIR"' EXIT HUP INT TERM

DIST_DIR="$WORK_DIR/dist"
"$PKG_SH" --binary "$BINARY" --out "$DIST_DIR" >/dev/null
ARCHIVE="$(ls "$DIST_DIR"/marrow-*.tar.gz)"
CHECKSUMS="$DIST_DIR/checksums.txt"

assert_eq() {
    label="$1"
    expected="$2"
    actual="$3"
    if [ "$expected" != "$actual" ]; then
        echo "FAIL [$label]: expected '$expected', got '$actual'" >&2
        exit 1
    fi
}

assert_file_contains() {
    label="$1"
    file="$2"
    needle="$3"
    if ! grep -F -q "$needle" "$file"; then
        echo "FAIL [$label]: expected '$file' to contain '$needle'" >&2
        echo "--- contents ---" >&2
        cat "$file" >&2
        echo "----------------" >&2
        exit 1
    fi
}

assert_not_exists() {
    label="$1"
    path="$2"
    if [ -e "$path" ]; then
        echo "FAIL [$label]: expected '$path' not to exist" >&2
        exit 1
    fi
}

run_case_zsh() {
    home_dir="$WORK_DIR/home-zsh"
    mkdir -p "$home_dir"
    env HOME="$home_dir" ZDOTDIR="$home_dir" SHELL="/bin/zsh" \
        MARROW_HOME="$home_dir/.marrow" \
        MARROW_LOCAL_ARCHIVE="$ARCHIVE" \
        MARROW_LOCAL_CHECKSUMS="$CHECKSUMS" \
        sh "$INSTALL_SH" >/dev/null

    # Run a second time to verify idempotency
    env HOME="$home_dir" ZDOTDIR="$home_dir" SHELL="/bin/zsh" \
        MARROW_HOME="$home_dir/.marrow" \
        MARROW_LOCAL_ARCHIVE="$ARCHIVE" \
        MARROW_LOCAL_CHECKSUMS="$CHECKSUMS" \
        sh "$INSTALL_SH" >/dev/null

    ver="$("$home_dir/.marrow/bin/marrow" --version)"
    assert_eq "zsh binary version" "$("$BINARY" --version)" "$ver"
    assert_file_contains "zsh compdef" "$home_dir/.marrow/completions/_marrow" "#compdef marrow"
    assert_file_contains "zsh path" "$home_dir/.zshrc" "$home_dir/.marrow/bin"
    assert_file_contains "zsh fpath" "$home_dir/.zshrc" "fpath=("
    assert_file_contains "zsh compinit" "$home_dir/.zshrc" "compinit"
    marker_count="$(grep -c '# >>> marrow initialize >>>' "$home_dir/.zshrc")"
    assert_eq "zsh idempotent markers" "1" "$marker_count"
    echo "PASS: zsh install + idempotency"
}

run_case_bash() {
    home_dir="$WORK_DIR/home-bash"
    mkdir -p "$home_dir"
    printf 'export EXISTING=1\n' > "$home_dir/.bashrc"
    env HOME="$home_dir" SHELL="/bin/bash" \
        MARROW_HOME="$home_dir/.marrow" \
        MARROW_LOCAL_ARCHIVE="$ARCHIVE" \
        MARROW_LOCAL_CHECKSUMS="$CHECKSUMS" \
        sh "$INSTALL_SH" >/dev/null

    env HOME="$home_dir" SHELL="/bin/bash" \
        MARROW_HOME="$home_dir/.marrow" \
        MARROW_LOCAL_ARCHIVE="$ARCHIVE" \
        MARROW_LOCAL_CHECKSUMS="$CHECKSUMS" \
        sh "$INSTALL_SH" >/dev/null

    rc_file="$home_dir/.bashrc"
    assert_file_contains "bash existing preserved" "$rc_file" "export EXISTING=1"
    assert_file_contains "bash path" "$rc_file" "$home_dir/.marrow/bin"
    assert_file_contains "bash completion source" "$rc_file" "marrow.bash"
    assert_file_contains "bash completion script" "$home_dir/.marrow/completions/marrow.bash" "_marrow_complete"
    marker_count="$(grep -c '# >>> marrow initialize >>>' "$rc_file")"
    assert_eq "bash idempotent markers" "1" "$marker_count"
    echo "PASS: bash install + idempotency"
}

run_case_fish() {
    home_dir="$WORK_DIR/home-fish"
    mkdir -p "$home_dir"
    env HOME="$home_dir" XDG_CONFIG_HOME="$home_dir/.config" SHELL="/usr/bin/fish" \
        MARROW_HOME="$home_dir/.marrow" \
        MARROW_LOCAL_ARCHIVE="$ARCHIVE" \
        MARROW_LOCAL_CHECKSUMS="$CHECKSUMS" \
        sh "$INSTALL_SH" >/dev/null

    env HOME="$home_dir" XDG_CONFIG_HOME="$home_dir/.config" SHELL="/usr/bin/fish" \
        MARROW_HOME="$home_dir/.marrow" \
        MARROW_LOCAL_ARCHIVE="$ARCHIVE" \
        MARROW_LOCAL_CHECKSUMS="$CHECKSUMS" \
        sh "$INSTALL_SH" >/dev/null

    fish_conf="$home_dir/.config/fish/conf.d/marrow.fish"
    fish_comp="$home_dir/.config/fish/completions/marrow.fish"
    assert_file_contains "fish path" "$fish_conf" "fish_add_path -g"
    assert_file_contains "fish completion" "$fish_comp" "complete -c 'marrow'"
    marker_count="$(grep -c '# >>> marrow initialize >>>' "$fish_conf")"
    assert_eq "fish idempotent markers" "1" "$marker_count"
    echo "PASS: fish install + idempotency"
}

run_case_opt_out() {
    home_dir="$WORK_DIR/home-optout"
    mkdir -p "$home_dir"
    env HOME="$home_dir" ZDOTDIR="$home_dir" SHELL="/bin/zsh" \
        MARROW_HOME="$home_dir/.marrow" \
        MARROW_LOCAL_ARCHIVE="$ARCHIVE" \
        MARROW_LOCAL_CHECKSUMS="$CHECKSUMS" \
        sh "$INSTALL_SH" --no-modify-path --no-completions >/dev/null

    ver="$("$home_dir/.marrow/bin/marrow" --version)"
    assert_eq "opt-out binary version" "$("$BINARY" --version)" "$ver"
    assert_not_exists "opt-out no zshrc" "$home_dir/.zshrc"
    assert_not_exists "opt-out no completions" "$home_dir/.marrow/completions"
    echo "PASS: --no-modify-path --no-completions"
}

run_case_bad_checksum() {
    home_dir="$WORK_DIR/home-badsum"
    mkdir -p "$home_dir"
    bad_sums="$WORK_DIR/bad-checksums.txt"
    printf '0000000000000000000000000000000000000000000000000000000000000000  %s\n' "$(basename "$ARCHIVE")" > "$bad_sums"

    if env HOME="$home_dir" SHELL="/bin/zsh" \
        MARROW_HOME="$home_dir/.marrow" \
        MARROW_LOCAL_ARCHIVE="$ARCHIVE" \
        MARROW_LOCAL_CHECKSUMS="$bad_sums" \
        sh "$INSTALL_SH" >/dev/null 2>&1; then
        echo "FAIL [bad checksum]: expected install.sh to exit non-zero" >&2
        exit 1
    fi
    assert_not_exists "bad checksum no binary" "$home_dir/.marrow/bin/marrow"
    echo "PASS: bad checksum rejected"
}

run_case_zsh
run_case_bash
run_case_fish
run_case_opt_out
run_case_bad_checksum

echo "All install.sh tests passed!"
