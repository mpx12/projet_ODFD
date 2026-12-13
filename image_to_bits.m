function [bits] = image_to_bits(filename, color)
%Image transmission function

% 1. Read image
img = imread(filename);

switch(color)
    case 'grayscale'
        % 2. Convert to Grayscale if RGB
        if size(img, 3) == 3
            img = rgb2gray(img);
        end

    case 'color'
        % If the image is grayscale (2D), replicate it to 3 channels.
        if size(img, 3) == 1
            img = cat(3, img, img, img);
        elseif size(img, 3) > 3
            % Remove Alpha channel if present (e.g., RGBA -> RGB)
            img = img(:, :, 1:3);
        end
end
% 3. Resize to 256x256
img = imresize(img, [64, 64]);

% 4. Convert pixel values (0-255) to Binary strings (e.g. 255 -> '11111111')
% dec2bin produces a character matrix where rows = pixels, cols = 8 bits
bin_matrix_chars = dec2bin(img(:), 8);

% 5. Transpose and Flatten to get the correct bit order
% We transpose so that when we flatten (:), we get all 8 bits of Pixel 1,
% then all 8 bits of Pixel 2, etc.
bin_matrix_chars = bin_matrix_chars';

% 6. Convert char '0'/'1' to actual logical numbers 0/1
bits = bin_matrix_chars(:) == '1';