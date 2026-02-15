# Long-Read Transcriptome Annotation Pipeline

A complete pipeline for annotating Oxford Nanopore (ONT) transcriptomes using StringTie and SQANTI3.

## Overview

```
Input: ONT BAM → StringTie → gffcompare → SQANTI3 → Complete GTF
```

This pipeline is designed for long-read (ONT/PacBio) transcriptome assembly and annotation. It combines reference-guided assembly with de novo discovery to produce high-quality transcriptome annotations.

## Table of Contents

1. [Pipeline Overview](#1-pipeline-overview)
2. [Installation](#2-installation)
3. [Input Files](#3-input-files)
4. [Pipeline Steps](#4-pipeline-steps)
   - [Step 1: StringTie Assembly](#step-1-stringtie-assembly)
   - [Step 2: gffcompare Evaluation](#step-2-gffcompare-evaluation)
   - [Step 3: Extract Sequences](#step-3-extract-sequences)
   - [Step 4: SQANTI3 QC](#step-4-sqanti3-qc)
   - [Step 5: Add UTR Annotations](#step-5-add-utr-annotations)
5. [Quick Start](#5-quick-start)
6. [Detailed Parameter Guide](#6-detailed-parameter-guide)
7. [Output Interpretation](#7-output-interpretation)
8. [Troubleshooting](#8-troubleshooting)

---

## 1. Pipeline Overview

### Workflow Diagram

```
┌─────────────────┐     ┌──────────────────┐     ┌─────────────────┐
│  ONT BAM File  │────▶│  StringTie -L    │────▶│ Assembled GTF  │
│  (aligned reads)│     │  (long-read mode)│     │                │
└─────────────────┘     └──────────────────┘     └────────┬────────┘
                                                         │
                                                         ▼
┌─────────────────┐     ┌──────────────────┐     ┌─────────────────┐
│ Complete GTF    │◀────│  Add UTR Info    │◀────│ SQANTI3 QC    │
│ (with UTRs)    │     │                  │     │ (filter HQ)   │
└─────────────────┘     └──────────────────┘     └────────┬────────┘
                                                         │
                                                         ▼
                                                ┌─────────────────┐
                                                │ gffcompare     │
                                                │ (evaluation)   │
                                                └─────────────────┘
```

### What Each Step Does

| Step | Script | Purpose |
|------|--------|---------|
| 1 | `01_stringtie_assemble.sh` | Assemble transcripts from ONT reads |
| 2 | `02_gffcompare.sh` | Compare with reference annotation |
| 3 | `03_extract_sequences.sh` | Extract transcript FASTA sequences |
| 4 | `04_sqanti3_qc.sh` | Quality control and filtering |
| 5 | `05_add_utr.sh` | Add UTR annotations |

---

## 2. Installation

### 2.1 Required Software

| Software | Version | Purpose |
|----------|---------|---------|
| StringTie | 2.2+ | Transcript assembly |
| gffcompare | - | Transcriptome evaluation |
| gffread | - | Sequence extraction |
| SQANTI3 | - | Quality control |
| bedtools | - | Genomic operations |
| Python | 3.6+ | Script execution |

### 2.2 Installation Commands

```bash
# Create conda environment
conda create -n ont_annotation python=3.8
conda activate ont_annotation

# Install core tools
conda install -c bioconda stringtie gffcompare gffread bedtools

# Install SQANTI3 (see below)
git clone https://github.com/ConesaLab/SQANTI3.git
cd SQANTI3
# Follow SQANTI3 installation instructions
```

### 2.3 SQANTI3 Installation

SQANTI3 requires additional dependencies:

```bash
# Install SQANTI3 dependencies
pip install pandas numpy matplotlib scipy h5py

# Download SQANTI3
git clone https://github.com/ConesaLab/SQANTI3.git
cd SQANTI3

# Install Python dependencies
pip install -r requirements.txt

# Setup SQANTI3 environment variables in your .bashrc:
export SQANTI3="/path/to/SQANTI3"
export PYTHONPATH=$PYTHONPATH:$SQANTI3
```

---

## 3. Input Files

### 3.1 Required Input Files

| File | Format | Description |
|------|--------|-------------|
| `input.bam` | BAM | ONT reads aligned to genome |
| `reference.gtf` | GTF/GFF3 | Reference genome annotation |
| `genome.fa` | FASTA | Reference genome sequence |

### 3.2 Input File Requirements

#### ONT BAM File
- Must be sorted and indexed
- Use minimap2 or LAST for alignment
- Recommended alignment command:
  ```bash
  minimap2 -ax splice -uf --split-prefix=read \
      genome.fa reads.fastq | samtools sort -@8 > aligned.bam
  samtools index aligned.bam
  ```

#### Reference GTF
- Should contain gene, transcript, exon, CDS features
- Must include transcript_id and gene_id attributes

#### Genome FASTA
- Must be indexed (use samtools faidx)
- Chromosome names must match GTF

### 3.3 Directory Structure

```
project/
├── input/
│   ├── sample1.bam
│   ├── sample1.bam.bai
│   ├── sample2.bam
│   └── sample2.bam.bai
├── reference/
│   ├── annotation.gtf
│   └── genome.fa
└── output/
```

---

## 4. Pipeline Steps

### Step 1: StringTie Assembly

#### Purpose
Assemble transcripts from ONT long-read data using reference-guided assembly.

#### Command
```bash
bash scripts/01_stringtie_assemble.sh /path/to/input.bam /path/to/reference.gtf
```

#### Parameters Explained

| Parameter | Default | Description |
|-----------|---------|-------------|
| `-L` | - | Enable long-read mode (critical for ONT) |
| `-G` | - | Reference GTF for guided assembly |
| `-o` | - | Output GTF file |
| `-A` | - | Gene abundance output |
| `-l` | - | Prefix for transcript names |
| `-p` | - | Number of threads |

#### Key Parameters Explained

```bash
# Basic usage
stringtie input.bam -L -G reference.gtf -o output.gtf -A abundance.tsv -l prefix -p 8

# For ONT data, -L is CRITICAL
# It enables long-read mode which:
# - Uses longer read span for assembly
# - Reduces fragment bias
# - Improves novel isoform detection
```

#### Important Notes

1. **Always use `-L` flag** for ONT data - this is essential
2. **Use `-G` for reference-guided** assembly (recommended)
3. **Set thread count** based on your CPU (-p 8-16 recommended)
4. **Output prefix** (-l) helps identify transcripts from this run

#### Expected Output
- `stringtie_assembled.gtf` - Assembled transcripts
- `gene_abund.tsv` - Gene/transcript abundance

---

### Step 2: gffcompare Evaluation

#### Purpose
Evaluate assembly quality by comparing against reference annotation.

#### Command
```bash
bash scripts/02_gffcompare.sh /path/to/reference.gtf stringtie_assembled.gtf
```

#### Parameters

```bash
gffcompare -r reference.gtf -o output_prefix input.gtf
```

| Parameter | Description |
|-----------|-------------|
| `-r` | Reference GTF to compare against |
| `-o` | Output prefix for all output files |

#### Output Files Explained

| File | Description |
|------|-------------|
| `*.tmap` | Transcript-to-reference mapping |
| `*.tracking` | Isoform tracking across samples |
| `*.loci` | Novel loci identification |
| `*.stats` | Summary statistics |

#### Understanding gffcompare Results

##### Class Codes

| Code | Meaning | Description |
|------|---------|-------------|
| `=` | Full match | Complete match to reference |
| `c` | Contained | Fully contained in reference |
| `k` | Containment | Contains reference |
| `m` | Multi-exon match | Multi-exon partial match |
| `n` | Novel combination | New exon combination |
| `u` | Unknown | Novel transcript |
| `j` | Match | Multi-exon partial (at least one junction match) |
| `o` | Overlap | Single-exon overlap |

##### Key Metrics (in .stats file)
- **Sensitivity**: How well transcripts are captured
- **Precision**: How accurate the assembly is
- **Novel loci**: New genes/transcripts discovered

#### Interpretation Guide

| Metric | Good | Poor |
|--------|------|------|
| Sensitivity (transcript) | >80% | <50% |
| Precision (transcript) | >70% | <50% |
| Novel loci | Moderate | Too many |

---

### Step 3: Extract Sequences

#### Purpose
Extract transcript sequences in FASTA format for downstream analysis.

#### Command
```bash
bash scripts/03_extract_sequences.sh stringtie_assembled.gtf /path/to/genome.fa
```

#### Parameters

```bash
gffread input.gtf -g genome.fa -w output.fa
```

| Parameter | Description |
|-----------|-------------|
| `-g` | Genome FASTA file |
| `-w` | Output FASTA file |

#### Important Notes

1. **Genome must be indexed** - use `samtools faidx genome.fa`
2. **Chromosome names must match** between GTF and FASTA
3. **Output includes** - all transcripts in FASTA format

---

### Step 4: SQANTI3 QC

#### Purpose
Comprehensive quality control for long-read transcriptomes, including:
- Filtering high-quality transcripts
- Classifying isoform types
- Detecting potential artifacts

#### Command
```bash
bash scripts/04_sqanti3_qc.sh stringtie_assembled.gtf /path/to/reference.gtf /path/to/genome.fa
```

#### Parameters

```bash
python sqanti3_qc.py \
    --isoforms input.gtf \
    --refGTF reference.gtf \
    --refFasta genome.fa \
    -t 8 \
    -o output_prefix \
    -d output_dir
```

| Parameter | Description |
|-----------|-------------|
| `--isoforms` | Input assembled GTF |
| `--refGTF` | Reference GTF |
| `--refFasta` | Genome FASTA |
| `-t` | Threads |
| `-o` | Output prefix |
| `-d` | Output directory |
| `--report` | Report type (both/json/tsv) |

#### Output Files

| File | Description |
|------|-------------|
| `*.classification.txt` | Isoform classification |
| `*.corrected.gtf` | Corrected annotation |
| `*.hq.gtf` | High-quality filtered GTF |
| `*.pdf` | Visualization plots |

#### SQANTI3 Classification Categories

| Category | Description |
|----------|-------------|
| **FSM (Full Splice Match)** | Perfect match to reference |
| **ISM (Incomplete Splice Match)** | Partial match (subset of reference exons) |
| **NIC (Novel In Catalog)** | Novel combination of known exons |
| **NNC (Novel Not Catalog)** | Contains novel exons |
| **Antisense** | Transcripts from opposite strand |
| **Genomic** | Likely genomic contamination |

#### Filtering for High-Quality Transcripts

SQANTI3 provides filtering based on:
- **Coverage**: Read coverage threshold
- **FL**: Full-length support
- **PB/PacBio/ONT**: Platform-specific metrics

**Recommended Filters:**
- For ONT: Use default SQANTI3 filtering
- Check `*_hq.gtf` for high-quality subset

---

### Step 5: Add UTR Annotations

#### Purpose
Add 5' and 3' UTR annotations to the filtered transcripts using reference annotation.

#### Command
```bash
bash scripts/05_add_utr.sh
```

#### How It Works

1. Uses reference annotation to identify UTR regions
2. Maps UTR coordinates to new transcripts
3. Combines CDS from reference with UTR from new transcripts

#### Important Notes

1. **Requires reference annotation** -必须有参考GTF
2. **Only adds UTRs** - CDS comes from reference
3. **Check strand orientation** - 确保链方向正确

---

## 5. Quick Start

### Full Pipeline

```bash
# Activate environment
conda activate ont_annotation

# Run complete pipeline
bash run_pipeline.sh /path/to/input.bam /path/to/reference.gtf /path/to/genome.fa
```

### Step by Step

```bash
# Step 1: Assembly
bash scripts/01_stringtie_assemble.sh input.bam reference.gtf

# Step 2: Evaluation
bash scripts/02_gffcompare.sh reference.gtf stringtie_assembled.gtf

# Step 3: Extract sequences
bash scripts/03_extract_sequences.sh stringtie_assembled.gtf genome.fa

# Step 4: SQANTI3 QC
bash scripts/04_sqanti3_qc.sh stringtie_assembled.gtf reference.gtf genome.fa

# Step 5: Add UTRs
bash scripts/05_add_utr.sh
```

---

## 6. Detailed Parameter Guide

### StringTie Parameters

| Parameter | Recommended Value | Description |
|----------|-----------------|-------------|
| `-L` | ONT: ON | Long-read mode |
| `-G` | reference.gtf | Reference-guided |
| `-f` | 0.01 | Minimum isoform fraction |
| `-m` | 200 | Minimum transcript length |
| `-a` | 10 | Minimum anchor length |
| `-j` | 5 | Minimum junction coverage |
| `-c` | 2.5 | Minimum coverage |

### gffcompare Parameters

| Parameter | Description |
|-----------|-------------|
| `-r` | Reference GTF (required) |
| `-o` | Output prefix |
| `-Q` | Also annotate input (optional) |
| `-T` | Also output reference (optional) |

### SQANTI3 Parameters

| Parameter | Recommended | Description |
|-----------|-------------|-------------|
| `--coverage` | 0.5 | Min coverage ratio |
| `--cds` | - | CDS length threshold |
| `--json` | - | JSON output |
| `-t` | 8 | Threads |

---

## 7. Output Interpretation

### Quality Metrics

#### Assembly Quality Indicators

| Metric | Good | Warning | Poor |
|--------|------|----------|------|
| Sensitivity | >80% | 50-80% | <50% |
| Precision | >70% | 50-70% | <50% |
| Novel Loci | 5-15% | 15-25% | >25% |

#### SQANTI3 Quality Indicators

| Category | Good | Poor |
|----------|------|------|
| FSM ratio | >40% | <20% |
| NNC ratio | <30% | >50% |
| Coverage | >0.7 | <0.3 |

### Final Output

| File | Use For |
|------|---------|
| `stringtie_assembled.gtf` | Initial assembly |
| `sqanti3_out/*_hq.gtf` | High-confidence transcripts |
| `sqanti3_out/*_completed.gtf` | Full annotation with UTRs |

---

## 8. Troubleshooting

### Common Issues

#### Issue 1: StringTie Produces No Transcripts

**Problem**: Output GTF is empty

**Solutions**:
1. Check BAM file is properly sorted and indexed
2. Verify reference GTF has correct chromosome names
3. Ensure `-L` flag is used for ONT data

#### Issue 2: gffcompare Error

**Problem**: "Reference and query have no loci in common"

**Solutions**:
1. Check chromosome names match exactly
2. Verify GTF format is correct
3. Try using less stringent parameters

#### Issue 3: SQANTI3 Runs Slowly

**Problem**: SQANTI3 takes very long time

**Solutions**:
1. Increase thread count (-t 16 or higher)
2. Subsample input for testing
3. Use `--skip report` for faster run

#### Issue 4: No UTRs Added

**Problem**: Step 5 produces empty UTR fields

**Solutions**:
1. Check reference has UTR annotations
2. Verify strand orientation
3. Manually check with IGV

### Performance Tips

1. **Use SSD** for temp files
2. **Allocate enough RAM** (16GB+ recommended)
3. **Use parallel processing** where possible
4. **Start with sample data** to test workflow

---

## Citation

If you use this pipeline, please cite:
- StringTie: Pertea M et al. (2015) Nature Biotechnology
- SQANTI3: Tardaguila M et al. (2018) Nature Communications
- gffcompare: Trapnell C et al. (2012) Nature Biotechnology

---

## License

MIT License

## Author

Zhihe Cai

## Contact

zh.cai@pku.edu.cn
