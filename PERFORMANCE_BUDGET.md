# Warsaw (Godot 4 Forward+) — Performance Budget

## Reference Hardware (Verified on Host)
- **GPU:** NVIDIA GeForce RTX 5050 Laptop GPU (`8151 MiB` / 8 GB VRAM)
- **Target Resolution & Framerate:** `1920×1080` @ **60 FPS** (`≤ 16.67 ms` total frame time) on High preset; **30+ FPS** fallback on Low preset.

## Frame & Memory Budgets
| Metric | High Preset Target (PC) | Low Preset Target | Diagnostic Source (`F3` Overlay) |
| :--- | :--- | :--- | :--- |
| Frame Time | `≤ 16.6 ms` | `≤ 33.3 ms` | `Engine.get_frames_per_second()` |
| Draw Calls | `≤ 300` | `≤ 120` | `Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME` |
| Rendered Primitives | `≤ 350,000` | `≤ 120,000` | `Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME` |
| Active Physics Bodies | `≤ 120` | `≤ 50` | `Performance.PHYSICS_3D_ACTIVE_OBJECTS` |
| Static Memory | `≤ 1.5 GB` | `≤ 600 MB` | `Performance.MEMORY_STATIC` |
| VRAM Usage | `≤ 3.5 GB` (within 8 GB GPU) | `≤ 1.5 GB` | `Performance.RENDER_VIDEO_MEM_USED` |
