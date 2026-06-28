% task1_ddc_lpf.m
% Passive-radar preprocessing for one data block:
%   raw reference/surveillance signals -> digital down-conversion (DDC)
%   -> low-pass filtering (LPF). Plots time-domain and spectrum at each stage
%   and saves the down-converted, filtered signals for the next stage.
%
% Expected input: data_<idx>.mat containing seq_ref and seq_sur (complex rows),
% covering a 0.5 s block.

idx = 1;
load(sprintf('data_%d.mat', idx));

Ts = 0.5 / length(seq_ref);
t  = 0.5*(idx-1) : Ts : (0.5*idx - Ts);
fs = 1/Ts;
N  = length(seq_ref);
df = fs / N;
f  = (-N/2 : N/2-1) * df;        % frequency axis

% --- Raw signals (time domain) ---
figure;
subplot(2,1,1); plot(t, abs(seq_ref)); xlabel('Time (s)'); ylabel('Amplitude'); title('Reference signal (raw)');
subplot(2,1,2); plot(t, abs(seq_sur)); xlabel('Time (s)'); ylabel('Amplitude'); title('Surveillance signal (raw)');

% --- Raw spectra ---
X_ref = fftshift(fft(seq_ref));
X_sur = fftshift(fft(seq_sur));
figure;
subplot(2,1,1); plot(f, 20*log10(abs(X_ref))); title('Reference spectrum (raw)');    xlabel('Frequency (Hz)'); ylabel('Amplitude (dB)');
subplot(2,1,2); plot(f, 20*log10(abs(X_sur))); title('Surveillance spectrum (raw)'); xlabel('Frequency (Hz)'); ylabel('Amplitude (dB)');

% --- Digital down-conversion (shift the -3 MHz component to baseband) ---
f_ddc = -3e6;
seq_ref_ddc = seq_ref .* exp(-1j*2*pi*f_ddc*t);
seq_sur_ddc = seq_sur .* exp(-1j*2*pi*f_ddc*t);

X_ref_ddc = fftshift(fft(seq_ref_ddc));
X_sur_ddc = fftshift(fft(seq_sur_ddc));
figure;
subplot(2,1,1); plot(f, 20*log10(abs(X_ref_ddc))); title('Reference spectrum (after DDC)');    xlabel('Frequency (Hz)'); ylabel('Amplitude (dB)');
subplot(2,1,2); plot(f, 20*log10(abs(X_sur_ddc))); title('Surveillance spectrum (after DDC)'); xlabel('Frequency (Hz)'); ylabel('Amplitude (dB)');

% --- Low-pass filtering (20th-order Butterworth, 9 MHz cutoff) ---
order    = 20;
f_cutoff = 9e6;
Wn = f_cutoff / (fs/2);
[b, a] = butter(order, Wn, 'low');

seq_ref_ddc_filtered = filter(b, a, seq_ref_ddc);
seq_sur_ddc_filtered = filter(b, a, seq_sur_ddc);

X_ref_ddc_filtered = fftshift(fft(seq_ref_ddc_filtered));
X_sur_ddc_filtered = fftshift(fft(seq_sur_ddc_filtered));
figure;
subplot(2,1,1); plot(t, abs(seq_ref_ddc_filtered)); xlabel('Time (s)'); ylabel('Amplitude'); title('Reference signal (after LPF)');
subplot(2,1,2); plot(t, abs(seq_sur_ddc_filtered)); xlabel('Time (s)'); ylabel('Amplitude'); title('Surveillance signal (after LPF)');
figure;
subplot(2,1,1); plot(f, 20*log10(abs(X_ref_ddc_filtered))); title('Reference spectrum (after LPF)');    xlabel('Frequency (Hz)'); ylabel('Amplitude (dB)');
subplot(2,1,2); plot(f, 20*log10(abs(X_sur_ddc_filtered))); title('Surveillance spectrum (after LPF)'); xlabel('Frequency (Hz)'); ylabel('Amplitude (dB)');

% --- Save for the range-Doppler stage ---
if ~exist('processed_signal', 'dir'), mkdir('processed_signal'); end
save(sprintf('processed_signal/processed_signal_%d.mat', idx), ...
    'seq_sur_ddc_filtered', 'seq_ref_ddc_filtered');
