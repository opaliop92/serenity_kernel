#!/usr/bin/env python3
"""Repack Android Boot Image Header v4 (POCO C71 / serenity) with a new ARM64 Image."""

import argparse
import hashlib
import struct
from pathlib import Path

PAGE_SIZE = 4096


def pad_page(buf: bytes) -> bytes:
    rem = len(buf) % PAGE_SIZE
    return buf + (b"\x00" * (PAGE_SIZE - rem) if rem else b"")


def main() -> None:
    parser = argparse.ArgumentParser(description="Repack Android Boot Image v4 with a custom kernel Image")
    parser.add_argument("--stock-boot", required=True, help="Path to stock boot_a.img dump")
    parser.add_argument("--image", required=True, help="Path to compiled ARM64 Image")
    parser.add_argument("--output", default="dist/boot_new.img", help="Output boot image path")
    args = parser.parse_args()

    stock = Path(args.stock_boot).read_bytes()
    new_img = Path(args.image).read_bytes()

    if new_img[:2] != b"MZ" or new_img[0x38:0x3C] != b"ARMd":
        raise SystemExit("ERROR: --image is not a valid uncompressed ARM64 Linux kernel Image")

    magic, old_ksize, rsize, os_ver, hdr_size, r0, r1, r2, r3, hdr_ver = struct.unpack_from("<8s9I", stock, 0)
    if magic != b"ANDROID!" or hdr_ver != 4 or hdr_size != 1584:
        raise SystemExit(f"ERROR: Unexpected boot header (magic={magic!r}, version={hdr_ver}, size={hdr_size})")

    old_r_off = PAGE_SIZE + ((old_ksize + PAGE_SIZE - 1) // PAGE_SIZE) * PAGE_SIZE
    ramdisk = stock[old_r_off : old_r_off + rsize]

    hdr = bytearray(stock[:PAGE_SIZE])
    struct.pack_into("<I", hdr, 8, len(new_img))   # kernel_size
    struct.pack_into("<I", hdr, 12, len(ramdisk))  # ramdisk_size
    struct.pack_into("<I", hdr, 1580, 0)           # signature_size = 0 (unsigned custom boot)

    out = bytes(hdr) + pad_page(new_img) + pad_page(ramdisk)
    if len(out) > len(stock):
        raise SystemExit(f"ERROR: Repacked image ({len(out)} bytes) exceeds stock partition ({len(stock)} bytes)")

    out_path = Path(args.output)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_bytes(out)

    print(f"Created {out_path} ({len(out)} bytes / {len(out)/1024/1024:.2f} MB)")
    print(f"  Header: v{hdr_ver}, kernel={len(new_img)}, ramdisk={len(ramdisk)}, signature_size=0")
    print(f"  SHA256: {hashlib.sha256(out).hexdigest()}")


if __name__ == "__main__":
    main()
