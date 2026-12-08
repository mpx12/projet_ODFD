function [rxbits, conf] = rxofdm(rxsignal,conf)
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
filtered_signal = ofdmlowpass(remixed_signal,conf);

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
H = fft_symbols(1) ./ conf.training_symbols;

%remove training samples
fft_symbols = fft_symbols(2:end);

end
