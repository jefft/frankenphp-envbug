<?php
header('Content-Type: text/plain');
echo 'FOO: ' . var_export(getenv('FOO'), true) . "\n";
