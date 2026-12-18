#!/usr/bin/env bash
# Resolve an Ubuntu Base + Plasma package plan without changing the host.
set -euo pipefail
export LC_ALL=C
umask 077
(( $# == 2 )) || { echo "Usage: $0 VERIFIED_BASE_ARCHIVE NEW_WORK_DIRECTORY" >&2; exit 2; }
(( EUID != 0 )) || { echo 'Do not run as root.' >&2; exit 2; }
project=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=../config/ubuntu-base.env
source "$project/config/ubuntu-base.env"
archive=$(realpath -- "$1")
printf '%s  %s\n' "$UBUNTU_BASE_SHA256" "$archive" | sha256sum --check --strict
keyring=${UBUNTU_KEYRING:-/usr/share/keyrings/ubuntu-archive-keyring.gpg}
[[ "$keyring" == /* && -r "$keyring" && "$keyring" != *[[:space:]]* ]] ||
  { echo 'Set UBUNTU_KEYRING to a trusted absolute path without spaces.' >&2; exit 2; }
mkdir -- "$2"
dir=$(cd -- "$2" && pwd)
[[ "$dir" =~ ^/[a-zA-Z0-9/._-]+$ ]] || { echo 'Unsupported characters in APT work directory.' >&2; exit 2; }
mkdir -p -- "$dir/lists/partial" "$dir/cache/archives/partial" "$dir/empty.d"
: > "$dir/empty.conf"
tar -xOzf "$archive" var/lib/dpkg/status > "$dir/status"
test -s "$dir/status"
tar -xOzf "$archive" usr/lib/os-release > "$dir/upstream-os-release"
grep -Fxq 'ID=ubuntu' "$dir/upstream-os-release"
grep -Fxq 'VERSION_CODENAME=stonking' "$dir/upstream-os-release"
cat > "$dir/apt.conf" <<CONF
Dir::Etc::parts "$dir/empty.d";
Dir::Etc::main "$dir/empty.conf";
APT::Update::Error-Mode "any";
Acquire::Languages "none";
Acquire::GzipIndexes "false";
Acquire::Retries "2";
Debug::NoLocking "true";
APT::Architecture "amd64";
CONF
cat > "$dir/sources.list" <<CONF
deb [arch=amd64 signed-by=$keyring] https://archive.ubuntu.com/ubuntu stonking main restricted universe
deb [arch=amd64 signed-by=$keyring] https://archive.ubuntu.com/ubuntu stonking-updates main restricted universe
deb [arch=amd64 signed-by=$keyring] https://security.ubuntu.com/ubuntu stonking-security main restricted universe
CONF
opts=("-oDir::State::lists=$dir/lists" "-oDir::State::status=$dir/status"
      "-oDir::State::extended_states=$dir/extended_states" "-oDir::Cache=$dir/cache"
      "-oDir::Etc::sourcelist=$dir/sources.list" "-oDir::Etc::sourceparts=$dir/empty.d"
      "-oDir::Etc::preferences=$dir/empty.conf" "-oDir::Etc::preferencesparts=$dir/empty.d"
      "-oAPT::Sandbox::User=$(id -un)")
mapfile -t packages < <(grep -Ev '^[[:space:]]*(#|$)' "$project/config/ubuntu-base-packages.txt")
(( ${#packages[@]} > 0 ))
for name in "${packages[@]}"; do [[ "$name" =~ ^[a-z0-9][a-z0-9.+-]+$ ]]; done
export APT_CONFIG="$dir/apt.conf"
apt-get "${opts[@]}" update > "$dir/archive-update.log"
apt-get "${opts[@]}" --simulate --no-install-recommends install "${packages[@]}" > "$dir/package-plan.txt"
grep -q '^Inst ' "$dir/package-plan.txt"
if grep -Eq '^(Inst|Conf) (kubuntu-[a-z0-9.+-]+|gnome-shell|ubuntu-desktop(-minimal)?|gdm3)([: ]|$)' "$dir/package-plan.txt"; then
  echo 'Unexpected desktop or flavour dependency in package plan.' >&2
  exit 1
fi
apt-get "${opts[@]}" --print-uris --download-only --yes --no-install-recommends install "${packages[@]}" > "$dir/print-uris.txt"
grep -q "^'https://" "$dir/print-uris.txt"
sha256sum -- "$dir/package-plan.txt" > "$dir/package-plan.sha256"
printf 'Signed Ubuntu archive package resolution passed; no packages were installed.\n'
