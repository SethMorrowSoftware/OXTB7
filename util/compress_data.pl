#!/usr/bin/env perl

use warnings;

# For gzip compression
# [[ Tiger ]] Perl 5.8.6 predates IO::Compress::Gzip; fall back to
#   Compress::Zlib (memGzip produces the same gzip stream).
my $have_io_compress;
BEGIN
{
	$have_io_compress = eval { require IO::Compress::Gzip;
		IO::Compress::Gzip->import(qw(gzip $GzipError)); 1 };
	if (!$have_io_compress)
	{
		require Compress::Zlib;
	}
}

# Incoming arguments
my $sourceFile	= $ARGV[0];
my $destFile	= $ARGV[1];
my $varName		= $ARGV[2];

# Read in and compress the source file
my $compressed;
if ($have_io_compress)
{
	gzip $sourceFile => \$compressed, BinModeIn => 1
		or die "Could not compress source data: $GzipError";
}
else
{
	open SOURCE, "<$sourceFile"
		or die "Could not open source file \"$sourceFile\": $!";
	binmode SOURCE;
	my $raw = do { local $/; <SOURCE> };
	close SOURCE;
	$compressed = Compress::Zlib::memGzip($raw)
		or die "Could not compress source data";
}
	
# Split into bytes
my @bytes = unpack('C*', $compressed);

# Convert to a list of uint8_t values appropriate for an array in C
my $cArray = "";
my $index;
my $length = scalar @bytes;
for ($index = 0; $index < $length; $index++)
{
	$cArray .= sprintf("0x%02x, ", $bytes[$index]);
	if ($index % 16 == 15)
	{
		$cArray .= "\n\t";
	}
}

# Tidy up the output
if ($index % 16 == 0)
{
	substr($cArray, -4) = "";
}
else
{
	substr($cArray, -2) = "";
}

# Write to the output file
open OUTPUT, ">$destFile"
	or die "Could not open output file \"$destFile\": $!";
print OUTPUT "unsigned char ${varName}[] = \n{\n\t$cArray\n};\n";
print OUTPUT "unsigned int ${varName}_length = $length;\n";
close OUTPUT;
