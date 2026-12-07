<?php

declare(strict_types=1);

namespace App\Command;

use Symfony\Component\Console\Attribute\AsCommand;
use Symfony\Component\Console\Command\Command;
use Symfony\Component\Console\Input\InputArgument;
use Symfony\Component\Console\Input\InputInterface;
use Symfony\Component\Console\Input\InputOption;
use Symfony\Component\Console\Output\OutputInterface;
use Symfony\Component\Console\Style\SymfonyStyle;

/**
 * Example command – shows an argument, an option, SymfonyStyle and return codes.
 */
#[AsCommand(name: 'app:hello', description: 'Greets someone')]
final class HelloCommand extends Command
{
    protected function configure(): void
    {
        $this
            ->addArgument('name', InputArgument::REQUIRED, 'Who should be greeted?')
            ->addOption('shout', 's', InputOption::VALUE_NONE, 'In upper case');
    }

    protected function execute(InputInterface $input, OutputInterface $output): int
    {
        $io = new SymfonyStyle($input, $output);

        /** @var string $name */
        $name = $input->getArgument('name');
        if (trim($name) === '') {
            $io->error('The name must not be empty.');

            return Command::INVALID;
        }

        $text = sprintf('Hello %s!', $name);
        if ($input->getOption('shout') === true) {
            $text = mb_strtoupper($text);
        }

        $io->success($text);

        return Command::SUCCESS;
    }
}
