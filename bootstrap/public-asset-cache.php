<?php

// Keep the PHP asset fallback aligned with the static routes in vercel.json.
return static function (string $path): string {
    $versioned = preg_match('~^/build/assets/[^/]+-[A-Za-z0-9_-]{8}\.(?:css|js|woff2?|ttf|png|jpe?g|gif|svg|webp|ico)$~', $path) === 1;

    return $versioned
        ? 'public, max-age=31536000, immutable'
        : 'public, max-age=0, must-revalidate';
};
