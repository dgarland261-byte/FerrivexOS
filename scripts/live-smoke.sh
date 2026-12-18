#!/bin/sh
# Runs only from the explicitly selected VM smoke test menu.
set -eu
test -r /usr/share/ferrivex/version
test "$(cat /usr/share/ferrivex/version)" = 0.1.0-alpha
test "$(dpkg --print-architecture)" = amd64
while IFS= read -r package; do
    test "$(dpkg-query -W -f='${db:Status-Status}' "$package")" = installed
done < /usr/share/ferrivex/base-packages.txt
apt-get --simulate check
for variable in /sys/firmware/efi/efivars/SecureBoot-*; do
    if [ -r "$variable" ]; then
        # EFI variables have four attribute bytes and then the value. Read
        # sequentially: efivarfs files need not support seeking.
        state=$(od -An -N 5 -tu1 < "$variable" | awk 'NF >= 5 { print $5; exit }')
        case "$state" in
            0|1) printf 'FERRIVEX_SECURE_BOOT=%s\n' "$state" ;;
        esac
    fi
done
printf 'FERRIVEX_SMOKE_OK\n'
