
nextflow.enable.dsl=2

params.reads = "data/patient_reads_R{1,2}.fastq.gz"
params.reference = "data/reference.fasta"
params.outdir = "results"

process ALIGN_READS {
    tag "Aligning reads to reference"
    
    input:
    path ref
    tuple val(pair_id), path(reads)

    output:
    path "${pair_id}.bam", emit: bam

    script:
    """
    bwa index ${ref}
    bwa mem ${ref} ${reads[0]} ${reads[1]} | samtools sort -o ${pair_id}.bam -
    """
}

process CALL_VARIANTS {
    tag "Calling mutations"
    publishDir params.outdir, mode: 'copy'

    input:
    path ref
    path bam

    output:
    path "mutations.vcf"

    script:
    """
    samtools index ${bam}
    bcftools mpileup -f ${ref} ${bam} | bcftools call -mv -Ob -o mutations.bcf
    bcftools view mutations.bcf > mutations.vcf
    """
}

workflow {
    ref_file = file(params.reference)
    read_pairs = channel.fromFilePairs(params.reads)
    
    ALIGN_READS(ref_file, read_pairs)
    CALL_VARIANTS(ref_file, ALIGN_READS.out.bam)
}
