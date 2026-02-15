# Long-Read Transcriptome Annotation Pipeline

A complete pipeline for annotating Oxford Nanopore (ONT) transcriptomes using StringTie and SQANTI3.

## Overview

```
Input: ONT BAM → StringTie → gffcompare → SQANTI3 → Complete GTF
```

## Pipeline Steps

| Step | Script | Description |
|------|--------|-------------|
| 1 | `01_stringtie_assemble.sh` | Assemble transcripts with StringTie (long-read mode) |
| 2 | `02_gffcompare.sh` | Compare against reference annotation |
| 3 | `03_extract_sequences.sh` | Extract transcript FASTA sequences |
| 4 | `04_sqanti3_qc.sh` | Quality control and filter high-quality transcripts |
| 5 | `05_add_utr.sh` | Add 5'/3' UTR annotations |

## Quick Start

### Full Pipeline

```bash
bash run_pipeline.sh /path/to/ONT.bam /path/to/reference.gtf /path/to/genome.fa
```

### Step by Step

```bash
# Step 1: Assembly
bash scripts/01_stringtie_assemble.sh /path/to/input.bam /path/to/reference.gtf

# Step 2: Evaluation
bash scripts/02_gffcompare.sh /path/to/reference.gtf stringtie_assembled.gtf

# Step 3: Extract sequences
bash scripts/03_extract_sequences.sh stringtie_assembled.gtf /path/to/genome.fa

# Step 4: SQANTI3 QC
bash scripts/04_sqanti3_qc.sh stringtie_assembled.gtf /path/to/reference.gtf /path/to/genome.fa

# Step 5: Add UTRs
bash scripts/05_add_utr.sh
```

## Input Files

| File | Description |
|------|-------------|
| `input.bam` | ONT transcriptome BAM file (aligned to genome) |
| `reference.gtf` | Reference genome annotation |
| `genome.fa` | Reference genome sequence |

## Output Files

| File | Description |
|------|-------------|
| `stringtie_assembled.gtf` | Raw assembled transcripts |
| `gene_abund.tsv` | Gene abundance table |
| `st_cmp.*.tmap` | gffcompare results |
| `sqanti3_out/stringtie_hq.gtf_corrected.gtf` | High-quality filtered transcripts |
| `sqanti3_out/stringtie_hq.gtf_corrected.completed.gtf` | Complete annotation with UTRs |

## Requirements

| Software | Version | Required |
|----------|---------|----------|
| StringTie | 2.2+ | Yes |
| gffcompare | - | Yes |
| SQANTI3 | - | Yes |
| bedtools | - | Yes |
| Python | 3.6+ | Yes |

### Installation

```bash
# Install StringTie
conda install -c bioconda stringtie

# Install gffcompare
conda install -c bioconda gffcompare

# Install SQANTI3
# See: https://github.com/ConesaLab/SQANTI3

# Install bedtools
conda install -c bioconda bedtools
```

## Sample Data

Example input files should be placed in `sample_data/`:
- `test_sample.bam` - ONT reads (aligned)
- `test_sample.bam.bai` - Index file

## Scripts Description

### 01_stringtie_assemble.sh
Assembles transcripts from ONT data using StringTie in long-read mode.

### 02_gffcompare.sh
Compares assembled transcripts with reference annotation using gffcompare.

### 03_extract_sequences.sh
Extracts transcript sequences in FASTA format from the assembled GTF.

### 04_sqanti3_qc.sh
Runs SQANTI3 for quality control and filtering high-quality transcripts.

### 05_add_utr.sh
Adds 5'/3' UTR annotations to the filtered transcripts.

## Citation

If you use this pipeline, please cite:
- StringTie: Pertea M et al. (2015)
- SQANTI3: Tardaguila M et al. (2018)

## License

MIT License

## Author

Zhihe Cai

## Contact

zh.cai@pku.edu.cn
