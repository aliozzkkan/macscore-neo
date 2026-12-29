<p align="center"><a href="../README.md">Türkçe</a> · <strong>English</strong> · <a href="./de.md">Deutsch</a> · <a href="./fr.md">Français</a> · <a href="./es.md">Español</a> · <a href="./it.md">Italiano</a> · <a href="./pt-BR.md">Português (Brasil)</a> · <a href="./ja.md">日本語</a> · <a href="./ko.md">한국어</a> · <a href="./zh-Hans.md">简体中文</a> · <a href="./ru.md">Русский</a></p>

<p align="center"><img src="https://aliozzkkan.github.io/macscore-neo/icon.png" width="96" alt=""></p>
<h1 align="center">MacScore Neo</h1>

<p align="center"><strong>Check your MacBook’s health and know what to look for before buying a used Mac.</strong></p>
<p align="center">Free and open source · macOS 13+ · Apple Silicon &amp; Intel · <a href="https://github.com/aliozzkkan/macscore-neo/releases/tag/v2.2.0">v2.2.0</a></p>

<p align="center">
  <strong><a href="https://github.com/aliozzkkan/macscore-neo/releases/download/v2.2.0/MacScore-Neo.dmg">↓ Download for Mac (DMG)</a></strong> ·
  <a href="https://github.com/aliozzkkan/macscore-neo/releases/download/v2.2.0/MacScore-Neo.zip">ZIP</a> ·
  <a href="https://aliozzkkan.github.io/macscore-neo/launch-en.mp4?v=6">Watch the video (EN)</a> ·
  <a href="https://aliozzkkan.github.io/macscore-neo/?lang=en">Website</a>
</p>

![My Mac · How’s your MacBook doing?](https://aliozzkkan.github.io/macscore-neo/en-owner.jpg)

*Screenshots show sample data.*

## Neo · Classic

Choose Neo or Classic from the palette menu at the top right. Switching themes keeps your scan results.

<details>
<summary>Classic</summary>

![MacScore Neo · Classic](https://aliozzkkan.github.io/macscore-neo/en-classic.jpg)

</details>

## Your first scan

1. **[Download the DMG](https://github.com/aliozzkkan/macscore-neo/releases/download/v2.2.0/MacScore-Neo.dmg)** and open it. Drag MacScore Neo to **Applications** on the right. Eject the disk when copying finishes. The [ZIP](https://github.com/aliozzkkan/macscore-neo/releases/download/v2.2.0/MacScore-Neo.zip) contains the same app.
2. Open MacScore Neo from Applications. Use the globe in the top right to choose a language. Version 2.2.0 is signed with Developer ID and notarized by Apple.
3. Choose **My Mac** or **Buying a Mac**, select **Quick** and click **Scan**. Both views use the same measurements. The buyer view puts transfer warnings first.

## Which scan should I run?

| Mode | Duration | What you learn |
| --- | --- | --- |
| **Quick** | Varies by Mac | Model, chip, memory, storage, battery health and transfer warnings. No load test. |
| **Full** | 3 min | How the CPU, graphics and memory behave under load. |
| **Deep** | 15 min | How performance and thermal conditions change during a longer workload. |

Full and Deep use the same scoring rules. Save your work first. Skip load tests if the battery is swollen, the Mac is damaged or it gets unusually hot. [Load safeguards in Turkish](../docs/method.md#yük-korumaları)

## Why can a Mac with 93% battery capacity score 95?

The example Mac has **93% maximum battery capacity**, 300 cycles and no service warning. Open **Score breakdown** to see where it lost points.

| Check | Points earned | Deduction |
| --- | ---: | ---: |
| Battery health | 20 / 25 | −5 |
| Drive SMART status | 10 / 10 | 0 |
| Available system crash records | 2 / 2 | 0 |
| **Checks completed** | **32 / 37** | **−5** |

Checks worth 63 points are still pending. If they all pass, this Mac can reach **32 + 63 = 95**. That is why the app displays a **preliminary score**. Further findings can lower it.

Only the largest battery deduction applies across capacity, cycles and service status. Serious findings can cap the overall score. Missing required battery or disk data prevents scoring. [Scoring rules in Turkish](../docs/method.md) · [Scoring code](../Sources/macscore/ScoreV2.swift)

## Buying a used MacBook

> [!IMPORTANT]
> **A Mac scoring 95 can still have Activation Lock enabled.** Check transfer warnings separately. The hardware score cannot establish ownership, predict remaining life or estimate a resale price.

| Transfer check | Physical tests |
| --- | --- |
| [![Sample Mac with Activation Lock enabled](https://aliozzkkan.github.io/macscore-neo/en-risk.jpg)](https://aliozzkkan.github.io/macscore-neo/en-risk.jpg) | [![The 13 guided physical checks](https://aliozzkkan.github.io/macscore-neo/en-tests.jpg)](https://aliozzkkan.github.io/macscore-neo/en-tests.jpg) |

- [ ] Ask for permission to scan. Compare the model, chip, memory and storage with the listing.
- [ ] Check Activation Lock, device management and automated enrollment. Wait for the seller to resolve any transfer blocks before paying.
- [ ] Start the 13 **Physical Tests**. Inspect display patterns, press the keys, drag across the trackpad and try the ports. You record the results.
- [ ] Connect the Mac to the internet and check setup with the seller before paying. A clean scan cannot rule out hidden faults or management prompts during setup.

## Privacy and reports

Scans run on the Mac. No account is required. You choose whether to save or share a report. Camera and microphone permissions are requested during the relevant tests. Open signed seller reports in the app. The command line and standalone HTML verifier are in Turkish.

## For developers

<details>
<summary><strong>Build from source and run tests</strong></summary>

Use macOS 13 or later with Xcode tools supporting Swift 5.9 or later.

```sh
git clone https://github.com/aliozzkkan/macscore-neo.git
cd macscore-neo
make neo
make check
make test-neo
```

Local builds produce `dist/MacScore-Neo.zip` without Apple notarization. `make check` runs Swift and command-line tests. `make test-neo` checks the bundle, processor architectures and UI components.

</details>

When [reporting a bug](https://github.com/aliozzkkan/macscore-neo/issues/new), include the macOS and app versions, language, scan mode and reproduction steps. Omit serial numbers, personal reports, QR codes and credentials. Preserve numbered placeholders when editing [translations](../Locales).

---

[GPL-3.0-only](../LICENSE) · [MacScore / MIT](../NOTICE-MIT) · [Tabler Icons](../Portable/buyer.html) · [GitHub Issues](https://github.com/aliozzkkan/macscore-neo/issues)
