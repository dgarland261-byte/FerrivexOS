#!/usr/bin/env bash
# Download and unpack tooling without installing it on the runner.
set -euo pipefail
: "${RUNNER_TEMP:?GHA runner temporary directory is required}"
: "${GITHUB_PATH:?GHA PATH file is required}"
: "${GITHUB_ENV:?GHA environment file is required}"
umask 077

root="$RUNNER_TEMP/ferrivex-toolchain"
[[ ! -e "$root" ]] || { echo "Toolchain directory already exists" >&2; exit 1; }
install -d "$root/apt-lists/partial" "$root/debs" "$root/root"
cat > "$root/apt.conf" <<'CONF'
#clear APT::Update::Post-Invoke;
#clear APT::Update::Post-Invoke-Success;
#clear DPkg::Post-Invoke;
APT::Update::Error-Mode "any";
Debug::NoLocking "true";
CONF
apt_opts=(-c "$root/apt.conf" -o "Dir::State::lists=$root/apt-lists" -o "APT::Sandbox::User=$(id -un)")
packages=(xorriso squashfs-tools ubuntu-keyring qemu-system-x86 qemu-system-gui qemu-system-data ovmf seabios gpgv grub-common grub-efi-amd64-bin mtools bubblewrap)
# Sources and trust data are those of the official GitHub-hosted runner.
# Writable lists live in RUNNER_TEMP; normal trust verification stays enabled.
apt-get "${apt_opts[@]}" update
LC_ALL=C apt-get "${apt_opts[@]}" -s --no-install-recommends install "${packages[@]}" > "$root/apt.plan"
# Avoid replacing a runner's C runtime or core loader through LD_LIBRARY_PATH.
if grep -Eq '^Inst (libc6|libc-bin|libgcc-s1|libstdc\+\+6)(:[^ ]+)? ' "$root/apt.plan"; then
  echo "Toolchain would need a core runtime upgrade; use a supported fresh runner." >&2
  exit 1
fi
mapfile -t deps < <(awk '/^Inst / {print $2}' "$root/apt.plan")
mapfile -t downloads < <(printf '%s\n' "${packages[@]}" "${deps[@]}" | sort -u)
(
  cd "$root/debs"
  apt-get "${apt_opts[@]}" download "${downloads[@]}"
  : > "$root/package-versions.txt"
  for package in ./*.deb; do
    # shellcheck disable=SC2016
    dpkg-deb --show --showformat='${Package}\t${Version}\n' "$package" >> "$root/package-versions.txt"
    dpkg-deb -x "$package" "$root/root"
  done
)
printf '%s\n' "$root/root/usr/bin" >> "$GITHUB_PATH"
{
  printf 'FERRIVEX_TOOL_ROOT=%s\n' "$root/root"
  printf 'LD_LIBRARY_PATH=%s\n' "$root/root/usr/lib/x86_64-linux-gnu:$root/root/lib/x86_64-linux-gnu"
  printf 'QEMU_MODULE_DIR=%s\n' "$root/root/usr/lib/x86_64-linux-gnu/qemu"
  printf 'UBUNTU_KEYRING=%s\n' "$root/root/usr/share/keyrings/ubuntu-archive-keyring.gpg"
} >> "$GITHUB_ENV"
