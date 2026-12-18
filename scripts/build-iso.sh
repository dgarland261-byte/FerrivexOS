#!/usr/bin/env bash
# Rootless, surgical Kubuntu live media remaster. Never mounts a host disk.
set -euo pipefail
if [[ ${FERRIVEX_LEGACY_KUBUNTU:-0} != 1 ]]; then
  echo 'The Kubuntu remaster is archived. See docs/ubuntu-base-migration.md for the Ubuntu 26.10 build migration.' >&2
  exit 2
fi
export LC_ALL=C
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$repo"
# shellcheck source=config/upstream.env
source config/upstream.env
version=0.1.0-alpha
image=FerrivexOS-$version-amd64.iso
build=${FERRIVEX_BUILD_DIR:-"$repo/.build"}
dist=${FERRIVEX_DIST_DIR:-"$repo/dist"}
identity=${FERRIVEX_IDENTITY_PROFILE:-}
if [[ -n "$identity" ]]; then
  identity=$(cd -- "$identity" && pwd)
  # Require a caller-staged, finite profile. Revalidate its hashes before remastering.
  [[ -f "$identity/install.sh" && -f "$identity/SHA256SUMS" ]]
  shopt -s nullglob dotglob
  entries=("$identity"/*)
  shopt -u dotglob
  [[ ${#entries[@]} == 10 ]] || { echo 'Unexpected profile contents.' >&2; exit 1; }
  for file in "${entries[@]}"; do
    [[ -f "$file" && ! -L "$file" ]] || exit 1
    case "${file##*/}" in install.sh|SHA256SUMS|*.deb) ;; *) exit 1 ;; esac
  done
  (cd "$identity" && sha256sum --strict -c SHA256SUMS)
  cmp "$repo/scripts/install-identity-profile.sh" "$identity/install.sh"
fi
mkdir -p -- "$build" "$dist"
build=$(cd -- "$build" && pwd)
dist=$(cd -- "$dist" && pwd)
input="$build/$UPSTREAM_IMAGE"
[[ $(uname -m) == x86_64 ]] || { echo 'This build targets an x86-64 runner.' >&2; exit 1; }
(( EUID != 0 )) || { echo 'Do not run the build as root.' >&2; exit 1; }
for bin in curl gpgv sha256sum python3 xorriso mksquashfs install df; do
  command -v "$bin" >/dev/null || { printf 'Missing build tool: %s\n' "$bin" >&2; exit 1; }
