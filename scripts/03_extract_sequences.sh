#!/bin/bash
# =============================================================================
# Step 3: Extract Transcript Sequences
# =============================================================================
# Extract FASTA sequences from assembled transcripts
#
# Input:
#   - Assembled GTF
#   - Reference genome (FASTA)
#
# Output:
#   - transcripts.fa: Transcript sequences in FASTA format
#

set -euo pipefail

INPUT_GTF="${1:-stringtie_assembled.gtf}"
REF_FASTA="${2:-/path/to/genome.fa}"
OUTPUT_FA="transcripts.fa"

echo "=== Step 3: Extract Transcript Sequences ==="
echo "Input GTF: $INPUT_GTF"
echo "Reference: $REF_FASTA"

gffread "$INPUT_GTF" -g "$REF_FASTA" -w "$OUTPUT_FA"

echo "Sequences extracted: $OUTPUT_FA"
