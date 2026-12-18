#!/usr/bin/env bash
# Authenticate and cache the Ubuntu Base input. Does not install any packages.
set -euo pipefail
umask 077
(( $# == 1 )) || { echo "Usage: $0 NEW_OUTPUT_DIRECTORY" >&2; exit 2; }
(( EUID != 0 )) || { echo 'Do not run as root.' >&2; exit 2; }
project=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=../config/ubuntu-base.env
source "$project/config/ubuntu-base.env"
keyring=${UBUNTU_KEYRING:-/usr/share/keyrings/ubuntu-archive-keyring.gpg}
[[ $keyring == /* && -r $keyring ]] || { echo 'Set UBUNTU_KEYRING to a trusted absolute Ubuntu keyring path.' >&2; exit 2; }
for helper in curl gpgv sha256sum awk; do command -v "$helper" >/dev/null; done
mkdir -- "$1"
out=$(cd -- "$1" && pwd)
fetch() {
  curl --fail --show-error --silent --location --proto '=https' --proto-redir '=https' --retry 2 \
    --connect-timeout 20 --max-time 180 --output "$out/$1.part" "$UBUNTU_BASE_RELEASE/$1"
  mv -- "$out/$1.part" "$out/$1"
}
fetch SHA256SUMS
fetch SHA256SUMS.gpg
gpgv --keyring "$keyring" --status-fd 1 "$out/SHA256SUMS.gpg" "$out/SHA256SUMS" > "$out/signature.status"
awk -v f="$UBUNTU_BASE_SIGNER" '
  $1 == "[GNUPG:]" && $2 == "VALIDSIG" && ($3 == f || $NF == f) { found=1 }
  END { exit !found }
' "$out/signature.status"
awk -v hash="$UBUNTU_BASE_SHA256" -v file="$UBUNTU_BASE_ARCHIVE" '
  $2 == file || $2 == "*" file { ++n; if ($1 == hash) ++correct }
  END { exit !(n == 1 && correct == 1) }
' "$out/SHA256SUMS"
fetch "$UBUNTU_BASE_ARCHIVE"
printf '%s  %s\n' "$UBUNTU_BASE_SHA256" "$UBUNTU_BASE_ARCHIVE" > "$out/ferrivex-ubuntu-base.sha256"
(cd -- "$out" && sha256sum --check --strict ferrivex-ubuntu-base.sha256)
printf 'Authenticated official Ubuntu Base. This archive is not a bootable Ferrivex ISO.\n'
