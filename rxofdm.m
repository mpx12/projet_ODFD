function [rxbits, conf, recieve_raw, H, theta_hat] = rxofdm(rxsignal,conf)
% Digital Receiver
%
%   [txsignal conf] = tx(txbits,conf) implements a complete causal
%   receiver in digital domain.
%
%   rxsignal    : received signal
%   conf        : configuration structure
%
%   rxbits      : received bits
%

rxbits = zeros(conf.nbits,1);

%remix
n = (0:length(rxsignal)-1).';       
remixed_signal = rxsignal .* exp(-1i * 2 * pi * conf.f_c / conf.f_s * n);

%lowpass filter
filtered_signal = 2*ofdmlowpass(remixed_signal,conf);

%frame synchronization
matched_signal_for_sync = conv(filtered_signal, conf.sc.txpulse, "same"); 
ofdm_start = preamble_detector(matched_signal_for_sync, conf.sc.os_factor, conf.preamble);

%resample
resampled_signal = ofdm_rx_resampling(filtered_signal(ofdm_start:ofdm_start+conf.datalength-1),conf);

%serial to parellel
symbol_length = conf.ofdm.ncarrier + conf.ofdm.cplen;
parallel_signal = reshape(resampled_signal, symbol_length, []).';

%remove CP
signal_no_cp = parallel_signal(:,1+conf.ofdm.cplen:end);

%apply FFT
fft_symbols = fft(signal_no_cp, [], 2);

%calculate H from training samples
theta_hat = zeros(size(fft_symbols));
training_sym = fft_symbols(1,:);

H = fft_symbols(1,:) ./ conf.training_symbols.';
theta_hat(1,:) = mod(angle(H),2*pi);
H_mag = abs(H);

%remove training samples
fft_symbols = fft_symbols(2:end, :);
recieve_raw = fft_symbols;

%phase tracking
H_hat = zeros(size(fft_symbols));

for k = 1:size(fft_symbols, 1)
    for n = 1:size(fft_symbols, 2)
        theta_hats = (1/4)*angle(-(fft_symbols(k,n)^4)) + ((pi/2)*(-1:4));
        [~, idx] = min(abs(theta_hat(k,n) - theta_hats));    
        theta = theta_hats(idx);
        theta_hat(k+1,n) = mod(theta, 2*pi);
        H_hat(k,n) = H_mag(n).*exp(1j*theta_hat(k+1,n));
    end
end

%equalization
symbols_hat = fft_symbols./H_hat;
%symbols_hat = fft_symbols./H;

%parallel to serial
symbols_hat = reshape(symbols_hat.', [], 1); 

%demapping
rxbits = pskdemod(symbols_hat, 4, pi/4, 'bin', 'OutputType', 'bit');

% plot(training_sym./H, 'o'); 
% axis equal;
% grid on
% hold on
% plot(conf.training_symbols, 'o'); 

%% ---- Parameters taken from conf ----
% N    = conf.ofdm.ncarrier;                 % 512
% df   = conf.ofdm.spacing;                  % 2000/512 = 3.906 Hz
% fbb  = N*df;                               % baseband sample rate = bandwidth = 2000 Hz
% Tsym = (N + conf.ofdm.cplen)/fbb;          % duration of one OFDM symbol = 0.384 s
% 
% %% ---- 1) Frequency response ----
% % H(k) = Y_training(k)/X_training(k), k = 0..N-1  (FFT order)
% k      = (0:N-1);
% k(k>=N/2) = k(k>=N/2) - N;                 % -256 ... 255
% f_bb   = k*df;                             % baseband frequency
% [f_bb_s, idx] = sort(f_bb);                % same as fftshift
% Hs     = H(idx);
% 
% figure;
% subplot(2,1,1);
% plot(conf.f_c + f_bb_s, 20*log10(abs(Hs)));
% grid on; xlabel('Frequency [Hz]'); ylabel('|H(f)| [dB]');
% title('Channel frequency response (magnitude)');
% subplot(2,1,2);
% plot(conf.f_c + f_bb_s, unwrap(angle(Hs)));
% grid on; xlabel('Frequency [Hz]'); ylabel('\angle H(f) [rad]');
% title('Channel frequency response (phase)');
% 
% %% ---- 2) Power delay profile ----
% tau = (0:N-1).'/fbb;                       % delay axis, resolution 1/BW = 0.5 ms
% pdp = abs(H_mag).^2;
% 
% figure;
% stem(tau*1e3, 10*log10(pdp/max(pdp)), 'filled', 'MarkerSize', 3);
% grid on; xlabel('Delay [ms]'); ylabel('Power [dB rel. max]');
% title('Power delay profile');
% %xlim([0 conf.ofdm.cplen/fbb*1e3]);         % show up to the CP length (128 ms)
% % optional: linear scale -> stem(tau*1e3, pdp/max(pdp))
% 
% %% ---- 3) Channel evolution over time ----
% % (a) Phase evolution from the receiver's phase tracker
% nsym  = size(recieve_raw,1);               % number of data OFDM symbols
% t_sym = (0:nsym)*Tsym;                     % row 1 = training symbol, then data
% figure;
% subplot(2,1,1);
% plot(t_sym, unwrap(theta_hat(:,[10 100 256 400]),[],1));
% grid on; xlabel('Time [s]'); ylabel('\theta_k [rad]');
% legend('k=10','k=100','k=256','k=400');
% title('Tracked phase of selected subcarriers');
% 
% % (b) Per-symbol channel estimate using the hard decisions
% sdec = pskmod(rxbits, 4, pi/4, 'bin', 'InputType', 'bit');
% S    = reshape(sdec, N, nsym).';           % nsym x N (same order as the rx serialisation)
% H_t  = recieve_raw ./ S;                   % time-varying channel estimate
% H_t  = [H; H_t];                           % prepend training estimate
% H_t  = H_t(:, idx);                        % sorted frequency order
% 
% subplot(2,1,2);
% imagesc(conf.f_c + f_bb_s, t_sym, 20*log10(abs(H_t)));
% axis xy; colorbar;
% xlabel('Frequency [Hz]'); ylabel('Time [s]');
% title('|H(f,t)| [dB] over time');
% 
% % (c) Optional: PDP evolution over time (delay-time map)
% h_t = ifft(H_t(:, ifftshift(1:N)) , [], 2);  % back to FFT order, then IFFT
% % simpler: h_t = ifft(recieve_raw./S, [], 2) for data symbols only
% figure;
% imagesc(tau*1e3, t_sym, 10*log10(abs(h_t).^2 + eps));
% axis xy; colorbar; xlim([0 40]);
% xlabel('Delay [ms]'); ylabel('Time [s]');
% title('Delay profile over time [dB]');
end
