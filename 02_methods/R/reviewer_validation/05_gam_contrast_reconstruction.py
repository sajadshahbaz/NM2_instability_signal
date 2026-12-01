#!/usr/bin/env python3
"""Independent GAM contrast reconstruction for BIB R2.

Reproduces the logFC coefficients consumed by the frozen NM2 GAM
instability pipeline using the repository VST matrix and metadata.

This is an independent coefficient/eligibility validation, not a
rerun of limma empirical-Bayes inference.

Run from the NM2_R2_working repository root:
    python 02_methods/R/reviewer_validation/05_gam_contrast_reconstruction.py
"""

from pathlib import Path
import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parents[3]

VST = ROOT / "01_data/processed/vst_counts_filtered.tsv"
META = ROOT / "01_data/metadata/Simplified_Metadata_Table.core.csv"
FROZEN = ROOT / "01_data/precomputed/gamma/gamma_timepoint_effects.tsv"

EXPECTED_TIMEPOINTS = (
    "04h", "06h", "09h", "12h",
    "15h", "18h", "21h", "24h",
)
EXPECTED_COUNTS = (
    15114, 15125, 15035, 15042,
    15035, 15055, 15058, 15010,
)

def main():
    vst = pd.read_csv(VST, sep="\t")
    meta = pd.read_csv(META, dtype=str).fillna("")
    frozen = pd.read_csv(FROZEN, sep="\t")

    gene_col = vst.columns[0]
    assert vst[gene_col].is_unique
    vst = vst.set_index(gene_col)

    meta["sample_id"] = meta["sample_id"].str.strip()

    for col in ("condition", "group_type", "timepoint"):
        meta[col] = meta[col].str.strip().str.lower()

    gam = meta.loc[meta["condition"] == "gam"].copy()

    assert len(gam) == 27
    assert gam["sample_id"].is_unique
    assert set(gam["block_aware_condition"]) == {"gam_pool"}
    assert set(gam["sample_id"]).issubset(vst.columns)

    controls = gam.loc[
        gam["group_type"] == "control", "sample_id"
    ].tolist()

    assert len(controls) == 3
    assert set(gam.loc[
        gam["group_type"] == "control", "timepoint"
    ]) == {"00h"}

    treatment = gam.loc[gam["group_type"] == "treatment"]
    assert set(treatment["timepoint"]) == set(EXPECTED_TIMEPOINTS)

    frozen = frozen.loc[
        frozen["condition"].astype(str).str.lower() == "gamma"
    ].copy()

    assert len(frozen) == 120474
    assert not frozen.duplicated(["gene", "timepoint"]).any()

    results = []

    for tp, expected_n in zip(EXPECTED_TIMEPOINTS, EXPECTED_COUNTS):
        treated = treatment.loc[
            treatment["timepoint"] == tp, "sample_id"
        ].tolist()

        assert len(treated) == 3

        x = vst[controls + treated].to_numpy(dtype=float)
        variance = np.var(x, axis=1, ddof=1)
        keep = np.isfinite(variance) & (variance > 0)

        effect = (
            np.mean(x[:, 3:], axis=1)
            - np.mean(x[:, :3], axis=1)
        )

        result = pd.DataFrame({
            "gene": vst.index[keep],
            "timepoint": tp,
            "reconstructed_logFC": effect[keep],
        })

        assert len(result) == expected_n
        results.append(result)

        print(f"{tp}: {len(result)} eligible genes")

    reconstructed = pd.concat(results, ignore_index=True)

    comparison = frozen.merge(
        reconstructed,
        on=["gene", "timepoint"],
        how="outer",
        validate="one_to_one",
        indicator=True,
    )

    assert len(comparison) == 120474
    assert comparison["_merge"].eq("both").all()

    difference = np.abs(
        comparison["logFC"].to_numpy(dtype=float)
        - comparison["reconstructed_logFC"].to_numpy(dtype=float)
    )

    assert np.isfinite(difference).all()
    assert np.all(difference < 1e-10)

    assert reconstructed["gene"].nunique() == 15175

    completeness = reconstructed.groupby("gene")["timepoint"].nunique()

    assert int((completeness == 8).sum()) == 14952
    assert int((completeness < 8).sum()) == 223
    assert len(vst) - reconstructed["gene"].nunique() == 12

    print("\nFrozen rows:", len(frozen))
    print("Reconstructed rows:", len(reconstructed))
    print("Observed GAM genes:", reconstructed["gene"].nunique())
    print("Complete profiles:", int((completeness == 8).sum()))
    print("Incomplete profiles:", int((completeness < 8).sum()))
    print("Maximum absolute logFC error:", difference.max())
    print("Mean absolute logFC error:", difference.mean())
    print("\nGAM INDEPENDENT CONTRAST RECONSTRUCTION: PASS")

if __name__ == "__main__":
    main()
