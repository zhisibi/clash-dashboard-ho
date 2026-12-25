# Mimi Panel (HarmonyOS)

English · [简体中文](README.md)

A native HarmonyOS control panel written in **ArkTS + ArkUI (Stage model)** for the `external-controller` RESTful API of mihomo-compatible backend cores. The UI follows Zashboard.

> The app **does not contain a proxy core** and never starts a proxy service. It needs a backend that is already running (a core on your router or a LAN computer, or the external controller exposed by a backend client on the phone).

| Item | Value |
| --- | --- |
| App name | Mimi Panel (咪咪面板) |
| bundleName | `com.zhisibi.mimipanel` |
| Version | 1.5.30 (versionCode 1063000) |
| Minimum OS | HarmonyOS 6.0 (`compatibleSdkVersion: "6.0.0(20)"`) |
| Target OS | HarmonyOS 7 (`targetSdkVersion: "26.0.0"`, API 26) |
| Tooling | DevEco Studio 26.0.0 Release (26.0.0.821) or the matching Command Line Tools |
| UI languages | Simplified Chinese and English (Settings → Language, can follow the system) |

## What's new in 1.5.30
- **New Rule staging removed**: the dialog keeps only Cancel / Apply (Apply writes the rule now and reloads); the top-right "Apply N" staged entry on the Connections and Rules pages and the staging queue are gone, and the dialog hint is updated to match. The ⊕/menu entry points, the three insert positions, error passthrough and interleaved-must insertion are unchanged.

## What's new in 1.4.1
- **Widgets are interactive now**: the desktop / minus-one-screen cards gain a mode segment (Rule / Global / Direct, current mode highlighted, modes the backend does not offer are hidden) and line switching - a dedicated Switch button on the wide card, tap-the-line-row on the compact one. Taps are executed by the form process directly against the backend (PATCH /configs for mode; the line button cycles the main selectable group to its next leaf line), the result is written back to the card at once, and failures show a one-line note on the card. A full line list cannot pop up on a form card (platform restriction), so cycling plus tap-to-open-the-app is the most complete in-card flow; when the app returns to the foreground it refetches config and routing to line up with card actions.
- Privacy policy bumped to version 4: card taps use the backend details saved on the device and talk only to your own backend; consent is asked again after upgrading.

## What's new in 1.4.0
- **Egress check**: a new card on the Overview page checks - only when tapped, never automatically or in the background - this device's network exit IP, flag, country / region / city, ISP, request latency and check time; tap the IP to copy it. Data comes from ipwho.is, falling back to Cloudflare trace (IP + country code); plain HTTPS requests that never carry the backend address or secret. When device traffic goes through the backend, this is the backend egress.
- **Desktop / minus-one-screen service widgets**: two sizes (2x4 wide, 2x2 compact) with a gradient tinted by the current accent, showing connection state and backend label, live up / down speeds, active connections, the current line, totals / memory, the latest egress location and the update time. While the app runs, data is pushed to the cards live; tap a card to open the app. When the app is not running, cards show the latest snapshot and refresh on the system's schedule. Card data comes from a snapshot the app writes to its on-device Preferences; the cards make no network requests and never see the backend secret.
- Privacy policy bumped to version 3 (egress-check networking - on tap only, and the service sees the exit IP - plus the local widget snapshot), so consent is asked again after upgrading.

## What's new in 1.3.5
- **New fresh-install defaults**: the default accent is now red ("Huawei red"); frosted glass is on by default (custom material, blur strength 20, card opacity 20%); immersive light is on by default; the nav bar immersive light stays on by default; list-row blur stays off by default. Settings saved by existing installs are unaffected.

## What's new in 1.3.4
- **Equal, smaller chart cards on the Overview page**: the live-speed and memory line-chart cards are now exactly the same height - the speed card's legends moved into its title row, both charts are 104 vp high, and card padding is slightly tighter; both cards are shorter than before.

## What's new in 1.3.3
- **Security fixes (from the post-1.3.2 security review, mirrored on Android)**: stricter backend address validation - the host must be an IP or domain name; addresses containing @ / ? # or spaces are rejected (they would send the request, secret included, to a different server), and the path prefix rejects ? # and .. as well. The WebSocket secret now travels only in the Authorization header instead of a URL query parameter (which leaks into server / intermediary logs). Using HTTP with a public address shows a warning in the form that the secret will be sent unencrypted.

