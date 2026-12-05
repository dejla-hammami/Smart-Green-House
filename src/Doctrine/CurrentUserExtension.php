<?php

namespace App\Doctrine;

use ApiPlatform\Doctrine\Orm\Extension\QueryCollectionExtensionInterface;
use ApiPlatform\Doctrine\Orm\Util\QueryNameGeneratorInterface;
use ApiPlatform\Metadata\Operation;
use App\Entity\Commands;
use App\Entity\Device;
use App\Entity\Measurements;
use App\Entity\Sensors;
use App\Entity\User;
use Doctrine\ORM\QueryBuilder;
use Symfony\Bundle\SecurityBundle\Security;

final class CurrentUserExtension implements QueryCollectionExtensionInterface
{
    public function __construct(private readonly Security $security)
    {
    }

    public function applyToCollection(
        QueryBuilder $queryBuilder,
        QueryNameGeneratorInterface $queryNameGenerator,
        string $resourceClass,
        ?Operation $operation = null,
        array $context = []
    ): void {
        if (!in_array($resourceClass, [Device::class, Sensors::class, Measurements::class, Commands::class], true)) {
            return;
        }

        if ($this->security->isGranted('ROLE_ADMIN')) {
            return;
        }

        $user = $this->security->getUser();
        if (!$user instanceof User) {
            $queryBuilder->andWhere('1 = 0');
            return;
        }

        $rootAlias = $queryBuilder->getRootAliases()[0];
        $paramName = $queryNameGenerator->generateParameterName('current_user');

        if ($resourceClass === Device::class) {
            $queryBuilder
                ->andWhere(sprintf('%s.owner = :%s', $rootAlias, $paramName))
                ->setParameter($paramName, $user);

            return;
        }

        if ($resourceClass === Sensors::class || $resourceClass === Commands::class) {
            $deviceAlias = $queryNameGenerator->generateJoinAlias('device');
            $queryBuilder
                ->innerJoin(sprintf('%s.device', $rootAlias), $deviceAlias)
                ->andWhere(sprintf('%s.owner = :%s', $deviceAlias, $paramName))
                ->setParameter($paramName, $user);

            return;
        }

        if ($resourceClass === Measurements::class) {
            $sensorAlias = $queryNameGenerator->generateJoinAlias('sensor');
            $deviceAlias = $queryNameGenerator->generateJoinAlias('device');
            $queryBuilder
                ->innerJoin(sprintf('%s.sensor', $rootAlias), $sensorAlias)
                ->innerJoin(sprintf('%s.device', $sensorAlias), $deviceAlias)
                ->andWhere(sprintf('%s.owner = :%s', $deviceAlias, $paramName))
                ->setParameter($paramName, $user);
        }
    }
}
