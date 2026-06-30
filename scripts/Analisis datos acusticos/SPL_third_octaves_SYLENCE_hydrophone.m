function [splOneMinute, splOneSecond] = ...
    SPL_third_octaves_SYLENCE_hydrophone(filePath, bandFilter, ...
    sensitivity, gain, integrationTime, expectedSampleRate, ...
    conversionFactor)
%SPL_THIRD_OCTAVES_SYLENCE_HYDROPHONE Calculate band-limited SPL values.
%   [SPLONEMINUTE, SPLONESECOND] =
%   SPL_THIRD_OCTAVES_SYLENCE_HYDROPHONE(FILEPATH, BANDFILTER) filters a
%   SYLENCE WAV recording and returns RMS sound pressure levels in
%   dB re 1 uPa for one-minute and one-second intervals.
%
%   Optional inputs:
%     SENSITIVITY       Hydrophone sensitivity in dB re 1 V/uPa (-170.6)
%     GAIN              Acquisition-system gain in dB (0)
%     INTEGRATIONTIME   Duration of the short interval in seconds (1)
%     EXPECTEDSAMPLERATE Expected recording sample rate in Hz
%     CONVERSIONFACTOR  Factor that converts audioread's normalized WAV
%                       values to volts (2.5 for SYLENCE recordings)

if nargin < 7 || isempty(conversionFactor)
    conversionFactor = 2.5;
end

if nargin < 6
    expectedSampleRate = [];
end
if nargin < 5 || isempty(integrationTime)
    integrationTime = 1;
end
if nargin < 4 || isempty(gain)
    gain = 0;
end
if nargin < 3 || isempty(sensitivity)
    sensitivity = -170.6;
end

[audioSignal, sampleRate] = audioread(filePath);
if ~isempty(expectedSampleRate) && sampleRate ~= expectedSampleRate
    error(['The sample rate of %s is %g Hz; the filter bank was designed ' ...
        'for %g Hz.'], filePath, sampleRate, expectedSampleRate);
end

if size(audioSignal, 2) > 1
    audioSignal = mean(audioSignal, 2);
end
if integrationTime <= 0
    error('integrationTime must be greater than zero.');
end
if ~isscalar(conversionFactor) || ~isfinite(conversionFactor) || ...
        conversionFactor <= 0
    error('conversionFactor must be a positive finite scalar.');
end

filteredSignal = filter(bandFilter, audioSignal);
samplesPerInterval = round(integrationTime * sampleRate);
samplesPerMinute = round(60 * integrationTime * sampleRate);

voltsPerPascal = 10^((sensitivity + 120) / 20);
referencePressureSquared = 1e-12; % (1 uPa)^2 in Pa^2

%% SPL for each integration interval (one second by default)
splOneSecond = calculateSpl(filteredSignal, samplesPerInterval, ...
    voltsPerPascal, referencePressureSquared, gain, conversionFactor, ...
    false);

%% SPL for each minute
splOneMinute = calculateSpl(filteredSignal, samplesPerMinute, ...
    voltsPerPascal, referencePressureSquared, gain, conversionFactor, ...
    true);
end

function spl = calculateSpl(signal, samplesPerWindow, voltsPerPascal, ...
    referencePressureSquared, gain, conversionFactor, ...
    includeIncompleteWindow)
%CALCULATESPL Calculate RMS SPL over consecutive, non-overlapping windows.
numberOfSamples = numel(signal);
numberOfFullWindows = floor(numberOfSamples / samplesPerWindow);
meanSquareVoltage = zeros(numberOfFullWindows, 1);

for windowIndex = 1:numberOfFullWindows
    firstSample = (windowIndex - 1) * samplesPerWindow + 1;
    lastSample = windowIndex * samplesPerWindow;
    windowSignal = signal(firstSample:lastSample);
    meanSquareVoltage(windowIndex) = mean(windowSignal.^2);
end

firstRemainingSample = numberOfFullWindows * samplesPerWindow + 1;
if includeIncompleteWindow && firstRemainingSample <= numberOfSamples
    remainingSignal = signal(firstRemainingSample:end);
    meanSquareVoltage(end + 1, 1) = mean(remainingSignal.^2);
end

% audioread normalizes samples to [-1, 1]. For SYLENCE recordings, the
% manual specifies a factor of 2.5 to convert amplitude to volts; hence
% the corresponding mean-square power conversion is 2.5^2.
meanSquarePressure = (meanSquareVoltage / voltsPerPascal^2) * ...
    conversionFactor^2;
spl = 10 * log10(meanSquarePressure / referencePressureSquared) - gain;
end
