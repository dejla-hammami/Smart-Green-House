<?php

namespace App\Entity;

use ApiPlatform\Metadata\ApiResource;
use ApiPlatform\Metadata\Delete;
use ApiPlatform\Metadata\Get;
use ApiPlatform\Metadata\GetCollection;
use ApiPlatform\Metadata\Patch;
use ApiPlatform\Metadata\Post;
use App\Repository\MeasurementsRepository;
use App\State\MeasurementCreateProcessor;
use Doctrine\ORM\Mapping as ORM;
use Symfony\Component\Serializer\Attribute\Groups;
use Symfony\Component\Validator\Constraints as Assert;

#[ApiResource(
    operations: [
        new Get(security: "is_granted('ROLE_ADMIN') or object.getSensor().getDevice().getOwner() == user"),
        new GetCollection(),
        new Post(
            securityPostDenormalize: "is_granted('ROLE_ADMIN') or (object.getSensor() != null and object.getSensor().getDevice().getOwner() == user)",
            processor: MeasurementCreateProcessor::class
        ),
        new Patch(
            security: "is_granted('ROLE_ADMIN') or object.getSensor().getDevice().getOwner() == user",
            securityPostDenormalize: "is_granted('ROLE_ADMIN') or (object.getSensor() != null and object.getSensor().getDevice().getOwner() == user)"
        ),
        new Delete(security: "is_granted('ROLE_ADMIN') or object.getSensor().getDevice().getOwner() == user"),
    ],
    normalizationContext: ['groups' => ['measurement:read']],
    denormalizationContext: ['groups' => ['measurement:write']],
)]
#[ORM\Entity(repositoryClass: MeasurementsRepository::class)]
class Measurements
{
    #[ORM\Id]
    #[ORM\GeneratedValue]
    #[ORM\Column]
    #[Groups(['measurement:read'])]
    private ?int $id = null;

    #[ORM\ManyToOne(inversedBy: 'measurements')]
    #[ORM\JoinColumn(nullable: false, onDelete: 'CASCADE')]
    #[Assert\NotNull(message: 'Sensor is required.')]
    #[Groups(['measurement:read', 'measurement:write'])]
    private ?Sensors $sensor = null;

    #[ORM\Column]
    #[Assert\NotNull(message: 'Measurement value is required.')]
    #[Groups(['measurement:read', 'measurement:write'])]
    private ?float $value = null;

    #[ORM\Column]
    #[Assert\NotNull(message: 'Measurement timestamp is required.')]
    #[Groups(['measurement:read', 'measurement:write'])]
    private ?\DateTimeImmutable $measuredAt = null;

    #[ORM\Column]
    #[Groups(['measurement:read'])]
    private ?\DateTimeImmutable $createdAt = null;

    public function __construct()
    {
        $now = new \DateTimeImmutable();
        $this->measuredAt = $now;
        $this->createdAt = $now;
    }

    public function getId(): ?int
    {
        return $this->id;
    }

    public function getSensor(): ?Sensors
    {
        return $this->sensor;
    }

    public function setSensor(?Sensors $sensor): static
    {
        $this->sensor = $sensor;

        return $this;
    }

    public function getValue(): ?float
    {
        return $this->value;
    }

    public function setValue(float $value): static
    {
        $this->value = $value;

        return $this;
    }

    public function getMeasuredAt(): ?\DateTimeImmutable
    {
        return $this->measuredAt;
    }

    public function setMeasuredAt(\DateTimeImmutable $measuredAt): static
    {
        $this->measuredAt = $measuredAt;

        return $this;
    }

    public function getCreatedAt(): ?\DateTimeImmutable
    {
        return $this->createdAt;
    }

    public function setCreatedAt(\DateTimeImmutable $createdAt): static
    {
        $this->createdAt = $createdAt;

        return $this;
    }
}
