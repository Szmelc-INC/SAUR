#!/usr/bin/env bash
# Regression test (T-0128): an empty channel-hint field must not shift the
# default-branch flag into is_default, which killed a build run with
# "main: unbound variable" in source_key.
set -uo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
git init -q -b main "$tmp/src" && git -C "$tmp/src" commit -q --allow-empty -m init
git clone -q --bare "$tmp/src" "$tmp/repo.git"
url="file://$tmp/repo.git"
# shellcheck disable=SC1090
source <(sed -n '/^_lsremote() {/,/^}/p; /^source_key() {/p; /^key_is_default() {/p' "$here/bin/saur")
SAUR_ALL_BRANCHES=0 SAUR_IGNORE_BRANCHES=
fail=0
check() { if [[ $2 == "$3" ]]; then echo "ok: $1"; else echo "FAIL: $1 (got '$2', want '$3')"; fail=1; fi; }

# Empty hint in the input row (the failing case) must still yield 6 fields.
row=$(_lsremote "$url"$'\t-\t')
IFS=$'\t' read -r u b s def hint defbr <<<"$row"
check "default branch flagged is_default=1" "$def" 1
check "hint is never empty" "$hint" "-"
check "default branch name kept in defbr" "$defbr" main
check "source_key ok for default branch" "$(source_key "$u" "$b" "$def")" "$url"
# A row with empty is_default must not crash the key builder under set -u.
check "source_key tolerates empty is_default" "$(source_key "$url" main "")" "$url#main"
exit $fail
