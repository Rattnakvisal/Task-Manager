<?php

test('static hosting and the PHP fallback agree on asset freshness', function (string $path, string $expected) {
    $cacheControl = require dirname(__DIR__, 2).'/bootstrap/public-asset-cache.php';
    expect($cacheControl($path))->toBe($expected);

    $config = json_decode(file_get_contents(dirname(__DIR__, 2).'/vercel.json'), true, flags: JSON_THROW_ON_ERROR);
    $policies = [];
    foreach ($config['routes'] as $route) {
        if (isset($route['headers']['Cache-Control']) && preg_match('~'.$route['src'].'~', $path) === 1) {
            $policies[] = $route['headers']['Cache-Control'];
        }
    }
    expect($policies)->toBe([$expected]);
})->with([
    ['/build/assets/app-DSZn4fSD.js', 'public, max-age=31536000, immutable'],
    ['/build/assets/app-yBCFIPeX.css', 'public, max-age=31536000, immutable'],
    ['/build/assets/instrument-sans-400-normal-DRC__1Mx.woff2', 'public, max-age=31536000, immutable'],
    ['/images/Task.png', 'public, max-age=0, must-revalidate'],
    ['/images/niu.json', 'public, max-age=0, must-revalidate'],
    ['/build/manifest.json', 'public, max-age=0, must-revalidate'],
    ['/build/fonts-manifest.json', 'public, max-age=0, must-revalidate'],
    ['/build/assets/app.js', 'public, max-age=0, must-revalidate'],
    ['/favicon.ico', 'public, max-age=0, must-revalidate'],
    ['/robots.txt', 'public, max-age=0, must-revalidate'],
]);

test('serverless cache uses a shared persistent store', function () {
    $config = json_decode(file_get_contents(dirname(__DIR__, 2).'/vercel.json'), true, flags: JSON_THROW_ON_ERROR);
    expect($config['env']['CACHE_STORE'])->toBe('database');
});
