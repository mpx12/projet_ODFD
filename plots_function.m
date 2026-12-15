function [] = plots_function(image, transmission, recieve_raw, rxbits, txbits)

%Plot the BER according to the number of bits transmitted
errs   = (rxbits(:) ~= txbits(:));        % 1 where a bit is wrong
nbits  = (1:numel(errs))';
cumBER = cumsum(errs) ./ nbits;           % BER after n bits

figure;
plot(nbits, cumBER, 'LineWidth', 1.2); grid on;
xlabel('Number of bits received');
ylabel('Bit error rate');


% Plot signal Constellation after the channel
figure;
scatter(real(recieve_raw), imag(recieve_raw), 'filled');
title('RX Constellation');
xlabel('Real');
ylabel('Imaginary');
grid on;
axis equal;

% Plot the image
if strcmp(transmission, 'image')
    figure;
    imshow(image);
    title('Reconstructed 8-bit Image');
end

% Plot