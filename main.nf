nextflow.enable.dsl=2

params.reads = "data/patient_reads_R{1,2}.fastq.gz"
params.reference = "data/reference.fasta"
params.outdir = "results"

process FASTQC {
    tag "QC on reads"
    publishDir "${params.outdir}/fastqc", mode: 'copy'

    input:
    tuple val(sample_id), path(reads)

    output:
    path "*.html", emit: html
    path "*.zip", emit: zip

    script:
    """
    fastqc ${reads[0]} ${reads[1]}
    """
}

process ALIGN_READS {
    tag "Aligning reads to reference"
    
    input:
    path ref
    tuple val(sample_id), path(reads)
    
    output:
    path "patient_reads_R.bam", emit: bam
    
    script:
    """
    bwa index ${ref}
    bwa mem ${ref} ${reads[0]} ${reads[1]} | samtools sort -o patient_reads_R.bam -
    """
}

process CALL_VARIANTS {
    tag "Calling mutations"
    publishDir "${params.outdir}", mode: 'copy'
    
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
    ref_ch = channel.fromPath(params.reference, checkIfExists: true)
    reads_ch = channel.fromFilePairs(params.reads, checkIfExists: true)
    
    FASTQC(reads_ch)
    ALIGN_READS(ref_ch, reads_ch)
    CALL_VARIANTS(ref_ch, ALIGN_READS.out.bam)
}
