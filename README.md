<div align="center">

# 📡 Spectrum Waterfall Suite

### Live spectrum & waterfall displays for LTE, 5G NR n78 and Wi-Fi bands on a USRP B200, plus one-click "is anything transmitting here?" band-activity checks

![MATLAB](https://img.shields.io/badge/MATLAB-R2026a-orange?logo=mathworks&logoColor=white)
![Hardware](https://img.shields.io/badge/SDR-USRP%20B200-blue)
![Bands](https://img.shields.io/badge/bands-LTE%20B1%20%7C%20B3%20%7C%20B8%20%7C%20B20%20%7C%20NR%20n78%20%7C%20Wi--Fi%202.4%20%7C%205%20GHz-success)
![Simulation](https://img.shields.io/badge/built--in%20simulator-no%20radio%20needed-lightgrey)

</div>

---

Every band script opens a live window with the **running-average spectrum and the latest row's peak** on top and a scrolling **peak-hold waterfall** underneath. Bands wider than one B200 capture are covered by **retuning the radio across several centre frequencies and stitching the pieces into one row**. Each script also has a **built-in simulator**, so you can try everything, and run the whole test suite, without a radio plugged in.

## 🗺️ Where the bands sit

Frequencies are exactly the ranges each script displays (MHz). Positions below are **not to scale**.

~~~text
 MHz   791        862  880    960        1710      1880 1920  1980 2110  2170   2400 2483.5    3300          3800        5150              5895
       |           |    |      |           |          |   |     |   |     |      |     |        |             |           |                 |
       [== B20 DL ==]   [= B8 UL =]        [== B3 UL ==]  [= B1 UL =]            [Wi-Fi 2.4]     [======= n78 =======]     [===== Wi-Fi 5 =====]
                   [== B20 UL ==][= B8 DL =]          [== B3 DL ==] [== B1 DL ==]
       |___________ sub-GHz ___________|   |_____________ 1.7 - 2.5 GHz _____________|        |___ mid-band ___|           |_____ 5 GHz _____|

       LTE FDD pairs:  B20 = 791-821 DL / 832-862 UL (reversed duplex)   B8 = 925-960 DL / 880-915 UL
                       B3  = 1805-1880 DL / 1710-1785 UL                B1 = 2110-2170 DL / 1920-1980 UL
       TDD / unlicensed: n78 = 3300-3800 (DL and UL share the band)     Wi-Fi 2.4 GHz = 2400-2483.5     Wi-Fi 5 GHz = 5150-5895
~~~

```mermaid
flowchart LR
    L["Waterfall_Launcher.mlx<br/>(pick a band, run)"] --> UL["B1 / B3 / B8 / B20<br/>UL scripts"]
    L --> NW["N78 / WiFi24 / WiFi5"]
    CLI["Command line"] --> ALL["All 11 *_Waterfall scripts<br/>(LTE DL + UL, n78, Wi-Fi)"]
    BAC["Band_Activity_Check<br/>(LTE B1/B3/B8/B20, DL + UL)"] --> ALL
    CAB["Check_All_Bands<br/>(all 11 bands)"] --> ALL
    ALL --> SDR["USRP B200<br/>comm.SDRuReceiver"]
    ALL -. "'Simulate',true" .-> SIM["Built-in simulator<br/>simFrame"]
    ALL --> OUT["out struct:<br/>fMHz, waterfallDB, avgDB, ..."]
    OUT --> DET["detectBandActivity"]
    DET --> TBL["activity table:<br/>active? occupied MHz, regions"]
    TESTS["test_*.m"] --> CHK["checkULWaterfall"]
```

## ✨ What it does

- **Live waterfall per band.** Top panel: running-average spectrum (blue) and the peak of the latest row (red), in dBFS/Hz. Bottom panel: waterfall (`turbo` colormap, default colour scale −115 to −55 dBFS/Hz) with the newest row at the top and a "Seconds ago" axis.
- **Peak-hold rows.** Each waterfall row is the peak power seen during about `rowTime` seconds, so short bursts (uplink traffic, Wi-Fi packets) still show up.
- **Multi-segment stitching.** The band is split into `nSeg = ceil(span / (0.8·Fs))` pieces. On multi-segment bands the radio retunes for each piece and discards `settleFrames = 2` captures after each retune. White dotted lines mark the seams.
- **LO/DC leakage removal.** Bins within ±`dcHalfHz` of each tuned centre are replaced by a straight line between clean bins on either side.
- **Windowed averaged periodogram.** Periodic Hann window, 2048- or 4096-point FFT, averaged over `nFFT` blocks per capture (~10 ms).
- **Overflow counter** shown in the plot title along with segments, seconds per row and captures.
- **Built-in simulator** (`'Simulate',true`): white noise at −110 dBFS/Hz, a −60 dBFS DC/LO spike at each tuned centre, and band-specific synthetic emitters (steady LTE-like carriers, GSM-like carriers and bursts, a UMTS-like carrier, bursty uplink allocations, Wi-Fi channels, Bluetooth LE-like channels, TDD carriers).
- **Activity detection.** `detectBandActivity` labels each band active or inactive, lists occupied frequency regions and classifies them as *steady* or *bursty*.
- **Batch checks.** `Band_Activity_Check` (the 8 LTE DL/UL combinations) and `Check_All_Bands` (all 11 band views) run the waterfalls without plots and print a summary table.
- **Offline test suite.** 14 `test_*.m` scripts check the simulated outputs and the detector.

## 📋 Band reference

All scripts use the **USRP B200** (`comm.SDRuReceiver`, `'Platform','B200'`), master clock rate = `Fs`, `DecimationFactor` 1, `OutputDataType` `'single'`, default serial `'32528BD'`. Segment counts are computed by the code as `ceil(span / (0.8·Fs))` and match the values asserted in the tests.

| Band view | Script | Range (MHz) | Span (MHz) | Fs (MS/s) | FFT N | Bin (kHz) | FFTs/capture | Segments | Default gain (dB) | DC notch ±(kHz) | Target row time (s) | Rows kept (history) | Test script |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| LTE B20 DL | `B20_DL_Waterfall.m` | 791–821 | 30 | 40 | 2048 | 19.5 | 200 | 1 | 30 | 40 | 0.1 | 100 (~10 s) | `test_B20_DL_Waterfall.m` |
| LTE B20 UL | `B20_UL_Waterfall.m` | 832–862 | 30 | 40 | 2048 | 19.5 | 200 | 1 | 40 | 40 | 0.1 | 100 (~10 s) | `test_B20_UL_Waterfall.m` |
| LTE B8 UL | `B8_UL_Waterfall.m` | 880–915 | 35 | 50 | 4096 | 12.2 | 120 | 1 | 40 | 40 | 0.1 | 100 (~10 s) | `test_B8_UL_Waterfall.m` |
| LTE B8 DL | `B8_DL_Waterfall.m` | 925–960 | 35 | 50 | 4096 | 12.2 | 120 | 1 | 30 | 40 | 0.1 | 100 (~10 s) | `test_B8_DL_Waterfall.m` |
| LTE B3 UL | `B3_UL_Waterfall.m` | 1710–1785 | 75 | 50 | 4096 | 12.2 | 120 | 2 | 45 | 40 | 0.1 | 100 (~10 s) | `test_B3_UL_Waterfall.m` |
| LTE B3 DL | `B3_DL_Waterfall.m` | 1805–1880 | 75 | 50 | 4096 | 12.2 | 120 | 2 | 30 | 40 | 0.1 | 100 (~10 s) | `test_B3_DL_Waterfall.m` |
| LTE B1 UL | `B1_UL_Waterfall.m` | 1920–1980 | 60 | 40 | 2048 | 19.5 | 200 | 2 | 45 | 40 | 0.1 | 100 (~10 s) | `test_B1_UL_Waterfall.m` |
| LTE B1 DL | `B1_DL_Waterfall.m` | 2110–2170 | 60 | 40 | 2048 | 19.5 | 200 | 2 | 30 | 40 | 0.1 | 100 (~10 s) | `test_B1_DL_Waterfall.m` |
| Wi-Fi 2.4 GHz | `WiFi24_Waterfall.m` | 2400–2483.5 | 83.5 | 50 | 2048 | 24.4 | 240 | 3 | 35 | 400 | 0.3 | 100 (~30 s) | `test_WiFi24_Waterfall.m` |
| 5G NR n78 (TDD) | `N78_Waterfall.m` | 3300–3800 | 500 | 50 | 2048 | 24.4 | 240 | 13 | 45 | 400 | 0.4 | 75 (~1 min) | `test_N78_Waterfall.m` |
| Wi-Fi 5 GHz | `WiFi5_Waterfall.m` | 5150–5895 | 745 | 50 | 2048 | 24.4 | 240 | 19 | 65 | 400 | 0.4 | 60 (~1 min) | `test_WiFi5_Waterfall.m` |

Notes from the code comments:
- Downlink gain defaults to 30 dB ("downlink is strong; lower than the uplink default"). Uplink defaults are 40–45 dB. Wi-Fi 5 GHz uses 65 dB ("45 dB left most 5 GHz signals below the colour scale").
- B3 uses 50 MS/s "to keep it to two segments; watch the overflow counter". B8 uses 50 MS/s so the 35 MHz band fits in one capture away from the filter edges.
- On multi-segment bands each segment is watched for only part of every row, so very short bursts can be missed. n78 and Wi-Fi 5 GHz "show which channels are in use rather than catching every burst".
- B20 is reversed duplex: its downlink (791–821 MHz) sits below its uplink (832–862 MHz).

## 🗂️ Repository structure

~~~text
.
├── Waterfall_Launcher.mlx        Live Script launcher: pick a band from a drop-down and run
│
├── B20_DL_Waterfall.m            LTE B20 downlink  791-821 MHz
├── B20_UL_Waterfall.m            LTE B20 uplink    832-862 MHz
├── B8_UL_Waterfall.m             LTE B8 uplink     880-915 MHz
├── B8_DL_Waterfall.m             LTE B8 downlink   925-960 MHz
├── B3_UL_Waterfall.m             LTE B3 uplink     1710-1785 MHz
├── B3_DL_Waterfall.m             LTE B3 downlink   1805-1880 MHz
├── B1_UL_Waterfall.m             LTE B1 uplink     1920-1980 MHz
├── B1_DL_Waterfall.m             LTE B1 downlink   2110-2170 MHz
├── WiFi24_Waterfall.m            Wi-Fi 2.4 GHz     2400-2483.5 MHz
├── N78_Waterfall.m               5G NR n78 (TDD)   3300-3800 MHz
├── WiFi5_Waterfall.m             Wi-Fi 5 GHz       5150-5895 MHz
│
├── detectBandActivity.m          Decides whether a waterfall result contains real signals
├── Band_Activity_Check.m         Activity check over LTE B1/B3/B8/B20, DL and UL (function)
├── Check_All_Bands.m             Activity check over all 11 band views (script -> table "activity")
├── checkULWaterfall.m            Assertion helper used by the per-band tests (DL and UL alike)
│
├── test_B1_DL_Waterfall.m        ┐
├── test_B1_UL_Waterfall.m        │
├── test_B3_DL_Waterfall.m        │
├── test_B3_UL_Waterfall.m        │  Simulated run of each band script,
├── test_B8_DL_Waterfall.m        ├─ checked with checkULWaterfall
├── test_B8_UL_Waterfall.m        │
├── test_B20_DL_Waterfall.m       │
├── test_B20_UL_Waterfall.m       │
├── test_N78_Waterfall.m          │
├── test_WiFi24_Waterfall.m       │
├── test_WiFi5_Waterfall.m        ┘
├── test_detectBandActivity.m     Unit tests of the detector on synthetic spectra
├── test_Band_Activity_Check.m    End-to-end simulated test (expects 8 active rows)
├── test_Check_All_Bands.m        End-to-end simulated test (expects 11 active rows)
│
├── README.md
└── .gitignore
~~~

That is all 30 source files: 11 band scripts, 1 Live Script, 4 helpers/utilities, and 14 tests.

## 🧰 Prerequisites

**MATLAB.** `Waterfall_Launcher.mlx` was saved with **MATLAB R2026a (Update 3)**. No minimum release is stated in the code. The scripts use `tiledlayout`/`nexttile`, `xline`, `clim`, the `turbo` colormap, `strings` and `table`, so a reasonably recent release is needed.

**Toolboxes and support packages** (from the functions actually called):

| Requirement | Why |
|---|---|
| **Communications Toolbox Support Package for USRP Radio** | `comm.SDRuReceiver` (live capture). Not needed for `'Simulate',true` runs. |
| MATLAB base | Everything else: `fft`, `fftshift`, `ifft`, `inputParser`, `onCleanup`, plotting, `table`, `strings`. |
| MATLAB unit testing framework (built in) | Only if you run the tests through `runtests`. The tests also run as plain scripts. |

No other toolboxes are used. The code does not call LTE Toolbox, 5G Toolbox or WLAN Toolbox functions, and it does not decode anything. It only displays power spectra.

**Hardware (live mode only):**
- A **USRP B200**, connected and recognised by the support package. The scripts select it by serial number (default `'32528BD'`).
- The support package and its USRP drivers must be installed for live capture.

## 🚀 Quick start

~~~bash
git clone https://github.com/hmjasmi/usrp-waterfall-bands.git
cd usrp-waterfall-bands
~~~

Then, in MATLAB, `cd` into the folder.

### Option A: the Live Script launcher

1. Open `Waterfall_Launcher.mlx`.
2. In **Choose the band and options**, pick a band from the drop-down: `B1`, `B3`, `B8`, `B20`, `n78`, `WiFi24`, `WiFi5`.
3. Optionally set `simulate = true` (no radio), `runTest = true` (run that band's simulator test instead), `gain` (dB, empty = band default) and `rows` (stop after N rows).
4. Run the live script and **close the figure to stop**. A summary line is printed, e.g. rows, captures, overflows and seconds per row.

> ⚠️ The launcher maps `B1`, `B3`, `B8` and `B20` to the **uplink** scripts only (`B1_UL_Waterfall`, …). Its drop-down labels read "LTE B1 uplink (1920-1980 MHz)", and so on. To view an LTE **downlink**, call the `*_DL_Waterfall` function directly (Option B).

### Option B: command line, one band

~~~matlab
B8_UL_Waterfall                          % live, until you close the figure
B8_DL_Waterfall('Gain',25)               % LTE downlink, custom gain
N78_Waterfall('Serial','<your serial>')  % different B200
out = WiFi5_Waterfall('Simulate',true,'Rows',20)   % simulated, stops after 20 rows, returns data
B1_UL_Waterfall('Simulate',true)         % simulated live display
~~~

Every band function accepts the same name-value options:

| Option | Default | Meaning |
|---|---|---|
| `'Simulate'` | `false` | Use the synthetic signal source instead of the radio |
| `'Plot'` | `true` | Draw the spectrum and waterfall |
| `'Rows'` | `Inf` | Stop after this many waterfall rows |
| `'Serial'` | `'32528BD'` | Radio serial number |
| `'Gain'` | band-specific (see table) | Receive gain in dB |

When called with an output, the function returns a struct `out` with `band`, `rangeMHz`, `fMHz`, `binHz`, `Fs`, `N`, `segmentCentresMHz`, `segmentEdgesMHz`, `waterfallDB` (newest row first), `avgDB`, `rowPeriod`, `nRows`, `nCaptures`, `nOverflow`, `simEmittersMHz`, `simEmitterBWMHz` and `simFloorDB`.

### Option C: check activity on many bands

~~~matlab
% All 11 band views (script). Result goes to the workspace table "activity".
Check_All_Bands

% LTE B1/B3/B8/B20, downlink and uplink (function)
T = Band_Activity_Check;
T = Band_Activity_Check('Bands',{'B3','B8'}, 'Directions',{'DL'}, 'Rows',20);
T = Band_Activity_Check('Simulate',true);          % no radio
~~~

To skip a band in `Check_All_Bands`, comment out its line in `bandList`. Set `simulate = true` at the top to use the simulators. A band that errors is reported as `ERROR: ...` and the rest still run.

### Option D: the detector on its own

~~~matlab
out = B20_UL_Waterfall('Plot',false,'Rows',30);
r   = detectBandActivity(out);
r   = detectBandActivity(out, 'SteadyDB', 10, 'MinWidthMHz', 0.2);
disp(r.summary)        % e.g. ACTIVE: ... MHz in ... region(s): ...
~~~

`detectBandActivity` defaults: `SteadyDB` 8 (dB above floor in the average), `BurstDB` 18 (dB above floor in a row's peak-hold), `BurstFraction` 0.05 (share of rows that must exceed `BurstDB`), `MinWidthMHz` 0.15 (narrower runs are treated as spurs), `FloorPercentile` 5.

`checkULWaterfall(out, rangeMHz, nSeg)` is the assertion helper for simulated outputs. Despite its name it is used for both DL and UL tests.

## 🧪 Tests

All tests are **offline**: they use the scripts' built-in simulators or synthetic spectra, and none needs a radio.

~~~matlab
% Whole suite (script-based tests)
results = runtests(pwd)

% One test
runtests('test_N78_Waterfall')
test_detectBandActivity          % or just run the script
~~~

| Test | What it checks |
|---|---|
| `test_<band>_Waterfall.m` (11 files) | Runs the band script with `'Simulate',true,'Plot',false` (15 rows for LTE, 10 for n78/Wi-Fi), then `checkULWaterfall` checks: the frequency axis covers exactly the band on one uniform grid; the segment count (1, 2, 3, 13 or 19); each segment slice stays inside the usable 80 % of the capture; the waterfall and average are complete and finite; the noise floor is within 1.5 dB of the simulated −110 dBFS/Hz; the floor differs by less than 1 dB across seams; no DC spike more than 3 dB above the floor remains at any tuned centre; every simulated emitter is more than 20 dB above the floor in the peak-hold waterfall. |
| `test_detectBandActivity.m` | Synthetic spectra: noise only → inactive; steady 10 MHz carrier → active, ~10 MHz, steady; single-bin spur → inactive; bursts in 10 % of rows over 1 MHz → active, bursty; 4 dB floor tilt → inactive. |
| `test_Band_Activity_Check.m` | `Band_Activity_Check('Simulate',true,'Rows',10)` returns 8 rows, all active. |
| `test_Check_All_Bands.m` | Sets `forceSimulate = true`, runs `Check_All_Bands`, expects 11 rows, no `ERROR` rows, all active. **See the known issue below.** |

### ⚠️ Known issue: `test_Check_All_Bands`

`Check_All_Bands.m` starts with `clear` (line 9), which removes `forceSimulate` **before** the script checks for it (line 13). So `test_Check_All_Bands` does not actually force simulation. With a B200 attached it scans the real bands, and the "all active" assertion then depends on live traffic. Without a radio it fails when the radio cannot be opened. Workaround until fixed: set `simulate = true` in `Check_All_Bands.m`, or call the band scripts directly with `'Simulate',true`. The source files are kept unmodified here.

## ⚙️ Configuration

Each band script keeps its settings in labelled sections near the top:

| Section | Variables |
|---|---|
| `%% Band settings` | `bandName`, `band` (MHz range shown), `Fs`, `N` (FFT size), `nFFT` (FFTs per capture), `usable` (0.8, flat fraction of Fs), `settleFrames` (2), `dcHalfHz` |
| `%% Display settings` | `rowTime`, `nRows` (history length), `clims` (colour scale, [−115 −55]), `alpha` (0.15, running-average weight) |
| `%% Simulation settings` | `simFloor` (−110), `simDC` (−60), `simEmitters` (rows of centre MHz, bandwidth MHz, level dBFS/Hz, fraction of captures on) |
| `%% Options` | defaults for `'Serial'` and `'Gain'` |

Other places to tune: detection thresholds in `detectBandActivity.m`; the band list, row counts, `simulate` and `serial` in `Check_All_Bands.m`; `'Bands'`, `'Directions'`, `'Rows'`, `'Simulate'`, `'Serial'` in `Band_Activity_Check`.

Changing `band` or `Fs` changes the number of segments automatically. Keep each segment inside the usable 80 % of the capture, which the tests check.

## 🩹 Troubleshooting and notes

- **Radio not found / wrong radio.** Pass your own serial: `B1_DL_Waterfall('Serial','<serial>')`. The default `'32528BD'` is hardcoded in the scripts.
- **Overflows climbing.** Watch the overflow counter in the title. The B3 and B8 comments specifically say to watch it at 50 MS/s.
- **Uplink looks empty.** Handset uplink is bursty and weak. The uplink scripts use higher gain, and peak-hold rows are what reveal short bursts.
- **Compression on B8 uplink.** The comment notes the downlink starts at 925 MHz and suggests lowering the gain if you see compression.
- **Gaps at seams / missed bursts.** On multi-segment bands, dotted lines mark seams and each piece is observed only part of the time.
- **Launcher shows uplink only** for B1/B3/B8/B20 (see above).
- **Output labels.** The LTE uplink scripts set `bandName` to `'B1'`, `'B3'`, `'B8'`, `'B20'` (no "UL"), so `out.band` and the plot title omit "UL". The figure window name does say "uplink".
- **Nothing is saved to disk.** The scripts return data in `out` and draw figures. There are no hardcoded file paths.
- The code targets **MATLAB**. It relies on MATLAB graphics (`tiledlayout`, `clim`, `turbo`) and on `comm.SDRuReceiver`.

## 📄 License

Released under the [MIT License](LICENSE). Copyright © 2026 Hamad Yahya.

---

<div align="center">
Maintained by <b>Hamad Yahya</b> · Assistant Professor, Khalifa University
</div>
