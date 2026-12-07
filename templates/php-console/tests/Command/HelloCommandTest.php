<?php

declare(strict_types=1);

namespace App\Tests\Command;

use App\Command\HelloCommand;
use PHPUnit\Framework\Attributes\Test;
use PHPUnit\Framework\TestCase;
use Symfony\Component\Console\Command\Command;
use Symfony\Component\Console\Tester\CommandTester;

final class HelloCommandTest extends TestCase
{
    #[Test]
    public function itGreets(): void
    {
        $tester = new CommandTester(new HelloCommand());

        $exitCode = $tester->execute(['name' => 'World']);

        self::assertSame(Command::SUCCESS, $exitCode);
        self::assertStringContainsString('Hello World!', $tester->getDisplay());
    }

    #[Test]
    public function itShouts(): void
    {
        $tester = new CommandTester(new HelloCommand());

        $tester->execute(['name' => 'Dresden', '--shout' => true]);

        self::assertStringContainsString('HELLO DRESDEN!', $tester->getDisplay());
    }

    #[Test]
    public function itRejectsEmptyName(): void
    {
        $tester = new CommandTester(new HelloCommand());

        self::assertSame(Command::INVALID, $tester->execute(['name' => ' ']));
    }
}
