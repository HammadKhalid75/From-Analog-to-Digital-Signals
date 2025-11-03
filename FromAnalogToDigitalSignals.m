%% ======================================================
%%  Analog → Digital conversion demo
%%  (Sampling + Quantization + Encoding)
%% ======================================================

clear; close all; clc;

%% 1. Analog signal -------------------------------------------------
f1 = 5;   f2 = 12;                     % Hz
A1 = 1;   A2 = 0.6;
fs_analog = 1e4;                       % Very high rate → "continuous"
t_analog  = 0:1/fs_analog:1-1/fs_analog;
x_analog  = A1*sin(2*pi*f1*t_analog) + A2*sin(2*pi*f2*t_analog);

% Nyquist frequency for the highest component (f2)
f_Nyquist = 2*f2;                      % 24 Hz

%% 2. Sampling ------------------------------------------------------
% Choose three sampling frequencies
fs_list = [0.6*f_Nyquist, f_Nyquist, 2*f_Nyquist];   % below, at, above
fs_names = {'Below Nyquist','At Nyquist','Above Nyquist'};

% Quantization depths to try
bits_list = [4 8 16];
bits_names = arrayfun(@(b) sprintf('%d-bit',b), bits_list, 'UniformOutput',false);

%% 3. Main loop (fs × bits) -----------------------------------------
results = struct();   % store everything for later comparison
idx = 1;

for i = 1:numel(fs_list)
    fs = fs_list(i);
    Ts = 1/fs;
    n  = 0:Ts:1-Ts;                     % discrete time vector
    x_sampled = A1*sin(2*pi*f1*n) + A2*sin(2*pi*f2*n);
    
    for j = 1:numel(bits_list)
        bits = bits_list(j);
        levels = 2^bits;
        x_min = min(x_sampled);
        x_max = max(x_sampled);
        q_step = (x_max - x_min)/(levels);   % uniform step
        
        % ---- Quantization ---------------------------------------
        x_index = round((x_sampled - x_min)/q_step);
        x_index = max(0, min(levels-1, x_index)); % clip to valid range
        x_quantized = x_index*q_step + x_min;
        
        % ---- Encoding (binary words) ----------------------------
        binary_codes = dec2bin(x_index, bits);
        bitstream = reshape(binary_codes.',1,[]);   % 1-D bit vector
        
        % ---- SNR (quantization noise) ---------------------------
        noise = x_sampled - x_quantized;
        SNR_dB = 20*log10( norm(x_sampled)/norm(noise) );
        
        % ---- Store ------------------------------------------------
        results(idx).fs      = fs;
        results(idx).bits    = bits;
        results(idx).n       = n;
        results(idx).x_samp  = x_sampled;
        results(idx).x_quant = x_quantized;
        results(idx).binary  = binary_codes;
        results(idx).bitstream = bitstream;
        results(idx).SNR_dB  = SNR_dB;
        idx = idx + 1;
        
        % ---- Plot (one figure per (fs,bits) pair) ---------------
        figure('Name',sprintf('fs=%g Hz, %d-bit',fs,bits),'NumberTitle','off');
        subplot(3,1,1); plot(t_analog,x_analog,'k',n,x_sampled,'b.-'); 
            legend('Analog','Samples'); title(sprintf('%s, %s',fs_names{i},bits_names{j}));
            xlabel('Time (s)'); ylabel('Amplitude');
        
        subplot(3,1,2); stem(n,x_quantized,'filled','MarkerSize',4);
            title(sprintf('Quantized (step=%.4f)',q_step));
            xlabel('Time (s)'); ylabel('Amplitude');
        
        subplot(3,1,3); stem(n,noise,'r','filled','MarkerSize',4);
            title(sprintf('Quantization error (SNR=%.1f dB)',SNR_dB));
            xlabel('Time (s)'); ylabel('Error');
    end
end

%% 4. Summary table -------------------------------------------------
fprintf('\n=== Summary ===\n');
fprintf('%12s %8s %12s %12s %12s\n','fs (Hz)','bits','Levels','SNR (dB)','Total bits');
fprintf('%s\n',repmat('-',1,62));
for k = 1:numel(results)
    r = results(k);
    total_bits = numel(r.x_samp)*r.bits;
    fprintf('%12.1f %8d %12d %12.1f %12d\n', ...
        r.fs, r.bits, 2^r.bits, r.SNR_dB, total_bits);
end

%% 5. First 40 bits of each stream ----------------------------------
fprintf('\n--- First 40 bits of each bitstream ---\n');
for k = 1:numel(results)
    fprintf('fs=%4.1f Hz, %2d-bit : %s\n', ...
        results(k).fs, results(k).bits, ...
        char(results(k).bitstream(1:40)+'0'));   % convert 0/1 → char
end

%% 6. Optional: Play the reconstructed audio (if you have Audio Toolbox)
% soundsc(interp1(n,x_quantized, t_analog), fs_analog);   % upsample to hear

%% ======================================================
%%  Discussion points (copy-paste into your report)
%% ======================================================
% 1. Sampling & Nyquist
%    • Below Nyquist → severe aliasing (high-frequency component folds).
%    • At Nyquist   → marginal reconstruction (sinusoid at f_Nyquist becomes a
%                     single point per period → amplitude error).
%    • Above Nyquist → faithful discrete representation (no aliasing).
%
% 2. Quantization
%    • More bits → smaller q_step → lower quantization noise → higher SNR.
%    • SNR ≈ 6.02 × bits + 1.76 dB  (theoretical for uniform quantizer).
%    • Fewer bits → visible "staircase" in the stem plot, audible grit.
%
% 3. Encoding & Bitstream
%    • Each sample → bits binary word → total bits = N_samples × bits.
%    • Higher fs or higher bits → larger digital file (less compression).
%
% 4. Trade-offs
%    • To keep file size reasonable you may undersample (risk aliasing)
%      or use fewer bits (risk quantization noise).
%    • Real audio codecs combine both (e.g., 44.1 kHz, 16-bit PCM = CD quality).
