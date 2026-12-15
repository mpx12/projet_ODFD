% % % % %
% Wireless Receivers: algorithms and architectures
% Audio Transmission Framework 

clear all;
close all;
clc;

% Configuration Values

% Options for transmission are : 
% emulator: use a channel emulator with 5 different configurations.
% audio: use the loudspeaker and microphone for the data transmission
conf.audiosystem = 'emulator'; 

% Option for color of the transmitted image: grayscale or color
color = 'color';

% Option for choosing between random bits or image: image or random
transmission = 'random';

%Emulator configuration
conf.emulator_idx = 1; % 1 to 5 yields different channels
conf.emulator_snr = 100;

% General parameters 
conf.nbits   = 512*2*50;  % number of bits 
conf.f_c     = 8000;

% Preamble
conf.sc.f_sym = 1000;  % symbol rate
conf.sc.nsyms = 500;    %number of preamble symbols

%OFDM
conf.ofdm.bandwidth = 2000; %f_s/bw should be an integer for resampling
conf.ofdm.ncarrier  = 512;
conf.ofdm.cplen     = 256;
conf.modulation_order = 2; % 2 for QPSK

% Fix audio settings 
conf.f_s = 48000; % audio sampling rate, fixed by audiocard
conf.bitsps = 16;   % bits per audio sample

% all calculations that you only have to do once
conf.ofdm.spacing  = conf.ofdm.bandwidth/conf.ofdm.ncarrier;
conf.sc.os_factor  = conf.f_s/conf.sc.f_sym;

if mod(conf.sc.os_factor,1) ~= 0
   disp('WARNING: Sampling rate must be a multiple of the symbol rate for single carrier system'); 
end

conf.ofdm.os_factor = conf.f_s/(conf.ofdm.ncarrier*conf.ofdm.spacing);

% Pregenerate useful data
conf.sc.txpulse_length = 20*conf.sc.os_factor;
conf.sc.txpulse    = rrc(conf.sc.os_factor,0.22,conf.sc.txpulse_length);

disp('Start OFDM Transmission')

switch(transmission)
    case 'random'
        % Generate random data
        txbits = randi([0 1],conf.nbits,1);
    case 'image'
        % Convert the image into bits
        txbits = image_to_bits('burg.jpg', color);
end

% Transmit Function
[txsignal, conf, txcompl] = txofdm(txbits,conf);

rawtxsignal = [ zeros(conf.f_s,1) ; txsignal ; zeros(conf.f_s,1) ];
rawtxsignal = [  rawtxsignal  zeros(size(rawtxsignal)) ];

rx_tab = [];
% MATLAB audio mode
switch(conf.audiosystem)
    case 'emulator'
        rxsignal = channel_emulator(rawtxsignal(:,1),conf);
        snr_list = 5:5:100;
        rx_tab   = cell(1, length(snr_list));

        for j = 1:length(snr_list)
            conf.emulator_snr = snr_list(j);
            rx_tab{j} = channel_emulator(rawtxsignal(:,1), conf);
        end
    case 'audio'
        % % % % % % % % % % % % %
        % Begin
        % Audio Transmission    
       
        txdur       = length(rawtxsignal)/conf.f_s; % calculate length of transmitted signal
        audiowrite('out.wav',rawtxsignal,conf.f_s)
        disp('MATLAB generic');
        playobj = audioplayer(rawtxsignal,conf.f_s,conf.bitsps);
        recobj  = audiorecorder(conf.f_s,conf.bitsps,1);
        record(recobj);
        pause(2);
        disp('Recording...');
        playblocking(playobj)
        pause(2);
        stop(recobj);
        disp('Recording ended')
        rawrxsignal  = getaudiodata(recobj,'int16');
        rawrxsignal     = double(rawrxsignal(1:end))/double(intmax('int16')) ;
        rxsignal = rawrxsignal; 

        %
        % End
        % Audio Transmission   
        % % % % % % % % % % % %
end
     
% Receive Function
[rxbits conf, recieve_raw, H, theta_hat]       = rxofdm(rxsignal,conf);

ber_tab = zeros(1, length(snr_list));

for j = 1:length(snr_list)
    try
        rxbits_j = rxofdm(rx_tab{j}, conf);
        ber_tab(j) = sum(rxbits_j ~= txbits) / length(txbits);
    catch
        ber_tab(j) = 0.5;          % synchronization failed
    end
    fprintf('SNR = %3d dB -> BER = %.2e\n', snr_list(j), ber_tab(j));
end

%% ---- Plot ----
ber_floor = 1/length(txbits);      % a BER of 0 can't be shown on a log axis
figure;
semilogy(snr_list, max(ber_tab, ber_floor), 'o-', 'LineWidth', 1.5);
grid on; xlabel('SNR [dB]'); ylabel('BER');
title(sprintf('BER vs SNR (emulator channel %d)', conf.emulator_idx));
ylim([ber_floor/2 1]);

img = 0;
switch(transmission)
    case 'image'
        img = bits_to_image(rxbits, color);
end

plots_function(img, transmission, recieve_raw, rxbits, txbits);

%Hello

%% ---- Spectral efficiency ----
N     = conf.ofdm.ncarrier;                 % 512
Ncp   = conf.ofdm.cplen;                    % 256
BW    = conf.ofdm.bandwidth;                % 2000 Hz (N * spacing)
fbb   = N*conf.ofdm.spacing;                % baseband sample rate = 2000 Hz
bps   = 2;                                  % QPSK: 2 bits per subcarrier
Tsym  = (N+Ncp)/fbb;                        % 0.384 s

% (a) Ideal OFDM (data only, CP overhead included)
R_ofdm = N*bps/Tsym;                        % 1024/0.384 = 2666.7 bit/s
SE_ofdm = R_ofdm/BW;                        % 1.333 bit/s/Hz

% (b) Including the training symbol (1 of 51 OFDM symbols)
nsym_data  = length(txbits)/(N*bps);        % 50 for the random-bit case
T_ofdm     = (nsym_data+1)*Tsym;            % 19.584 s
R_ofdm_tr  = length(txbits)/T_ofdm;         % 2614.4 bit/s
SE_ofdm_tr = R_ofdm_tr/BW;                  % 1.307 bit/s/Hz

% (c) Overall, including the preamble (single-carrier, 500 symbols @ 1 kHz)
T_pre   = conf.sc.nsyms/conf.sc.f_sym;      % 0.5 s
T_total = T_pre + T_ofdm;                   % 20.084 s
R_total = length(txbits)/T_total;           % 2549.5 bit/s
SE_total = R_total/BW;                      % 1.275 bit/s/Hz

fprintf('SE (+ preamble, overall)   : %.3f bit/s/Hz  (%.1f bit/s)\n', SE_total, R_total);