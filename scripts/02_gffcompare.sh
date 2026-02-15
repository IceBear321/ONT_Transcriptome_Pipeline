#!/bin/bash
# =============================================================================
# Step 2: Compare with Reference using gffcompare
# =============================================================================
# Evaluate assembly quality by comparing against reference annotation
#
# Input:
#   - Assembled GTF (from Step 1)
#   - Reference GTF
#
# Output:
#   - st_cmp.*.tmap: Transcript matching results
#   - st_cmp.*.tracking: Tracking file
#   - st_cmp.*.loci: Locus mapping
#   - st_cmp.stats: Summary statistics
#

set -euo pipefail

REF_GTF="${1:-/path/to/reference.gtf}"
INPUT_GTF="${2:-stringtie_assembled.gtf}"
OUTPUT_PREFIX="st_cmp"

echo "=== Step 2: gffcompare ==="
echo "Reference: $REF_GTF"
echo "Input: $INPUT_GTF"

gffcompare -r "$REF_GTF" -o "$OUTPUT_PREFIX" "$INPUT_GTF"

echo "Comparison complete: $OUTPUT_PREFIX.*"
