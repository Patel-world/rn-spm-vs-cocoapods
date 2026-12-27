# React Native 0.89: Swift Package Manager vs CocoaPods

The same new React Native app, created and built both ways on GitHub's free cloud Macs.

## Result

Median of 6 Macs. Each Mac built **both** versions, and the order was swapped on half of them.

| | SwiftPM | CocoaPods | SwiftPM faster on |
|---|---|---|---|
| setup | 71 s | 133 s | 6 of 6 |
| first_build | 92 s | 75 s | 1 of 6 |
| setup + first_build | 162 s | 206 s | 6 of 6 |
| rebuild | 14 s | 18 s | 5 of 6 |

Two earlier rounds ran each version on *different* Macs and contradicted each other, because the machines vary a lot in speed. All 24 results are in `results.csv`.

## What is timed

- **setup**: the official `init` command, including native dependencies (npm cache warmed first)
- **first_build**: clean Debug simulator build with `xcodebuild`
- **rebuild**: the same build after a one-line change in `AppDelegate.swift`

This is a Debug simulator build of an empty app on a cloud Mac, with package caches cleared before each run, so a real app will give different numbers.

Run it yourself: fork, then Actions → paired → Run workflow. The steps are in `race.sh`.
