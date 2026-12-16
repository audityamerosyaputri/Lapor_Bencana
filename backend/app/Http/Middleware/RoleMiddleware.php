<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class RoleMiddleware
{
    public function handle(Request $request, Closure $next, string ...$roles): Response
    {
        $role = $request->user()?->role?->slug;
        abort_unless($role !== null && in_array($role, $roles, true), 403, 'Anda tidak memiliki hak akses.');
        return $next($request);
    }
}
