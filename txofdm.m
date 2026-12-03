function [txsignal, conf] = txofdm(txbits,conf, fc)
% Digital Transmitter
%
%   [txsignal conf] = tx(txbits,conf) implements a complete transmitter
%   using a single carrier preamble followed by OFDM data in digital domain.
%
%   txbits  : Information bits
%   conf    : Universal configuration structure

txsignal = zeros(10000,1);

M = 4;

sbb = pskmod(txbits, M, pi/M);
spb = real(sbb*exp(1i*2*pi*fc));

for k = 1:len(txsignal)
    %Map the data into symbols
    
    
    
end