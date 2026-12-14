function [rxbits, conf, fft_symbols, H, theta_hat] = rxofdm(rxsignal,conf)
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
end
