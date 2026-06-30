%% Calculate broadband SPL from SYLENCE RTSys hydrophone recordings
% This script calculates one-second and one-minute broadband sound
% pressure levels for each WAV file and exports the results to Excel.
%
% Expected file name: channelA_YYYY-MM-DD_HH-MM-SS.wav

clear; clc;

%% User settings
% By default, place the WAV files in an "audio" folder next to this script.
scriptFolder = fileparts(mfilename('fullpath'));
inputFolder = fullfile(scriptFolder, 'audio');
outputFolder = fullfile(scriptFolder, 'results');
outputFileName = 'SYLENCE_broadband_SPL.xlsx';

hydrophoneSensitivity = -169; % dB re 1 V/uPa
systemGain = 0;                % dB; use 20*log10(header gain) if needed
integrationTime = 1;          % Seconds
conversionFactor = 2.5;        % Normalized WAV value to volts (SYLENCE)

%% Find recordings
if ~isfolder(inputFolder)
    error(['Input folder not found: %s\nCreate an "audio" folder next to ' ...
        'this script or update inputFolder in the User settings section.'], ...
        inputFolder);
end

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

audioFiles = dir(fullfile(inputFolder, '*.wav'));
numberOfFiles = numel(audioFiles);

if numberOfFiles == 0
    error('No WAV files were found in the specified input folder: %s', ...
        inputFolder);
end

dateAndTime = zeros(numberOfFiles, 6);
splPerSecond = cell(numberOfFiles, 1);
splPerMinute = cell(numberOfFiles, 1);

%% Process recordings
for fileIndex = 1:numberOfFiles
    fileName = audioFiles(fileIndex).name;
    filePath = fullfile(audioFiles(fileIndex).folder, fileName);
    fprintf('Processing file: %s\n', fileName);

    dateText = regexp(fileName, ...
        '^channelA_(\d{4})-(\d{2})-(\d{2})_(\d{2})-(\d{2})-(\d{2})\.wav$', ...
        'tokens', 'once', 'ignorecase');
    if isempty(dateText)
        error(['Unexpected file name: %s\nExpected format: ' ...
            'channelA_YYYY-MM-DD_HH-MM-SS.wav'], fileName);
    end
    dateAndTime(fileIndex, :) = cellfun(@str2double, dateText);

    [splPerMinute{fileIndex}, splPerSecond{fileIndex}] = ...
        SPLbroadE_SYLENCE_hydrophone(filePath, ...
        hydrophoneSensitivity, systemGain, integrationTime, [], ...
        conversionFactor);

    fprintf('One-second SPL values: %d\n', ...
        numel(splPerSecond{fileIndex}));
    fprintf('One-minute SPL values: %d\n', ...
        numel(splPerMinute{fileIndex}));
end

%% Arrange and export results
maximumSecondValues = max(cellfun(@numel, splPerSecond));
maximumMinuteValues = max(cellfun(@numel, splPerMinute));

data = NaN(numberOfFiles, ...
    6 + maximumSecondValues + maximumMinuteValues);
data(:, 1:6) = dateAndTime;

for fileIndex = 1:numberOfFiles
    numberOfSecondValues = numel(splPerSecond{fileIndex});
    numberOfMinuteValues = numel(splPerMinute{fileIndex});

    data(fileIndex, 7:6 + numberOfSecondValues) = ...
        splPerSecond{fileIndex}(:).';
    minuteStartColumn = 7 + maximumSecondValues;
    data(fileIndex, minuteStartColumn: ...
        minuteStartColumn + numberOfMinuteValues - 1) = ...
        splPerMinute{fileIndex}(:).';
end

outputFile = fullfile(outputFolder, outputFileName);
writematrix(data, outputFile);

fprintf('Results saved to: %s\n', outputFile);
