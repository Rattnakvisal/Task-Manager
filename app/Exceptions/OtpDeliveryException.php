<?php

namespace App\Exceptions;

use RuntimeException;

class OtpDeliveryException extends RuntimeException
{
    public function __construct(
        string $message = 'Unable to send the verification code email right now. Please try again later.',
        public readonly bool $missingConfiguration = false,
    ) {
        parent::__construct($message);
    }
}
