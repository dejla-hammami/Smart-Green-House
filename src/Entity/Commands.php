<?php

namespace App\Entity;

use ApiPlatform\Metadata\ApiResource;
use ApiPlatform\Metadata\Delete;
use ApiPlatform\Metadata\Get;
use ApiPlatform\Metadata\GetCollection;
use ApiPlatform\Metadata\Patch;
use ApiPlatform\Metadata\Post;
use App\Repository\CommandsRepository;
use App\State\CommandCreateProcessor;
use Doctrine\ORM\Mapping as ORM;
use Symfony\Component\Serializer\Attribute\Groups;
use Symfony\Component\Validator\Constraints as Assert;

#[ApiResource(
    operations: [
        new Get(security: "is_granted('ROLE_ADMIN') or object.getDevice().getOwner() == user"),
        new GetCollection(),
        new Post(
            denormalizationContext: ['groups' => ['command:write']],
            securityPostDenormalize: "is_granted('ROLE_ADMIN') or (object.getDevice() != null and object.getDevice().getOwner() == user)",
            processor: CommandCreateProcessor::class
        ),
        new Patch(
            denormalizationContext: ['groups' => ['command:write', 'command:update']],
            security: "is_granted('ROLE_ADMIN') or object.getDevice().getOwner() == user",
            securityPostDenormalize: "is_granted('ROLE_ADMIN') or (object.getDevice() != null and object.getDevice().getOwner() == user)"
        ),
        new Delete(security: "is_granted('ROLE_ADMIN') or object.getDevice().getOwner() == user"),
    ],
    normalizationContext: ['groups' => ['command:read']],
    denormalizationContext: ['groups' => ['command:write']],
)]
#[ORM\Entity(repositoryClass: CommandsRepository::class)]
class Commands
{
    public const STATUS_PENDING = 'pending';
    public const STATUS_SENT = 'sent';
    public const STATUS_EXECUTED = 'executed';
    public const STATUS_FAILED = 'failed';
    public const STATUSES = [
        self::STATUS_PENDING,
        self::STATUS_SENT,
        self::STATUS_EXECUTED,
        self::STATUS_FAILED,
    ];

    #[ORM\Id]
    #[ORM\GeneratedValue]
    #[ORM\Column]
    #[Groups(['command:read'])]
    private ?int $id = null;

    #[ORM\ManyToOne(inversedBy: 'commands')]
    #[ORM\JoinColumn(nullable: false, onDelete: 'CASCADE')]
    #[Assert\NotNull(message: 'Device is required.')]
    #[Groups(['command:read', 'command:write'])]
    private ?Device $device = null;

    #[ORM\ManyToOne(inversedBy: 'commands')]
    #[ORM\JoinColumn(nullable: true, onDelete: 'SET NULL')]
    #[Groups(['command:read'])]
    private ?User $createdBy = null;

    #[ORM\Column(length: 30)]
    #[Assert\NotBlank(message: 'Actuator is required.')]
    #[Assert\Length(max: 30)]
    #[Groups(['command:read', 'command:write'])]
    private ?string $actuator = null;

    #[ORM\Column(length: 10)]
    #[Assert\NotBlank(message: 'Action is required.')]
    #[Assert\Length(max: 10)]
    #[Groups(['command:read', 'command:write'])]
    private ?string $action = null;

    #[ORM\Column(nullable: true)]
    #[Assert\PositiveOrZero(message: 'Duration must be zero or positive.')]
    #[Groups(['command:read', 'command:write'])]
    private ?int $durationSeconds = null;

    #[ORM\Column(length: 15)]
    #[Assert\Choice(choices: self::STATUSES, message: 'Invalid command status.')]
    #[Groups(['command:read', 'command:update'])]
    private ?string $status = self::STATUS_PENDING;

    #[ORM\Column]
    #[Groups(['command:read'])]
    private ?\DateTimeImmutable $createdAt = null;

    #[ORM\Column(nullable: true)]
    #[Groups(['command:read', 'command:update'])]
    private ?\DateTimeImmutable $executedAt = null;

    public function __construct()
    {
        $this->status = self::STATUS_PENDING;
        $this->createdAt = new \DateTimeImmutable();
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

    public function getCreatedBy(): ?User
    {
        return $this->createdBy;
    }

    public function setCreatedBy(?User $createdBy): static
    {
        $this->createdBy = $createdBy;

        return $this;
    }

    public function getActuator(): ?string
    {
        return $this->actuator;
    }

    public function setActuator(string $actuator): static
    {
        $this->actuator = trim($actuator);

        return $this;
    }

    public function getAction(): ?string
    {
        return $this->action;
    }

    public function setAction(string $action): static
    {
        $this->action = strtoupper(trim($action));

        return $this;
    }

    public function getDurationSeconds(): ?int
    {
        return $this->durationSeconds;
    }

    public function setDurationSeconds(?int $durationSeconds): static
    {
        $this->durationSeconds = $durationSeconds;

        return $this;
    }

    public function getStatus(): ?string
    {
        return $this->status;
    }

    public function setStatus(string $status): static
    {
        $this->status = $status;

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

    public function getExecutedAt(): ?\DateTimeImmutable
    {
        return $this->executedAt;
    }

    public function setExecutedAt(?\DateTimeImmutable $executedAt): static
    {
        $this->executedAt = $executedAt;

        return $this;
    }
}
