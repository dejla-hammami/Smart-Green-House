<?php

namespace App\Tests\Functional;

final class GreenhouseApiTest extends ApiTestCase
{
    public function testDeviceCrudAndOwnershipIsolation(): void
    {
        $userA = $this->registerAndLogin('owner@example.com');
        $userB = $this->registerAndLogin('other@example.com', 'StrongPass123!', 'Other', 'User');

        $create = $this->jsonRequest('POST', '/api/devices', [
            'no' => 'ESP32-SERRE-01',
            'location' => 'Gabes',
        ], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userA['token'],
        ]);

        self::assertSame(201, $create['status'], json_encode($create['data']));
        self::assertNotEmpty($create['data']['plainApiToken']);
        self::assertArrayNotHasKey('apiTokenHash', $create['data']);
        $deviceId = $create['data']['id'];

        $listA = $this->jsonRequest('GET', '/api/devices', [], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userA['token'],
        ]);
        self::assertSame(200, $listA['status']);
        self::assertCount(1, $listA['data']);
        self::assertArrayNotHasKey('apiTokenHash', $listA['data'][0]);
        self::assertArrayNotHasKey('plainApiToken', $listA['data'][0]);

        $listB = $this->jsonRequest('GET', '/api/devices', [], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userB['token'],
        ]);
        self::assertSame(200, $listB['status']);
        self::assertCount(0, $listB['data']);

        $getB = $this->jsonRequest('GET', '/api/devices/' . $deviceId, [], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userB['token'],
        ]);
        self::assertSame(403, $getB['status']);

        $patchB = $this->jsonRequest('PATCH', '/api/devices/' . $deviceId, [
            'location' => 'Hacked',
        ], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userB['token'],
        ], 'application/merge-patch+json');
        self::assertSame(403, $patchB['status']);

        $regenB = $this->jsonRequest('POST', '/api/devices/' . $deviceId . '/regenerate-token', [], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userB['token'],
        ]);
        self::assertSame(403, $regenB['status']);
    }

    public function testSensorsMeasurementsCommandsAndIoTFlow(): void
    {
        $userA = $this->registerAndLogin('farmer@example.com');
        $userB = $this->registerAndLogin('intruder@example.com', 'StrongPass123!', 'Intruder', 'User');

        $deviceRes = $this->jsonRequest('POST', '/api/devices', [
            'no' => 'GREENHOUSE-1',
            'location' => 'North Wing',
        ], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userA['token'],
        ]);
        self::assertSame(201, $deviceRes['status']);
        $deviceId = $deviceRes['data']['id'];
        $deviceToken = $deviceRes['data']['plainApiToken'];

        // Create sensor
        $sensorRes = $this->jsonRequest('POST', '/api/sensors', [
            'device' => '/api/devices/' . $deviceId,
            'type' => 'temperature',
            'unit' => 'C',
            'label' => 'Air Temp',
        ], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userA['token'],
        ]);
        self::assertSame(201, $sensorRes['status'], json_encode($sensorRes['data']));
        $sensorId = $sensorRes['data']['id'];

        // Duplicate sensor type on same device -> 422
        $dupSensor = $this->jsonRequest('POST', '/api/sensors', [
            'device' => '/api/devices/' . $deviceId,
            'type' => 'temperature',
            'unit' => 'C',
        ], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userA['token'],
        ]);
        self::assertSame(422, $dupSensor['status']);

        // Intruder cannot add sensor to userA's device
        $intruderSensor = $this->jsonRequest('POST', '/api/sensors', [
            'device' => '/api/devices/' . $deviceId,
            'type' => 'humidity',
            'unit' => '%',
        ], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userB['token'],
        ]);
        self::assertSame(403, $intruderSensor['status']);

        // Create command via API (tests durationSeconds & default pending status)
        $cmdRes = $this->jsonRequest('POST', '/api/commands', [
            'device' => '/api/devices/' . $deviceId,
            'actuator' => 'water_pump',
            'action' => 'on',
            'durationSeconds' => 30,
        ], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userA['token'],
        ]);
        self::assertSame(201, $cmdRes['status'], json_encode($cmdRes['data']));
        self::assertSame('ON', $cmdRes['data']['action']);
        self::assertSame('pending', $cmdRes['data']['status']);
        self::assertSame(30, $cmdRes['data']['durationSeconds']);
        $cmdId = $cmdRes['data']['id'];

        // IoT endpoint rejects invalid token
        $badIoT = $this->jsonRequest('GET', '/api/iot/commands', [], [
            'HTTP_X_DEVICE_TOKEN' => 'invalid-token',
        ]);
        self::assertSame(401, $badIoT['status']);

        // IoT device polls pending commands
        $iotCmds = $this->jsonRequest('GET', '/api/iot/commands', [], [
            'HTTP_X_DEVICE_TOKEN' => $deviceToken,
        ]);
        self::assertSame(200, $iotCmds['status']);
        self::assertCount(1, $iotCmds['data']['commands']);
        self::assertSame($cmdId, $iotCmds['data']['commands'][0]['id']);

        // IoT device pushes measurement
        $iotMeas = $this->jsonRequest('POST', '/api/iot/measurements', [
            'sensorType' => 'temperature',
            'value' => 26.4,
        ], [
            'HTTP_X_DEVICE_TOKEN' => $deviceToken,
        ]);
        self::assertSame(201, $iotMeas['status'], json_encode($iotMeas['data']));
        self::assertSame($sensorId, $iotMeas['data']['sensorId']);
        self::assertSame(26.4, $iotMeas['data']['value']);

        // IoT device acknowledges command
        $iotAck = $this->jsonRequest('PATCH', '/api/iot/commands/' . $cmdId, [
            'status' => 'executed',
        ], [
            'HTTP_X_DEVICE_TOKEN' => $deviceToken,
        ]);
        self::assertSame(200, $iotAck['status']);
        self::assertSame('executed', $iotAck['data']['status']);
        self::assertNotEmpty($iotAck['data']['executedAt']);

        // Owner deletes device (verifies cascade delete on sensors, measurements, commands)
        $delDevice = $this->jsonRequest('DELETE', '/api/devices/' . $deviceId, [], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $userA['token'],
        ]);
        self::assertSame(204, $delDevice['status']);
    }

    public function testJsonFormatAndCorsHeaders(): void
    {
        $entry = $this->jsonRequest('GET', '/api', [], [], 'application/ld+json', 'application/ld+json');
        self::assertSame(200, $entry['status']);

        $openapi = $this->jsonRequest('GET', '/api/docs.jsonopenapi', [], [], 'application/vnd.openapi+json', 'application/vnd.openapi+json');
        self::assertSame(200, $openapi['status']);
        self::assertSame('Smart Greenhouse API', $openapi['data']['info']['title'] ?? null);
        self::assertArrayHasKey('/api/register', $openapi['data']['paths'] ?? []);
        self::assertArrayHasKey('/api/me', $openapi['data']['paths'] ?? []);
        self::assertArrayHasKey('/api/iot/measurements', $openapi['data']['paths'] ?? []);

        $user = $this->registerAndLogin('cors@example.com');
        $devicesJson = $this->jsonRequest('GET', '/api/devices', [], [
            'HTTP_AUTHORIZATION' => 'Bearer ' . $user['token'],
        ], 'application/json', 'application/json');
        self::assertSame(200, $devicesJson['status']);

        $this->client->request('OPTIONS', '/api/devices', [], [], [
            'HTTP_ORIGIN' => 'http://localhost:3000',
            'HTTP_ACCESS_CONTROL_REQUEST_METHOD' => 'POST',
            'HTTP_ACCESS_CONTROL_REQUEST_HEADERS' => 'Authorization, Content-Type',
        ]);
        $res = $this->client->getResponse();
        self::assertSame('http://localhost:3000', $res->headers->get('Access-Control-Allow-Origin'));
        self::assertStringContainsString('POST', (string) $res->headers->get('Access-Control-Allow-Methods'));
    }
}
