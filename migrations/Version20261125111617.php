<?php

declare(strict_types=1);

namespace DoctrineMigrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

/**
 * Auto-generated Migration: Please modify to your needs!
 */
final class Version20261125111617 extends AbstractMigration
{
    public function getDescription(): string
    {
        return '';
    }

    public function up(Schema $schema): void
    {
        // this up() migration is auto-generated, please modify it to your needs
        $this->addSql('ALTER TABLE device ADD user_id INT NOT NULL');
        $this->addSql('ALTER TABLE device ALTER is_active SET DEFAULT true');
        $this->addSql('ALTER TABLE device ADD CONSTRAINT FK_92FB68EA76ED395 FOREIGN KEY (user_id) REFERENCES "user" (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('CREATE UNIQUE INDEX UNIQ_92FB68E74162BCB ON device (api_token_hash)');
        $this->addSql('CREATE INDEX IDX_92FB68EA76ED395 ON device (user_id)');
    }

    public function down(Schema $schema): void
    {
        // this down() migration is auto-generated, please modify it to your needs
        $this->addSql('ALTER TABLE device DROP CONSTRAINT FK_92FB68EA76ED395');
        $this->addSql('DROP INDEX UNIQ_92FB68E74162BCB');
        $this->addSql('DROP INDEX IDX_92FB68EA76ED395');
        $this->addSql('ALTER TABLE device DROP user_id');
        $this->addSql('ALTER TABLE device ALTER is_active DROP DEFAULT');
    }
}
