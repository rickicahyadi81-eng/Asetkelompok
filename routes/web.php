<?php

use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('welcome');
});

// Layar War Room (monitoring TV) — lihat App\Http\Controllers\Web\MonitoringController
Route::get('/monitoring', [\App\Http\Controllers\Web\MonitoringController::class, 'index'])->name('monitoring');
Route::get('/monitoring/data', [\App\Http\Controllers\Web\MonitoringController::class, 'data'])->name('monitoring.data');
