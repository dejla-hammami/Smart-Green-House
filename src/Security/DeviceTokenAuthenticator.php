<?php

namespace App\Security;

use App\Repository\DeviceRepository;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\Security\Core\Authentication\Token\TokenInterface;
use Symfony\Component\Security\Core\Exception\AuthenticationException;
use Symfony\Component\Security\Core\Exception\CustomUserMessageAuthenticationException;
use Symfony\Component\Security\Http\Authenticator\AbstractAuthenticator;
use Symfony\Component\Security\Http\Authenticator\Passport\Badge\UserBadge;
use Symfony\Component\Security\Http\Authenticator\Passport\Passport;
use Symfony\Component\Security\Http\Authenticator\Passport\SelfValidatingPassport;

final class DeviceTokenAuthenticator extends AbstractAuthenticator
{
    public function __construct(
        private readonly DeviceRepository $deviceRepository,
        private readonly EntityManagerInterface $entityManager,
    ) {
    }

    public function supports(Request $request): ?bool
    {
        return str_starts_with($request->getPathInfo(), '/api/iot');
    }

    public function authenticate(Request $request): Passport
    {
        $token = $request->headers->get('X-Device-Token');
        if ($token === null || trim($token) === '') {
            $authHeader = $request->headers->get('Authorization', '');
            if (preg_match('/^Bearer\s+(.+)$/i', $authHeader, $matches)) {
                $token = $matches[1];
            }
        }

        if ($token === null || trim($token) === '') {
            throw new CustomUserMessageAuthenticationException('Missing device API token.');
        }

        $tokenHash = hash('sha256', trim($token));
        $device = $this->deviceRepository->findOneBy(['apiTokenHash' => $tokenHash]);

        if ($device === null) {
            throw new CustomUserMessageAuthenticationException('Invalid device API token.');
        }

        if (!$device->isActive()) {
            throw new CustomUserMessageAuthenticationException('Device is inactive.');
        }

        return new SelfValidatingPassport(
            new UserBadge((string) $device->getId(), static fn (): AuthenticatedDevice => new AuthenticatedDevice($device))
        );
    }

    public function onAuthenticationSuccess(Request $request, TokenInterface $token, string $firewallName): ?Response
    {
        $user = $token->getUser();
        if ($user instanceof AuthenticatedDevice) {
            $user->getDevice()->setLastSeenAt(new \DateTimeImmutable());
            $this->entityManager->flush();
        }

        return null;
    }

    public function onAuthenticationFailure(Request $request, AuthenticationException $exception): ?Response
    {
        return new JsonResponse([
            'code' => Response::HTTP_UNAUTHORIZED,
            'message' => $exception->getMessageKey(),
        ], Response::HTTP_UNAUTHORIZED);
    }
}
