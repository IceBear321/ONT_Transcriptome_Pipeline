#!/bin/bash
# =============================================================================
# Step 1: Transcript Assembly with StringTie
# =============================================================================
# Long-read transcriptome assembly using StringTie with reference guidance
#
# Input:
#   - ONT alignments (BAM)
#   - Reference annotation (GTF)
#
# Output:
#   - stringtie_assembled.gtf: Assembled transcripts
#   - gene_abund.tsv: Gene abundance table
#

set -euo pipefail

# Configuration
BAM="${1:-/path/to/input.bam}"
REF_GTF="${2:-/path/to/reference.gtf}"
OUTPUT_GTF="stringtie_assembled.gtf"
OUTPUT_ABUND="gene_abund.tsv"
PREFIX="transcript"
THREADS=8

echo "=== Step 1: StringTie Assembly ==="
echo "Input BAM: $BAM"
echo "Reference GTF: $REF_GTF"
echo "Threads: $THREADS"

stringtie "$BAM" \
    -L \
    -G "$REF_GTF" \
    -o "$OUTPUT_GTF" \
    -A "$OUTPUT_ABUND" \
    -l "$PREFIX" \
    -p "$THREADS"

echo "Assembly complete: $OUTPUT_GTF"
