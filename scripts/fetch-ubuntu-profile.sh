#!/usr/bin/env bash
# Read signed Ubuntu archive metadata and download packages into the workspace only.
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
[[ $# == 2 ]] || { echo "Usage: $0 <new download workspace> <new profile directory>" >&2; exit 2; }
cache=$1
profile=$2
keyring=${UBUNTU_KEYRING:-/usr/share/keyrings/ubuntu-archive-keyring.gpg}
[[ "$keyring" == /* && -f "$keyring" && ! -e "$cache" && ! -e "$profile" ]] || exit 1
mkdir -p -- "$cache/lists/partial" "$cache/downloads"
cache=$(cd -- "$cache" && pwd)
status="$cache/status"
: > "$status"
printf 'deb [arch=amd64 signed-by=%s] https://archive.ubuntu.com/ubuntu stonking main universe\n' "$keyring" > "$cache/sources.list"
cat > "$cache/apt.conf" <<'CONF'
#clear APT::Update::Post-Invoke;
#clear APT::Update::Post-Invoke-Success;
#clear DPkg::Post-Invoke;
APT::Update::Error-Mode "any";
Acquire::Languages "none";
Acquire::Retries "2";
Debug::NoLocking "true";
APT::Architecture "amd64";
CONF
opts=(-c "$cache/apt.conf" -o "Dir::State::lists=$cache/lists" -o "Dir::State::status=$status"
      -o "Dir::Etc::sourcelist=$cache/sources.list" -o "Dir::Etc::sourceparts=-"
      -o "APT::Sandbox::User=$(id -un)")
apt-get "${opts[@]}" update
mapfile -t packages < <(awk '
 /^[0-9a-f]+  \.[/][a-z0-9.+-]+_[^_]+_(amd64|all)\.deb$/ {
   sub("^\\./","",$2);
   split($2,f,"_");
   print f[1] "=" f[2];
 }' "$repo/config/ubuntu-profile.sha256")
[[ ${#packages[@]} == 7 ]]
(cd "$cache/downloads"; apt-get "${opts[@]}" download "${packages[@]}")
exec "$repo/scripts/stage-release-profile.sh" "$cache/downloads" "$profile"
