function [beginning_of_data] = preamble_detector(rx_signal, L, frame_sync_sequence)

if (rx_signal(1) == 0)
    warning('Signal seems to be noise-free. The frame synchronizer will not work in this case.');
end

detection_threshold = 150;
frame_sync_length = length(frame_sync_sequence);

current_peak_value = 0;
samples_after_threshold = L;

% Preallocate for speed
T_all = zeros(length(rx_signal) - frame_sync_length, 1);

for i = L * frame_sync_length + 1 : length(rx_signal)
    r = rx_signal(i - L * frame_sync_length : L : i - L); % The part of the received signal that is currently inside the correlator.
    c = frame_sync_sequence' * r;
    T = abs(c)^2 / abs(r' * r);
    T_all(i - frame_sync_length) = T;
    
    if (T > detection_threshold || samples_after_threshold < L)
        samples_after_threshold = samples_after_threshold - 1;
        if (T > current_peak_value)
            beginning_of_data = i;
            
            current_peak_value = T;
        end
        if (samples_after_threshold == 0)
            return;
        end
    end
    
end

%Plot
% figure;
% plot(T_all); hold on;
% yline(detection_threshold, 'r--', 'Threshold');
% xline(beginning_of_data - 1 - frame_sync_length, 'g--', 'Detected peak');
% xlabel('Sample index');
% ylabel('T');
% title('Correlation test statistic');
% grid on;

error('No synchronization sequence found.');
return

end