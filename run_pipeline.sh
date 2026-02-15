#!/bin/bash
# =============================================================================
# Main Pipeline Runner
# =============================================================================
# Complete pipeline for long-read transcriptome annotation
#
# Steps:
#   1. StringTie assembly
#   2. gffcompare evaluation
#   3. Extract transcript sequences
#   4. SQANTI3 quality control
#   5. Add UTR annotations
#
# Usage:
#   bash run_pipeline.sh [BAM] [REF_GTF] [REF_FASTA]
#
# Example:
#   bash run_pipeline.sh ../ONT_merged.bam ../ZM4.gtf /path/to/genome.fa
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Configuration
BAM="${1:-/path/to/input.bam}"
REF_GTF="${2:-/path/to/reference.gtf}"
REF_FASTA="${3:-/path/to/genome.fa}"

echo "============================================"
echo "ONT Transcriptome Annotation Pipeline"
echo "============================================"
echo "BAM: $BAM"
echo "Ref GTF: $REF_GTF"
echo "Ref FASTA: $REF_FASTA"
echo "============================================"

# Step 1: StringTie Assembly
echo ""
echo ">>> Step 1: StringTie Assembly"
bash scripts/01_stringtie_assemble.sh "$BAM" "$REF_GTF"

# Step 2: gffcompare
echo ""
echo ">>> Step 2: gffcompare"
bash scripts/02_gffcompare.sh "$REF_GTF" "stringtie_assembled.gtf"

# Step 3: Extract Sequences
echo ""
echo ">>> Step 3: Extract Sequences"
bash scripts/03_extract_sequences.sh "stringtie_assembled.gtf" "$REF_FASTA"

# Step 4: SQANTI3 QC
echo ""
echo ">>> Step 4: SQANTI3 Quality Control"
bash scripts/04_sqanti3_qc.sh "stringtie_assembled.gtf" "$REF_GTF" "$REF_FASTA"

# Step 5: Add UTR
echo ""
echo ">>> Step 5: Add UTR Annotations"
bash scripts/05_add_utr.sh

echo ""
echo "============================================"
echo "Pipeline Complete!"
echo "============================================"
