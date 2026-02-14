#!/usr/bin/env perl
use warnings;
use strict;
use FindBin::libs;

use Path::Class;
use Storable;
use Encode qw/encode_utf8 decode_utf8 find_encoding/;
use Term::ReadLine;
use Term::Encoding qw/term_encoding/;
use Array::Gap;
use utf8;

die "usage: $0 titles_file text_dir" if @ARGV != 2;

my $title_file = $ARGV[0];
my $text_dir   = $ARGV[1];
my %titles;

## 基本データファイルからタイトル等を読み取る
for my $line ( file($title_file)->slurp ) {
    chomp $line;
    $line = decode_utf8 ( $line );
    my ( $doc_id, $cat_id, $url, $title ) = split "\t", $line;
    $titles{$doc_id} = {title => $title, url=> $url};
}
warn sprintf "docs: %d", scalar keys %titles;
warn "now index lodaing";

## 転置インデックスをメモリにロード
my $data = retrieve './index.data';
my %index = %$data;
warn sprintf 'terms: %d', scalar keys %index;

## Term::ReadLine で対話プロンプトを起動
my $term   = Term::ReadLine->new('');
my $prompt = '> ';
my $enc    = find_encoding( term_encoding );
my $limit  = 5;

while (my $input = $term->readline($prompt)) {
    $input = $enc->decode($input);

    ## 転置インデックスから検索
    if ( my $data = $index{$input} ) {
        ## PostingsList ($arr) を取得、結果表示
        my $arr = Array::Gap->new( $data )->as_array;
        my $message = '';
        my $res_size = @$arr;
        if ( $res_size > $limit ) {
            $arr = [ @$arr[0..$limit-1] ];
            $message
                = sprintf "Results 1 - %d  of about %d for %s\n", $limit, $res_size, $input;
        }

        for my $doc_id ( @$arr ) {
            my $res = sprintf "[%d] %s\n%s\n\n\"%s\"\n\n\n",
                 $doc_id,
                 $titles{$doc_id}->{title},
                 $titles{$doc_id}->{url},
                 &snipet($input, $doc_id);
            print encode_utf8 $res;
         }
        print encode_utf8 $message;
    } else {
        print "No Match\n";
    }

    $term->addhistory($input);
}

## snippet 表示
sub snipet {
    my ($word, $doc_id) = @_;

    my $doc = dir($text_dir)->file($doc_id)->slurp;
    $doc = decode_utf8 $doc;

    my $pos   = index($doc, $word);
    my $wlen  = length $word;
    my $start = $pos - 100;
    $start    = 0 if $start < 0;

    my $res = substr($doc, $start, $wlen + 200);
    $res =~ s/\n//g;

    return $res;
}
