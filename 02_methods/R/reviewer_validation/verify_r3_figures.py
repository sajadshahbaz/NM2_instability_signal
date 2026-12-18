#!/usr/bin/env python3
"""Verify canonical R3 TIFFs against regenerated R3 PDFs."""

from pathlib import Path
import subprocess
import tempfile
from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[3]

FIGURES = [
    (
        "Figure 4",
        ROOT / "04_results/figure4_mixed_real_and_control_conditions_LOCKED/Figure4_R3_corrected.pdf",
        ROOT / "03_figures/main/Fig4_cross_condition_specificity.tif",
    ),
    (
        "Figure 6",
        ROOT / "04_results/figure6_variance_disentanglement_FINAL/Figure6_R3_minimal.pdf",
        ROOT / "03_figures/main/Fig6_variance_disentanglement.tiff",
    ),
]

with tempfile.TemporaryDirectory() as temp:
    for label, pdf, canonical in FIGURES:
        assert pdf.is_file(), f"Missing PDF: {pdf}"
        assert canonical.is_file(), f"Missing TIFF: {canonical}"

        prefix = Path(temp) / label.replace(" ", "_")

        if label == "Figure 6":
            subprocess.run(
                ["pdftoppm", "-f", "1", "-singlefile", "-r", "300", "-png",
                 str(pdf), str(prefix)], check=True,
            )
            with Image.open(canonical) as tif, Image.open(prefix.with_suffix(".png")) as png:
                assert tif.size == png.size
                assert ImageChops.difference(tif.convert("RGB"), png.convert("RGB")).getbbox() is None
            print(f"PASS: {label} canonical TIFF matches R3 PDF")
            continue

        subprocess.run(
            [
                "pdftoppm",
                "-f", "1",
                "-singlefile",
                "-r", "300",
                "-tiff",
                "-tiffcompression", "lzw",
                str(pdf),
                str(prefix),
            ],
            check=True,
        )

        regenerated = prefix.with_suffix(".tif")

        result = subprocess.run(
            [
                "compare",
                "-metric", "AE",
                str(canonical),
                str(regenerated),
                "null:",
            ],
            capture_output=True,
            text=True,
        )

        if result.returncode != 0:
            raise RuntimeError(
                f"{label} failed pixel comparison: {result.stderr}"
            )

        print(f"PASS: {label} canonical TIFF matches R3 PDF")

print("R3 FIGURE VERIFICATION: PASS")
