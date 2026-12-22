use strict; use warnings;
use Unicode::Normalize qw(getCombinClass getCanon isComp_Ex isNFC_NO isNFC_MAYBE);
use Unicode::UCD qw(charinfo);
open my $ccc, '>', $ARGV[0] . '/ccc.tsv' or die;
open my $dec, '>', $ARGV[0] . '/decomp.tsv' or die;
open my $cmp, '>', $ARGV[0] . '/pairs.tsv' or die;
open my $qc,  '>', $ARGV[0] . '/quickcheck.tsv' or die;
for my $cp (0 .. 0x10FFFF) {
  next if $cp >= 0xD800 && $cp <= 0xDFFF;
  next if $cp >= 0xAC00 && $cp <= 0xD7A3;
  my $c = getCombinClass($cp);
  print $ccc "$cp\t$c\n" if $c > 0;
  print $qc "$cp\n" if isNFC_NO($cp) || isNFC_MAYBE($cp) || $c > 0;
  my $canon = getCanon($cp);
  next unless defined $canon && $canon ne chr($cp);
  print $dec join("\t", $cp, map { ord } split //, $canon), "\n";
  next if isComp_Ex($cp);
  my $info = charinfo($cp);
  my $d = $info->{decomposition};
  next if !defined $d || $d =~ /^</;
  my @p = split / /, $d;
  next unless @p == 2;
  print $cmp join("\t", hex($p[0]), hex($p[1]), $cp), "\n";
}
