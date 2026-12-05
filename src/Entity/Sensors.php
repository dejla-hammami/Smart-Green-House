<?php

namespace App\Entity;

use ApiPlatform\Metadata\ApiResource;
use ApiPlatform\Metadata\Delete;
use ApiPlatform\Metadata\Get;
use ApiPlatform\Metadata\GetCollection;
use ApiPlatform\Metadata\Patch;
use ApiPlatform\Metadata\Post;
use App\Repository\SensorsRepository;
use Doctrine\Common\Collections\ArrayCollection;
use Doctrine\Common\Collections\Collection;
use Doctrine\ORM\Mapping as ORM;
use Symfony\Bridge\Doctrine\Validator\Constraints\UniqueEntity;
use Symfony\Component\Serializer\Attribute\Groups;
use Symfony\Component\Validator\Constraints as Assert;

#[ApiResource(
    operations: [
        new Get(security: "is_granted('ROLE_ADMIN') or object.getDevice().getOwner() == user"),
        new GetCollection(),
        new Post(securityPostDenormalize: "is_granted('ROLE_ADMIN') or (object.getDevice() != null and object.getDevice().getOwner() == user)"),
        new Patch(
            security: "is_granted('ROLE_ADMIN') or object.getDevice().getOwner() == user",
            securityPostDenormalize: "is_granted('ROLE_ADMIN') or (object.getDevice() != null and object.getDevice().getOwner() == user)"
        ),
        new Delete(security: "is_granted('ROLE_ADMIN') or object.getDevice().getOwner() == user"),
    ],
    normalizationContext: ['groups' => ['sensor:read']],
    denormalizationContext: ['groups' => ['sensor:write']],
)]
#[ORM\Entity(repositoryClass: SensorsRepository::class)]
#[ORM\UniqueConstraint(name: 'unique_device_sensor_type', columns: ['device_id', 'type'])]
#[UniqueEntity(fields: ['device', 'type'], message: 'This sensor type already exists on this device.')]
class Sensors
{
    #[ORM\Id]
    #[ORM\GeneratedValue]
    #[ORM\Column]
    #[Groups(['sensor:read'])]
    private ?int $id = null;

    #[ORM\ManyToOne(targetEntity: Device::class, inversedBy: 'sensors')]
    #[ORM\JoinColumn(name: 'device_id', referencedColumnName: 'id', nullable: false, onDelete: 'CASCADE')]
    #[Assert\NotNull(message: 'Device is required.')]
    #[Groups(['sensor:read', 'sensor:write'])]
    private ?Device $device = null;

    #[ORM\Column(length: 30)]
    #[Assert\NotBlank(message: 'Sensor type is required.')]
    #[Assert\Length(max: 30)]
    #[Groups(['sensor:read', 'sensor:write'])]
    private ?string $type = null;

    #[ORM\Column(length: 10)]
    #[Assert\NotBlank(message: 'Sensor unit is required.')]
    #[Assert\Length(max: 10)]
    #[Groups(['sensor:read', 'sensor:write'])]
    private ?string $unit = null;

    #[ORM\Column(length: 100, nullable: true)]
    #[Assert\Length(max: 100)]
    #[Groups(['sensor:read', 'sensor:write'])]
    private ?string $label = null;

    /**
     * @var Collection<int, Measurements>
     */
    #[ORM\OneToMany(targetEntity: Measurements::class, mappedBy: 'sensor', orphanRemoval: true)]
    #[Groups(['sensor:read'])]
    private Collection $measurements;

    public function __construct()
    {
        $this->measurements = new ArrayCollection();
    }

    public function getId(): ?int
    {
        return $this->id;
    }

    public function getDevice(): ?Device
    {
        return $this->device;
    }

    public function setDevice(?Device $device): static
    {
        $this->device = $device;
        return $this;
    }

    public function getType(): ?string
    {
        return $this->type;
    }

    public function setType(string $type): static
    {
        $this->type = trim($type);
        return $this;
    }

    public function getUnit(): ?string
    {
        return $this->unit;
    }

    public function setUnit(string $unit): static
    {
        $this->unit = trim($unit);
        return $this;
    }

    public function getLabel(): ?string
    {
        return $this->label;
    }

    public function setLabel(?string $label): static
    {
        $this->label = $label !== null ? trim($label) : null;
        return $this;
    }

    /**
     * @return Collection<int, Measurements>
     */
    public function getMeasurements(): Collection
    {
        return $this->measurements;
    }

    public function addMeasurement(Measurements $measurement): static
    {
        if (!$this->measurements->contains($measurement)) {
            $this->measurements->add($measurement);
            $measurement->setSensor($this);
        }

        return $this;
    }

    public function removeMeasurement(Measurements $measurement): static
    {
        if ($this->measurements->removeElement($measurement)) {
            if ($measurement->getSensor() === $this) {
                $measurement->setSensor(null);
            }
        }

        return $this;
    }
}
