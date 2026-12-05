<?php

namespace App\State;

use ApiPlatform\Metadata\Operation;
use ApiPlatform\State\ProcessorInterface;
use App\Entity\Measurements;
use Symfony\Component\DependencyInjection\Attribute\Autowire;

/**
 * @implements ProcessorInterface<Measurements, Measurements>
 */
final class MeasurementCreateProcessor implements ProcessorInterface
{
    public function __construct(
        #[Autowire(service: 'api_platform.doctrine.orm.state.persist_processor')]
        private readonly ProcessorInterface $persistProcessor,
    ) {
    }

    public function process(mixed $data, Operation $operation, array $uriVariables = [], array $context = []): Measurements
    {
        if ($data instanceof Measurements) {
            $now = new \DateTimeImmutable();
            if ($data->getMeasuredAt() === null) {
                $data->setMeasuredAt($now);
            }
            if ($data->getCreatedAt() === null) {
                $data->setCreatedAt($now);
            }
        }

        return $this->persistProcessor->process($data, $operation, $uriVariables, $context);
    }
}
