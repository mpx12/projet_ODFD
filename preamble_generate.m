function [preamble] = preamble_generate(length)
    % preamble_generate() 
    % input : length: a scaler value, desired length of preamble.
    % output: preamble: preamble bits
    preamble = zeros(length, 1);
    % TODO:
    LFSR = ones(8, 1);
    for i = 1 : length
        preamble(i) = LFSR(8);
        new_value = xor(xor(xor(LFSR(8), LFSR(6)),LFSR(5)), LFSR(4));
        LFSR(2:end) = LFSR(1:end-1);
        LFSR(1) = new_value;
    end
    
end