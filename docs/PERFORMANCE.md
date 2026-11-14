# Short native workload observation

Run on 14 November 2026 with Godot 4.5.1, Windows, RTX 4050 Laptop GPU and
12 logical processors. The portable editor executable served as the runtime.
This is a short development measurement, not a benchmark against other pets.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/benchmark.ps1
```

The script isolates user data, samples the exact child process's CPU and working
set, and stops it on timeout. The app script samples five seconds in each mode
after a short warmup. No computer-wide activity is recorded.

| Mode | Observed FPS | Mean frame processing time | Max sampled frame processing time |
| --- | ---: | ---: | ---: |
| Active | 30.00 | 3.14 ms | 5.16 ms |
| Focus | 15.00 | 3.62 ms | 8.69 ms |
| Sleeping | 15.00 | 3.42 ms | 6.79 ms |
| Minimized/tray | 5.00 | 4.22 ms | 20.23 ms |

The full 26.63-second run consumed 2.34 CPU-seconds, averaging **0.73% of the
machine's aggregate CPU capacity** (12 logical processors), including startup.
That is approximately 8.8% of one logical processor, not 0.73% of one core.
Peak working set was **202.05 MiB**. Godot's reported static allocations rose
from 33.47 to 33.61 MiB across this short sequence. Static allocations exclude
parts of OS/driver/GPU memory and are not the process working set.

Lower frame caps reduce work frequency; per-frame latency does not necessarily
decrease while minimized, and a single spike weighs heavily in a 25-frame sample.
The run does not prove leak freedom, battery consumption or behavior on other GPUs.
The full editor runtime and graphics driver make the working set substantial for
a small pet. A release-template build is a possible future size optimization.

Implemented measures: 30/15/5 FPS mode caps, four UI refreshes per second, reduced
sleeping/focus redraw frequency, disabled character processing while minimized,
cached ellipse points, reused sound players/streams, and bounded toy geometry.
No background helper service or polling of other applications is used.

Raw observations are in `benchmark-results.json` and `process-metrics.json`.
