% task3_time_doppler_tracking.m
% Time-Doppler tracking. Each 0.5 s block produces a range-Doppler map; here
% the Doppler profile at the target range bin is stacked across blocks to form
% a time-Doppler spectrum, revealing how the target's Doppler shift (hence
% radial velocity) evolves as it approaches and recedes.
%
% Expected input: A_TRD.mat containing A_TRD (time x range x Doppler) and/or
% time_doppler_spectrum_original.

% Parameters
duration       = 0.1;            % block duration (s)
sampling_freq  = 2.5e7;          % Hz
carrier_freq   = 2.123e9;        % Hz
time_shift     = 0:1:5;          % delay (range) bins
start_times    = 0:0.5:9.5;      % block start times (s)
doppler_freqs  = -40:2:40;       % Doppler bins (Hz)
range_vals     = (time_shift / sampling_freq) * 3e8;  % range (m)
signal_threshold = -10;          % dB display floor

% Target range bin per block (defaults to the first bin)
max_range_idx = ones(1, length(start_times));

load('A_TRD.mat');

% Display grid
[doppler_grid, time_grid] = meshgrid(doppler_freqs, [start_times, start_times(end) + duration]);

% Build the time-Doppler spectrum from the target range bin of each block
time_doppler_spectrum = zeros(length(start_times), length(doppler_freqs));
for idx = 1:length(start_times)
    time_doppler_spectrum(idx, :) = abs(squeeze(A_TRD(idx, max_range_idx(idx), :)));
end

% Per-block normalisation, dB conversion, display-floor clipping
time_doppler_spectrum = time_doppler_spectrum ./ max(time_doppler_spectrum, [], 2);
time_doppler_spectrum = 20 * log10(time_doppler_spectrum);
time_doppler_spectrum(time_doppler_spectrum < signal_threshold) = signal_threshold;
time_doppler_spectrum = [time_doppler_spectrum; signal_threshold * ones(1, size(time_doppler_spectrum, 2))];

% Plot (top-down view = time-Doppler image)
figure;
surf(doppler_grid, time_grid, time_doppler_spectrum);
view(0, 90);
colorbar;
xlim([doppler_freqs(1), doppler_freqs(end)]);
ylim([start_times(1), start_times(end)]);
xticks(doppler_freqs(1):20:doppler_freqs(end));
yticks(start_times(1):0.5:start_times(end) + duration);
xlabel('Doppler frequency (Hz)');
ylabel('Time (s)');
title('Time-Doppler Spectrum');
