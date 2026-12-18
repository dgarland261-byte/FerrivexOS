#!/usr/bin/env bash
# Common APT invocation for Ubuntu Base planning, cache checks and offline install.
set -euo pipefail
[[ $# == 1 && -r /mnt/fx/ubuntu-archive-keyring.gpg && -r /mnt/fx/packages.txt ]]
cat >/tmp/fx-sources.list <<'APT'
deb [arch=amd64 signed-by=/mnt/fx/ubuntu-archive-keyring.gpg] https://archive.ubuntu.com/ubuntu stonking main restricted universe
deb [arch=amd64 signed-by=/mnt/fx/ubuntu-archive-keyring.gpg] https://archive.ubuntu.com/ubuntu stonking-updates main restricted universe
deb [arch=amd64 signed-by=/mnt/fx/ubuntu-archive-keyring.gpg] https://security.ubuntu.com/ubuntu stonking-security main restricted universe
APT
cat >/tmp/fx-apt.conf <<'APT'
#clear APT::Update::Post-Invoke;
#clear APT::Update::Post-Invoke-Success;
#clear DPkg::Post-Invoke;
#clear DPkg::Pre-Install-Pkgs;
Debug::NoLocking "true";
APT::Sandbox::User "root";
APT
mapfile -t packages < <(grep -Ev '^[[:space:]]*(#|$)' /mnt/fx/packages.txt)
(( ${#packages[@]} > 0 ))
for name in "${packages[@]}"; do [[ "$name" =~ ^[a-z0-9][a-z0-9.+-]+$ ]]; done
export DEBIAN_FRONTEND=noninteractive SYSTEMD_OFFLINE=1
common=(-c /tmp/fx-apt.conf -o Dir::Etc::sourcelist=/tmp/fx-sources.list
  -o Dir::State::lists=/mnt/fx/lists -o Dir::Cache::archives=/mnt/fx/archives
  -o Dir::Etc::sourceparts=- -o Dpkg::Options::=--force-confold
  --no-install-recommends --yes)
case "$1" in
  plan)
    apt-get --version | sed -n '1p' > /mnt/fx/out/guest-apt-version.txt
    apt-get "${common[@]}" --simulate install "${packages[@]}" > /mnt/fx/out/package-plan.txt
    apt-get "${common[@]}" --print-uris --download-only install "${packages[@]}" > /mnt/fx/out/print-uris.txt
    ;;
  check|install)
    # Ask the actual guest solver which archives it would still fetch, without network.
    apt-get "${common[@]}" --print-uris --download-only install "${packages[@]}" > /mnt/fx/out/guest-cache-check.txt
    awk "/^'/{print \$2}" /mnt/fx/out/guest-cache-check.txt > /mnt/fx/out/missing-archives.txt
    if [[ -s /mnt/fx/out/missing-archives.txt ]]; then
      printf 'Ubuntu guest APT is missing these archives:\n' >&2
      cat /mnt/fx/out/missing-archives.txt >&2
      exit 100
    fi
    [[ "$1" == check ]] || apt-get "${common[@]}" --no-download install "${packages[@]}"
    ;;
  *) exit 2 ;;
esac
