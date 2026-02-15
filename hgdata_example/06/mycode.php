<?php

$fpInput = fopen(__DIR__ . '/eid_tags.txt', 'r');
$fpOutput = fopen(__DIR__ . '/output.txt', 'wb');

vbEncode($fpInput, $fpOutput);

fclose($fpInput);
fclose($fpOutput);

echo 'done\n';

function vbEncodeNumber ($num)
{
    $bytes = array();
    while (true) {
        array_unshift($bytes, $num % 128);
        if ($num < 128) {
            break;
        }
        $num = floor($num / 128);
    }
    $bytes[count($bytes)-1] += 128;
    return $bytes;
}

function vbEncode ($fpInput, $fpOutput)
{
    while (!feof($fpInput)) {
        $arrayLine = explode("\t", trim(fgets($fpInput)));
        $key = array_shift($arrayLine);
        $numbers = $arrayLine[0];
        $arrayNumbers = explode(',', $numbers);

        $byteStream = array();
        foreach ($arrayNumbers as $num) {
            $bytes = vbEncodeNumber((int)$num);
            $stringBytes = implode(' ', $bytes);
            array_push($byteStream, $stringBytes);
        }
        fwrite($fpOutput, $key . "\t");
        fwrite($fpOutput, implode(',', $byteStream));
        fwrite($fpOutput, "\n");
    }
    return;
}

function vbDecode ($byteStream)
{
    $numbers = array();
    $n = 0;
    for ($i = 0; $i < count($byteStream); $i++) {
        if ($byteStream[$i] < 128) {
            $n = $n * 128 + $byteStream[$i];
        } else {
            $n = $n * 128 + $byteStream[$i] - 128;
            $numbers += $n;
            $n = 0;
        }
    }
    return $numbers;
}
