#!/usr/bin/env perl
use warnings;
use strict;

use FindBin::libs;

use List::MoreUtils qw/uniq/;
use Array::Gap;
use Path::Class;
use Text::MeCab;
use Storable qw/nstore retrieve/;
use Encode qw/decode_utf8/;

die "usage: $0 titles_file text_dir" if @ARGV != 2;

my $title_file = $ARGV[0];
my $text_dir   = $ARGV[1];

## 基本データファイルからタイトル、URLなどを読み取る
my %titles;
for my $line ( file($title_file)->slurp ) {
    chomp $line;
    my ( $doc_id, $cat_id, $url, $title ) = split "\t", $line;
    $titles{$doc_id} = $title;
}

## MeCab で全文書を形態素解析、転置インデックスを作る
my $mecab = Text::MeCab->new;
my %main_index;
for my $file ( dir($text_dir)->children ) {
    my $doc = $titles{$file->basename} . $file->slurp;

    for (my $node = $mecab->parse($doc);$node; $node = $node->next) {
        my $key = decode_utf8 $node->surface;

        if ( my $arr = $main_index{$key} ) {
            push( @$arr, $file->basename,);
            $main_index{$key} = $arr;
        } else {
            $main_index{$key} = [ $file->basename ];
        }
    }

};

## 転置インデックスの PostingsList を Array::Gap で圧縮
for my $key ( keys %main_index ) {
    $main_index{$key} = Array::Gap->new( [ uniq sort @{$main_index{$key}} ] )->bin;
}

## インデックスを Storable (シリアライザ) でディスクに書き出し
nstore \%main_index, 'index.data';
