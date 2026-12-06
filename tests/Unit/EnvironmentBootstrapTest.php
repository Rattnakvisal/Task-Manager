<?php

use Symfony\Component\Process\Process;

test('local environment fallback respects overrides and cached configuration', function (string $file, bool $cached, ?string $expectedKey) {
    $directory = sys_get_temp_dir().'/workmind-env-'.bin2hex(random_bytes(8));
    mkdir($directory);
    file_put_contents($directory.'/.env', "APP_NAME=Base\nAPP_KEY=base-test-key\n");
    file_put_contents($directory.'/'.$file, "APP_NAME=Override\n");
    if ($cached) {
        file_put_contents($directory.'/config.php', '<?php return [];');
    }

    $code = <<<'PHP'
require 'vendor/autoload.php';
$app = require 'bootstrap/app.php';
$app->addAbsoluteCachePathPrefix(getenv('WORKMIND_ENV_TEST_PATH'));
$app->useEnvironmentPath(getenv('WORKMIND_ENV_TEST_PATH'));
$app->loadEnvironmentFrom(getenv('WORKMIND_ENV_TEST_FILE'));
$app->bootstrapWith([Illuminate\Foundation\Bootstrap\LoadEnvironmentVariables::class]);
echo json_encode(['key' => env('APP_KEY'), 'name' => env('APP_NAME')]);
PHP;

    try {
        $process = new Process([PHP_BINARY, '-r', $code], dirname(__DIR__, 2), [
            'APP_ENV' => false,
            'APP_KEY' => false,
            'APP_NAME' => false,
            'APP_CONFIG_CACHE' => $directory.'/config.php',
            'WORKMIND_ENV_TEST_PATH' => $directory,
            'WORKMIND_ENV_TEST_FILE' => $file,
        ]);
        $process->mustRun();
        $data = json_decode($process->getOutput(), true, flags: JSON_THROW_ON_ERROR);
        expect($data['key'])->toBe($expectedKey)
            ->and($data['name'])->toBe($cached ? null : 'Override');
    } finally {
        unlink($directory.'/.env');
        unlink($directory.'/'.$file);
        if (is_file($directory.'/config.php')) {
            unlink($directory.'/config.php');
        }
        rmdir($directory);
    }
})->with([
    ['.env.local', false, 'base-test-key'],
    ['.env.local', true, null],
    ['.env.testing', false, null],
]);
