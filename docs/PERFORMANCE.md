# Native workload observations

Windows, 14 November 2026; Godot 4.5.1, RTX 4050 Laptop GPU, 12 logical processors. Five seconds per mode after warmup, isolated saves, process-specific CPU and working-set samples. These short runs indicate scale, not guaranteed improvements or battery life.

| Version/runtime | Total CPU capacity, mean | Peak working set |
| --- | ---: | ---: |
| v0.2 editor runtime baseline | 0.795% | 205.81 MiB |
| v0.3 editor runtime, before final small refinements | 0.777% | 190.33 MiB |
| v0.3 final official release runtime | 0.964% | 200.69 MiB |

Final release run: 28.77 seconds elapsed, 3.328 CPU-seconds. Aggregate CPU percentages divide by all 12 logical processors; 0.964% corresponds to about 11.6% of one logical processor. Runtime differences and startup noise prevent attributing the small changes solely to code. The release executable reduces distributable size, but did not reduce working-set memory in this sample.

| Final release mode | Observed FPS | Mean frame work | Max frame work |
| --- | ---: | ---: | ---: |
| Active | 30.00 | 2.54 ms | 8.04 ms |
| Focus | 15.00 | 2.38 ms | 7.03 ms |
| Sleep | 15.00 | 1.43 ms | 1.92 ms |
| Hidden in tray | 5.00 | 1.33 ms | 10.01 ms |

The app caps active UI at 30 FPS, sleep/focus at 15 and hidden/paused companion at 5. Open controls remain at 30 even when paused. Frames and atlas regions are cached, UI refreshes are throttled, toy geometry is bounded, and the native bridge exits after each command. There is no continuously running helper service.

Godot release builds report static allocation counters as zero; this is unavailable instrumentation, not zero memory use. Frame work can include engine waiting. Short tray samples exaggerate individual spikes. No claim of leak freedom, long-run gaming performance or behavior on other hardware is made.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/benchmark.ps1 -GodotRuntime .tools/godot-release/windows_release_x86_64.exe
```

Raw evidence: `v02-baseline-frames.json`, `v02-baseline-process.json`, `v03-editor-frames.json`, `v03-editor-process.json`, `v03-release-frames.json`, `v03-release-process.json`. Historical v0.2 report: [V02_PERFORMANCE.md](V02_PERFORMANCE.md).
