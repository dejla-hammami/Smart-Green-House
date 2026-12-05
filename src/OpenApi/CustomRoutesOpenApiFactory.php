<?php

namespace App\OpenApi;

use ApiPlatform\OpenApi\Factory\OpenApiFactoryInterface;
use ApiPlatform\OpenApi\Model\MediaType;
use ApiPlatform\OpenApi\Model\Operation;
use ApiPlatform\OpenApi\Model\Parameter;
use ApiPlatform\OpenApi\Model\PathItem;
use ApiPlatform\OpenApi\Model\RequestBody;
use ApiPlatform\OpenApi\Model\Response;
use ApiPlatform\OpenApi\OpenApi;
use Symfony\Component\DependencyInjection\Attribute\AsDecorator;

#[AsDecorator(decorates: 'api_platform.openapi.factory')]
final class CustomRoutesOpenApiFactory implements OpenApiFactoryInterface
{
    public function __construct(private readonly OpenApiFactoryInterface $decorated)
    {
    }

    public function __invoke(array $context = []): OpenApi
    {
        $openApi = ($this->decorated)($context);
        $paths = $openApi->getPaths();

        $paths->addPath('/api/register', new PathItem(
            post: new Operation(
                operationId: 'postApiRegister',
                tags: ['Auth'],
                responses: [
                    '201' => new Response(description: 'User registered successfully'),
                    '400' => new Response(description: 'Invalid JSON or validation error'),
                    '409' => new Response(description: 'Email already registered'),
                ],
                summary: 'Register a new user account.',
                requestBody: new RequestBody(
                    description: 'User registration payload',
                    content: new \ArrayObject([
                        'application/json' => new MediaType(
                            schema: new \ArrayObject([
                                'type' => 'object',
                                'required' => ['firstName', 'lastName', 'email', 'password'],
                                'properties' => [
                                    'firstName' => ['type' => 'string', 'example' => 'Ranim'],
                                    'lastName' => ['type' => 'string', 'example' => 'Test'],
                                    'email' => ['type' => 'string', 'format' => 'email', 'example' => 'ranim2@example.com'],
                                    'password' => ['type' => 'string', 'minLength' => 8, 'example' => 'Password123!'],
                                ],
                            ])
                        ),
                    ]),
                    required: true,
                ),
                security: [],
            )
        ));

        $paths->addPath('/api/me', new PathItem(
            get: new Operation(
                operationId: 'getApiMe',
                tags: ['User'],
                responses: [
                    '200' => new Response(description: 'Current authenticated user'),
                    '401' => new Response(description: 'Unauthorized'),
                ],
                summary: 'Retrieve the currently authenticated user profile.',
                security: [['JWT' => []]],
            )
        ));

        $paths->addPath('/api/devices/{id}/regenerate-token', new PathItem(
            post: new Operation(
                operationId: 'postDeviceRegenerateToken',
                tags: ['Device'],
                responses: [
                    '200' => new Response(description: 'New plainApiToken generated'),
                    '403' => new Response(description: 'Access denied'),
                    '404' => new Response(description: 'Device not found'),
                ],
                summary: 'Regenerate the IoT API token for a device.',
                parameters: [
                    new Parameter(name: 'id', in: 'path', description: 'Device ID', required: true, schema: ['type' => 'integer']),
                ],
                security: [['JWT' => []]],
            )
        ));

        $deviceTokenHeader = new Parameter(
            name: 'X-Device-Token',
            in: 'header',
            description: 'Plain IoT device API token',
            required: true,
            schema: ['type' => 'string']
        );

        $paths->addPath('/api/iot/measurements', new PathItem(
            post: new Operation(
                operationId: 'postIoTMeasurement',
                tags: ['IoT Device'],
                responses: [
                    '201' => new Response(description: 'Measurement recorded'),
                    '401' => new Response(description: 'Invalid device token'),
                    '404' => new Response(description: 'Sensor not found for this device'),
                ],
                summary: 'Submit a sensor measurement from an IoT device.',
                parameters: [$deviceTokenHeader],
                requestBody: new RequestBody(
                    description: 'Measurement payload',
                    content: new \ArrayObject([
                        'application/json' => new MediaType(
                            schema: new \ArrayObject([
                                'type' => 'object',
                                'required' => ['value'],
                                'properties' => [
                                    'sensorType' => ['type' => 'string', 'example' => 'temperature'],
                                    'sensorId' => ['type' => 'integer', 'example' => 1],
                                    'value' => ['type' => 'number', 'example' => 25.4],
                                    'measuredAt' => ['type' => 'string', 'format' => 'date-time'],
                                ],
                            ])
                        ),
                    ]),
                    required: true,
                ),
                security: [],
            )
        ));

        $paths->addPath('/api/iot/commands', new PathItem(
            get: new Operation(
                operationId: 'getIoTCommands',
                tags: ['IoT Device'],
                responses: [
                    '200' => new Response(description: 'List of pending commands'),
                    '401' => new Response(description: 'Invalid device token'),
                ],
                summary: 'Poll pending commands for the authenticated IoT device.',
                parameters: [$deviceTokenHeader],
                security: [],
            )
        ));

        $paths->addPath('/api/iot/commands/{id}', new PathItem(
            patch: new Operation(
                operationId: 'patchIoTCommand',
                tags: ['IoT Device'],
                responses: [
                    '200' => new Response(description: 'Command status updated'),
                    '401' => new Response(description: 'Invalid device token'),
                    '404' => new Response(description: 'Command not found for this device'),
                ],
                summary: 'Update command execution status from an IoT device.',
                parameters: [
                    $deviceTokenHeader,
                    new Parameter(name: 'id', in: 'path', description: 'Command ID', required: true, schema: ['type' => 'integer']),
                ],
                requestBody: new RequestBody(
                    description: 'Status update payload',
                    content: new \ArrayObject([
                        'application/json' => new MediaType(
                            schema: new \ArrayObject([
                                'type' => 'object',
                                'required' => ['status'],
                                'properties' => [
                                    'status' => ['type' => 'string', 'enum' => ['sent', 'executed', 'failed'], 'example' => 'executed'],
                                ],
                            ])
                        ),
                    ]),
                    required: true,
                ),
                security: [],
            )
        ));

        return $openApi;
    }
}
