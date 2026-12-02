<?php

namespace App\Console\Commands;

use App\Services\TaskAlertDispatcher;
use Illuminate\Console\Command;

class SendDueTaskReminders extends Command
{
    protected $signature = 'tasks:send-reminders';

    protected $description = 'Send real-time notifications and FCM push alerts for tasks due today or tomorrow';

    public function handle(TaskAlertDispatcher $dispatcher): int
    {
        $summary = $dispatcher->sendDueRemindersForAllUsers();

        $this->info("Processed {$summary['users']} user(s), sent {$summary['reminders_sent']} reminder(s).");

        return self::SUCCESS;
    }
}
