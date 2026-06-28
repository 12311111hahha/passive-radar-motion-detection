# Passive Motion Detection via Communication Signals

A MATLAB **passive radar** pipeline that detects a moving target's **range** and
**velocity** without transmitting anything of its own. It exploits an existing
communication signal as the illuminator: a clean **reference** copy and an
echo-bearing **surveillance** copy are correlated to recover the target's delay
(range) and Doppler shift (radial velocity), and the result is tracked over time
to reconstruct the target's motion.

> Course project for *Signals & Systems*. Team project; all components were
> built collaboratively by the team. The accompanying written report and slides
> were produced by the team.

---

## Pipeline

```
reference + surveillance signals
        │
        ▼
 [Task 1]  Digital Down-Conversion (DDC) ──► Low-Pass Filter
        │
        ▼
 [Task 2]  Cross-Ambiguity Function over (delay τ, Doppler f_d)
        │        ├─ direct summation        (O(n²) baseline)
        │        └─ FFT-based correlation    (O(n log n) optimisation)
        ▼
        Range-Doppler map ──► peak ⇒ target range & velocity
        │
        ▼
 [Task 3]  Stack Doppler profiles across 0.5 s blocks
        ▼
        Time-Doppler spectrum ⇒ motion trajectory (approach / recede)
```

## Architecture diagram

![Passive radar motion detection workflow](assets/diagrams/architecture.png)

## Repository layout

```
passive-radar-motion-detection/
├── src/
│   ├── task1_ddc_lpf.m              # down-conversion + low-pass filtering
│   ├── task2_range_doppler.m        # cross-ambiguity (direct, O(n^2) baseline)
│   ├── task2_range_doppler_fft.m    # cross-ambiguity (FFT-accelerated)
│   └── task3_time_doppler_tracking.m# time-Doppler tracking across blocks
├── docs/
│   └── technical_notes.md           # method write-up and derivations
├── assets/
│   └── figures/                     # range-Doppler maps + time-Doppler tracking
├── data/
│   └── sample/                      # small processed range-Doppler matrices
└── .gitignore
```

## Methods implemented

- **Digital Down-Conversion (DDC)** to bring the signal of interest to baseband,
  followed by **Butterworth low-pass filtering**.
- **Cross-Ambiguity Function** — cross-correlation over a grid of delay bins
  (range) and Doppler frequencies (velocity).
- **FFT-based optimisation**: the per-delay Doppler correlation is computed as a
  single FFT of the point-wise product `surveillance .* conj(reference)`,
  replacing the inner sample/Doppler double loop. This reduces the per-delay
  cost from O(n²) to O(n log n) and produces the same range-Doppler map.
- **Peak detection** on `|Cor(τ, f_d)|` to estimate target range and radial
  velocity.
- **Time-Doppler tracking**: stacking the Doppler profile at the target range
  bin across consecutive 0.5 s blocks to reconstruct the motion trajectory.

### Parameters used

- Sampling rate ≈ 25 MHz; DDC offset −3 MHz; LPF cutoff 9 MHz (20th-order
  Butterworth).
- Delay grid τ ∈ {0 … 5} bins; Doppler grid f_d ∈ {−40 … 40} Hz (step 2 Hz).
- Carrier ≈ 2.123 GHz; 20 blocks of 0.5 s for tracking.

## Running it

Requires MATLAB with the Signal Processing Toolbox.

1. `task1_ddc_lpf.m` — reads a raw capture `data_<idx>.mat` (fields `seq_ref`,
   `seq_sur`) and writes `processed_signal/processed_signal_<idx>.mat`.
2. `task2_range_doppler.m` **or** `task2_range_doppler_fft.m` — reads a
   processed block and writes the range-Doppler matrix `Cor` (41×6).
3. `task3_time_doppler_tracking.m` — reads `A_TRD.mat` (the stacked
   time-range-Doppler tensor) and plots the time-Doppler spectrum.

> The multi-GB raw captures are **not** included. `data/sample/` contains two
> small processed range-Doppler matrices (`result1.mat`, `result1_fft.mat`,
> each a 41×6 complex `Cor`) so the output format is reproducible without the
> raw data.

## Results

`assets/figures/` contains real outputs:

| Figure | Shows |
|---|---|
| `task1_preproc_block01_*` | Reference/surveillance signals across raw → DDC → LPF stages |
| `range_doppler_block01/10/20.png` | Range-Doppler maps for several blocks (direct method) |
| `range_doppler_fft_block02.png` | Range-Doppler map from the FFT-accelerated method |
| `time_doppler_tracking.png` | Time-Doppler spectrum showing the target's motion |

The FFT-based correlator reproduces the same range-Doppler peaks as the direct
summation at substantially lower runtime.

> The exact wall-clock speedup depends on the machine and is reported in the
> team's write-up; no specific timing number is claimed here.

## References (cited, not redistributed)

- Passive coherent location / passive bistatic radar fundamentals (cross-ambiguity
  processing, reference + surveillance channels).
- mmWave integrated sensing and communication (ISAC) literature on passive
  motion detection from communication waveforms.

## Notes

- No external/instructor course materials, copyrighted reference PDFs, or raw
  multi-GB data are redistributed in this repository.
