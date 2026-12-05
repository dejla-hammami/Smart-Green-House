<?php

declare(strict_types=1);

namespace DoctrineMigrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

/**
 * Auto-generated Migration: Please modify to your needs!
 */
final class Version20261205095216 extends AbstractMigration
{
    public function getDescription(): string
    {
        return '';
    }

    public function up(Schema $schema): void
    {
        // this up() migration is auto-generated, please modify it to your needs
        $this->addSql('ALTER TABLE commands DROP CONSTRAINT fk_9a3e132c94a4c7d4');
        $this->addSql('ALTER TABLE commands DROP CONSTRAINT fk_9a3e132cb03a8386');
        $this->addSql('ALTER TABLE commands RENAME COLUMN dutayion_seconds TO duration_seconds');
        $this->addSql('ALTER TABLE commands ADD CONSTRAINT FK_9A3E132C94A4C7D4 FOREIGN KEY (device_id) REFERENCES device (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE commands ADD CONSTRAINT FK_9A3E132CB03A8386 FOREIGN KEY (created_by_id) REFERENCES "user" (id) ON DELETE SET NULL NOT DEFERRABLE');
        $this->addSql('ALTER TABLE measurements DROP CONSTRAINT fk_71920f21a247991f');
        $this->addSql('ALTER TABLE measurements ADD CONSTRAINT FK_71920F21A247991F FOREIGN KEY (sensor_id) REFERENCES sensors (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE "user" ADD roles JSON DEFAULT \'[]\' NOT NULL');
        $this->addSql('DELETE FROM "user" u USING "user" u2 WHERE u.id > u2.id AND LOWER(TRIM(u.email)) = LOWER(TRIM(u2.email)) AND NOT EXISTS (SELECT 1 FROM device d WHERE d.user_id = u.id)');
        $this->addSql('UPDATE "user" SET email = LOWER(TRIM(email))');
        $this->addSql('CREATE UNIQUE INDEX UNIQ_8D93D649E7927C74 ON "user" (email)');
    }

    public function down(Schema $schema): void
    {
        // this down() migration is auto-generated, please modify it to your needs
        $this->addSql('ALTER TABLE commands DROP CONSTRAINT FK_9A3E132C94A4C7D4');
        $this->addSql('ALTER TABLE commands DROP CONSTRAINT FK_9A3E132CB03A8386');
        $this->addSql('ALTER TABLE commands RENAME COLUMN duration_seconds TO dutayion_seconds');
        $this->addSql('ALTER TABLE commands ADD CONSTRAINT fk_9a3e132c94a4c7d4 FOREIGN KEY (device_id) REFERENCES device (id) NOT DEFERRABLE INITIALLY IMMEDIATE');
        $this->addSql('ALTER TABLE commands ADD CONSTRAINT fk_9a3e132cb03a8386 FOREIGN KEY (created_by_id) REFERENCES "user" (id) NOT DEFERRABLE INITIALLY IMMEDIATE');
        $this->addSql('ALTER TABLE measurements DROP CONSTRAINT FK_71920F21A247991F');
        $this->addSql('ALTER TABLE measurements ADD CONSTRAINT fk_71920f21a247991f FOREIGN KEY (sensor_id) REFERENCES sensors (id) NOT DEFERRABLE INITIALLY IMMEDIATE');
        $this->addSql('DROP INDEX UNIQ_8D93D649E7927C74');
        $this->addSql('ALTER TABLE "user" DROP roles');
    }
}
