# StudFinder

iPhone app that uses the magnetometer to find the nails and screws in wall
studs. Native SwiftUI + CoreMotion, iOS 16+, no third-party dependencies.

**Status: written but never compiled or run.** It was authored on a Linux
machine with no Swift toolchain. Expect to fix a typo or two on first build.

## Build (Xcode, about 2 minutes)

1. Xcode → File → New → Project → iOS → App. Name `StudFinder`, Interface
   SwiftUI, Language Swift. Deployment target iOS 16 or later.
2. Delete the generated `StudFinderApp.swift` and `ContentView.swift`.
3. Drag the three files in `StudFinder/` into the project
   (tick "Copy items if needed").
4. Plug in your iPhone, pick it as the run target, set your Team under
   Signing & Capabilities, and Run. The simulator has no magnetometer.

No Info.plist permission is needed for the magnetometer.

## Use

1. Hold the phone flat against bare wall, away from metal. It calibrates
   for about 1.5 s.
2. Slide it slowly across the wall. The reading and haptic tick spike over
   nails and screws. A vertical line of hits is usually a stud.
3. Tap Recalibrate if the baseline looks wrong (e.g. after moving rooms).

## Limits

- It detects steel fasteners, not wood. Drywall with no nails near the
  surface, or studs fastened with adhesive, will not show up.
- Rebar, pipes, outlet boxes, and the phone's case magnet can all trigger it.
- The 6 µT hit threshold and 40 µT full scale in `ContentView.swift` are
  guesses, not measured values. Tune them on a real wall.
