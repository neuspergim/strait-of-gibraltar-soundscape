%% Split continuous SYLENCE recordings into five-minute WAV files
% This script searches for WAV files in the input folder and its
% subfolders, divides each recording into consecutive five-minute files,
% and updates the timestamp in each output file name.
%
% Expected file name: channelA_YYYY-MM-DD_HH-MM-SS.wav

clear; clc;

tic;

%% User settings
% By default, place the WAV files in an "audio" folder next to this script.
scriptFolder = fileparts(mfilename('fullpath'));
inputFolder = fullfile(scriptFolder, 'audio');
outputFolder = fullfile(scriptFolder, 'split_5min');
segmentDuration = 5 * 60; % Seconds

%% Find recordings
if ~isfolder(inputFolder)
    error(['Input folder not found: %s\nCreate an "audio" folder next to ' ...
        'this script or update inputFolder in the User settings section.'], ...
        inputFolder);
end

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

audioFiles = dir(fullfile(inputFolder, '**', '*.wav'));
numberOfFiles = numel(audioFiles);
if numberOfFiles == 0
    error('No WAV files were found in the specified input folder: %s', ...
        inputFolder);
end

%% Split each recording
for fileIndex = 1:numberOfFiles
    inputFile = fullfile(audioFiles(fileIndex).folder, ...
        audioFiles(fileIndex).name);
    audioInformation = audioinfo(inputFile);
    samplesPerSegment = round(segmentDuration * ...
        audioInformation.SampleRate);
    numberOfSegments = ceil(audioInformation.TotalSamples / ...
        samplesPerSegment);

    [~, originalName] = fileparts(audioFiles(fileIndex).name);
    nameParts = regexp(originalName, ...
        '^(.*)_(\d{4}-\d{2}-\d{2})_(\d{2}-\d{2}-\d{2})$', ...
        'tokens', 'once');
    if isempty(nameParts)
        error(['Unexpected file name: %s\nExpected format: ' ...
            'channelA_YYYY-MM-DD_HH-MM-SS.wav'], ...
            audioFiles(fileIndex).name);
    end

    recorderName = nameParts{1};
    recordingStart = datetime([nameParts{2} '_' nameParts{3}], ...
        'InputFormat', 'yyyy-MM-dd_HH-mm-ss');

    fprintf('Processing file %d of %d: %s\n', ...
        fileIndex, numberOfFiles, audioFiles(fileIndex).name);

    for segmentIndex = 0:numberOfSegments - 1
        firstSample = segmentIndex * samplesPerSegment + 1;
        lastSample = min((segmentIndex + 1) * samplesPerSegment, ...
            audioInformation.TotalSamples);

        % Read only the current segment to limit memory use.
        segmentData = audioread(inputFile, [firstSample lastSample]);

        segmentStart = recordingStart + ...
            seconds(segmentIndex * segmentDuration);
        timestampText = char(datetime(segmentStart, ...
            'Format', 'yyyy-MM-dd_HH-mm-ss'));
        outputName = sprintf('%s_%s.wav', recorderName, timestampText);
        outputFile = fullfile(outputFolder, outputName);

        audiowrite(outputFile, segmentData, audioInformation.SampleRate, ...
            'BitsPerSample', audioInformation.BitsPerSample);
    end
end

toc;

fprintf('%d recordings were split and saved to: %s\n', ...
    numberOfFiles, outputFolder);
