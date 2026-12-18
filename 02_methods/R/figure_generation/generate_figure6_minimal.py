#!/usr/bin/env python3
"""Regenerate the original Figure 6B from its historical synthetic summary.

This is a plotting-only port of the Figure 6B section of
figure6_variance_disentanglement.R at commit
74b1ddfc4c5cf37284f07b479f775370b961cea7.
No biological simulation or new score computation is performed. The source
table, median-of-medians aggregation, scenario order and coordinates are
unchanged. Panel A is not generated. No existing image or PDF is used.
"""
from pathlib import Path
from statistics import median
from decimal import Decimal
import argparse
import csv
import hashlib
import io
import subprocess
import tempfile

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from PIL import Image

SCENARIOS = ("coherent", "opposing", "phase")
COLUMNS = ("median_instability", "median_var_proxy", "median_abs_delta_pool")
COLORS = ("#F8766D", "#00BA38", "#619CFF")  # original ggplot2 hue palette

def read_tsv(path):
    with path.open(newline="") as handle:
        return list(csv.DictReader(handle, delimiter="\t"))

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, required=True)
    parser.add_argument("--output-dir", type=Path, required=True)
    args = parser.parse_args()
    root, out = args.root, args.output_dir
    out.mkdir(parents=True, exist_ok=True)
    source = root / "05_supplementary/instability_vs_variance/synthetic_benchmarks/synthetic_scenario_summary.tsv"
    expected = root / "01_data/precomputed/figure6/figure6_source_table.tsv"
    data = read_tsv(source)
    locked = read_tsv(expected)
    assert len(data) == 16 and len(locked) == 3
    assert hashlib.sha256(expected.read_bytes()).hexdigest() == "904d35467a77514dba67796a6a30b83c3761f7de6727f0d451809a89584427a7"
    assert tuple(row["scenario"] for row in locked) == SCENARIOS
    rows = []
    for scenario, reference in zip(SCENARIOS, locked):
        subset = [row for row in data if row["scenario"] == scenario]
        assert len(subset) == 4
        assert {(r["structure"],r["noise"]) for r in subset} == {
            ("subgroup","low"),("subgroup","moderate"),
            ("timecourse","low"),("timecourse","moderate")}
        values = {k: median(Decimal(row[k]) for row in subset) for k in COLUMNS}
        assert all(values[k] == Decimal(reference[k]) for k in COLUMNS), (scenario, values, reference)
        rows.append((scenario, float(values["median_var_proxy"]), float(values["median_instability"])))
    # Write the verified frozen aggregate table verbatim (all numerical values
    # were independently recalculated from the historical summaries above).
    (out / "figure6_R3_minimal_source_table.tsv").write_bytes(expected.read_bytes())

    # Single-panel version of the original plot: the same three points,
    # scenario palette, vertical label nudge and minimal, grid-only style.
    plt.rcParams.update({
        "font.family": "DejaVu Sans", "font.size": 10,
        "pdf.fonttype": 42, "ps.fonttype": 42,
        "axes.labelsize": 11.5, "axes.titlesize": 12,
        "axes.titleweight": "bold", "axes.axisbelow": True,
    })
    fig, ax = plt.subplots(figsize=(4.90, 4.60))
    fig.subplots_adjust(left=0.15, right=0.975, bottom=0.12, top=0.91)
    for (scenario, x, y), color in zip(rows, COLORS):
        ax.scatter([x], [y], s=45, c=[color], edgecolors="none", zorder=3)
        ax.text(x, y+0.15, scenario, color=color, fontsize=8,
                ha="center", va="center", zorder=4)
    ax.set_xlim(-0.08, 2.41)
    ax.set_ylim(0.12, 3.77)
    ax.set_xticks([0., .5, 1., 1.5, 2.])
    ax.set_xticklabels(["0.0","0.5","1.0","1.5","2.0"])
    ax.set_yticks([1, 2, 3])
    ax.set_xlabel("Median effect-estimate variance", labelpad=5)
    ax.set_ylabel("Median historical instability score", labelpad=6)
    ax.set_title("Historical instability and variance proxy", loc="left", pad=10)
    ax.grid(which="major", color="#E4E4E4", linewidth=0.8)
    ax.tick_params(axis="both", which="both", length=0, colors="#4D4D4D", pad=5)
    for spine in ax.spines.values():
        spine.set_visible(False)

    pdf = out / "Figure6_R3_minimal.pdf"
    fig.savefig(pdf, facecolor="white", metadata={"Title":"Historical instability and variance proxy",
        "Creator":"NM2 historical Figure 6B plotting procedure", "CreationDate":None, "ModDate":None})
    plt.close(fig)
    # Match the established canonical export resolution; no image editing.
    with tempfile.TemporaryDirectory() as tmp:
        prefix = Path(tmp) / "figure"
        subprocess.run(["pdftoppm","-f","1","-singlefile","-r","300","-png",str(pdf),str(prefix)],check=True)
        with Image.open(prefix.with_suffix(".png")) as rendered:
            rendered.convert("RGB").save(out / "Figure6_R3_minimal.tiff", compression="tiff_lzw", dpi=(300,300))
            rendered.convert("RGB").save(out / "Figure6_R3_minimal.png", dpi=(300,300))
    print("PASS: all three aggregate coordinates and pooled-effect summaries match the frozen historical table exactly.")
    for row in rows:
        print(*row, sep="\t")
    print("PASS: generated one new plot directly from historical summary values.")

if __name__ == "__main__":
    main()
