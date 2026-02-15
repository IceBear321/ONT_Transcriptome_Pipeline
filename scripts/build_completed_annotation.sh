#!/usr/bin/env bash
set -euo pipefail

# 输入文件
GTF=stringtie_long.hq.gtf_corrected.gtf
CDS_GFF=stringtie_long.hq.gtf_corrected.cds.gff3
OUTGTF=stringtie_long.hq.gtf_corrected.completed.gtf
OUTGFF3=stringtie_long.hq.gtf_corrected.completed.gff3

echo "[Step 0] 构建 transcript_id -> gene_id 映射 (来自 CDS_GFF)..."
awk '
($3=="transcript" || $3=="exon" || $3=="CDS") {
  tid=""; gid="";
  if ($0 ~ /transcript_id/) {
    sub(/.*transcript_id "[^"]*"/,"&",$0);
    match($0,/transcript_id "([^"]+)"/,a); if(a[1]!="") tid=a[1];
  }
  if ($0 ~ /gene_id/) {
    sub(/.*gene_id "[^"]*"/,"&",$0);
    match($0,/gene_id "([^"]+)"/,b); if(b[1]!="") gid=b[1];
  }
  if (tid!="" && gid!="") {
    map[tid]=gid
  }
}
END {
  for (t in map) print t"\t"map[t]
}' $CDS_GFF > tid2gid.map

python3 - <<'PYCODE'
mapping = {}
with open("tid2gid.map") as f:
    for line in f:
        tid,gid=line.strip().split("\t")
        mapping[tid]=gid
open("tid2gid.py","w").write("tid2gid="+repr(mapping))
PYCODE

# === Step 1: 提取 gene/transcript/exon ===
echo "[Step 1] 提取 gene/transcript/exon..."
python3 - <<'PYCODE'
import re
from tid2gid import tid2gid

out=open("transcripts_exons.gtf","w")
with open("stringtie_long.hq.gtf_corrected.gtf") as f:
    for line in f:
        if not line.strip() or line.startswith("#"): continue
        fields=line.strip().split("\t")
        if len(fields)<9: continue
        attrs=fields[8]
        m=re.search(r'transcript_id "([^"]+)"',attrs)
        if not m: continue
        tid=m.group(1)
        gid=tid2gid.get(tid,"novelGene_"+tid)
        ftype=fields[2]
        if ftype=="transcript":
            # gene
            print(f"{fields[0]}\tcustom\tgene\t{fields[3]}\t{fields[4]}\t.\t{fields[6]}\t.\tgene_id \"{gid}\";",file=out)
            # transcript
            print(f"{fields[0]}\tcustom\ttranscript\t{fields[3]}\t{fields[4]}\t.\t{fields[6]}\t.\tgene_id \"{gid}\"; transcript_id \"{tid}\";",file=out)
        elif ftype=="exon":
            print(f"{fields[0]}\tcustom\texon\t{fields[3]}\t{fields[4]}\t.\t{fields[6]}\t.\tgene_id \"{gid}\"; transcript_id \"{tid}\";",file=out)
out.close()
PYCODE

# === Step 2: 提取 CDS ===
echo "[Step 2] 提取 CDS..."
awk '
$3=="CDS" {
  tid=""; gid="";
  if ($0 ~ /transcript_id/) {
    match($0,/transcript_id "([^"]+)"/,a); if(a[1]!="") tid=a[1];
  }
  if ($0 ~ /gene_id/) {
    match($0,/gene_id "([^"]+)"/,b); if(b[1]!="") gid=b[1];
  }
  if (tid!="" && gid!="") {
    printf("%s\tcustom\tCDS\t%d\t%d\t.\t%s\t0\tgene_id \"%s\"; transcript_id \"%s\";\n",$1,$4,$5,$7,gid,tid);
  }
}' $CDS_GFF > cds_only.gtf

# === Step 3: 生成 BED 文件 ===
echo "[Step 3] 转换 exon/CDS 为 BED..."
awk '$3=="exon" {
  match($0,/transcript_id "([^"]+)"/,t); tid=t[1];
  match($0,/gene_id "([^"]+)"/,g); gid=g[1];
  printf("%s\t%d\t%d\t%s|%s\t0\t%s\n",$1,$4-1,$5,tid,gid,$7)
}' transcripts_exons.gtf > exons.bed

awk '$3=="CDS" {
  match($0,/transcript_id "([^"]+)"/,t); tid=t[1];
  match($0,/gene_id "([^"]+)"/,g); gid=g[1];
  printf("%s\t%d\t%d\t%s|%s\t0\t%s\n",$1,$4-1,$5,tid,gid,$7)
}' cds_only.gtf > cds.bed

bedtools subtract -a exons.bed -b cds.bed > utr_all.bed

