<?php

namespace App\State;

use ApiPlatform\Metadata\Operation;
use ApiPlatform\State\ProcessorInterface;
use App\Entity\Device;
use App\Entity\User;
use Symfony\Bundle\SecurityBundle\Security;
use Symfony\Component\DependencyInjection\Attribute\Autowire;

/**
 * @implements ProcessorInterface<Device, Device>
 */
final class DeviceCreateProcessor implements ProcessorInterface
{
    public function __construct(
        #[Autowire(service: 'api_platform.doctrine.orm.state.persist_processor')]
        private readonly ProcessorInterface $persistProcessor,
        private readonly Security $security,
    ) {
    }

    public function process(mixed $data, Operation $operation, array $uriVariables = [], array $context = []): Device
    {
        if ($data instanceof Device) {
            $user = $this->security->getUser();
            if ($user instanceof User && ($data->getOwner() === null || !$this->security->isGranted('ROLE_ADMIN'))) {
                $data->setOwner($user);
            }

            if ($data->getCreatedAt() === null) {
                $data->setCreatedAt(new \DateTimeImmutable());
            }

            $plainToken = bin2hex(random_bytes(32));
            $data->setApiTokenHash(hash('sha256', $plainToken));
            $data->setPlainApiToken($plainToken);
        }

        return $this->persistProcessor->process($data, $operation, $uriVariables, $context);
    }
}
