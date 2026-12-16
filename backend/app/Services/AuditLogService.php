<?php

namespace App\Services;

use App\Models\AuditLog;
use App\Models\User;
use Illuminate\Database\Eloquent\Model;

class AuditLogService
{
    /**
     * @param array<string, mixed>|null $oldValues
     * @param array<string, mixed>|null $newValues
     */
    public function record(
        User $actor,
        string $action,
        Model $auditable,
        string $description,
        ?array $oldValues = null,
        ?array $newValues = null,
    ): AuditLog {
        return AuditLog::query()->create([
            'user_id' => $actor->getKey(),
            'action' => $action,
            'auditable_type' => $auditable->getMorphClass(),
            'auditable_id' => $auditable->getKey(),
            'description' => $description,
            'old_values' => $this->withoutSecrets($oldValues),
            'new_values' => $this->withoutSecrets($newValues),
        ]);
    }

    /** @param array<string, mixed>|null $values
     *  @return array<string, mixed>|null
     */
    private function withoutSecrets(?array $values): ?array
    {
        if ($values === null) {
            return null;
        }

        $safe = [];
        foreach ($values as $key => $value) {
            if (preg_match('/password|token|secret|authorization|cookie/i', (string) $key)) {
                continue;
            }
            $safe[$key] = is_array($value) ? $this->withoutSecrets($value) : $value;
        }

        return $safe;
    }
}
