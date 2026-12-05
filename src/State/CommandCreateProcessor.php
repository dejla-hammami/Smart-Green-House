<?php

namespace App\State;

use ApiPlatform\Metadata\Operation;
use ApiPlatform\State\ProcessorInterface;
use App\Entity\Commands;
use App\Entity\User;
use Symfony\Bundle\SecurityBundle\Security;
use Symfony\Component\DependencyInjection\Attribute\Autowire;

/**
 * @implements ProcessorInterface<Commands, Commands>
 */
final class CommandCreateProcessor implements ProcessorInterface
{
    public function __construct(
        #[Autowire(service: 'api_platform.doctrine.orm.state.persist_processor')]
        private readonly ProcessorInterface $persistProcessor,
        private readonly Security $security,
    ) {
    }

    public function process(mixed $data, Operation $operation, array $uriVariables = [], array $context = []): Commands
    {
        if ($data instanceof Commands) {
            $user = $this->security->getUser();
            if ($user instanceof User) {
                $data->setCreatedBy($user);
            }

            if ($data->getStatus() === null) {
                $data->setStatus(Commands::STATUS_PENDING);
            }

            if ($data->getCreatedAt() === null) {
                $data->setCreatedAt(new \DateTimeImmutable());
            }
        }

        return $this->persistProcessor->process($data, $operation, $uriVariables, $context);
    }
}