## What's new in 1.3.2
- **Settings menus are all cards now**: on the settings home (first level) each section entry is its own card instead of sharing one big card; on every sub-page each item (switches, inputs, sliders, backend entries, custom blocks, crash-log entries) is its own card too, with 10 vp gaps - no more shared group card.
- **Sub-page group titles match the first level**: group titles grow from 14 vp to the same 18 vp as the settings home entries and use the main text color; the fold chevron stays.

## What's new in 1.3.1
- **Cards tinted by the theme**: every card now mixes a hint of the current accent into its surface (6% in light mode, 10% in dark), so switching accents re-tints all cards, settings groups and the glass material at once; the mix happens before opacity handling, so frosted-glass and wallpaper modes get it too.
- **Collapsible settings groups**: on every settings sub-page, tapping a group title folds or unfolds its card (the chevron turns with the global motion, instantly when animations are off). Fold state is remembered per group on the device, so long pages stay short.

## What's new in 1.3.0
- **Gentle review prompt** (same spec as MimiFTP / MimiSSH): after 3 days installed, 5 launches and 3 successful backend connections, a soft card appears above the bottom bar inviting a review on AppGallery - at most once per 90 days and 3 times in total; "Later" snoozes 60 days, "Rate" / "Don't remind me" stop it for good. The card offers the feedback group first, and Settings > About keeps a permanent rate entry. State stays on the device.
- **Global transition animations**: one motion module (`common/Motion.ets`, 150-300 ms, decelerating, no bounce) now drives tab switches, the nav bar folding in and out, settings groups and empty-state cards appearing, the failure banner and the review card. New "Transition animations" switch in Settings > Panel > Appearance (on by default); off - or a system animation scale of 0 - makes every switch instant.
- **Nav bar immersive light** option (Settings > Panel > Navigation Bar, ported from MimiSSH): a floating capsule bar using the system immersive material (ImmersiveMaterial THIN) on API 26 devices that support it, falling back to heavy frosted glass with hairline and refraction rims; the selected tab only takes the accent color. **While it is on, the bar stays put and never auto-hides**, regardless of the auto-hide switch. On by default; turning it off restores the previous bar and its auto-hide behaviour.

## What's new in 1.2.10
- When the server has a label, the Overview header shows only the connection status and the label, without the "Overview" title or the core version.

## What's new in 1.2.9
- Settings > About now lists the feedback group 1127250124; tap to copy the number.

## What's new in 1.2.8
- The update check now goes through Huawei AppGallery (StoreKit update service): tap Settings > About > Version and the system's update prompt appears when a newer version exists; GitHub is no longer contacted. Privacy policy updated to match.

## What's new in 1.2.7
- New: tap Settings > About > Version to check the GitHub repo's latest release; when a newer one is out, a dialog offers to open the download page.
- The privacy policy now covers the update check's network access; privacy policy version 2 (you'll be asked to agree again after upgrading).

## What's new in 1.2.6
- Every latency-test button on the Routing page now animates on press and keeps spinning until the test ends: the header "test all" and the group sheet's test button turn into a spinner, and while a whole group or provider is tested, each line's latency pill spins too.

## What's new in 1.2.5
- The contact at the end of the privacy policy and user agreement is now the developer's email: zhisibi@163.com.

