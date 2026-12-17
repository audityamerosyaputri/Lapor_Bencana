<?php

namespace App\Http\Controllers;

use App\Notifications\ReporterUpdate;
use Illuminate\Http\Request;

final class ReporterInboxController extends Controller
{
    private function inbox(Request $request)
    {
        return $request->user()->notifications()->where('type', ReporterUpdate::class);
    }

    public function index(Request $request)
    {
        $items = $this->inbox($request)->reorder('created_at', 'desc')->orderByDesc('id')
            ->paginate(20)->through(fn ($item) => [
                'id' => $item->id,
                'title' => $item->data['title'],
                'report_id' => $item->data['report_id'],
                'report_number' => $item->data['report_number'],
                'created_at' => $item->created_at,
                'read' => $item->read_at !== null,
            ]);
        return response()->json(['success' => true, 'data' => $items])->header('Cache-Control', 'private, no-store');
    }

    public function unread(Request $request)
    {
        return response()->json(['success' => true, 'count' => $this->inbox($request)->whereNull('read_at')->count()])
            ->header('Cache-Control', 'private, no-store');
    }

    public function read(Request $request, string $id)
    {
        $this->inbox($request)->whereKey($id)->firstOrFail()->markAsRead();
        return response()->json(['success' => true]);
    }

    public function readAll(Request $request)
    {
        $this->inbox($request)->whereNull('read_at')->update(['read_at' => now()]);
        return response()->json(['success' => true]);
    }
}
