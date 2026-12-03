<?php

namespace App\Entity;


use App\Repository\UserRepository;
use Doctrine\Common\Collections\ArrayCollection;
use Doctrine\Common\Collections\Collection;
use Doctrine\ORM\Mapping as ORM;

use ApiPlatform\Metadata\ApiResource;
use Symfony\Component\Security\Core\User\UserInterface;
use Symfony\Component\Security\Core\User\PasswordAuthenticatedUserInterface;


#[ORM\Entity(repositoryClass: UserRepository::class)]
#[ORM\Table(name: '`user`')]
#[ApiResource]

class User implements UserInterface, PasswordAuthenticatedUserInterface{
    #[ORM\Id]
    #[ORM\GeneratedValue]
    #[ORM\Column]
    private ?int $id = null;

    #[ORM\Column(length: 255, nullable: true)]
    private ?string $firstName = null;

    #[ORM\Column(length: 255, nullable: true)]
    private ?string $lastName = null;

    #[ORM\Column(length: 255)]
    private ?string $email = null;

    #[ORM\Column(length: 255)]
    private ?string $password = null;

    /**
     * @var Collection<int, Device>
     */
    #[ORM\OneToMany(targetEntity: Device::class, mappedBy: 'owner')]
    private Collection $devices;

    /**
     * @var Collection<int, Commands>
     */
    #[ORM\OneToMany(targetEntity: Commands::class, mappedBy: 'createdBy')]
    private Collection $commands;

    public function __construct()
    {
        $this->devices = new ArrayCollection();
        $this->commands = new ArrayCollection();
    }

    public function getId(): ?int
    {
        return $this->id;
    }

    public function getFirstName(): ?string
    {
        return $this->firstName;
    }

    public function setFirstName(?string $firstName): static
    {
        $this->firstName = $firstName;

        return $this;
    }

    public function getLastName(): ?string
    {
        return $this->lastName;
    }

    public function setLastName(?string $lastName): static
    {
        $this->lastName = $lastName;

        return $this;
    }

    public function getEmail(): ?string
    {
        return $this->email;
    }

    public function setEmail(string $email): static
    {
        $this->email = $email;

        return $this;
    }

    public function getPassword(): ?string
    {
        return $this->password;
    }

    public function setPassword(string $password): static
    {
        $this->password = $password;

        return $this;
    }
    public function getUserIdentifier(): string
{
    return (string) $this->email;
}

public function getRoles(): array
{
    return ['ROLE_USER'];
}

public function eraseCredentials(): void
{
}

/**
 * @return Collection<int, Device>
 */
public function getDevices(): Collection
{
    return $this->devices;
}

public function addDevice(Device $device): static
{
    if (!$this->devices->contains($device)) {
        $this->devices->add($device);
        $device->setOwner($this);
    }

    return $this;
}

public function removeDevice(Device $device): static
{
    if ($this->devices->removeElement($device)) {
        // set the owning side to null (unless already changed)
        if ($device->getOwner() === $this) {
            $device->setOwner(null);
        }
    }

    return $this;
}

/**
 * @return Collection<int, Commands>
 */
public function getCommands(): Collection
{
    return $this->commands;
}

public function addCommand(Commands $command): static
{
    if (!$this->commands->contains($command)) {
        $this->commands->add($command);
        $command->setCreatedBy($this);
    }

    return $this;
}

public function removeCommand(Commands $command): static
{
    if ($this->commands->removeElement($command)) {
        // set the owning side to null (unless already changed)
        if ($command->getCreatedBy() === $this) {
            $command->setCreatedBy(null);
        }
    }

    return $this;
}
}
