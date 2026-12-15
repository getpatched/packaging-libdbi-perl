#!/usr/bin/env bash
set -euo pipefail
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# Use only the installed package, never a build tree or a user library path.
unset PERL5LIB PERLLIB PERL5OPT
perl -we '
use strict;
use DBI;
my ($dir) = @ARGV;
die "Unexpected DBI $DBI::VERSION\n" unless $DBI::VERSION eq "1.643";
my $path = $INC{"DBI.pm"};
die "DBI loaded from $path\n" unless $path =~ m{^/usr/lib/x86_64-linux-gnu/perl5/};
my $dbh = DBI->connect("dbi:DBM:f_dir=$dir;dbm_type=SDBM_File", undef, undef,
                       { RaiseError => 1, PrintError => 0, AutoCommit => 1 });
$dbh->do("CREATE TABLE fruit (id INTEGER, name CHAR(16))");
my $insert = $dbh->prepare("INSERT INTO fruit VALUES (?, ?)");
$insert->execute(@$_) for [1, "apple"], [2, "banana"], [3, "cherry"];
$dbh->do("UPDATE fruit SET name = ? WHERE id = ?", undef, "blueberry", 2);
$dbh->do("DELETE FROM fruit WHERE id = ?", undef, 3);
my $rows = $dbh->selectall_arrayref("SELECT id, name FROM fruit");
my $got = join ",", map { "$_->[0]=$_->[1]" } sort { $a->[0] <=> $b->[0] } @$rows;
die "Unexpected rows: $got\n" unless $got eq "1=apple,2=blueberry";
my ($name) = $dbh->selectrow_array("SELECT name FROM fruit WHERE id = ?", undef, 1);
die "Unexpected lookup: $name\n" unless $name eq "apple";
$dbh->do("DROP TABLE fruit");
$dbh->disconnect;
print "DBD::DBM round trip: $got\n";
' "$work"
