#!/bin/bash
# =============================================================================
# Step 4: Quality Control with SQANTI3
# =============================================================================
# Filter high-quality transcripts and classify isoforms
#
# Input:
#   - Assembled GTF
#   - Reference GTF
#   - Reference genome FASTA
#
# Output:
#   - *.hq.gtf: High-quality filtered transcripts
#   - *.classification.txt: Isoform classification
#   - *.corrected.*: Corrected annotation files
#

set -euo pipefail

ISOFORM_GTF="${1:-stringtie_assembled.gtf}"
REF_GTF="${2:-../ZM4.gtf}"
REF_FASTA="${3:-/data/czh/reference_genome/zm4_NG/GCA_048417915.1_ASM4841791v1_modified.fna}"
OUTPUT_PREFIX="stringtie_hq"
OUTPUT_DIR="sqanti3_out"
THREADS=16

echo "=== Step 4: SQANTI3 Quality Control ==="
echo "Input: $ISOFORM_GTF"
echo "Reference GTF: $REF_GTF"
echo "Threads: $THREADS"

python ../SQANTI3-master/sqanti3_qc.py \
    --isoforms "$ISOFORM_GTF" \
    --refGTF "$REF_GTF" \
    --refFasta "$REF_FASTA" \
    --report both \
    -t "$THREADS" \
    -o "$OUTPUT_PREFIX" \
    -d "$OUTPUT_DIR"

echo "SQANTI3 complete: $OUTPUT_DIR/"
