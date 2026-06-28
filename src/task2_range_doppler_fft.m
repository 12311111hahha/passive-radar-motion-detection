% task2_range_doppler_fft.m
% FFT-accelerated cross-ambiguity function.
% For each delay tau, the Doppler correlation over all fd is the FFT of the
% point-wise product surveillance .* conj(reference), sampled at the Doppler
% bins of interest. This replaces the inner Doppler/sample double loop of the
% direct method (O(n^2)) with a single FFT per delay (O(n log n)), producing
% the same range-Doppler map at a fraction of the runtime.
%
% Expected input: processed_signal_<idx>.mat from task1_ddc_lpf.m.

idx = 2;
load(sprintf('processed_signal_%d.mat', idx));

Cor = zeros(41, 6);
fs  = 25000000;
fd  = -40:2:40;

y_ref_conj = conj(seq_ref_ddc_filtered);
y_sur      = seq_sur_ddc_filtered;

tic;
for k = 0:1:5                              % tau (delay / range bin)
    % Align surveillance and (conjugated, delayed) reference by zero-padding
    yt_sur = [y_sur, zeros(1,k)];
    yt_ref = [zeros(1,k), y_ref_conj];

    y = [yt_sur .* yt_ref, 0];
    n = length(y);

    % FFT gives the full Doppler correlation; pick the bins of interest
    fftresult = fftshift(fft(y));
    indices   = round(n.*fd/fs + 1 + n/2);
    Cor(:, k+1) = fftresult(1, indices);
end
toc

if ~exist('result', 'dir'), mkdir('result'); end
save(sprintf('result/result%d_fft.mat', idx), 'Cor');
