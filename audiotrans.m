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
conf.audiosystem = 'audio'; 

% Option for color of the transmitted image: grayscale or color
color = 'color';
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

% Generate random data
txbits = randi([0 1],conf.nbits,1);

% Convert the image into bits
bits = image_to_bits('burg.jpg', color);

% Transmit Function
[txsignal, conf] = txofdm(bits,conf);

rawtxsignal = [ zeros(conf.f_s,1) ; txsignal ; zeros(conf.f_s,1) ];
rawtxsignal = [  rawtxsignal  zeros(size(rawtxsignal)) ];

% MATLAB audio mode
switch(conf.audiosystem)
    case 'emulator'
        rxsignal = channel_emulator(rawtxsignal(:,1),conf);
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
[rxbits conf]       = rxofdm(rxsignal,conf);

% res.biterrors    = sum(rxbits ~= txbits);
% ber = res.biterrors/length(rxbits)

bits_to_image(rxbits, color);

% %Image reconstruction
% width = 256;
% height = 256;
% if strcmp(color,'grayscale')
%     channels = 1;
% else 
%     channels = 3;
% end
% bits_per_pixel = 8;
% 
% length(txsignal)
% length(rxbits)
% % 1. Check length validity
% expected_len = width * height * bits_per_pixel;
% if length(rxbits) ~= expected_len
%     error('Expected %d bits, but got %d.', expected_len, length(rxbits));
% end
% 
% % 2. Reshape into groups of 8
% % We reshape so that each column represents one pixel's 8 bits.
% % Dimensions become: 8 x 65536
% bits_matrix = reshape(rxbits, bits_per_pixel, []);
% 
% % 3. Convert Binary to Integer (0-255)
% % We create a row vector of powers of 2: [128 64 32 16 8 4 2 1]
% powersOf2 = 2.^(bits_per_pixel-1 : -1 : 0);
% 
% % Multiply the bits matrix (transposed) by the powers vector
% % This mathematically reconstructs the byte value from binary.
% pixel_values = sum(bits_matrix' .* powersOf2, 2);
% 
% % 4. Reshape back to 2D Image (256x256) and Cast to uint8
% img = uint8(reshape(pixel_values, height, width));
% 
% % 5. Display the result
% figure;
% imshow(img);
% title('Reconstructed 8-bit Grayscale Image');

% [rxbits, conf] = rxofdm(rxsignal, conf);
% errs   = (rxbits(:) ~= txbits(:));        % 1 where a bit is wrong
% nbits  = (1:numel(errs))';
% cumBER = cumsum(errs) ./ nbits;           % BER after n bits
% 
% figure;
% plot(nbits, cumBER, 'LineWidth', 1.2); grid on;
% xlabel('Number of bits received');
% ylabel('Bit error rate');

%Hello