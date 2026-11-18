"""
Reading a side-on reference photo (the gun on a plain light background) for
modelling: the silhouette mask, part outlines traced off it, and the radius
profile of round parts, all in photo pixels. Model space: photo pixel (px, py)
-> Blender (Y, Z) = ((X0 - px) * K, (Y0 - py) * K), so the muzzle (photo left)
is +Y (Godot -Z after the glTF export) and X is across the gun (Blender -X is
the side the photo shows when the muzzle points left: the gun's left side).
"""
import numpy as np
from PIL import Image
from scipy import ndimage
from skimage import draw, measure, morphology


class Photo:
    def __init__(self, path, k, x0, y0, bg_thresh=0.9, hole_min=60, mirror=False, rotate=0.0):
        """mirror: the photo's muzzle points right (flip it so it points left; the
        side it shows is then the gun's right, +X). rotate: degrees to level it
        (counter-clockwise), before anything is measured."""
        im = Image.open(path)
        a = np.asarray(im.convert("RGBA")).astype(np.float64) / 255.0
        img = a[..., :3] * a[..., 3:] + (1.0 - a[..., 3:])        # transparent backgrounds -> white
        if mirror:
            img = img[:, ::-1].copy()
        if rotate:
            img = ndimage.rotate(img, rotate, reshape=False, order=1, cval=1.0, mode="constant")
        self.img = np.clip(img, 0.0, 1.0)
        self.mirrored = mirror
        self.H, self.W = self.img.shape[:2]
        alpha = a[..., 3]
        if mirror:
            alpha = alpha[:, ::-1]
        if rotate:
            alpha = ndimage.rotate(alpha, rotate, reshape=False, order=1, cval=0.0, mode="constant")
        if (alpha < 0.5).mean() > 0.05:
            m = alpha > 0.5                          # a cut-out photo: its alpha is the silhouette
        else:
            # background: near-white reaching the border, plus big enclosed openings
            # (a trigger guard, a stock's cut-outs). Light-grey faces on the gun stay solid.
            bg = self.img.min(axis=2) > bg_thresh
            lab, n = ndimage.label(bg)
            edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
            out = np.isin(lab, list(edge))
            sizes = ndimage.sum(bg, lab, range(1, n + 1))
            big = [i + 1 for i, sz in enumerate(sizes) if sz >= hole_min and (i + 1) not in edge]
            m = ~(out | np.isin(lab, big))
        m = morphology.remove_small_objects(m, max_size=20)
        self.mask = m
        self.K, self.X0, self.Y0 = k, x0, y0

    def P(self, px, py):
        """photo pixel -> (Y, Z) metres"""
        return ((self.X0 - px) * self.K, (self.Y0 - py) * self.K)

    def region(self, poly=None, box=None):
        r = np.zeros_like(self.mask)
        if box:
            x0, y0, x1, y1 = box
            r[int(y0):int(y1), int(x0):int(x1)] = True
        if poly:
            rr, cc = draw.polygon([p[1] for p in poly], [p[0] for p in poly], r.shape)
            r[rr, cc] = True
        return r

    def outline(self, poly=None, box=None, opening=0, closing=0, tol=0.7, extra=None, minus=None, use_mask=True):
        """The part's outline in photo px: (outer, [holes]) as lists of (px, py).
        The part is the photo's silhouette inside the region (a box and/or polygon),
        optionally cleaned (opening drops thin attachments, closing fills nicks),
        plus/minus extra masks."""
        m = self.region(poly, box)
        if use_mask:
            m &= self.mask
        if extra is not None:
            m |= extra
        if minus is not None:
            m &= ~minus
        if opening:
            m = morphology.binary_opening(m, morphology.disk(opening))
        if closing:
            m = morphology.binary_closing(m, morphology.disk(closing))
        lab, n = ndimage.label(m)
        if n > 1:                                   # keep the biggest piece
            sizes = ndimage.sum(m, lab, range(1, n + 1))
            m = lab == (1 + int(np.argmax(sizes)))
        pad = np.pad(m, 1).astype(float)
        cs = measure.find_contours(pad, 0.5)
        polys = []
        for c in cs:
            c = measure.approximate_polygon(c, tolerance=tol)
            if len(c) < 4:
                continue
            pts = [(float(p[1]) - 1.0, float(p[0]) - 1.0) for p in c[:-1]]
            polys.append(pts)
        polys.sort(key=lambda p: -abs(area(p)))
        return polys[0], polys[1:]

    def profile(self, x0, x1, ylo, yhi, through, step=1.0, pad=0.5, smooth=1, fill=False):
        """For a round part along the bore between photo x0..x1: per column, the
        run of silhouette (in rows ylo..yhi) that contains row `through`:
        returns [(px, centre_py, radius_px)]."""
        out = []
        x = x0
        mk = ndimage.binary_fill_holes(self.mask) if fill else self.mask
        while x <= x1 + 1e-6:
            col = mk[int(ylo):int(yhi), int(round(min(x, self.W - 1)))]
            t = int(through - ylo)
            if 0 <= t < len(col) and col[t]:
                a = t
                while a > 0 and col[a - 1]:
                    a -= 1
                b = t
                while b < len(col) - 1 and col[b + 1]:
                    b += 1
                top, bot = ylo + a, ylo + b + 1
                out.append([x, (top + bot) / 2.0, (bot - top) / 2.0 + pad])
            x += step
        if smooth and len(out) > 2:
            r = np.array([o[2] for o in out])
            c = np.array([o[1] for o in out])
            r = ndimage.median_filter(r, size=2 * smooth + 1, mode="nearest")
            c = ndimage.uniform_filter1d(c, size=2 * smooth + 1, mode="nearest")
            for i, o in enumerate(out):
                o[1], o[2] = float(c[i]), float(r[i])
        return out

    def filled(self, blur=0.0):
        """The photo with the background replaced by the nearest gun pixel's colour
        (so a texture projected from it has no white fringe at the silhouette)."""
        core = ndimage.binary_erosion(self.mask, iterations=2)     # (the edge pixels are half background)
        _, idx = ndimage.distance_transform_edt(~core, return_indices=True)
        f = self.img[idx[0], idx[1]]
        if blur:
            f = np.stack([ndimage.gaussian_filter(f[..., i], blur) for i in range(3)], axis=2)
        return f


def area(p):
    a = 0.0
    for i in range(len(p)):
        x0, y0 = p[i]
        x1, y1 = p[(i + 1) % len(p)]
        a += x0 * y1 - x1 * y0
    return a * 0.5


def hull(pts):
    """Convex hull (monotone chain) of [(x, y)]."""
    pts = sorted(set(pts))
    if len(pts) < 3:
        return pts

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, up = [], []
    for p in pts:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(up) >= 2 and cross(up[-2], up[-1], p) <= 0:
            up.pop()
        up.append(p)
    return lo[:-1] + up[:-1]


def save(arr, path):
    Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8)).save(path)
