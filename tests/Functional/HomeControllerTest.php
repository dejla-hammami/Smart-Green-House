<?php

declare(strict_types=1);

namespace App\Tests\Functional;

use Symfony\Bundle\FrameworkBundle\Test\WebTestCase;

final class HomeControllerTest extends WebTestCase
{
    public function testLaRacineRedirigeVersLaDocumentation(): void
    {
        $client = static::createClient();
        $client->request('GET', '/');

        self::assertResponseStatusCodeSame(302);
        self::assertResponseRedirects('/api/docs');

        $client->followRedirect();
        self::assertResponseIsSuccessful();
    }

    public function testHealthRepondOk(): void
    {
        $client = static::createClient();
        $client->request('GET', '/health');

        self::assertResponseIsSuccessful();
        self::assertResponseHeaderSame('content-type', 'application/json');

        $payload = json_decode((string) $client->getResponse()->getContent(), true);
        self::assertIsArray($payload);
        self::assertSame('ok', $payload['status'] ?? null);
        self::assertSame('/api', $payload['api'] ?? null);
        self::assertSame('/api/docs', $payload['docs'] ?? null);
    }
}