# === Step 4: 分类 UTR ===
echo "[Step 4] 分类 5UTR/3UTR..."
python3 - <<'PYCODE'
import sys
def read_bed(path):
    out=[]
    for line in open(path):
        if not line.strip(): continue
        chrom,s,e,tidgid,score,strand=line.strip().split("\t")
        tid,gid=tidgid.split("|")
        out.append((chrom,int(s),int(e),tid,gid,strand))
    return out

cds=read_bed("cds.bed")
utrs=read_bed("utr_all.bed")

cds_span={}
for chrom,s,e,tid,gid,strand in cds:
    if tid not in cds_span: cds_span[tid]=[s,e,strand,gid]
    else:
        cds_span[tid][0]=min(cds_span[tid][0],s)
        cds_span[tid][1]=max(cds_span[tid][1],e)

out5=open("utr5.gtf","w"); out3=open("utr3.gtf","w")
for chrom,s,e,tid,gid,strand in utrs:
    if tid not in cds_span: continue
    cs,ce,strand2,gid2=cds_span[tid]
    if strand=="+":
        if e<=cs:
            print(f"{chrom}\tcustom\tfive_prime_UTR\t{s+1}\t{e}\t.\t{strand}\t.\tgene_id \"{gid}\"; transcript_id \"{tid}\";",file=out5)
        elif s>=ce:
            print(f"{chrom}\tcustom\tthree_prime_UTR\t{s+1}\t{e}\t.\t{strand}\t.\tgene_id \"{gid}\"; transcript_id \"{tid}\";",file=out3)
        else:
            if s<cs:
                print(f"{chrom}\tcustom\tfive_prime_UTR\t{s+1}\t{cs}\t.\t{strand}\t.\tgene_id \"{gid}\"; transcript_id \"{tid}\";",file=out5)
            if e>ce:
                print(f"{chrom}\tcustom\tthree_prime_UTR\t{ce+1}\t{e}\t.\t{strand}\t.\tgene_id \"{gid}\"; transcript_id \"{tid}\";",file=out3)
    else:
        if e<=cs:
            print(f"{chrom}\tcustom\tthree_prime_UTR\t{s+1}\t{e}\t.\t{strand}\t.\tgene_id \"{gid}\"; transcript_id \"{tid}\";",file=out3)
        elif s>=ce:
            print(f"{chrom}\tcustom\tfive_prime_UTR\t{s+1}\t{e}\t.\t{strand}\t.\tgene_id \"{gid}\"; transcript_id \"{tid}\";",file=out5)
        else:
            if s<cs:
                print(f"{chrom}\tcustom\tthree_prime_UTR\t{s+1}\t{cs}\t.\t{strand}\t.\tgene_id \"{gid}\"; transcript_id \"{tid}\";",file=out3)
            if e>ce:
                print(f"{chrom}\tcustom\tfive_prime_UTR\t{ce+1}\t{e}\t.\t{strand}\t.\tgene_id \"{gid}\"; transcript_id \"{tid}\";",file=out5)
out5.close(); out3.close()
PYCODE

# === Step 5: 合并 GTF ===
echo "[Step 5] 合并 GTF..."
cat transcripts_exons.gtf cds_only.gtf utr5.gtf utr3.gtf > $OUTGTF

# === Step 6: 生成标准 GFF3 (带 Parent 层级) ===
echo "[Step 6] 转换为分层 GFF3..."
python3 - <<'PYCODE'
import re
from collections import defaultdict

OUT="stringtie_long.hq.gtf_corrected.completed.gff3"
print("##gff-version 3",file=open(OUT,"w"))

with open("stringtie_long.hq.gtf_corrected.completed.gtf") as f, open(OUT,"a") as out:
    gid_seen=set(); tid_seen=set(); feat_id=0
    for line in f:
        if not line.strip(): continue
        flds=line.strip().split("\t")
        chrom,start,end,ftype,strand=flds[0],flds[3],flds[4],flds[2],flds[6]
        attrs=flds[8]
        m1=re.search(r'gene_id "([^"]+)"',attrs); gid=m1.group(1) if m1 else "NA"
        m2=re.search(r'transcript_id "([^"]+)"',attrs); tid=m2.group(1) if m2 else None
        if ftype=="gene":
            if gid not in gid_seen:
                print(f"{chrom}\tcustom\tgene\t{start}\t{end}\t.\t{strand}\t.\tID={gid};Name={gid}",file=out)
                gid_seen.add(gid)
        elif ftype=="transcript":
            if tid not in tid_seen:
                print(f"{chrom}\tcustom\tmRNA\t{start}\t{end}\t.\t{strand}\t.\tID={tid};Parent={gid};Name={tid}",file=out)
                tid_seen.add(tid)
        else:
            feat_id+=1
            print(f"{chrom}\tcustom\t{ftype}\t{start}\t{end}\t.\t{strand}\t.\tID={ftype}.{feat_id};Parent={tid}",file=out)
PYCODE

echo "[Done]"
echo " - $OUTGTF"
echo " - $OUTGFF3"