## What's new in 1.2.4
- Fixed the privacy policy and user agreement pages not scrolling and their back button not responding (the touch blocking added in 1.2.3 also blocked the page's own content).
- The developer shown in About, the privacy policy and the user agreement is now Zhang Shibo; both documents are dated October 9, 2026.

## What's new in 1.2.3

- Line-group sheet (subtitle "Selector · 5 lines · now …"): the ⚡ latency-test button no longer sits under the system close button (X). The sheet hides the system close and shows ⚡ Test and ✕ Close side by side, each with a 48 vp touch target; dragging the sheet down still closes it. The connection-details sheet's **Close** button gets the same fix.
- Line cards: the latency pill (e.g. 96, 241) no longer covers the line's current selection. The chip row takes the width left of the pill and the last chip ends in an ellipsis instead of running under it (Chinese and English UI).
- With frosted glass (or a wallpaper) on, the Privacy Policy / User Agreement opened from Settings → About was see-through: the About page and the bottom bar showed through the text. These pages now draw an opaque page-color base first, with the glass gradient or a strongly blurred, dimmed wallpaper only on top of it; they fully cover the bottom bar and block touches beneath. The back button has a 48 vp touch target.
- Same class of problem fixed elsewhere: the consent screen shown again after withdrawing consent no longer has a black background when a wallpaper is set; the backend editor, crash-log sheet and accent-color popup are no longer translucent with a wallpaper and glass off; with glass on every sheet's base is at least 88% opaque over the system blur, so its text never mixes with the page beneath.

## What's new in 1.2.2

- Fixes the AppGallery pre-listing check "scrolling to a boundary should give feedback" (flagged on the Settings page of a foldable, folded and unfolded):
  - Swiping between pages now bounces past the first page (Overview) and the last page (Settings).
  - Every scrollable area (all six pages, every Settings sub-page, the consent and setup screens, the privacy policy / user agreement, the backend editor, the line-group sheet, connection details and crash logs) bounces at the top and bottom, even when the content is shorter than the screen.
  - Empty, loading and error states on Routing, Connections, Logs and Rules are now scrollable too, so they bounce and still support pull-to-refresh.

## What's new in 1.2.1

- Fixes the AppGallery pre-listing color-contrast check: **Save & Connect** and **Test Connection** are never shown in a faded disabled state; they validate on tap, show a toast and highlight the missing field.
- Secondary text, labels, placeholders, status colors and all 7 accent presets (light and dark) now meet WCAG contrast (text 4.5:1, icons 3:1), checked by `scripts/check-contrast.py`.

## What's new in 1.2.0

- **English UI.** Settings → **Language** offers Follow system (default), 简体中文 and English. The choice is saved locally and applies **immediately, without a restart**.
- Every screen is translated: Overview, Routing, Rules / Rule Sets, Connections, Logs, all Settings pages, About, the backend form, the first-launch consent screen, crash logs, toasts, dialogs, empty and error states, units and relative times, accent color names, and the glass / light settings.
- English versions of the [Privacy Policy](docs/privacy_en.md) and [User Agreement](docs/agreement_en.md), shown in the app when the UI is in English.
- Layout tuned for longer English labels (short bottom-nav labels, auto-shrinking text, ellipsis instead of overlap).

See the Chinese README for the full changelog.

## Features

| Page | Features |
| --- | --- |
| Overview | Live up/down speed, totals, active connections, memory, speed and memory charts, top hosts, quick mode switch |
| Routing | Group cards (1–3 per row), line selection, group / line latency tests, latency colors, sorting, regex search, hide unavailable lines, GLOBAL and hidden groups, unpin, line sources (usage / expiry, update, health check) |
| Rules | Rule list (virtual scrolling) with hit counts, enable / disable single rules, rule set updates, line chain and latency |
| Connections | Active / closed / all, regex search, source IP filter, 11 sort fields, compact mode, close one / filtered / all, details (copyable), pause |
| Logs | Log level, type filter, regex search, pause, clear, newest-first toggle, copy, save as text file |
| Settings | Language, backends and core maintenance, theme and accent color, frosted glass, immersive light, wallpaper, latency test options, retention, crash logs, About |

## Building

Open the project in DevEco Studio 26.0.0 Release and run `Build → Build Hap(s)/APP(s)`, or use the Command Line Tools:

```bash
hvigorw --mode module -p module=entry@default -p product=default -p buildMode=release assembleHap --no-daemon
```

Output: `entry/build/default/outputs/default/entry-default-unsigned.hap`. Installing on a real phone needs signing with your own Huawei developer account (DevEco Studio → `File → Project Structure → Signing Configs` → automatic signing).

## Translations

UI strings live in `entry/src/main/ets/common/i18n/StringsZh.ets` and `StringsEn.ets` and are read through `t(key)` from `common/I18n.ets`. Legal texts are generated from `docs/*.md` with `python3 scripts/gen-legal.py`. Run `python3 scripts/check-i18n.py` to verify both tables have the same keys, every key used in code exists, and no Chinese text is left in `.ets` outside the Chinese tables.

## License and privacy

No account, no data collection, no third-party SDKs; backends, secrets and settings stay on the device. See the [Privacy Policy](docs/privacy_en.md).
