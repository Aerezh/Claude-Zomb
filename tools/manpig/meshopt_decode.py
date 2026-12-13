#!/usr/bin/env python3
"""Decode a gltfpack GLB (EXT_meshopt_compression + KHR_mesh_quantization)
into a plain glTF 2.0 GLB that Godot and Blender can import.

Pure numpy. Handles exactly what the Man Pig source rig uses:
  * EXT_meshopt_compression vertex codec v0 (mode ATTRIBUTES),
    index codec v1 (mode TRIANGLES), filters NONE and EXPONENTIAL
    (OCTAHEDRAL / QUATERNION filters and the INDICES mode are rejected).
  * KHR_mesh_quantization attributes: normalised/unnormalised int8/uint8/
    int16/uint16 attributes are expanded to float32, except JOINTS_n
    (kept as uint8/uint16, which plain glTF allows) and indices.
Output: one buffer, tightly packed float bufferViews, extensions dropped.

Usage:  python3 -I -B meshopt_decode.py in.glb out.glb
"""
import json
import struct
import sys

import numpy as np

COMP = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16,
        5125: np.uint32, 5126: np.float32}
NCOMP = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


# ---------------------------------------------------------------- vertex codec
def _decode_bytes(data, pos, size):
    """One byte-plane of a vertex block: size is a multiple of 16."""
    groups = size // 16
    hdr_size = (groups + 3) // 4
    header = data[pos:pos + hdr_size]
    pos += hdr_size
    out = np.zeros(size, np.uint8)
    for g in range(groups):
        bits = (header[g // 4] >> ((g % 4) * 2)) & 3
        dst = g * 16
        if bits == 0:
            continue
        if bits == 3:
            out[dst:dst + 16] = np.frombuffer(data, np.uint8, 16, pos)
            pos += 16
            continue
        width = 2 if bits == 1 else 4
        nbytes = 16 * width // 8
        packed = np.frombuffer(data, np.uint8, nbytes, pos)
        per = 8 // width
        shifts = np.arange(per - 1, -1, -1) * width  # first value in the high bits
        vals = ((packed[:, None] >> shifts[None, :]) & ((1 << width) - 1)).reshape(-1)
        ex = pos + nbytes
        sentinel = (1 << width) - 1
        for i in range(16):
            v = vals[i]
            if v == sentinel:
                v = data[ex]
                ex += 1
            out[dst + i] = v
        pos = ex
    return out, pos


def decode_vertex_buffer(data, count, stride):
    data = bytes(data)
    if data[0] & 0xF0 != 0xA0:
        raise ValueError("not a meshopt vertex buffer")
    if data[0] & 0x0F != 0:
        raise ValueError("vertex codec version %d unsupported (v0 only)" % (data[0] & 0x0F))
    tail = max(32, stride)
    last = np.frombuffer(data, np.uint8, stride, len(data) - stride).copy()
    block = min((8192 // stride) & ~15, 256)
    out = np.zeros((count, stride), np.uint8)
    pos = 1
    off = 0
    while off < count:
        n = min(block, count - off)
        aligned = (n + 15) & ~15
        for k in range(stride):
            buf, pos = _decode_bytes(data, pos, aligned)
            z = buf[:n].astype(np.int32)
            delta = ((-(z & 1)) ^ (z >> 1)) & 0xFF  # unzigzag8
            col = (np.cumsum(delta) + int(last[k])) & 0xFF
            out[off:off + n, k] = col.astype(np.uint8)
        last = out[off + n - 1].copy()
        off += n
    if len(data) - pos != tail:
        raise ValueError("vertex buffer size mismatch (%d left, %d expected)" % (len(data) - pos, tail))
    return out.reshape(-1)


# ----------------------------------------------------------------- index codec
def _vbyte(data, pos):
    r = 0
    shift = 0
    while True:
        b = data[pos]
        pos += 1
        r |= (b & 0x7F) << shift
        shift += 7
        if b < 0x80 or shift >= 35:
            return r, pos


def decode_index_buffer(data, count):
    data = bytes(data)
    if data[0] & 0xF0 != 0xE0:
        raise ValueError("not a meshopt index buffer")
    version = data[0] & 0x0F
    if version > 1:
        raise ValueError("index codec version %d unsupported" % version)
    M = 0xFFFFFFFF
    efifo = [[M, M] for _ in range(16)]
    vfifo = [M] * 16
    eo = 0
    vo = 0
    nxt = 0
    last = 0
    fecmax = 13 if version >= 1 else 15
    code = 1
    dp = 1 + count // 3
    aux = len(data) - 16
    out = np.zeros(count, np.uint32)

    def dec_index(dp, last):
        v, dp = _vbyte(data, dp)
        d = (v >> 1) ^ (-(v & 1))
        return (last + d) & M, dp

    for i in range(0, count, 3):
        ct = data[code]
        code += 1
        if ct < 0xF0:
            fe = ct >> 4
            a, b = efifo[(eo - 1 - fe) & 15]
            fec = ct & 15
            if fec < fecmax:
                if fec == 0:
                    c = nxt
                    nxt += 1
                    vfifo[vo] = c
                    vo = (vo + 1) & 15
                else:
                    c = vfifo[(vo - 1 - fec) & 15]
            else:
                if fec != 15:
                    c = (last + (fec - (fec ^ 3))) & M
                else:
                    c, dp = dec_index(dp, last)
                last = c
                vfifo[vo] = c
                vo = (vo + 1) & 15
            efifo[eo] = [c, b]
            eo = (eo + 1) & 15
            efifo[eo] = [a, c]
            eo = (eo + 1) & 15
        elif ct < 0xFE:
            ca = data[aux + (ct & 15)]
            feb = ca >> 4
            fec = ca & 15
            a = nxt
            nxt += 1
            if feb == 0:
                b = nxt
                nxt += 1
            else:
                b = vfifo[(vo - feb) & 15]
            if fec == 0:
                c = nxt
                nxt += 1
            else:
                c = vfifo[(vo - fec) & 15]
            vfifo[vo] = a
            vo = (vo + 1) & 15
            vfifo[vo] = b
            vo = (vo + (feb == 0)) & 15
            vfifo[vo] = c
            vo = (vo + (fec == 0)) & 15
            for e in ((b, a), (c, b), (a, c)):
                efifo[eo] = list(e)
                eo = (eo + 1) & 15
        else:
            ca = data[dp]
            dp += 1
            fea = 0 if ct == 0xFE else 15
            feb = ca >> 4
            fec = ca & 15
            if ca == 0:
                nxt = 0
            if fea == 0:
                a = nxt
                nxt += 1
            else:
                a = 0
            if feb == 0:
                b = nxt
                nxt += 1
            else:
                b = vfifo[(vo - feb) & 15]
            if fec == 0:
                c = nxt
                nxt += 1
            else:
                c = vfifo[(vo - fec) & 15]
            if fea == 15:
                a, dp = dec_index(dp, last)
                last = a
            if feb == 15:
                b, dp = dec_index(dp, last)
                last = b
            if fec == 15:
                c, dp = dec_index(dp, last)
                last = c
            vfifo[vo] = a
            vo = (vo + 1) & 15
            vfifo[vo] = b
            vo = (vo + ((feb == 0) or (feb == 15))) & 15
            vfifo[vo] = c
            vo = (vo + ((fec == 0) or (fec == 15))) & 15
            for e in ((b, a), (c, b), (a, c)):
                efifo[eo] = list(e)
                eo = (eo + 1) & 15
        out[i] = a
        out[i + 1] = b
        out[i + 2] = c
    if dp > aux:
        raise ValueError("index buffer overrun")
    return out


def filter_exponential(raw, stride):
    v = np.frombuffer(raw.tobytes(), "<i4")
    e = v >> 24
    m = (v << 8) >> 8
    return np.ldexp(m.astype(np.float64), e).astype(np.float32)


# --------------------------------------------------------------------- GLB I/O
def read_glb(path):
    d = open(path, "rb").read()
    magic, ver, _ = struct.unpack_from("<III", d, 0)
    if magic != 0x46546C67 or ver != 2:
        raise ValueError("not a glTF 2 binary")
    pos = 12
    js = None
    bins = []
    while pos < len(d):
        ln, typ = struct.unpack_from("<II", d, pos)
        chunk = d[pos + 8:pos + 8 + ln]
        if typ == 0x4E4F534A:
            js = json.loads(chunk)
        elif typ == 0x004E4942:
            bins.append(chunk)
        pos += 8 + ln
    return js, (bins[0] if bins else b"")


def write_glb(path, js, binary):
    jb = json.dumps(js, separators=(",", ":")).encode()
    jb += b" " * (-len(jb) % 4)
    binary += b"\0" * (-len(binary) % 4)
    total = 12 + 8 + len(jb) + 8 + len(binary)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(jb), 0x4E4F534A) + jb)
        f.write(struct.pack("<II", len(binary), 0x004E4942) + binary)


def decode(src, dst):
    js, binary = read_glb(src)
    if js.get("buffers") and len(js["buffers"]) and "uri" in js["buffers"][0]:
        raise ValueError("external buffers are not supported")
    # 1. decode every bufferView into raw bytes
    views = []
    for bv in js["bufferViews"]:
        ext = bv.get("extensions", {}).get("EXT_meshopt_compression")
        if ext is None:
            if bv["buffer"] != 0:
                raise ValueError("uncompressed view in a non-BIN buffer")
            o = bv.get("byteOffset", 0)
            views.append(np.frombuffer(binary, np.uint8, bv["byteLength"], o).copy())
            continue
        if ext["buffer"] != 0:
            raise ValueError("compressed data must live in the BIN chunk")
        o = ext.get("byteOffset", 0)
        src_bytes = binary[o:o + ext["byteLength"]]
        mode = ext["mode"]
        cnt, stride = ext["count"], ext["byteStride"]
        flt = ext.get("filter", "NONE")
        if mode == "ATTRIBUTES":
            raw = decode_vertex_buffer(src_bytes, cnt, stride)
            if flt == "EXPONENTIAL":
                raw = np.frombuffer(filter_exponential(raw, stride).tobytes(), np.uint8).copy()
            elif flt != "NONE":
                raise ValueError("filter %s unsupported" % flt)
        elif mode == "TRIANGLES":
            idx = decode_index_buffer(src_bytes, cnt)
            raw = np.frombuffer(idx.astype({2: np.uint16, 4: np.uint32}[stride]).tobytes(), np.uint8).copy()
        else:
            raise ValueError("mode %s unsupported" % mode)
        views.append(raw)

    # 2. rebuild every accessor as a tightly packed array
    out = bytearray()
    new_views = []
    attr_role = {}
    for m in js.get("meshes", []):
        for p in m["primitives"]:
            for k, a in p["attributes"].items():
                attr_role[a] = k
            if "indices" in p:
                attr_role[p["indices"]] = "INDICES"
    img_views = {im["bufferView"] for im in js.get("images", []) if "bufferView" in im}

    def add_view(blob, target=None, stride=None):
        while len(out) % 4:
            out.append(0)
        v = {"buffer": 0, "byteOffset": len(out), "byteLength": len(blob)}
        if target:
            v["target"] = target
        if stride:
            v["byteStride"] = stride
        out.extend(blob)
        new_views.append(v)
        return len(new_views) - 1

    view_map = {}
    for vi in sorted(img_views):
        view_map[vi] = add_view(views[vi].tobytes())
    for ai, acc in enumerate(js["accessors"]):
        bv = js["bufferViews"][acc["bufferView"]]
        dt = np.dtype(COMP[acc["componentType"]]).newbyteorder("<")
        nc = NCOMP[acc["type"]]
        cnt = acc["count"]
        stride = bv.get("byteStride", dt.itemsize * nc)
        raw = views[acc["bufferView"]]
        base = acc.get("byteOffset", 0)
        arr = np.zeros((cnt, nc), dt)
        rowbytes = dt.itemsize * nc
        for r in range(cnt) if stride != rowbytes else []:
            arr[r] = np.frombuffer(raw.tobytes(), dt, nc, base + r * stride)
        if stride == rowbytes:
            arr = np.frombuffer(raw.tobytes(), dt, cnt * nc, base).reshape(cnt, nc).copy()
        role = attr_role.get(ai, "")
        keep_int = role.startswith("JOINTS") or role == "INDICES" or acc["componentType"] == 5126
        if not keep_int:
            f = arr.astype(np.float32)
            if acc.get("normalized"):
                f = f / float(np.iinfo(dt).max)
                if np.issubdtype(dt, np.signedinteger):
                    f = np.maximum(f, -1.0)
            if role == "NORMAL" or role.startswith("TANGENT"):
                n = np.linalg.norm(f[:, :3], axis=1, keepdims=True)
                f[:, :3] /= np.where(n > 0, n, 1)
            if role.startswith("WEIGHTS"):
                s = f.sum(axis=1, keepdims=True)
                f /= np.where(s > 0, s, 1)
            arr = f
            acc["componentType"] = 5126
            acc.pop("normalized", None)
        if role == "POSITION" or "min" in acc or "max" in acc:
            acc["min"] = arr.min(axis=0).tolist()
            acc["max"] = arr.max(axis=0).tolist()
        target = 34963 if role == "INDICES" else (34962 if role else None)
        acc["bufferView"] = add_view(arr.astype(arr.dtype.newbyteorder("<")).tobytes(), target)
        acc["byteOffset"] = 0
    for im in js.get("images", []):
        if "bufferView" in im:
            im["bufferView"] = view_map[im["bufferView"]]
    js["bufferViews"] = new_views
    js["buffers"] = [{"byteLength": len(out)}]
    for key in ("extensionsUsed", "extensionsRequired"):
        lst = [e for e in js.get(key, []) if e not in ("EXT_meshopt_compression", "KHR_mesh_quantization")]
        if lst:
            js[key] = lst
        else:
            js.pop(key, None)
    js["asset"]["generator"] = "meshopt_decode.py (from %s)" % js["asset"].get("generator", "?")
    write_glb(dst, js, bytes(out))
    return js, out


def main():
    if len(sys.argv) != 3:
        print(__doc__)
        sys.exit(2)
    js, out = decode(sys.argv[1], sys.argv[2])
    acc = js["accessors"]
    for m in js["meshes"]:
        for p in m["primitives"]:
            nv = acc[p["attributes"]["POSITION"]]["count"]
            ni = acc[p["indices"]]["count"]
            print("primitive: %d vertices, %d triangles" % (nv, ni // 3))
    print("wrote %s (%d bytes of buffer)" % (sys.argv[2], len(out)))


if __name__ == "__main__":
    main()