done
keyring=${UBUNTU_KEYRING:-/usr/share/keyrings/ubuntu-archive-keyring.gpg}
[[ "$keyring" == /* && -r "$keyring" ]] || { echo 'Set UBUNTU_KEYRING to an absolute path to the Ubuntu CD-image keyring.' >&2; exit 1; }
[[ ! -e "$dist/$image" && ! -e "$dist/$image.sha256" ]] || { echo 'Output exists. Choose a fresh output directory.' >&2; exit 1; }
free_bytes() { df -PB1 -- "$1" | awk 'NR==2 {print $4}'; }
require_space() {
  if (( $(free_bytes "$1") < $2 )); then
     printf 'Need at least %s bytes free in %s. Use a larger approved runner.\n' "$2" "$1" >&2
     exit 1
  fi
}
work=$(mktemp -d "$build/work.XXXXXXXX")
partial=$(mktemp -d "$dist/.partial.XXXXXXXX")
echo "Build evidence: $work"
download() {
  curl --fail --show-error --silent --location --proto '=https' --proto-redir '=https' --retry 2 --connect-timeout 20 --max-time 1800 --output "$2" "$1"
}
download "$UPSTREAM_BASE/SHA256SUMS" "$work/SHA256SUMS"
download "$UPSTREAM_BASE/SHA256SUMS.gpg" "$work/SHA256SUMS.gpg"
gpgv --keyring "$keyring" --status-fd 1 "$work/SHA256SUMS.gpg" "$work/SHA256SUMS" > "$work/signature.status"
awk -v f="$UBUNTU_IMAGE_FINGERPRINT" '$2 == "VALIDSIG" && ($3 == f || $NF == f) { ok=1 } END { exit !ok }' "$work/signature.status"
awk -v hash="$UPSTREAM_SHA256" -v file="$UPSTREAM_IMAGE" '
  $2 == file || $2 == "*" file { count++; if ($1 != hash) mismatch=1 }
  END { exit (count != 1 || mismatch) }
' "$work/SHA256SUMS"
if [[ ! -f "$input" ]]; then
  require_space "$build" 5600000000
  tmp=$(mktemp "$build/.upstream.XXXXXXXX")
  download "$UPSTREAM_BASE/$UPSTREAM_IMAGE" "$tmp"
  printf '%s  %s\n' "$UPSTREAM_SHA256" "$tmp" | sha256sum --check
  mv -n -- "$tmp" "$input"
fi
printf '%s  %s\n' "$UPSTREAM_SHA256" "$input" | sha256sum --check
require_space "$dist" 5600000000

# Keep EFI, GRUB binaries, kernel, initrd, Calamares and its install source untouched.
xorriso -indev "$input" -pvd_info -report_el_torito plain -report_system_area plain > "$work/upstream-layout.txt"
xorriso -osirrox on -indev "$input" \
  -extract /boot/grub/grub.cfg "$work/grub.cfg" \
  -extract /md5sum.txt "$work/md5sum.txt" > "$work/extract.log" 2>&1
chmod u+w "$work/grub.cfg" "$work/md5sum.txt"
overlay="$work/overlay"
install -D -m 0644 branding/ferrivex.svg "$overlay/usr/share/icons/hicolor/scalable/apps/ferrivex.svg"
install -D -m 0644 config/base-packages.txt "$overlay/usr/share/ferrivex/base-packages.txt"
install -D -m 0755 scripts/live-smoke.sh "$overlay/usr/lib/ferrivex/live-smoke.sh"
install -D -m 0644 scripts/ferrivex-smoke.service "$overlay/usr/lib/systemd/system/ferrivex-smoke.service"
install -d "$overlay/usr/lib/systemd/system/multi-user.target.wants" "$overlay/usr/share/applications"
ln -s ../ferrivex-smoke.service "$overlay/usr/lib/systemd/system/multi-user.target.wants/ferrivex-smoke.service"
printf '%s\n' "$version" > "$overlay/usr/share/ferrivex/version"
cat > "$overlay/usr/share/applications/org.ferrivex.About.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=About Ferrivex OS
Comment=Built for performance. Designed for the future.
Exec=xdg-open /usr/share/ferrivex/about.html
Icon=ferrivex
Categories=System;
Terminal=false
DESKTOP
printf '%s\n' '<!doctype html><meta charset="utf-8"><title>Ferrivex OS</title><h1>Ferrivex OS 0.1.0-alpha</h1><p>Built for performance. Designed for the future.</p><p>Independent Kubuntu 26.10-based live preview.</p>' > "$overlay/usr/share/ferrivex/about.html"
printf '%s\n' 'Ferrivex OS 0.1.0-alpha' 'Built for performance. Designed for the future.' 'Independent Kubuntu 26.10-based live preview.' > "$work/FERRIVEX.txt"
if [[ -n "$identity" ]]; then
  scripts/stage-live-identity.sh "$input" "$overlay" "$work"
fi
# Gzip is supported by the upstream kernel. Keep overlay timestamps stable.
mksquashfs "$overlay" "$work/filesystem.ferrivex.squashfs" -noappend -all-root -no-xattrs -comp gzip -processors 2 -mkfs-time 1792022400 -all-time 1792022400
profile_map=()
if [[ -n "$identity" ]]; then
  profile_map=(-map "$identity" /FERRIVEX/profile)
  python3 scripts/prepare-overlay.py "$work" "$identity"
else
  python3 scripts/prepare-overlay.py "$work"
fi

# Preserve the upstream volume ID and creation date used by some GRUB images.
uuid=$(awk -F ': *' '/Creation Time/ {print $2; exit}' "$work/upstream-layout.txt")
if [[ ! "$uuid" =~ ^[0-9]{16}$ ]]; then
  echo 'Could not identify the upstream ISO volume timestamp; boot compatibility unverified.' >&2
  exit 1
fi
xorriso -abort_on FAILURE -indev "$input" -outdev "$partial/$image" \
  -volume_date uuid "$uuid" \
  -map "$work/grub.cfg" /boot/grub/grub.cfg \
  -map "$work/filesystem.ferrivex.squashfs" /casper/filesystem.ferrivex.squashfs \
  -map "$work/FERRIVEX.txt" /FERRIVEX.txt \
  -map "$work/md5sum.txt" /md5sum.txt \
  "${profile_map[@]}" \
  -boot_image any replay -commit -end 2>&1 | tee "$work/xorriso.log"
xorriso -indev "$partial/$image" -report_el_torito plain -report_system_area plain > "$work/output-layout.txt"
for platform in BIOS UEFI; do
  grep -Eq "El Torito boot img.*[[:space:]]${platform}[[:space:]]+y" "$work/output-layout.txt" || {
    echo "Missing boot catalog entry for $platform." >&2; exit 1;
  }
done
(
  cd "$partial"
  sha256sum -- "$image" > "$image.sha256"
  sha256sum --check "$image.sha256"
)
ln -- "$partial/$image" "$dist/$image"
ln -- "$partial/$image.sha256" "$dist/$image.sha256"
echo "Built $dist/$image"
echo 'Boot catalog verified; operating system boot still requires VM tests.'
