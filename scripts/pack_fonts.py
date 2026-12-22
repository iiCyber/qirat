#!/usr/bin/env python3
"""يجمع ملفات الخط في حزمة معمّاة واحدة يفكها FontLoader.swift داخل التطبيق.

الاستخدام: pack_fonts.py OUTPUT.qfont FONT.otf [FONT.otf ...]
"""
import struct
import sys
import zlib
from pathlib import Path

KEY = b"qirat.24.karat.gold.and.emerald!"


def pack(fonts):
    output = bytearray(b"QFN1")
    for data in fonts:
        # iOS يقرأ DEFLATE الخام بلا ترويسة zlib.
        compressor = zlib.compressobj(9, zlib.DEFLATED, -15)
        packed = compressor.compress(data) + compressor.flush()
        masked = bytes(byte ^ KEY[i % len(KEY)] for i, byte in enumerate(packed))
        output += struct.pack(">I", len(masked)) + masked
    return bytes(output)


if __name__ == "__main__":
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    Path(sys.argv[1]).write_bytes(pack([Path(p).read_bytes() for p in sys.argv[2:]]))
