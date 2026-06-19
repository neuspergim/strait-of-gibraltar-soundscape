% Upload the detection file CHORUS
load('xxxxx.mat'); % example, load('SM1165_Fin_whale_Days-1-17.mat')

% Get the start times of the recordings (in days since 00:00 01/01/0000)
record_start_times = Record_start_time;

% Convert the start times of the recordings to date and time format
start_datetime = datetime(record_start_times, 'ConvertFrom', 'datenum');

% Obtain the detection times relative to the start of the recording (in seconds)
detection_times = [Detected_calls.detection_time];

% Initialise a list of datetime values for the detections
detection_datetimes = datetime(zeros(size(detection_times)), 'ConvertFrom', 'datenum');

% Calculate the date and time of each detection
for i = 1:length(detection_times)
    % Determine which recording the detection corresponds to
    recording_index = find(record_start_times <= record_start_times(i), 1, 'last');
    if isempty(recording_index)
        error('No recording start time was found for the detection %d', i);
    end
    % Calculate the date and time of detection
    detection_datetimes(i) = start_datetime(recording_index) + seconds(detection_times(i));
end

% Create a table showing detection times and pressures RMS
detection_table = struct2table(Detected_calls);
detection_table.detection_datetime = detection_datetimes';

% Save the results to an Excel file
writetable(detection_table, 'Detected_calls_with_datetime.xlsx');
