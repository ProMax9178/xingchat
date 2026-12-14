#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""生成 Xing AI 图标：深蓝渐变底 + 白色对话气泡 + 三个点。
纯标准库实现，不依赖 node，兼容 python2/3。
用法: python3 tools/mkicons.py 1024 build/icons/AppIcon1024.png
"""
import sys
import os
import math
import struct
import zlib


def make_icon(S):
    px = bytearray(S * S * 4)

    def blend(x, y, r, g, b, a):
        if x < 0 or y < 0 or x >= S or y >= S:
            return
        i = (y * S + x) * 4
        sa = a / 255.0
        da = px[i + 3] / 255.0
        oa = sa + da * (1 - sa)
        if oa <= 0:
            return
        px[i] = int(round((r * sa + px[i] * da * (1 - sa)) / oa))
        px[i + 1] = int(round((g * sa + px[i + 1] * da * (1 - sa)) / oa))
        px[i + 2] = int(round((b * sa + px[i + 2] * da * (1 - sa)) / oa))
        px[i + 3] = int(round(oa * 255))

    def lerp(a, b, t):
        return a + (b - a) * t

    def sd_round_rect(x, y, cx, cy, hw, hh, r):
        qx = abs(x - cx) - hw + r
        qy = abs(y - cy) - hh + r
        return math.hypot(max(qx, 0), max(qy, 0)) + min(max(qx, qy), 0) - r

    for y in range(S):
        for x in range(S):
            t = min(1.0, (float(x) / S) * 0.45 + (float(y) / S) * 0.75)
            e = t * t * (3 - 2 * t)
            blend(x, y,
                  int(round(lerp(9, 29, e))),
                  int(round(lerp(15, 64, e))),
                  int(round(lerp(30, 150, e))),
                  255)

    for y in range(S):
        for x in range(S):
            dx = (x - S * 0.5) / (S * 0.62)
            dy = (y - S * 0.44) / (S * 0.62)
            d = math.sqrt(dx * dx + dy * dy)
            if d < 1:
                blend(x, y, 90, 150, 255, int(round(46 * (1 - d) * (1 - d))))

    cx, cy, hw, hh, rr = S * 0.5, S * 0.475, S * 0.315, S * 0.215, S * 0.095

    for y in range(S):
        for x in range(S):
            d = sd_round_rect(x + 0.5, y + 0.5, cx, cy, hw, hh, rr)
            if d < 0.75:
                a = 255 if d <= -0.5 else int(round(255 * (0.75 - d) / 1.25))
                blend(x, y, 255, 255, 255, a)

    tx1, ty1 = cx - hw * 0.72, cy + hh - 2
    tx2, ty2 = cx - hw * 0.30, cy + hh - 2
    tx3, ty3 = cx - hw * 0.74, cy + hh + S * 0.115

    def sign(px1, py1, px2, py2, qx, qy):
        return (px2 - px1) * (qy - py1) - (py2 - py1) * (qx - px1)

    for y in range(int(math.floor(ty1 - 4)), int(math.ceil(ty3 + 4))):
        for x in range(int(math.floor(tx3 - 4)), int(math.ceil(tx2 + 4))):
            pxs, pys = x + 0.5, y + 0.5
            d1 = sign(tx1, ty1, tx2, ty2, pxs, pys)
            d2 = sign(tx2, ty2, tx3, ty3, pxs, pys)
            d3 = sign(tx3, ty3, tx1, ty1, pxs, pys)
            if (d1 >= 0 and d2 >= 0 and d3 >= 0) or (d1 <= 0 and d2 <= 0 and d3 <= 0):
                blend(x, y, 255, 255, 255, 255)

    dot_r = S * 0.036
    dot_y = cy
    for k in (-1, 0, 1):
        dx0 = cx + k * S * 0.115
        for y in range(int(math.floor(dot_y - dot_r - 2)), int(math.ceil(dot_y + dot_r + 2))):
            for x in range(int(math.floor(dx0 - dot_r - 2)), int(math.ceil(dx0 + dot_r + 2))):
                d = math.hypot(x + 0.5 - dx0, y + 0.5 - dot_y) - dot_r
                if d < 0.75:
                    a = 255 if d <= -0.5 else int(round(255 * (0.75 - d) / 1.25))
                    blend(x, y, 17, 44, 110, a)

    return px


def png_bytes(S, px):
    raw = bytearray()
    stride = S * 4
    for y in range(S):
        raw.append(0)
        raw.extend(px[y * stride:(y + 1) * stride])

    def chunk(tag, data):
        return (struct.pack('>I', len(data)) + tag + data +
                struct.pack('>I', zlib.crc32(tag + data) & 0xffffffff))

    ihdr = struct.pack('>IIBBBBB', S, S, 8, 6, 0, 0, 0)
    return (b'\x89PNG\r\n\x1a\n' +
            chunk(b'IHDR', ihdr) +
            chunk(b'IDAT', zlib.compress(bytes(raw), 9)) +
            chunk(b'IEND', b''))


def main():
    if len(sys.argv) < 3:
        print("usage: mkicons.py SIZE OUT.png")
        return 1
    S = int(sys.argv[1])
    out = sys.argv[2]
    px = make_icon(S)
    data = png_bytes(S, px)
    d = os.path.dirname(out)
    if d and not os.path.isdir(d):
        os.makedirs(d)
    with open(out, 'wb') as f:
        f.write(data)
    print("icon: %s (%d bytes)" % (out, len(data)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
