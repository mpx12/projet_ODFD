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

%%%%%Corinne%%%%%%
conf.preamble = preamble_generate(conf.sc.nsyms);
preamble_up = zeros(1, conf.sc.nsyms*conf.sc.os_factor);
preamble_up(1:conf.sc.os_factor:end) = conf.preamble;

filtered_tx_preamble = conv(preamble_up, conf.sc.txpulse, "same"); 
%conf.preamble = filtered_tx_preamble;

%txsignal = filtered_tx_preamble.';
% a rajouter aux symbols OFDM 
%%%%%Corinne%%%%%%

%generate training symbols
tx_training_bits = randi([0 1],2*conf.ofdm.ncarrier,1);
conf.training_symbols = pskmod(tx_training_bits, M, pi/M, 'bin', 'InputType', 'bit');

%Map the data into symbols
mapped_signal = pskmod(txbits, M, pi/M, 'bin', 'InputType', 'bit');
output_signal = [];

%add training symbols to data
mapped_signal = cat(1, conf.training_symbols, mapped_signal);

for k = 1:(length(mapped_signal)/conf.ofdm.ncarrier)

    %Slice of the signal (serial to parallel)
    slice = mapped_signal( ((k - 1)*conf.ofdm.ncarrier) + 1 : k* conf.ofdm.ncarrier);

    %IFFT
    slice_ifft = ifft(slice);

    %Cyclic Prefix 
    end_part = slice_ifft(end-conf.ofdm.cplen+1: end);
    conca_slice = cat(1, end_part, slice_ifft);

    %Concatenation (parallel to serial)
    output_signal = cat(1, output_signal, conca_slice);
end

size(output_signal)

%resample
resampled_signal = ofdm_tx_resampling(output_signal, conf);

conf.datalength = length(resampled_signal);

comb_signal = cat(1, filtered_tx_preamble.', resampled_signal);
n = (0:length(comb_signal)-1).';

txsignal = comb_signal .* exp(1i * 2 * pi * conf.f_c / conf.f_s * n);

end