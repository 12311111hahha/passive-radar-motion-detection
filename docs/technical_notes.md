# Technical Notes — Passive Motion Detection via Communication Signals

These notes document the method and design choices behind the implementation.
They are reconstructed from the source code and the team's written report and
slides; no numerical results or runtime figures are invented here.

## 1. Passive radar principle

A passive (bistatic) radar does not transmit. It uses an existing illuminator —
here a communication signal — and two receive channels:

- **Reference channel** `seq_ref`: a clean copy of the transmitted signal.
- **Surveillance channel** `seq_sur`: the same signal plus echoes reflected from
  moving targets.

A moving target imposes a **time delay** (proportional to the extra path length,
i.e. range) and a **Doppler shift** (proportional to radial velocity) on its
echo. Correlating the surveillance channel against delayed, Doppler-shifted
copies of the reference channel recovers both.

## 2. Stage 1 — Down-conversion and filtering (`task1_ddc_lpf.m`)

Each 0.5 s block (`data_<idx>.mat`) is processed as follows:

1. **Spectral inspection.** The raw reference/surveillance signals and their
   spectra (`fftshift(fft(...))`) are plotted to locate the signal of interest.
2. **Digital Down-Conversion.** Multiply by `exp(-j·2π·f_ddc·t)` with
   `f_ddc = -3 MHz` to shift the band of interest to baseband.
3. **Low-pass filtering.** A 20th-order Butterworth LPF with a 9 MHz cutoff
   removes out-of-band energy.

The down-converted, filtered channels are saved for the correlation stage.

## 3. Stage 2 — Cross-ambiguity / range-Doppler (`task2_range_doppler*.m`)

The cross-ambiguity function is evaluated on a grid of delays `τ` (range bins)
and Doppler frequencies `f_d`:

```
Cor(τ, f_d) = Σ_n  seq_sur(n) · conj(seq_ref(n − τ)) · exp(−j·2π·f_d·n·Ts)
```

The magnitude peak of `Cor` over the grid gives the target's delay (→ range) and
Doppler (→ radial velocity).

- Grid: `τ ∈ {0…5}` bins, `f_d ∈ {−40…40} Hz` in 2 Hz steps → a 41×6 matrix.

### Direct method (baseline)

`task2_range_doppler.m` evaluates the sum directly: for every `(τ, f_d)` it loops
over all ~1.25×10⁷ samples. This is correct but **O(n²)** in the
sample/Doppler work and slow.

### FFT-accelerated method (optimisation)

`task2_range_doppler_fft.m` recognises that, for a fixed delay `τ`, the
correlation over **all** Doppler frequencies is the **Fourier transform** of the
point-wise product `seq_sur · conj(seq_ref shifted by τ)`. So:

1. Form the aligned product (zero-padding to apply the delay).
2. Take one FFT; the Doppler bins of interest are read off at
   `indices = round(n·f_d/fs + 1 + n/2)`.

This replaces the inner sample/Doppler double loop with a single FFT per delay,
reducing the per-delay cost from **O(n²)** to **O(n log n)**. The two methods
produce the same range-Doppler peaks; the FFT version is substantially faster.

> The precise speedup is machine-dependent and is reported in the team's
> write-up; no specific timing number is claimed here.

## 4. Stage 3 — Time-Doppler tracking (`task3_time_doppler_tracking.m`)

To follow a target over time, the Doppler profile at the target's range bin is
extracted from each 0.5 s block and stacked across blocks, forming a
**time-Doppler spectrum** (`A_TRD.mat` holds the stacked time-range-Doppler
tensor). Each block is normalised, converted to dB, and clipped at a −10 dB
display floor. The resulting image shows the target's Doppler shift (hence
radial velocity) evolving as it approaches and then recedes.

- Parameters: block duration 0.1 s within each 0.5 s window, sampling 25 MHz,
  carrier 2.123 GHz, 20 blocks over ~10 s.

## 5. Implementation notes

- Complex baseband processing throughout; `fft`/`fftshift` for spectra and the
  FFT correlator; `butter`/`filter` for the LPF.
- The range axis follows from the delay bins via `range = τ/fs · c`; the velocity
  axis follows from the Doppler bins via the carrier wavelength.
- Raw captures are multi-GB and are not redistributed; only small processed 41×6
  `Cor` matrices are included as samples.

## 6. Limitations / future work

- Fixed, coarse delay/Doppler grid; finer or interpolated peak estimation would
  improve range/velocity resolution.
- Single-target peak picking; no clutter cancellation (e.g. direct-path removal /
  CLEAN) is applied before correlation.
- Tracking uses a fixed target range bin per block; a proper detector + tracker
  (e.g. CFAR + Kalman) would handle multiple/maneuvering targets.
