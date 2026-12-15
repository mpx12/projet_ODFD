function [] = plots_function(image, transmission, recieve_raw, rxbits, txbits)

%Plot the BER according to the number of bits transmitted
errs   = (rxbits(:) ~= txbits(:));        % 1 where a bit is wrong
nbits  = (1:numel(errs))';
cumBER = cumsum(errs) ./ nbits;           % BER after n bits

figure;
plot(nbits, cumBER, 'LineWidth', 1.2); grid on;
xlabel('Number of bits received');
ylabel('Bit error rate');


% Flatten in transmission order (symbol after symbol, as in the receiver)
rx_vec = reshape(recieve_raw.', [], 1);
idx    = (1:length(rx_vec)).';            % sample index = time order

figure;
scatter(real(rx_vec), imag(rx_vec), 12, idx, 'filled');
colormap(turbo);                          % smooth gradient (or parula, jet, hsv)
cb = colorbar; cb.Label.String = 'Sample index';
title('RX Constellation');
xlabel('Real'); ylabel('Imaginary');
grid on; axis equal;

% Plot the image
if strcmp(transmission, 'image')
    figure;
    imshow(image);
    title('Reconstructed 8-bit Image');
end

% Plot