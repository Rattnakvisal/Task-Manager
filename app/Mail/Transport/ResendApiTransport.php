<?php

namespace App\Mail\Transport;

use Illuminate\Http\Client\PendingRequest;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Symfony\Component\Mailer\Envelope;
use Symfony\Component\Mailer\Exception\TransportException;
use Symfony\Component\Mailer\SentMessage;
use Symfony\Component\Mailer\Transport\AbstractTransport;
use Symfony\Component\Mime\Address;
use Symfony\Component\Mime\Email;
use Symfony\Component\Mime\Message;
use Symfony\Component\Mime\MessageConverter;
use Throwable;

class ResendApiTransport extends AbstractTransport
{
    public function __construct(
        private readonly ?string $apiKey = null,
        private readonly string $endpoint = 'https://api.resend.com/emails',
        private readonly ?string $caBundle = null,
    ) {
        parent::__construct();
    }

    protected function doSend(SentMessage $message): void
    {
        $apiKey = trim((string) ($this->apiKey ?? config('services.resend.key')));
        if ($apiKey === '') {
            throw new TransportException('Resend API key is not configured. Set RESEND_API_KEY in your environment.');
        }

        $email = MessageConverter::toEmail($message->getOriginalMessage());
        $envelope = $message->getEnvelope();

        $payload = array_filter([
            'from' => $envelope->getSender()->toString(),
            'to' => array_values($this->stringifyAddresses($this->getRecipients($email, $envelope))),
            'cc' => array_values($this->stringifyAddresses($email->getCc())),
            'bcc' => array_values($this->stringifyAddresses($email->getBcc())),
            'reply_to' => array_values($this->stringifyAddresses($email->getReplyTo())),
            'subject' => (string) $email->getSubject(),
            'html' => $email->getHtmlBody(),
            'text' => $email->getTextBody(),
            'headers' => $this->extractCustomHeaders($email),
            'attachments' => $this->extractAttachments($email),
        ], static fn (mixed $value): bool => $value !== null && $value !== [] && $value !== '');

        try {
            $response = $this->httpClient($apiKey)
                ->post($this->endpoint, $payload);
        } catch (Throwable $exception) {
            throw new TransportException(
                sprintf('Request to Resend API failed: %s', $exception->getMessage()),
                is_int($exception->getCode()) ? $exception->getCode() : 0,
                $exception,
            );
        }

        if (! $response->successful()) {
            $apiMessage = $response->json('message') ?: $response->body() ?: 'Unknown Resend error';
            Log::warning('Resend email delivery failed.', [
                'status' => $response->status(),
                'message' => $apiMessage,
            ]);

            throw new TransportException(
                sprintf('Request to Resend API failed (%d): %s', $response->status(), $apiMessage),
                $response->status(),
            );
        }

        $messageId = (string) ($response->json('id') ?? '');
        if ($messageId !== '') {
            $message->setMessageId($messageId);

            if ($message->getOriginalMessage() instanceof Message) {
                $message->getOriginalMessage()->getHeaders()->addHeader('X-Resend-Email-ID', $messageId);
            }
        }
    }

    /**
     * @return array<int, Address>
     */
    private function getRecipients(Email $email, Envelope $envelope): array
    {
        $ccAndBcc = array_merge($email->getCc(), $email->getBcc());

        return array_values(array_filter(
            $envelope->getRecipients(),
            static fn (Address $address): bool => ! in_array($address, $ccAndBcc, true),
        ));
    }

    /**
     * @return array<string, string>
     */
    private function extractCustomHeaders(Email $email): array
    {
        $headers = [];
        $bypass = ['from', 'to', 'cc', 'bcc', 'reply-to', 'sender', 'subject', 'content-type'];

        foreach ($email->getHeaders()->all() as $name => $header) {
            if (in_array(strtolower((string) $name), $bypass, true)) {
                continue;
            }
            $headers[$header->getName()] = $header->getBodyAsString();
        }

        return $headers;
    }

    /**
     * @return array<int, array<string, string|null>>
     */
    private function extractAttachments(Email $email): array
    {
        $attachments = [];

        foreach ($email->getAttachments() as $attachment) {
            $prepared = $attachment->getPreparedHeaders();
            $contentType = $prepared->get('Content-Type')?->getBody() ?? 'application/octet-stream';
            $disposition = $prepared->getHeaderBody('Content-Disposition');
            $filename = $prepared->getHeaderParameter('Content-Disposition', 'filename');

            $item = [
                'content_type' => $contentType,
                'content' => $contentType === 'text/calendar'
                    ? (string) $attachment->getBody()
                    : str_replace("\r\n", '', $attachment->bodyToString()),
                'filename' => $filename,
            ];

            if ($disposition === 'inline') {
                $item['content_id'] = $attachment->hasContentId() ? $attachment->getContentId() : $filename;
            }

            $attachments[] = $item;
        }

        return $attachments;
    }

    private function httpClient(string $apiKey): PendingRequest
    {
        $client = Http::withToken($apiKey)
            ->acceptJson()
            ->asJson()
            ->timeout(10);

        $bundleCandidates = array_filter([
            is_string($this->caBundle) && trim($this->caBundle) !== '' ? trim($this->caBundle) : null,
            ini_get('curl.cainfo') ?: null,
            ini_get('openssl.cafile') ?: null,
            PHP_OS_FAMILY === 'Windows' ? 'C:/Program Files/Git/usr/ssl/certs/ca-bundle.crt' : null,
        ]);

        foreach ($bundleCandidates as $bundlePath) {
            if (is_file($bundlePath)) {
                return $client->withOptions(['verify' => $bundlePath]);
            }
        }

        return $client;
    }

    public function __toString(): string
    {
        return 'resend';
    }
}
