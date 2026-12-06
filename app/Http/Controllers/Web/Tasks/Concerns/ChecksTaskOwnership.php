<?php

namespace App\Http\Controllers\Web\Tasks\Concerns;

use App\Models\Task;
use Illuminate\Http\Request;

trait ChecksTaskOwnership
{
    private function ensureTaskOwner(Request $request, Task $task): void
    {
        abort_unless($task->user_id === $request->user()->id, 404);
    }
}
