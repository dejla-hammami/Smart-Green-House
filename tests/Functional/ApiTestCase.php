<?php

namespace App\Tests\Functional;

use Doctrine\ORM\EntityManagerInterface;
use Symfony\Bundle\FrameworkBundle\KernelBrowser;
use Symfony\Bundle\FrameworkBundle\Test\WebTestCase;

abstract class ApiTestCase extends WebTestCase
{
    protected KernelBrowser $client;
    protected EntityManagerInterface $em;

    protected function setUp(): void
    {
        parent::setUp();
        $this->client = static::createClient();
        $this->em = static::getContainer()->get('doctrine.orm.entity_manager');

        $conn = $this->em->getConnection();
        $conn->executeStatement('TRUNCATE TABLE measurements, commands, sensors, device, "user" RESTART IDENTITY CASCADE');
    }

    /**
     * @param array<string, mixed> $payload
     * @param array<string, string> $headers
     */
    protected function jsonRequest(
        string $method,
        string $uri,
        array $payload = [],
        array $headers = [],
        string $contentType = 'application/json',
        string $accept = 'application/json'
    ): array {
        $server = array_merge([
            'CONTENT_TYPE' => $contentType,
            'HTTP_ACCEPT' => $accept,
        ], $headers);

        $body = $payload !== [] ? json_encode($payload, JSON_THROW_ON_ERROR) : '';
        $this->client->request($method, $uri, [], [], $server, $body);

        $response = $this->client->getResponse();
        $decoded = json_decode((string) $response->getContent(), true);

        return [
            'status' => $response->getStatusCode(),
            'data' => is_array($decoded) ? $decoded : (string) $response->getContent(),
            'response' => $response,
        ];
    }

    /**
     * @return array{id: int, token: string, email: string}
     */
    protected function registerAndLogin(
        string $email = 'user@example.com',
        string $password = 'StrongPass123!',
        string $firstName = 'Alice',
        string $lastName = 'Green'
    ): array {
        $reg = $this->jsonRequest('POST', '/api/register', [
            'firstName' => $firstName,
            'lastName' => $lastName,
            'email' => $email,
            'password' => $password,
        ]);
        self::assertSame(201, $reg['status'], 'Registration failed: ' . json_encode($reg['data']));

        $login = $this->jsonRequest('POST', '/auth/login', [
            'email' => $email,
            'password' => $password,
        ]);
        self::assertSame(200, $login['status'], 'Login failed: ' . json_encode($login['data']));
        self::assertArrayHasKey('token', $login['data']);

        return [
            'id' => $login['data']['id'],
            'token' => $login['data']['token'],
            'email' => $login['data']['email'],
        ];
    }
}
