# Changes in this copy

This is a personal copy of [ProducerGuy/ThermalForge](https://github.com/ProducerGuy/ThermalForge)
(MIT), based on upstream `main` at commit `42bb534` (4 Oct 2026), which is newer than
the 0.2.3 Homebrew release. It reports itself as version **0.2.3.1**.

The Smart changes have been run on a 14-inch M5 MacBook Pro (Mac17,2). Smart 2 has
only had a 2.5-minute check on that Mac's fan, during CI jobs: it sped up and slowed down as
designed. Its fan-off behaviour in light use has only been unit-tested and simulated.

## Safety

- **Wake during an overheat override.** If the Mac woke from sleep while the daemon's
  95°C override was holding fans at maximum, the daemon re-applied the user's lower
  hold but kept believing the override was active, so nothing raised the fans again.
  It now re-applies maximum, and re-reads the hold at the moment it acts.
  (`Daemon.swift`, `handleWake`)
- **A failed reset no longer reports success.** `resetAuto` reads each fan's mode back
  and throws if a fan is still in manual mode, so `thermalforge auto`, the Default
  button, the watchdog and the daemon all see the failure. On M1-M4 it also checks that
  the fan unlock (Ftst) was cleared, since macOS can't take over until it is. It also no longer writes a
  target of 0 RPM to a fan whose mode change was rejected. (`FanControl.swift`)
- **Unrecognised sensors are reported.** If no CPU/GPU temperature sensor can be read,
  the daemon logs that the 95°C override is not protecting the current hold, the app
  logs it once, and `thermalforge max` / `set` print a warning.

- **More M5 sensors.** Seven CPU/GPU sensors found on a 14-inch M5 MacBook Pro
  (Mac17,2) are now read; the original list covered one of its GPU sensors.
- **The app's 95°C override checks itself.** It asked for maximum fan speed once and never
  looked again. It now checks every 5 seconds and asks again if the fans aren't there.
  (`ThermalMonitor.swift`)

## Smart profile

- Cuts the 6-second wait short once the chip has been at 75°C or more for a full second.
- Works out ramp speed and heating rate from a 2-second average, so one noisy reading
  can't make the fans surge.
- Ramps up to 4× faster when hot (65→85°C) or heating quickly (up to 3°C/s).
- Ramps start from the fan's minimum speed instead of 0%, which removed several
  seconds in which the fan was asked for speeds it can't run at. This also applies to
  Balanced and Performance.

In a simulation of a sudden heavy load (45→90°C in 5 s) full fan speed is reached about
8 s after the load starts instead of about 27 s. A slow warm-up
behaves as before, and a single 0.1 s spike doesn't start the fans.

## Smart 2: like Apple, but cooler

A second option next to Smart, which is unchanged. The fan stays off until 65°C (Smart:
53°C), reaches full speed at 95°C (Smart: 85°C), stops at 55°C, and slows down five times
more gradually than Smart. There is no rate-of-change boost. The 95°C override still applies.

Its slow-down step for one 0.1 s tick is smaller than the smallest change the app sends to
the fan, so on the first real run the fan sped up but never slowed down again until 55°C. Small
steps are now added up until they are big enough to send. Other profiles behave as before.
(`RampDownLimiter.swift`)

Why: during CI jobs, Apple held the fan at about 2500 RPM while the chip went from 91°C to
107°C (one 23-second recording). Predictions for Smart 2, from a heating model fitted to
this Mac's recordings (typical error about 2°C), on an 8-minute recording of CI work:

| | Average chip temperature | Average fan speed |
|---|---|---|
| Smart | 86°C | 6440 RPM |
| Smart 2 | 89°C | 5780 RPM |
| Balanced | 92°C | 5090 RPM (measured: 5105) |

Under that load every profile, even with the fan at full speed, still briefly passes 100°C.

## The in-app switch

The menu has an **Enable Roman's changes** switch (on by default, remembered). It
covers everything in "Smart profile" above (not whether Smart 2 is available). Off, the app's fan behaviour is the
original developer's, so the two can be compared without reinstalling. (The
`thermalforge watch` command always uses the new behaviour.) The safety
fixes, the efficiency change and the small fixes are not part of the switch.

## Recording test data

**Record test data** in the menu writes one row a second (temperatures, fan speed, profile,
and whether Roman's changes are on) to a CSV file, and shows it in Finder when turned off.
It stops by itself after 2 hours. It records no app names and sends nothing anywhere.

## Efficiency

- Upstream PR #80 by Chandrahas Aroori: each sensor's size is cached, so a status read
  costs one system call per sensor that exists instead of two (plus one for each sensor it lacks).
  Unlike the PR, a sensor is remembered as absent only when the SMC says so, never
  because of a temporary read error.

## Small fixes

- Launch at Login no longer loops register/unregister when macOS refuses (upstream #67).
- `thermalforge log --duration` rejects invalid values instead of recording forever or
  crashing (upstream #66).

## Updating

The in-app "Update available" banner suggests `brew upgrade`. Don't use it with this
copy: it would install upstream's build over this one.
