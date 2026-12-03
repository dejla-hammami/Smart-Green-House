<?php

declare(strict_types=1);

namespace App\Tests\Entity;

use App\Entity\Commands;
use App\Entity\Device;
use App\Entity\User;
use PHPUnit\Framework\TestCase;

/**
 * Tests unitaires de l'entité User (aucune base de données nécessaire).
 */
final class UserTest extends TestCase
{
    public function testValeursParDefaut(): void
    {
        $user = new User();

        self::assertNull($user->getId(), 'Un utilisateur non persisté n\'a pas d\'identifiant');
        self::assertNull($user->getFirstName());
        self::assertNull($user->getLastName());
        self::assertNull($user->getEmail());
        self::assertNull($user->getPassword());
        self::assertSame(['ROLE_USER'], $user->getRoles(), 'Un utilisateur standard a ROLE_USER');
        self::assertSame('', $user->getUserIdentifier(), 'L\'identifiant est l\'e-mail (vide avant renseignement)');
        self::assertCount(0, $user->getDevices(), 'Aucun appareil au départ');
        self::assertCount(0, $user->getCommands(), 'Aucune commande au départ');
    }

    public function testSettersRetournentToujoursLInstanceCourante(): void
    {
        $user = new User();

        self::assertSame($user, $user->setFirstName('Amel'));
        self::assertSame($user, $user->setLastName('Trabelsi'));
        self::assertSame($user, $user->setEmail('amel@example.com'));
        self::assertSame($user, $user->setPassword('hash-de-test'));

        self::assertSame('Amel', $user->getFirstName());
        self::assertSame('Trabelsi', $user->getLastName());
        self::assertSame('amel@example.com', $user->getEmail());
        self::assertSame('amel@example.com', $user->getUserIdentifier());
        self::assertSame('hash-de-test', $user->getPassword());
    }

    public function testEraseCredentialsEstSansEffet(): void
    {
        $user = (new User())->setPassword('hash-de-test');

        $user->eraseCredentials();

        self::assertSame('hash-de-test', $user->getPassword(), 'eraseCredentials ne doit pas effacer le hash stocké');
    }

    public function testAddDeviceLieBidirectionnellement(): void
    {
        $user = new User();
        $device = new Device();

        $user->addDevice($device);

        self::assertTrue($user->getDevices()->contains($device), 'L\'appareil est dans la collection de l\'utilisateur');
        self::assertSame($user, $device->getOwner(), 'Le propriétaire est renseigné côté appareil (relation inverse)');

        // Ajouter deux fois ne doit pas dupliquer
        $user->addDevice($device);
        self::assertCount(1, $user->getDevices());
    }

    public function testRemoveDeviceRomptLaRelation(): void
    {
        $user = new User();
        $device = new Device();
        $user->addDevice($device);

        $user->removeDevice($device);

        self::assertCount(0, $user->getDevices());
        self::assertNull($device->getOwner(), 'Le propriétaire est mis à null côté appareil');
    }

    public function testAddCommandLieBidirectionnellement(): void
    {
        $user = new User();
        $command = new Commands();

        $user->addCommand($command);

        self::assertTrue($user->getCommands()->contains($command));
        self::assertSame($user, $command->getCreatedBy());

        $user->removeCommand($command);
        self::assertCount(0, $user->getCommands());
        self::assertNull($command->getCreatedBy());
    }
}
