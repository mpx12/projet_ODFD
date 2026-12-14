function img = bits_to_image(bits, color)

%Image reconstruction
width = 64;
height = 64;
if strcmp(color, 'grayscale')
    channels = 1;
else 
    channels = 3;
end
bits_per_pixel = 8;

% 1. Check length validity
expected_len = width * height * channels * bits_per_pixel;
if length(bits) ~= expected_len
    error('Expected %d bits, but got %d.', expected_len, length(bits));
end

% 2. Reshape into groups of 8
% We reshape so that each column represents one pixel's 8 bits.
% Dimensions become: 8 x 65536
size(bits)
bits_matrix = reshape(bits, bits_per_pixel, []);

% 3. Convert Binary to Integer (0-255)
% We create a row vector of powers of 2: [128 64 32 16 8 4 2 1]
powersOf2 = 2.^(bits_per_pixel-1 : -1 : 0);

% Multiply the bits matrix (transposed) by the powers vector
% This mathematically reconstructs the byte value from binary.
pixel_values = sum(bits_matrix' .* powersOf2, 2);

% 4. Reshape back to 2D Image (256x256) and Cast to uint8
img = uint8(reshape(pixel_values, height, width, channels));

% 5. Display the result
% figure;
% imshow(img);
% title('Reconstructed 8-bit Grayscale Image');