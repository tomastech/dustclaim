# Commissioning without a stall

A new Kharos refinery appeared smoothly in native tests. Its first completed frame in Chrome still stalled the game for over a second. The frame percentiles alone hid the problem. These are development builds between K24 and K27. Keep the final candidate and three-run hardware assessment separate.

**Seed audit.** These three development traces requested 173 through browser storage. The new landing generated its own seed. The status screens show 883932873, 680755885 and 1576180484 respectively. These are exploratory measurements across different maps. Use [K33](../K33/README.md) for controlled comparisons.

| Original Kharos IV · generated | Intervals | Median | p95 | p99 | Worst | Above 33.4 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [First integration](prep5.json) | 3,531 | 16.7 | 18.2 | 18.6 | 1,085.8 | 2 |
| [WebGL investigation](gpua.json) | 3,229 | 16.7 | 17.9 | 18.4 | 118.8 | 2 |
| [Prepared materials](prep7.json) | 3,599 | 16.7 | 17.5 | 17.6 | 22.5 | 0 |

Chrome 159.0.8154.108, ANGLE Metal, Apple M1 Max, 1440 × 960. Times in milliseconds, nearest rank, temporary exports on separate loopback ports. First and last windows are 60 seconds. The instrumented run has extra WebGL timing hooks. The first stall repeated on commissioning, the second on unloading. In the two affected one-second buckets the shader and program status calls occupied 92.9 and 60.8 ms respectively. That isolates a repeatable first use, without attributing every millisecond of the cold stall.

The opening now primes the enamel, loading arm and strata programs during the existing covered render. Godot releases the temporary renderers immediately after that frame. Reusing the baked Kharos mesh bank avoids rebuilding the same parts. Run the Kharos bake check in the [field recipe](../../../../.umpire/fast-paths/kharos-field.json) to compare every cached mesh array and attachment with its source. No reduction to detail, visibility, audio playback or off-camera simulation was necessary.

[Separate 4× hitch probe](hitches.jsonl), in order, measured 1,293 ms missing before priming, 83 ms with the enamel and arm prepared, and zero after adding the rock material. The last 22.9-second run reported no long tasks. Warm document-to-loader-dismissal time was 2,650 ms before and 2,884 ms after in the longer pair. One pair cannot establish a startup cost or a thermal trend. The warm window excludes seed reset, loading and the title. No mobile result or listening verdict is implied.
