<?php

namespace App\Controller;

use App\Entity\Commands;
use App\Entity\Measurements;
use App\Entity\Sensors;
use App\Repository\CommandsRepository;
use App\Repository\SensorsRepository;
use App\Security\AuthenticatedDevice;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Bundle\FrameworkBundle\Controller\AbstractController;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\Routing\Attribute\Route;
use Symfony\Component\Security\Http\Attribute\IsGranted;

#[Route('/api/iot')]
#[IsGranted('ROLE_DEVICE')]
final class IoTController extends AbstractController
{
    #[Route('/measurements', name: 'iot_post_measurement', methods: ['POST'])]
    public function postMeasurement(
        Request $request,
        SensorsRepository $sensorsRepository,
        EntityManagerInterface $entityManager,
    ): JsonResponse {
        $principal = $this->getUser();
        if (!$principal instanceof AuthenticatedDevice) {
            return new JsonResponse(['error' => 'Unauthorized device'], Response::HTTP_UNAUTHORIZED);
        }

        $device = $principal->getDevice();
        $data = json_decode($request->getContent(), true);
        if (!is_array($data)) {
            return new JsonResponse(['error' => 'Invalid JSON payload'], Response::HTTP_BAD_REQUEST);
        }

        if (!isset($data['value']) || !is_numeric($data['value'])) {
            return new JsonResponse(['error' => 'Numeric value is required'], Response::HTTP_BAD_REQUEST);
        }

        $sensor = null;
        if (isset($data['sensorId']) && is_numeric($data['sensorId'])) {
            $sensor = $sensorsRepository->findOneBy([
                'id' => (int) $data['sensorId'],
                'device' => $device,
            ]);
        } elseif (isset($data['sensorType']) && is_string($data['sensorType'])) {
            $sensor = $sensorsRepository->findOneBy([
                'type' => trim($data['sensorType']),
                'device' => $device,
            ]);
        } else {
            return new JsonResponse(['error' => 'Either sensorId or sensorType is required'], Response::HTTP_BAD_REQUEST);
        }

        if (!$sensor instanceof Sensors) {
            return new JsonResponse(['error' => 'Sensor not found for this device'], Response::HTTP_NOT_FOUND);
        }

        $measuredAt = new \DateTimeImmutable();
        if (isset($data['measuredAt'])) {
            if (!is_string($data['measuredAt'])) {
                return new JsonResponse(['error' => 'measuredAt must be an ISO-8601 datetime string'], Response::HTTP_BAD_REQUEST);
            }
            try {
                $measuredAt = new \DateTimeImmutable($data['measuredAt']);
            } catch (\Exception) {
                return new JsonResponse(['error' => 'Invalid measuredAt datetime format'], Response::HTTP_BAD_REQUEST);
            }
        }

        $measurement = new Measurements();
        $measurement->setSensor($sensor);
        $measurement->setValue((float) $data['value']);
        $measurement->setMeasuredAt($measuredAt);

        $entityManager->persist($measurement);
        $entityManager->flush();

        return new JsonResponse([
            'id' => $measurement->getId(),
            'sensorId' => $sensor->getId(),
            'sensorType' => $sensor->getType(),
            'value' => $measurement->getValue(),
            'measuredAt' => $measurement->getMeasuredAt()?->format(\DateTimeInterface::ATOM),
            'createdAt' => $measurement->getCreatedAt()?->format(\DateTimeInterface::ATOM),
        ], Response::HTTP_CREATED);
    }

    #[Route('/commands', name: 'iot_get_commands', methods: ['GET'])]
    public function getPendingCommands(CommandsRepository $commandsRepository): JsonResponse
    {
        $principal = $this->getUser();
        if (!$principal instanceof AuthenticatedDevice) {
            return new JsonResponse(['error' => 'Unauthorized device'], Response::HTTP_UNAUTHORIZED);
        }

        $device = $principal->getDevice();
        $commands = $commandsRepository->findBy(
            ['device' => $device, 'status' => Commands::STATUS_PENDING],
            ['createdAt' => 'ASC']
        );

        $items = array_map(static fn (Commands $cmd): array => [
            'id' => $cmd->getId(),
            'actuator' => $cmd->getActuator(),
            'action' => $cmd->getAction(),
            'durationSeconds' => $cmd->getDurationSeconds(),
            'status' => $cmd->getStatus(),
            'createdAt' => $cmd->getCreatedAt()?->format(\DateTimeInterface::ATOM),
        ], $commands);

        return new JsonResponse(['commands' => $items]);
    }

    #[Route('/commands/{id}', name: 'iot_ack_command', methods: ['PATCH'])]
    public function acknowledgeCommand(
        int $id,
        Request $request,
        CommandsRepository $commandsRepository,
        EntityManagerInterface $entityManager,
    ): JsonResponse {
        $principal = $this->getUser();
        if (!$principal instanceof AuthenticatedDevice) {
            return new JsonResponse(['error' => 'Unauthorized device'], Response::HTTP_UNAUTHORIZED);
        }

        $device = $principal->getDevice();
        $command = $commandsRepository->findOneBy(['id' => $id, 'device' => $device]);
        if (!$command instanceof Commands) {
            return new JsonResponse(['error' => 'Command not found for this device'], Response::HTTP_NOT_FOUND);
        }

        $data = json_decode($request->getContent(), true);
        if (!is_array($data) || !isset($data['status']) || !is_string($data['status'])) {
            return new JsonResponse(['error' => 'Valid status string is required'], Response::HTTP_BAD_REQUEST);
        }

        $allowed = [Commands::STATUS_SENT, Commands::STATUS_EXECUTED, Commands::STATUS_FAILED];
        if (!in_array($data['status'], $allowed, true)) {
            return new JsonResponse([
                'error' => 'Invalid status. Allowed values: ' . implode(', ', $allowed),
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $command->setStatus($data['status']);
        if ($data['status'] === Commands::STATUS_EXECUTED && $command->getExecutedAt() === null) {
            $command->setExecutedAt(new \DateTimeImmutable());
        }

        $entityManager->flush();

        return new JsonResponse([
            'id' => $command->getId(),
            'status' => $command->getStatus(),
            'executedAt' => $command->getExecutedAt()?->format(\DateTimeInterface::ATOM),
        ]);
    }
}
