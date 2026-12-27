# React Native 0.89: Swift Package Manager vs CocoaPods

The same new React Native app, created and built both ways on GitHub's free cloud Macs.

- **setup**: the official `init` command, including native dependencies (npm cache warmed first)
- **first_build**: clean Debug simulator build with `xcodebuild`
- **rebuild**: the same build after a one-line change in `AppDelegate.swift`

Every run gets its own fresh machine, three runs each way. This is an empty app on a cloud Mac, so a real app will give different numbers.

Run it yourself: fork, then Actions → race → Run workflow. The steps are in `race.sh`.
