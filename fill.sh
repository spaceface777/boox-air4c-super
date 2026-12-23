#!/bin/bash
# Adds your tablet's own partitions to lun4.img. Run as root on Linux:
#   ./fill.sh lun4.img DISK NEW
# DISK: the tablet's LUN 4, or a full copy of it on a loop device (only read)
# NEW:  folder with boot_a.img and vbmeta_a.img made for this firmware
set -euo pipefail
image=$1 disk=$2 new=$3
[[ $disk = *[0-9] ]] && from=${disk}p || from=$disk

to=$(losetup -b 4096 -f --show "$image")
tmp=$(mktemp)
trap 'losetup -d "$to"; rm "$tmp"' EXIT

# This tablet's IDs and slot flags
sfdisk -q --no-reread --disk-id "$to" "$(sfdisk --disk-id "$disk")"
for n in {1..70}; do
	name=$(sfdisk --part-label "$disk" $n)
	[ "$name" = "$(sfdisk --part-label "$to" $n)" ] || { echo "$disk: partition $n is $name"; exit 1; }
	sfdisk -q --no-reread --no-tell-kernel --part-uuid "$to" $n "$(sfdisk --part-uuid "$disk" $n)"
	sfdisk -q --no-reread --no-tell-kernel --part-attrs "$to" $n "$(sfdisk --part-attrs "$disk" $n)"
done
partx -u "$to"

for n in {1..61} {63..69}; do # 62 is only a marker, 70 is super
	name=$(sfdisk --part-label "$to" $n)
	size=$(blockdev --getsize64 "${to}p$n")
	case $name in
	dtbo_a | vbmeta_system_a) continue ;; # already done
	boot_a | vbmeta_a) cp "$new/$name.img" "$tmp" ;;
	*) cat "$from$n" > "$tmp" ;;
	esac
	case $name in
	dsp_?)
		e2fsck -fy "$tmp" > /dev/null || [ $? = 1 ]
		resize2fs "$tmp" $((size / 1024))K 2> /dev/null
		truncate -s "$size" "$tmp"
		;;
	boot_b | recovery_b) # Older, larger images can have left data behind this one
		end=4096
		for field in 8 16 24 1632 1648; do # the sizes in its header
			end=$((end + ($(od -An -tu4 -j$field -N4 "$tmp") + 4095) / 4096 * 4096))
		done
		truncate -s $end "$tmp"
		;;
	core_nhlos_?) # FAT: write the new number of 4 KiB sectors
		printf "$(printf '\\x%02x' $((size >> 12 & 255)) $((size >> 20 & 255)))" |
			dd of="$tmp" bs=1 seek=32 conv=notrunc status=none
		;;
	esac
	# What does not fit must be empty
	if [ "$(stat -c %s "$tmp")" -gt "$size" ]; then
		[ -z "$(tail -c +$((size + 1)) "$tmp" | tr -d '\0' | head -c 1)" ] || { echo "$name does not fit"; exit 1; }
		truncate -s "$size" "$tmp"
	fi
	cat "$tmp" > "${to}p$n"
	cmp -n "$(stat -c %s "$tmp")" "$tmp" "${to}p$n"
	echo "$name"
done
sync "$to"
