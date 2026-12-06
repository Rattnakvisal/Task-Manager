<?php

namespace App\Http\Controllers\Web\Tasks;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;

class TaskExportController extends Controller
{
    /**
     * Export tasks to CSV or JSON
     */
    public function export(Request $request, string $format)
    {
        $tasks = $request->user()->tasks()->orderBy('due_date')->get();

        if ($format === 'json') {
            return response()->streamDownload(function () use ($tasks) {
                echo json_encode($tasks->toArray(), JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE);
            }, 'tasks-'.date('Y-m-d').'.json', [
                'Content-Type' => 'application/json',
            ]);
        }

        // CSV export
        return response()->streamDownload(function () use ($tasks) {
            $handle = fopen('php://output', 'w');
            fputcsv($handle, ['ID', 'Title', 'Description', 'Category', 'Priority', 'Status', 'Due Date', 'End Date', 'Pinned', 'Created At']);

            foreach ($tasks as $task) {
                fputcsv($handle, [
                    $task->id,
                    $task->title,
                    $task->description,
                    $task->category,
                    $task->priority,
                    $task->status,
                    $task->due_date?->format('Y-m-d'),
                    $task->end_date?->format('Y-m-d'),
                    $task->is_pinned ? 'Yes' : 'No',
                    $task->created_at?->format('Y-m-d H:i:s'),
                ]);
            }

            fclose($handle);
        }, 'tasks-'.date('Y-m-d').'.csv', [
            'Content-Type' => 'text/csv; charset=UTF-8',
        ]);
    }
}
