<?php

namespace App\Providers;

use App\Mail\Transport\ResendApiTransport;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        Mail::extend('resend', function (array $config = []) {
            return new ResendApiTransport(
                apiKey: $config['key'] ?? config('services.resend.key'),
                endpoint: (string) config('services.resend.url', 'https://api.resend.com/emails'),
                caBundle: config('services.resend.ca_bundle'),
            );
        });
    }
}
