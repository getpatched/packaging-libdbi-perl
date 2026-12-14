#!/usr/bin/env bash
# Additional evidence: rerun selected upstream DBI test files against the
# freshly built blib tree and write one JUnit case per file. Any failure, skip,
# TODO, bad plan or missing file fails the hook. The unmodified distribution
# build still runs the full suite, including t/01basics.t, through
# Test::Harness, which is not a supported native summary format.
set -euo pipefail
test -f DBI.pm
test -d blib/arch/auto/DBI
perl - /reports/upstream-junit.xml <<'PERL'
use strict;
use warnings;
use TAP::Parser;

my $report = shift @ARGV;
# Core DBI behaviour that does not depend on optional modules, networking,
# locale or the clock. The Debian series patches t/06attrs.t, t/40profile.t
# and t/80proxy.t for build-environment reasons, so they are not repeated here.
# t/01basics.t always skips four developer assertions outside a version-control
# checkout, which a release tarball never is, so it would always fail this
# no-skip rule. It still runs in the distribution build.
my @files = qw(
  t/02dbidrv.t t/03handle.t t/05concathash.t t/07kids.t
  t/08keeperr.t t/11fetch.t t/12quote.t t/15array.t t/16destroy.t
  t/30subclass.t t/31methcache.t t/60preparse.t t/70callbacks.t
  t/72childhandles.t t/73cachedkids.t t/90sql_type_cast.t
);
my (@cases, @problems);
for my $file (@files) {
    unless (-f $file) {
        push @problems, "$file: missing";
        next;
    }
    my $parser = TAP::Parser->new({
        exec  => [$^X, '-Iblib/arch', '-Iblib/lib', $file],
        merge => 1,
    });
    my @issues;
    while (my $result = $parser->next) {
        next unless $result->is_test;
        push @issues, 'skipped assertion ' . $result->number if $result->has_skip;
        push @issues, 'TODO assertion ' . $result->number if $result->has_todo;
    }
    push @issues, 'skip_all' if $parser->skip_all;
    push @issues, 'failed assertions ' . join(',', $parser->failed) if $parser->failed;
    push @issues, 'parse errors' if $parser->parse_errors;
    push @issues, 'bad plan' unless $parser->is_good_plan;
    push @issues, 'exit ' . $parser->exit if $parser->exit;
    push @issues, 'wait ' . $parser->wait if $parser->wait;
    my $passed = scalar $parser->passed;
    push @issues, 'no assertions' unless $passed > 0 && $passed == $parser->tests_run;
    if (@issues) {
        push @problems, "$file: " . join('; ', @issues);
        next;
    }
    print "$file: $passed assertions passed\n";
    push @cases, $file;
}
die join("\n", 'DBI upstream tests rejected:', @problems) . "\n" if @problems;
die "Expected " . @files . " passing files, got " . @cases . "\n" unless @cases == @files;
open my $out, '>', $report or die "$report: $!\n";
printf {$out} qq{<?xml version="1.0" encoding="utf-8"?>\n<testsuite name="DBI upstream tests" tests="%d" failures="0" errors="0" skipped="0">\n}, scalar @cases;
printf {$out} qq{  <testcase classname="upstream.dbi" name="%s"/>\n}, $_ for @cases;
print {$out} "</testsuite>\n";
close $out or die "$report: $!\n";
PERL
