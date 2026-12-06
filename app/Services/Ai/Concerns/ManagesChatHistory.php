<?php

namespace App\Services\Ai\Concerns;

use App\Models\AiChatMessage;
use App\Models\User;
use Illuminate\Support\Collection;

trait ManagesChatHistory
{
    /**
     * Get user's recent chat history
     */
    public function getChatHistory(User $user, int $limit = 40): Collection
    {
        return AiChatMessage::where('user_id', $user->id)
            ->latest('id')
            ->take($limit)
            ->get()
            ->reverse()
            ->values();
    }

    /**
     * Clear user's chat history
     */
    public function clearChatHistory(User $user): int
    {
        return AiChatMessage::where('user_id', $user->id)->delete();
    }

    /**
     * Prune old chat messages to prevent unbounded table growth while preserving recent context.
     */
    public function pruneOldChatMessages(User $user, int $keep = 100): int
    {
        $count = AiChatMessage::where('user_id', $user->id)->count();
        if ($count <= $keep) {
            return 0;
        }

        $idsToKeep = AiChatMessage::where('user_id', $user->id)
            ->latest('id')
            ->take($keep)
            ->pluck('id');

        return AiChatMessage::where('user_id', $user->id)
            ->whereNotIn('id', $idsToKeep)
            ->delete();
    }
}
