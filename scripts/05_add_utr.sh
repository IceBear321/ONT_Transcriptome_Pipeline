#!/bin/bash
# =============================================================================
# Step 5: Add UTR Annotations
# =============================================================================
# Build complete annotation with CDS, 5'UTR, and 3'UTR annotations
#
# Input:
#   - HQ GTF from SQANTI3 (stringtie_hq.gtf_corrected.gtf)
#   - CDS GFF3 from SQANTI3 (stringtie_hq.gtf_corrected.cds.gff3)
#
# Output:
#   - stringtie_hq.gtf_corrected.completed.gtf: Complete annotation with UTRs
#   - stringtie_hq.gtf_corrected.completed.gff3: GFF3 format
#

set -euo pipefail

# Input files from SQANTI3
HQ_GTF="${1:-sqanti3_out/stringtie_hq.gtf_corrected.gtf}"
CDS_GFF="${2:-sqanti3_out/stringtie_hq.gtf_corrected.cds.gff3}"

# Output files
OUT_GTF="sqanti3_out/stringtie_hq.gtf_corrected.completed.gtf"
OUT_GFF3="sqanti3_out/stringtie_hq.gtf_corrected.completed.gff3"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="sqanti3_out/TD2/UTR_annotation"

echo "=== Step 5: Build Complete Annotation with UTRs ==="
echo "HQ GTF: $HQ_GTF"
echo "CDS GFF: $CDS_GFF"

mkdir -p "$WORK_DIR"
cd "$WORK_DIR"

# Copy input files
cp "../../$HQ_GTF" .
cp "../../$CDS_GFF" .

# Run the annotation builder
bash build_completed_annotation.sh

# Move outputs back
mv "$OUT_GTF" ../../ || true
mv "$OUT_GFF3" ../../ || true

echo "Complete annotation: $OUT_GTF"
