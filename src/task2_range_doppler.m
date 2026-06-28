% task2_range_doppler.m
% Cross-ambiguity function by DIRECT summation (the O(n^2) reference
% implementation). For each delay tau (range bin) and Doppler shift fd it
% computes the cross-correlation between the surveillance and reference
% signals; the peak of |Cor| gives the target range and velocity.
%
% This is the slow baseline that task2_range_doppler_fft.m accelerates.
% Expected input: processed_signal_<idx>.mat from task1_ddc_lpf.m.

idx = 2;
load(sprintf('processed_signal_%d.mat', idx));

Cor = zeros(41, 6);          % 6 delay bins x 41 Doppler bins
Ts  = 0.5 / 12500000;
Nsamp = 12500000;

tic;
for k = 0:1:5                 % tau (delay / range bin)
    for j = -40:2:40          % fd (Doppler frequency)
        acc = 0;
        for n = 1:Nsamp       % discrete sum approximating the correlation integral
            if (n-k >= 1)
                acc = acc + seq_sur_ddc_filtered(1,n) * ...
                            conj(seq_ref_ddc_filtered(1,n-k)) * ...
                            exp(-1i*2*pi*j*(n-1)*Ts);
            end
        end
        Cor(j/2+21, k+1) = acc;
    end
end
toc

if ~exist('result', 'dir'), mkdir('result'); end
save(sprintf('result/result%d.mat', idx), 'Cor');
