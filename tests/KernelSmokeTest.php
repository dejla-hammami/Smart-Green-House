<?php

declare(strict_types=1);

namespace App\Tests;

use App\Kernel;
use Symfony\Bundle\FrameworkBundle\Test\KernelTestCase;

/**
 * Test de fumée : le noyau Symfony doit pouvoir démarrer en environnement "test"
 * sans base de données. Il détecte les erreurs de configuration (services manquants,
 * YAML invalide, variable d'environnement absente...).
 */
final class KernelSmokeTest extends KernelTestCase
{
    public function testLeNoyauDemarre(): void
    {
        self::bootKernel();

        self::assertInstanceOf(Kernel::class, self::$kernel);
    }

    public function testLesServicesEssentielsExistent(): void
    {
        self::bootKernel();

        $container = self::getContainer();

        self::assertTrue($container->has('doctrine'), 'Le service Doctrine doit être enregistré');
        self::assertTrue($container->has('router'), 'Le routeur doit être enregistré');
        self::assertTrue($container->has('validator'), 'Le validateur doit être enregistré');
        self::assertNotNull(self::$kernel->getBundle('FrameworkBundle'), 'FrameworkBundle doit être chargé');
        self::assertNotNull(self::$kernel->getBundle('SecurityBundle'), 'SecurityBundle doit être chargé');
        self::assertNotNull(self::$kernel->getBundle('ApiPlatformBundle'), 'ApiPlatformBundle doit être chargé');
        self::assertNotNull(self::$kernel->getBundle('LexikJWTAuthenticationBundle'), 'LexikJWTAuthenticationBundle doit être chargé');
    }
}
