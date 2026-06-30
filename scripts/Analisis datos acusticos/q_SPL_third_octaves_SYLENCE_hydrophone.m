%% Calculate one-third-octave SPL from SYLENCE recordings
% This script calculates one-second and one-minute sound pressure levels
% in separate one-third-octave bands and saves one Excel file per band.
%
% Expected file name: channelA_YYYY-MM-DD_HH-MM-SS.wav
% Requirement: Signal Processing Toolbox (designfilt function).

clear; clc;

%% User settings
% By default, place the WAV files in an "audio" folder next to this script.
scriptFolder = fileparts(mfilename('fullpath'));
inputFolder = fullfile(scriptFolder, 'audio');
outputFolder = fullfile(scriptFolder, 'results');

hydrophoneSensitivity = -170.6; % dB re 1 V/uPa
systemGain = 0;                  % dB; use 20*log10(header gain) if needed
integrationTime = 1;            % Seconds
conversionFactor = 2.5;          % Normalized WAV value to volts (SYLENCE)
bandsPerOctave = 3;
filterOrder = 8;

centerFrequencies = [32 40 50 63 79 100 126 158 200 251 316 400 ...
    501 631 794 1000 1259 1585 1995 2512 3162 3981 5012 6310 ...
    7943 10000 12589 15849 19953];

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

firstFile = fullfile(audioFiles(1).folder, audioFiles(1).name);
[~, sampleRate] = audioread(firstFile, [1 1]);

upperBandEdge = centerFrequencies(end) * ...
    2^(1 / (2 * bandsPerOctave));
if upperBandEdge >= sampleRate / 2
    error(['The highest frequency band exceeds the Nyquist frequency. ' ...
        'Remove high-frequency bands or use recordings with a higher ' ...
        'sample rate.']);
end

%% Design the one-third-octave filter bank
bandFilters = cell(numel(centerFrequencies), 1);
for bandIndex = 1:numel(centerFrequencies)
    centerFrequency = centerFrequencies(bandIndex);
    lowerFrequency = centerFrequency / 2^(1 / (2 * bandsPerOctave));
    upperFrequency = centerFrequency * 2^(1 / (2 * bandsPerOctave));

    bandFilters{bandIndex} = designfilt('bandpassiir', ...
        'FilterOrder', filterOrder, ...
        'HalfPowerFrequency1', lowerFrequency, ...
        'HalfPowerFrequency2', upperFrequency, ...
        'SampleRate', sampleRate);
end

%% Calculate and export SPL for each frequency band
for bandIndex = 1:numel(centerFrequencies)
    centerFrequency = centerFrequencies(bandIndex);
    bandFilter = bandFilters{bandIndex};
    dateAndTime = zeros(numberOfFiles, 6);
    splPerMinute = cell(numberOfFiles, 1);
    splPerSecond = cell(numberOfFiles, 1);

    fprintf('Processing %g Hz one-third-octave band...\n', ...
        centerFrequency);

    for fileIndex = 1:numberOfFiles
        fileName = audioFiles(fileIndex).name;
        filePath = fullfile(audioFiles(fileIndex).folder, fileName);

        dateText = regexp(fileName, ...
            '^channelA_(\d{4})-(\d{2})-(\d{2})_(\d{2})-(\d{2})-(\d{2})\.wav$', ...
            'tokens', 'once', 'ignorecase');
        if isempty(dateText)
            error(['Unexpected file name: %s\nExpected format: ' ...
                'channelA_YYYY-MM-DD_HH-MM-SS.wav'], fileName);
        end
        dateAndTime(fileIndex, :) = cellfun(@str2double, dateText);

        fprintf('  Processing file %d of %d: %s\n', ...
            fileIndex, numberOfFiles, fileName);
        [splPerMinute{fileIndex}, splPerSecond{fileIndex}] = ...
            SPL_third_octaves_SYLENCE_hydrophone(filePath, bandFilter, ...
            hydrophoneSensitivity, systemGain, integrationTime, ...
            sampleRate, conversionFactor);
    end

    maximumMinuteValues = max(cellfun(@numel, splPerMinute));
    maximumSecondValues = max(cellfun(@numel, splPerSecond));
    data = NaN(numberOfFiles, ...
        6 + maximumMinuteValues + maximumSecondValues);
    data(:, 1:6) = dateAndTime;

    for fileIndex = 1:numberOfFiles
        numberOfMinuteValues = numel(splPerMinute{fileIndex});
        numberOfSecondValues = numel(splPerSecond{fileIndex});

        data(fileIndex, 7:6 + numberOfMinuteValues) = ...
            splPerMinute{fileIndex}(:).';
        secondStartColumn = 7 + maximumMinuteValues;
        data(fileIndex, secondStartColumn: ...
            secondStartColumn + numberOfSecondValues - 1) = ...
            splPerSecond{fileIndex}(:).';
    end

    outputFile = fullfile(outputFolder, sprintf( ...
        'SYLENCE_SPL_%gHz_third_octave.xlsx', centerFrequency));
    writematrix(data, outputFile, 'Sheet', 'Data');
end

fprintf('Results saved to: %s\n', outputFolder);
