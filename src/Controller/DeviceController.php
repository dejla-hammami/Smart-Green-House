<?php

namespace App\Controller;

use App\Entity\Device;
use App\Entity\User;
use App\Repository\DeviceRepository;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Bundle\FrameworkBundle\Controller\AbstractController;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\Routing\Attribute\Route;
use Symfony\Component\Security\Http\Attribute\IsGranted;

final class DeviceController extends AbstractController
{
    #[Route('/api/devices/{id}/regenerate-token', name: 'app_device_regenerate_token', methods: ['POST'])]
    #[IsGranted('IS_AUTHENTICATED_FULLY')]
    public function regenerateToken(
        int $id,
        DeviceRepository $deviceRepository,
        EntityManagerInterface $entityManager,
    ): JsonResponse {
        $device = $deviceRepository->find($id);
        if (!$device instanceof Device) {
            return new JsonResponse(['error' => 'Device not found'], Response::HTTP_NOT_FOUND);
        }

        $user = $this->getUser();
        if (!$this->isGranted('ROLE_ADMIN') && (!$user instanceof User || $device->getOwner() !== $user)) {
            return new JsonResponse(['error' => 'Access denied'], Response::HTTP_FORBIDDEN);
        }

        $plainToken = bin2hex(random_bytes(32));
        $device->setApiTokenHash(hash('sha256', $plainToken));
        $entityManager->flush();

        return new JsonResponse([
            'id' => $device->getId(),
            'plainApiToken' => $plainToken,
        ]);
    }
}
