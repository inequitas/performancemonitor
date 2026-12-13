# Changelog

## Unreleased

**Added**
- **Memory pressure in the menu bar.** An optional menu bar item showing what macOS reports about memory pressure, as a green, yellow or red dot, the same signal Activity Monitor colours its pressure graph by. Used memory alone misleads on a Mac, where full RAM is normal; pressure says whether the machine is actually short. Off by default, and it costs nothing extra: the level was already being read every second. Choose the dot alone or the dot with the state as a word; hovering spells it out, and VoiceOver reads it. The Memory view now shows it too. Suggested by [@chichichi959595](https://github.com/chichichi959595) in [#16](https://github.com/inequitas/performancemonitor/issues/16).

## v1.4.0: Memory, measured properly *(2026-12-06)*

**Fixed**
- **Memory used was wrong, in both directions.** The sampler counted file-backed pages the system can reclaim at any moment as used, and left compressed memory out of the total entirely. It now reports app memory plus wired plus compressed, which is what Activity Monitor shows. Which way your figure moves depends on your Mac: one with a lot of file cache will read lower than before, one with a lot of compressed memory will read higher. Fixed by [@szkocot](https://github.com/szkocot) in [#14](https://github.com/inequitas/performancemonitor/pull/14).
  - Your memory history will show a step where the old figure stops and the corrected one begins, and the weekly summary will average across that boundary for a week. Nothing is wrong; the readings on either side were measured differently.
  - `snapshot.json` is now schema 2, because `memoryUsedGB` and `memoryPercent` report a different quantity under the same name.

**Added**
- **Switches for the warnings.** One master switch turns off every performance alert at once: the overview warnings, the notification alerts and the menu bar threshold colours. The overview warnings can also be turned off on their own, or per topic, so a machine that is always warm does not have to say so forever. Notification settings, the weekly summary and update notices keep their own controls, and the JSON file still reports everything.

## v1.3.1: A readable menu bar, and one feature withdrawn *(2026-10-02)*

**Fixed**
- **The menu bar readout was unreadable on a light menu bar.** It was drawn as a white, non-template image, so it stayed white whatever the bar looked like, and it never followed a theme change. It is now drawn the way system status items are, which lets macOS retint it per menu-bar appearance. Reported and fixed by [@aleksanderprokofiev-cmd](https://github.com/aleksanderprokofiev-cmd) in [#13](https://github.com/inequitas/performancemonitor/pull/13).

**Removed**
- **Shortcuts actions.** 1.3.0 listed three of them and none ever ran. macOS found them, so they appeared in Spotlight and in the Shortcuts app, but refused to connect when one was run, reporting that Shortcuts "couldn't communicate with the app". In the system log the connection fails right after macOS reports it cannot find a Team ID for the app, which it does not have: it is ad-hoc signed rather than signed with an Apple Developer ID. That is the most likely cause, though without a Developer ID to test against it is not proven. They were announced on the strength of having been found, without anyone having run one. They can come back if the app is ever signed with a Developer ID.

The JSON file of current readings is unaffected and remains the way to get these numbers into another tool.

## v1.3.0: Names, not numbers *(2026-08-07)*

**Knowing what you are looking at**

- **A process glossary.** 231 entries explaining what a process actually is, in all seven languages. `oahd` reads as Rosetta, `ecosystemd` as Continuity, `mds_stores` as Spotlight indexing, `wdavdaemon_unprivileged` as Microsoft Defender. Each row shows the readable name, with a tap for the full explanation and the raw name. Chosen by measuring what a real machine runs rather than by guessing: 20 of the top 20 processes in the CPU list are now named, and 40 of 40 in the memory list.
- **An app and its helpers are one row.** Chrome, Electron apps and Xcode spawn a helper per tab, window or compile job, and each looks unremarkable while together they account for most of the machine. Firefox with 17 processes is one row adding up to 8.6% rather than seventeen rows of nothing much. Rows open to show the individual processes, and quitting a group reaches all of them.
- **A plain-language verdict**, at the top of the overview. Not just what is happening but what it means and what you can do: high memory use is normal and only matters once the machine starts paging, and the line says so.

**New windows on the machine**

- **Shortcuts actions.** Read one metric, ask how the Mac is doing in words, or name the busiest app. Enough to build the automations people ask for without this app growing a scheduler. *These did not work and were removed in 1.3.1; see there.*
- **A JSON file of the current readings**, for SwiftBar, xbar and SketchyBar. Off by default, written at most every five seconds, deleted when you turn it off.
- **Listening ports and open connections** in the Network window. Read-only; blocking is a firewall's job.
- **Sleep, wake and throttling marked on the history graphs**, so an hour of high CPU has an explanation next to it. Wake reasons are named only where the system log says something you can check.
- **A floating panel** that stays visible over full-screen apps, for watching temperature during a game or a render.
- **Watts in the menu bar**, and **a weekly summary on Monday morning**. Both off by default.

**Lighter, and measured**

- GPU utilisation was copying the accelerator's entire property dictionary to read one key. Asking for just that key is 64 times cheaper.
- Bluetooth was running `system_profiler` every 25 seconds whether or not anything showed Bluetooth.
- Idle CPU went from 2.29% to 1.86% on an M3 Pro, measured back to back. The spread between runs went from 1.20 to 0.08 points, which matters as much as the average: what was removed was the bursty work.

**Fixes**

- The first click in an unfocused window now does what it was aimed at, instead of only bringing the window forward.
- "Out of memory" no longer appears on a Mac with a third of its memory free. Swap in use is a standing total left over from whenever memory was last tight, not a description of now; the machine has to actually be paging.
- `ps` was truncating process names to 16 characters, which turned three different WebKit helpers into one name.
- Bluetooth permission is asked for at launch again, not when the overview is first opened.

## v1.2.0: Deeper into the chip, lighter than ever *(2026-07-30)*

**Deeper into the chip**
- **Per-component power draw**: CPU, GPU, Neural Engine and memory wattage read separately, on top of the total system power that 1.1.0 added. Useful now that running models locally is normal; Activity Monitor doesn't show this.
- **Per-process disk I/O**: a "Top Disk Usage" list in the Disk window, so a disk that will not stop rattling is finally explainable. Covers processes running under your own user account, which the window says plainly.

**A proper first run**
- **Guided tour**: a five-step walkthrough on first launch that explains the app and sets it up as you go, including a live preview of the menu bar that renders with the real drawing code. Reachable again later from Settings → About.

**Menu bar**
- **Fixed-width values** so items stop jittering and neighbouring icons stop shifting around, which matters if you use a menu bar manager.
- **Compact mode** that combines every enabled metric into a single menu bar item.
- Drag-reordering in Settings is now keyboard-accessible, contributed by **@Borisserz**.

**Lighter again**
- Closed windows now tear their content down instead of quietly carrying on. A detail window that had been opened once kept re-rendering for the rest of the session, which by itself roughly doubled idle CPU and never dropped back. The History window also kept re-querying its database every ten seconds after being closed.
- The latency probe now only runs while the Network window is open. It was firing a request at an external host every five seconds for the entire session, for a number nothing was displaying.
- History rows are batched to disk once a minute rather than written on every tick.
- Measured on an M3 Pro: roughly 4.2% idle CPU before these changes, roughly 2.2% after, both after a detail window had been opened and closed. `scripts/benchmark.sh` reproduces it.

**Also**
- `scripts/test.sh` runs the test suite on machines with only the Command Line Tools installed, where a bare `swift test` cannot find swift-testing.
- A security policy and a code of conduct.

## v1.1.0: Deeper, lighter, multilingual *(2026-07-24)*

**New metrics**
- **Power draw in watts**: total system power (from the SMC) plus battery charge/discharge wattage.
- **SSD wear level**: percentage used, total bytes written, and power-on hours, read from the drive's NVMe SMART data (no root needed).
- **Network data usage**: today / this week / this month totals for download and upload.

**Look back in time**
- **History window**: graphs from the last hour up to 30 days, with min/avg/max bands, backed by an efficient on-disk store. Includes a "last 7 days" summary.

**Smarter & clearer**
- **Sustained alerts**: CPU/GPU/memory alerts now only fire when a threshold stays crossed for a duration you set, instead of on every brief spike.
- **Menu bar threshold colouring**: a menu bar value turns orange/red when it goes over your alert threshold.
- **Personal Hotspot** is detected and shown with its own icon.

**Now in your language**
- **7 languages**: English, Dutch, German, French, Spanish, Simplified Chinese, and Japanese, with an in-app language switcher.

**Lighter than ever**
- **Idle CPU cut by ~80%** (roughly 13% → 2.5% on an M3 Pro): the popover and detail views stop doing layout work when closed, full sensor sampling only runs while the Thermal window is open, and the app's scene no longer re-renders on every tick.

**Also**
- **About tab** in Settings with links to the website, source code, and ways to support the project.
- **Beta channel** opt-in directly in Settings, with a one-click way back to the stable release.
- Fixed the public IP not updating after switching networks (e.g. Wi-Fi → Personal Hotspot).
- First community contribution: the Bluetooth parser was refactored by **@jaideepkathiresan**. Thank you! 🙏

## v1.0.0: First stable release *(2026-07-19)*
- **Signed auto-updates**: updates downloaded in-app are now cryptographically verified with an Ed25519 (Curve25519) signature before the archive is unpacked or its quarantine flag is cleared. Because this app has no Apple Developer ID and is not notarised, this signature check is what stands in for Gatekeeper's trust guarantee. Downloads are also restricted to trusted GitHub hosts (`github.com`, `objects.githubusercontent.com`).
  - **Transition note:** this is the **first signed** release, and it ships both the verifying client and its own signature. Older installed clients (which predate this change) will still install this release without verifying, since their code has no verification step. From the release **after** this one, verification is effectively enforced everywhere: every client in the field verifies, and any update whose signature is missing or invalid is refused. Each release must upload both `PerformanceApp.zip` and `PerformanceApp.zip.sig`.
- **Beta update channel**: `1.x.y-beta.N` builds are published as GitHub pre-releases and are only offered to installs of the separate "Performance Monitor Beta" app (own bundle ID, own settings, badged icon). Stable installs can never be offered a beta; beta installs are offered newer betas and the next stable.
- **Big internal restructure**: the monolithic metrics engine was split into a thin coordinator with per-domain samplers, a settings store, a history store, and pure parsing/formatting logic in a separate library covered by a test suite (88 tests, from zero).
- **Lower own footprint**: process lists (`ps`/`nettop`) are only sampled while a window that shows them is actually visible (max every 3 s), and all IOKit/mach reads moved off the main thread. The app no longer spawns helper processes every second while idle in the menu bar.
- **First-run onboarding**: a one-time welcome window explains the menu bar location, key features, the Bluetooth/notification permission prompts, and offers Start-at-login. Existing users don't see it.
- **Accessibility**: VoiceOver label on the menu bar item with live values, chart summaries, and text alternatives for colour-only status (connection dots, temperature, battery).
- **Local crash reports**: crashes are captured via Apple's MetricKit and written as JSON to `~/Library/Application Support/PerformanceApp/CrashReports/`. Nothing is uploaded; everything stays on your Mac.
- **Apple Silicon only**: the app is built and verified arm64-only (M1 or later, macOS 14+); requirements are now stated explicitly.

### v0.3.13: Fix Dock icon fix (for real this time) *(2026-07-17)*
- **Dock icon fix, root cause**: v0.3.12 fixed a stale-snapshot bug but the underlying "is another window still open" check was itself broken: `NSStatusBarWindow` (the menu bar icon's backing window) reports `isVisible == true` permanently, so the check always thought another window was open and never restored the accessory activation policy. It now only counts other real, titled app windows via a new `NSApp.hasOtherVisibleTitledWindow(besides:)` helper, ignoring status-bar/popover plumbing windows.

### v0.3.12: Fix Dock icon getting stuck on *(2026-07-17)*
- **Dock icon fix**: opening a detail window (or Settings while another window was still open) could permanently pin the Dock icon visible for the rest of the session, even with Show in Dock off; `WindowFloatAccessor` had no restore-on-close logic at all, and `WindowFocuser` only decided once, at first open, whether to ever restore it. Both now read `showInDock` live when the window closes instead of a stale snapshot.

### v0.3.11: Settings icon jump fix, brightness removed *(2026-07-13)*
- **Settings icons fixed**: SF Symbol animations fully suppressed across all settings tabs; icons no longer jump on each metrics refresh
- **Brightness removed**: display brightness control removed; macOS 15+ restricts the private CoreDisplay API to entitled system apps, making it a no-op

### v0.3.10 Bug fixes: SMART status, global shortcut, appearance, brightness *(2026-07-13)*
- **SMART status**: disk health now reads correctly on Apple Silicon via `diskutil`, checked at startup and every 5 minutes; shows in GPU & Disk detail
- **Global shortcut**: ⌥⌘P now works system-wide (from desktop, other apps) using Carbon `RegisterEventHotKey`; no Accessibility permission needed
- **Appearance**: System/Light/Dark picker now correctly applies to the main popover (overview) and all detail windows, not just Settings
- **Brightness controls**: moved from Settings to the GPU & Displays detail view; shows a per-display brightness slider for each controllable display
- **Settings icon flicker**: animation suppression broadened to cover the full Settings tab view

### v0.3.9: Adaptive network speed units, settings icon fix *(2026-07-04)*
- **Adaptive network units**: menu bar network speed now scales automatically, using K below 1 MB/s, M up to 1 GB/s, G above that (e.g. `30k`, `1.4m`, `0.2g`)
- **Settings icon jump fixed**: section icons no longer shift position when section content changes height (e.g. toggling alerts on/off)

### v0.3.8: Network detail expansion, menu bar & settings improvements *(2026-07-04)*
- **Network detail expansion**: each interface row (Ethernet, Wi-Fi, etc.) now expands to show IP, Subnet mask, Gateway, and DNS server; collapsed state shows IP and prefix length at a glance
- **IPv4 only**: network details filter out IPv6 addresses throughout; only human-friendly addresses shown
- **Menu bar drag fix**: reordering menu bar metrics now tracks the mouse precisely regardless of where within the row you grab
- **Panel reordering fix**: drag-to-reorder in Settings → Panels no longer flickers when crossing card boundaries
- **Settings row spacing**: metric rows in Settings now have consistent horizontal padding

### v0.3.7: UI improvements *(2026-07-03)*
- **Full-card tap**: every overview panel is now fully tappable to open its detail view, not just the chart area
- **Disk detail**: new Storage section at the top shows volume name, a used/free fill bar, and GB counts; redundant header text removed from the read/write section
- **GPU detail**: each display now shows its color profile, True Tone badge, and connection type (Built-in / HDMI / DisplayPort / Thunderbolt)

### v0.3.6: Network & notification improvements *(2026-07-03)*
- **Primary network interface** highlighted in green and sorted to the top in both the overview IP list and network detail view
- **Ping server setting** in Settings → Metrics: choose between Apple (default), Cloudflare (1.1.1.1), Google (8.8.8.8), or Quad9 (9.9.9.9); switching takes effect immediately
- **Notification permissions** requested at launch so the dialog appears proactively rather than silently failing later
- **Notification status banner** in Settings → Updates warns when notifications are disabled with a direct link to System Settings
- **Bundle ID** changed to `com.performancemonitor`
- **Settings icon flicker** fixed: section icons no longer animate on each metrics update

### v0.3.5: Battery card improvements *(2026-07-03)*
- **Battery overview card** shows an explicit "Charging" / "On Battery" status label, charging wattage clearly labelled as charging speed, and time remaining on battery, with "0h 0m" suppressed when nearly full
- **Battery detail icon** reflects actual charge level (0 / 25 / 50 / 75 / 100%) and adds a bolt when charging, updating live
- **Periodic update checks** every 3 hours while the app is running

### v0.3.4: In-app update checker *(2026-07-03)*
- **Updates tab** in Settings checks GitHub on launch and notifies when a new version is available
- **System notification** with three actions: Update Now, Remind Me Later, Skip This Version
- **One-click install**: downloads the release zip, replaces the app bundle, and relaunches automatically; falls back to revealing the new app in Finder if permissions prevent replacement
- **Configurable snooze**: set the "Remind Me Later" duration to 1, 3, 7, or 14 days from Settings → Updates
- **Settings window focus** fixed: no longer hides behind other apps on open
- **Settings window sizing**: all tabs now auto-size to their content, no scrolling required

### v0.3.3: Extended temperature sensors, multi-generation Apple Silicon support *(2026-07-03)*
- **Extended SMC sensor coverage** across all Apple Silicon generations (M1 / M2 / M3 / M4): CPU and GPU temperatures now read correctly on all chips including M3 (Te\*/Tf\* keys) and M4
- **Trackpad temperature**: Force Touch haptic actuator sensors (M3/M4 TD\* grid) averaged into a single Trackpad entry; individual palm-rest sensors shown on M1/M2
- **System group**: Trackpad, WiFi Proximity, Airport Proximity, Charger Proximity, and board sensors grouped under an expandable System row that starts open
- **Storage group**: SSD temperature shown with expandable sub-rows for Macs with multiple drives (up to 4 SSDs mapped)
- **Memory group**: Memory module temperatures shown with expandable sub-rows
- **Airflow temperatures**: Intake air temperature (TaLP / TaRF) shown alongside each fan's RPM in the Fans section
- **Battery thermistors** suppressed from temperature list (already shown in the Battery detail view)

### v0.3.2: Butterfly charts, VPN indicator, temperature colours *(2026-07-03)*
- **Network and Disk detail charts** redesigned as butterfly charts: download/read grows upward, upload/write grows downward on a shared scale with max, midpoint, and 0 labels outside the chart area so they never overlap the data
- **VPN shield** always visible in the Network overview card: green when a VPN is active, blue specifically for FortiClient, grey when off
- **Temperature colour coding** in the Thermal and Battery detail views: CPU/GPU thresholds at 60 / 75 / 90 °C (green → yellow → orange → red); Battery at 35 / 45 / 55 °C

### v0.3.1: Persistent settings *(2026-07-02)*
- All settings now survive restarts and app updates: panel order and visibility, alert toggles and thresholds, menu bar style and metric, refresh interval, card styles (area/gauge), dock visibility, and all other preferences
- Dock icon option fixed: no longer reappears after closing Settings
- Settings use `UserDefaults` with stable keys; new settings added in future versions default gracefully without breaking existing saved data

### v0.3.0: Settings tabs, visual panel manager, configurable alerts *(2026-07-02)*
- **Settings redesigned** into four tabs: General, Metrics, Alerts, History, and Panels
- **Visual panel manager**: drag-and-drop mini grid in Settings → Panels mirrors the actual layout; drag any card to reorder, including moving Network and Bluetooth between grid rows; tap the eye icon to show or hide individual panels
- **Configurable alerts**: each metric (CPU, Memory, Disk, GPU, Thermal) has its own enable toggle and threshold slider; alerts are fully independent of each other
- **Unified panel layout**: full-width cards (Network, Bluetooth) can now be positioned anywhere in the overview, appearing between grid rows as you arrange them

### v0.2.2: GPU utilization, menu bar sparkline, Settings fix *(2026-07-01)*
- **GPU utilization %**: live usage read from `IOAccelerator`; GPU card switches between chart, gauge, and info (GPU name + displays) views from the card menu
- **Menu bar sparkline**: mini live chart in the menu bar showing the last 30 seconds of the selected metric; toggle between sparkline and plain text in Settings → Menu bar style
- **Settings window** now opens in front correctly on menu bar-only apps

### v0.2.1: Disk card redesign, UI polish *(2026-07-01)*
- **Disk card** replaced the unlabelled single sparkline with a labelled butterfly chart: read speed (indigo) grows upward, write speed (purple) grows downward, on a shared scale
- **Disk gauge mode**: new ring view showing disk used %, with free / total GB alongside
- **Chart styles simplified**: line and bar removed everywhere; only Area and Gauge remain
- **Centered values** across all overview cards (CPU, Memory, Thermal, Battery, GPU, Disk)

### v0.2.0: SMC temperatures, fan readings, network connection indicators *(2026-07-01)*
- **Thermal card** on the main overview now shows CPU, GPU, and Battery temperatures simultaneously, each colour-coded
- **SMC temperature fix**: resolved a critical bug where `dataType` was read from the wrong IOKit response, causing temperatures to disappear entirely
- **Fan RPM fix**: corrected data-type decoding (float vs fixed-point) and key name detection; fans now labelled **Left** / **Right** on two-fan Macs
- **Fan control removed**: SMC writes require a root-level privileged helper; unprivileged writes return `kIOReturnError`. Fan speeds remain read-only.
- **Network connection indicators**: WiFi and Ethernet icons shown left of bandwidth speeds; primary connection is green, secondary (when both active) is white; updates in real time when connections change

### v0.1.1 *(2026-07-01)*
- Bluetooth battery percentage for AirPods (Left/Right/Case) and BLE devices (e.g. Logitech MX Master via GATT)
- Ring gauge chart style for CPU, Memory, and Disk cards

### v0.1.0 *(2026-07-01)*
- Initial release: CPU, Memory, Network, Disk, GPU, Battery, Bluetooth, Thermal overview
