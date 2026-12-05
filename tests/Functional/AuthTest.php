<?php

namespace App\Tests\Functional;

final class AuthTest extends ApiTestCase
{
    public function testRegisterAndLoginSucceeds(): void
    {
        $reg = $this->jsonRequest('POST', '/api/register', [
            'firstName' => 'Ranim',
            'lastName' => 'Test',
            'email' => 'Ranim.User@Example.com',
            'password' => 'SecretPass123!',
        ]);

        self::assertSame(201, $reg['status']);
        self::assertSame('ranim.user@example.com', $reg['data']['user']['email']);
        self::assertArrayNotHasKey('password', $reg['data']['user']);

        $login = $this->jsonRequest('POST', '/auth/login', [
            'email' => 'ranim.user@example.com',
            'password' => 'SecretPass123!',
        ]);

        self::assertSame(200, $login['status']);
        self::assertNotEmpty($login['data']['token']);
        self::assertSame('Ranim', $login['data']['firstname']);
        self::assertSame('Test', $login['data']['lastname']);
        self::assertSame('ranim.user@example.com', $login['data']['email']);
        self::assertContains('ROLE_USER', $login['data']['roles']);
    }

    public function testRegisterRejectsInvalidAndDuplicateInputs(): void
    {
        $badType = $this->jsonRequest('POST', '/api/register', [
            'firstName' => ['nested'],
            'lastName' => 'Test',
            'email' => 'bad@example.com',
            'password' => 'SecretPass123!',
        ]);
        self::assertSame(400, $badType['status']);

        $badEmail = $this->jsonRequest('POST', '/api/register', [
            'firstName' => 'Alice',
            'lastName' => 'Test',
            'email' => 'not-an-email',
            'password' => 'SecretPass123!',
        ]);
        self::assertSame(400, $badEmail['status']);

        $shortPass = $this->jsonRequest('POST', '/api/register', [
            'firstName' => 'Alice',
            'lastName' => 'Test',
            'email' => 'alice@example.com',
            'password' => '12345',
        ]);
        self::assertSame(400, $shortPass['status']);

        $this->registerAndLogin('alice@example.com');

        $duplicate = $this->jsonRequest('POST', '/api/register', [
            'firstName' => 'Alice',
            'lastName' => 'Test',
            'email' => 'ALICE@example.com',
            'password' => 'SecretPass123!',
        ]);
        self::assertSame(409, $duplicate['status']);
    }

    public function testMeAndUserAccessControl(): void
    {
        $userA = $this->registerAndLogin('alice@example.com');
        $userB = $this->registerAndLogin('bob@example.com', 'StrongPass123!', 'Bob', 'Builder');

        $me = $this->jsonRequest('GET', '/api/me', [], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userA['token'],
        ]);
        self::assertSame(200, $me['status']);
        self::assertSame('alice@example.com', $me['data']['email']);

        $collection = $this->jsonRequest('GET', '/api/users', [], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userA['token'],
        ]);
        self::assertSame(403, $collection['status']);

        $otherUser = $this->jsonRequest('GET', '/api/users/' . $userB['id'], [], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userA['token'],
        ]);
        self::assertSame(403, $otherUser['status']);

        $selfUser = $this->jsonRequest('GET', '/api/users/' . $userA['id'], [], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userA['token'],
        ]);
        self::assertSame(200, $selfUser['status']);
        self::assertArrayNotHasKey('password', $selfUser['data']);

        // Non-admin cannot create users via /api/users
        $createAsUser = $this->jsonRequest('POST', '/api/users', [
            'firstName' => 'New',
            'lastName' => 'User',
            'email' => 'newuser@example.com',
            'password' => 'StrongPass123!',
        ], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userA['token'],
        ]);
        self::assertSame(403, $createAsUser['status']);

        // User A cannot patch or delete User B
        $patchOther = $this->jsonRequest('PATCH', '/api/users/' . $userB['id'], [
            'firstName' => 'Hacked',
        ], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userA['token'],
        ], 'application/merge-patch+json');
        self::assertSame(403, $patchOther['status']);

        $deleteOther = $this->jsonRequest('DELETE', '/api/users/' . $userB['id'], [], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userA['token'],
        ]);
        self::assertSame(403, $deleteOther['status']);

        // User A can update their own profile & password
        $patchSelf = $this->jsonRequest('PATCH', '/api/users/' . $userA['id'], [
            'firstName' => 'AliceUpdated',
            'password' => 'NewSecret123!',
        ], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userA['token'],
        ], 'application/merge-patch+json');
        self::assertSame(200, $patchSelf['status']);
        self::assertSame('AliceUpdated', $patchSelf['data']['firstName']);
        self::assertArrayNotHasKey('password', $patchSelf['data']);

        $relogin = $this->jsonRequest('POST', '/auth/login', [
            'email' => 'alice@example.com',
            'password' => 'NewSecret123!',
        ]);
        self::assertSame(200, $relogin['status']);

        // User A can delete their own account
        $deleteSelf = $this->jsonRequest('DELETE', '/api/users/' . $userA['id'], [], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $relogin['data']['token'],
        ]);
        self::assertSame(204, $deleteSelf['status']);
    }
}
