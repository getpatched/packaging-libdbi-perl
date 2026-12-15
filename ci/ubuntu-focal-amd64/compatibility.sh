#!/usr/bin/env bash
set -euo pipefail
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unset PERL5LIB PERLLIB PERL5OPT DBI_PROFILE DBI_TRACE

# Compiled DBD drivers depend on perl-dbdabi-94. The installed header and the
# package relationship must still agree after a rebuild.
dpkg-query -W -f='${Provides}\n' libdbi-perl | grep -Eq '(^|[ ,])perl-dbdabi-94($|[ ,])'
header=$(dpkg -L libdbi-perl | grep '/auto/DBI/DBIXS\.h$')
grep -Eq '^#define[[:space:]]+DBISTATE_VERSION[[:space:]]+94([^0-9]|$)' "$header"

# Query a directory through the bundled ExampleP driver while DBI::ProfileDumper
# records each statement, then read the profile file with the installed dbiprof.
mkdir "$work/data"
printf 'a\n' > "$work/data/alpha.txt"
printf 'bb\n' > "$work/data/beta.txt"
perl -we '
use strict;
use DBI;
use DBI::ProfileDumper;
my ($dir, $file) = @ARGV;
my $dbh = DBI->connect("dbi:ExampleP:", "", "", { RaiseError => 1, PrintError => 0 });
my $profile = DBI::ProfileDumper->new(Path => ["!Statement"], File => $file);
$dbh->{Profile} = $profile;
my $names = $dbh->selectcol_arrayref("select name from $dir");
my $got = join ",", sort grep { !/^\./ } @$names;
die "Unexpected directory rows: $got\n" unless $got eq "alpha.txt,beta.txt";
my $sth = $dbh->prepare("select name, size from $dir");
$sth->execute;
my %size;
while (my ($name, $bytes) = $sth->fetchrow_array) { $size{$name} = $bytes }
die "Unexpected sizes\n" unless $size{"alpha.txt"} == 2 && $size{"beta.txt"} == 3;
$profile->flush_to_disk;
$dbh->disconnect;
print "ExampleP rows: $got\n";
' "$work/data" "$work/dbi.prof"
test -s "$work/dbi.prof"
dbiprof --number 10 "$work/dbi.prof" > "$work/report.txt"
grep -Fq "select name from $work/data" "$work/report.txt"
grep -Fq "select name, size from $work/data" "$work/report.txt"
echo "dbiprof read the installed DBI::ProfileDumper output"
