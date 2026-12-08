"""Shared helpers for cutting hero sprite sheets: find the separate pictures ("parts") on a sheet
and cut them out with only their own pixels."""

from __future__ import annotations

from dataclasses import dataclass

import numpy as np
from PIL import Image


@dataclass
class Part:
    id: int
    x0: int
    y0: int
    x1: int  # exclusive
    y1: int  # exclusive
    pixels: int


def load_rgba(path: str) -> np.ndarray:
    return np.array(Image.open(path).convert("RGBA"))


def _dilate(mask: np.ndarray, radius: int) -> np.ndarray:
    """Grows the mask by radius pixels (square), so nearby specks join the picture they belong to."""
    out = mask.copy()
    for _ in range(radius):
        grown = out.copy()
        grown[1:, :] |= out[:-1, :]
        grown[:-1, :] |= out[1:, :]
        grown[:, 1:] |= out[:, :-1]
        grown[:, :-1] |= out[:, 1:]
        out = grown
    return out


def label_parts(rgba: np.ndarray, alpha_threshold: int, dilate: int) -> tuple[np.ndarray, list[Part]]:
    """Labels connected opaque areas. Returns a label map (0 = empty) and the parts, ordered top to
    bottom by row band, then left to right."""
    solid = rgba[:, :, 3] > alpha_threshold
    mask = _dilate(solid, dilate)
    height, width = mask.shape

    # Union-find over horizontal runs of the mask, one row at a time.
    parent: list[int] = []

    def find(i: int) -> int:
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    def union(a: int, b: int) -> None:
        ra, rb = find(a), find(b)
        if ra != rb:
            parent[max(ra, rb)] = min(ra, rb)

    runs: list[tuple[int, int, int]] = []  # (row, start, end exclusive)
    previous: list[int] = []
    for y in range(height):
        row = mask[y]
        padded = np.concatenate(([False], row, [False]))
        changes = np.flatnonzero(padded[1:] != padded[:-1])
        current: list[int] = []
        for start, end in zip(changes[0::2], changes[1::2]):
            index = len(runs)
            runs.append((y, int(start), int(end)))
            parent.append(index)
            current.append(index)
            for other in previous:
                _, other_start, other_end = runs[other]
                # 8-connected: runs touch if they overlap or meet diagonally.
                if other_start <= end and start <= other_end:
                    union(index, other)
        previous = current

    labels = np.zeros((height, width), dtype=np.int32)
    roots: dict[int, int] = {}
    for index, (y, start, end) in enumerate(runs):
        root = find(index)
        label = roots.setdefault(root, len(roots) + 1)
        labels[y, start:end] = label

    # Only count the real (undilated) pixels as belonging to a part.
    labels[~solid] = 0

    parts: list[Part] = []
    for label in range(1, len(roots) + 1):
        ys, xs = np.nonzero(labels == label)
        if len(xs) == 0:
            continue
        parts.append(Part(label, int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1, len(xs)))

    # Number parts in reading order: group into row bands by vertical center, then left to right.
    parts.sort(key=lambda p: (p.y0 + p.y1) / 2)
    ordered: list[Part] = []
    band: list[Part] = []
    band_bottom = -1
    for part in parts:
        if band and part.y0 > band_bottom:
            ordered.extend(sorted(band, key=lambda p: p.x0))
            band = []
        band.append(part)
        band_bottom = max(band_bottom, (part.y0 + part.y1) // 2) if len(band) > 1 else (part.y0 + part.y1) // 2
    ordered.extend(sorted(band, key=lambda p: p.x0))

    relabeled = np.zeros_like(labels)
    result: list[Part] = []
    for new_id, part in enumerate(ordered, start=1):
        relabeled[labels == part.id] = new_id
        result.append(Part(new_id, part.x0, part.y0, part.x1, part.y1, part.pixels))
    return relabeled, result


def cut(rgba: np.ndarray, labels: np.ndarray, ids: list[int]) -> np.ndarray:
    """Cuts out the given parts (merged into one picture), with every other pixel made transparent."""
    keep = np.isin(labels, ids)
    ys, xs = np.nonzero(keep)
    if len(xs) == 0:
        raise ValueError(f"parts {ids} are empty")
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    piece = rgba[y0:y1, x0:x1].copy()
    piece[~keep[y0:y1, x0:x1]] = 0
    return piece
