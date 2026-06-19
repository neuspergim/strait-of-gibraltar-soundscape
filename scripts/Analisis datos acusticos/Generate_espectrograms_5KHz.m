%% Generate calibrated spectrograms up to 5 kHz
% This script searches for WAV files in the input folder and its
% subfolders, generates one spectrogram per file, and saves the results as
% PNG images.
%
% Requirement: Signal Processing Toolbox (spectrogram function).

clear; clc;

tic;

%% User settings
% By default, place the WAV files in an "audio" folder next to this script.
% Change inputFolder and outputFolder below if your files are elsewhere.
scriptFolder = fileparts(mfilename('fullpath'));
inputFolder = fullfile(scriptFolder, 'audio');
outputFolder = fullfile(scriptFolder, 'spectrograms');

hydrophoneSensitivity = -169; % dB re 1 V/uPa
analysisDuration = 100;       % Seconds analysed from the start of each file
minimumFrequency = 9;         % Hz
maximumFrequency = 5000;      % Hz
colorLimits = [40 140];       % dB re 1 uPa^2

%% Prepare files and calibration
if ~isfolder(inputFolder)
    error(['Input folder not found: %s\nCreate an "audio" folder next to ' ...
        'this script or update inputFolder in the User settings section.'], ...
        inputFolder);
end

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

% Convert hydrophone sensitivity to volts per micropascal.
voltsPerMicropascal = 10^(hydrophoneSensitivity / 20);

% Find all WAV files in the input folder and its subfolders.
audioFiles = dir(fullfile(inputFolder, '**', '*.wav'));
numberOfFiles = numel(audioFiles);

if numberOfFiles == 0
    error('No WAV files were found in the specified input folder: %s', ...
        inputFolder);
end

progressBar = waitbar(0, sprintf( ...
    'Generating spectrogram 0 of %d...', numberOfFiles));

%% Generate spectrograms
for fileIndex = 1:numberOfFiles
    fileName = audioFiles(fileIndex).name;
    filePath = fullfile(audioFiles(fileIndex).folder, fileName);
    fprintf('Processing file: %s\n', filePath);

    try
        [audioSignal, sampleRate] = audioread(filePath);

        % Convert multichannel recordings to mono before analysis.
        if size(audioSignal, 2) > 1
            audioSignal = mean(audioSignal, 2);
        end

        numberOfSamples = round(analysisDuration * sampleRate);
        if numel(audioSignal) > numberOfSamples
            audioSignal = audioSignal(1:numberOfSamples);
        end

        % Use a window equal to half the sample rate (0.5 seconds).
        [~, frequency, time, power] = spectrogram( ...
            audioSignal, round(sampleRate / 2), [], [], sampleRate, 'yaxis');

        % Correct for hydrophone sensitivity and convert to dB re 1 uPa^2.
        power = power / voltsPerMicropascal^2;
        power = 10 * log10(power);

        % Keep frequencies between 9 Hz and 5 kHz by default.
        frequencyIndex = frequency >= minimumFrequency & ...
            frequency <= maximumFrequency;
        frequency = frequency(frequencyIndex);
        power = power(frequencyIndex, :);

        spectrogramFigure = figure('Visible', 'off');
        surfacePlot = surf(time, frequency, power);
        view(0, 90);
        axis tight;
        set(gca, 'YScale', 'log');
        set(surfacePlot, 'LineStyle', 'none');
        colormap(jet);
        colorbar;
        clim(colorLimits);
        set(gca, 'YTick', [10 100 1000 5000], ...
            'YTickLabel', {'10', '100', '1k', '5k'});
        set(spectrogramFigure, 'Position', [100 100 1200 600]);
        ylabel('Frequency (Hz)');
        xlabel('Time (s)');
        title(fileName, 'Interpreter', 'none');

        [~, baseName] = fileparts(fileName);
        outputFile = fullfile(outputFolder, ...
            [baseName '_spectrogram.png']);
        exportgraphics(spectrogramFigure, outputFile, 'Resolution', 150);
        close(spectrogramFigure);

    catch exception
        if exist('spectrogramFigure', 'var') && ...
                isgraphics(spectrogramFigure)
            close(spectrogramFigure);
        end
        fprintf('Error processing file: %s\n', filePath);
        fprintf('Error message: %s\n', exception.message);
    end

    waitbar(fileIndex / numberOfFiles, progressBar, sprintf( ...
        'Generating spectrogram %d of %d...', ...
        fileIndex, numberOfFiles));
end

close(progressBar);

toc;

disp('Spectrograms were generated and saved successfully.');
