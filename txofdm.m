function [txsignal, conf] = txofdm(txbits,conf)
% Digital Transmitter
%
%   [txsignal conf] = tx(txbits,conf) implements a complete transmitter
%   using a single carrier preamble followed by OFDM data in digital domain.
%
%   txbits  : Information bits
%   conf    : Universal configuration structure

txsignal = zeros(length(txbits),1);

M = 4;

L = 50;

%Map the data into symbols
mapped_signal = pskmod(txbits, M, pi/M);

output_signal = [];

for k = 1:(length(txsignal)/(conf.ofdm.ncarrier*2))

    %Slice of the signal (serial to parallel)
    slice = mapped_signal( ((k - 1)*conf.ofdm.ncarrier*2) + 1 : k* conf.ofdm.ncarrier*2);

    %IFFT
    slice_ifft = ifft(slice);

    %Cyclic Prefix 
    end_part = slice((length(slice_ifft)-L) : length(slice_ifft) );
    conca_slice = cat(1, end_part, slice_ifft);

    %Concatenation (parallel to serial)
    output_signal = cat(1, output_signal, conca_slice);
end

size(output_signal)
resampled_signal = ofdm_tx_resampling(output_signal, conf);
txsignal = resampled_signal * exp(1i * 2 * pi * conf.f_c / conf.f_s * length(resampled_signal));
