#!/usr/bin/env python3
"""Verify R3 Table S2 against the locked Figure 3d source."""

from pathlib import Path
import csv

ROOT = Path(__file__).resolve().parents[3]

source = ROOT / (
    "04_results/figure3d_uv_gene_examples_locked/"
    "figure3d_selected_genes.tsv"
)

table = ROOT / (
    "05_supplementary/supplementary_tables/"
    "TableS2_representative_masked_genes.csv"
)

with source.open(newline="") as f:
    source_rows = {
        row["gene"]: row
        for row in csv.DictReader(f, delimiter="\t")
    }

with table.open(newline="") as f:
    table_rows = list(csv.DictReader(f))

assert len(table_rows) == 3, "Unexpected Table S2 row count"

mapping = {
    "Δ_short": "short",
    "Δ_long": "long",
    "Δ_pool": "pooled",
}

seen = set()

for row in table_rows:
    gene = row["Gene"]

    assert gene not in seen, f"Duplicate gene: {gene}"
    seen.add(gene)

    assert gene in source_rows, f"Gene missing from source: {gene}"

    reference = source_rows[gene]

    for table_column, source_column in mapping.items():
        observed = float(row[table_column])
        expected = float(reference[source_column])

        assert abs(observed - expected) <= 0.0000005, (
            f"{gene}: {table_column} mismatch: "
            f"{observed} vs {expected}"
        )

    assert row["Instability"] == "High"

    print(f"PASS: {gene}")

print("R3 TABLE S2 VERIFICATION: PASS")
