function [splOneMinute, splOneSecond] = ...
    SPLbroadE_SYLENCE_hydrophone(filePath, sensitivity, gain, ...
    integrationTime, sampleRate, conversionFactor)
%SPLBROADE_SYLENCE_HYDROPHONE Calculate broadband SPL values.
%   [SPLONEMINUTE, SPLONESECOND] =
%   SPLBROADE_SYLENCE_HYDROPHONE(FILEPATH) reads a SYLENCE WAV file
%   and returns broadband RMS sound pressure levels in dB re 1 uPa.
%
%   Optional inputs:
%     SENSITIVITY     Hydrophone sensitivity in dB re 1 V/uPa (-169)
%     GAIN            Acquisition-system gain in dB (0)
%     INTEGRATIONTIME Duration of the short integration window in seconds (1)
%     SAMPLERATE      Sample rate in Hz (read from the WAV file by default)
%     CONVERSIONFACTOR Factor that converts audioread's normalized WAV
%                      values to volts (2.5 for SYLENCE recordings)

if nargin < 6 || isempty(conversionFactor)
    conversionFactor = 2.5;
end

if nargin < 5
    sampleRate = [];
end
if nargin < 4 || isempty(integrationTime)
    integrationTime = 1;
end
if nargin < 3 || isempty(gain)
    gain = 0;
end
if nargin < 2 || isempty(sensitivity)
    sensitivity = -169;
end

[audioSignal, fileSampleRate] = audioread(filePath);
if isempty(sampleRate)
    sampleRate = fileSampleRate;
elseif sampleRate ~= fileSampleRate
    error(['The specified sample rate (%g Hz) does not match the WAV ' ...
        'file sample rate (%g Hz).'], sampleRate, fileSampleRate);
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

samplesPerInterval = round(integrationTime * sampleRate);
if samplesPerInterval < 1
    error('integrationTime is too short for the recording sample rate.');
end

% Convert sensitivity from V/uPa to V/Pa.
voltsPerPascal = 10^((sensitivity + 120) / 20);
referencePressureSquared = 1e-12; % (1 uPa)^2 in Pa^2

%% SPL for each integration interval (one second by default)
numberOfSamples = numel(audioSignal);
numberOfIntervals = floor(numberOfSamples / samplesPerInterval);
meanSquareVoltage = zeros(numberOfIntervals, 1);

for intervalIndex = 1:numberOfIntervals
    firstSample = (intervalIndex - 1) * samplesPerInterval + 1;
    lastSample = intervalIndex * samplesPerInterval;
    intervalSignal = audioSignal(firstSample:lastSample);
    meanSquareVoltage(intervalIndex) = mean(intervalSignal.^2);
end

% audioread normalizes samples to [-1, 1]. According to the SYLENCE user
% manual, multiplying by 2.5 converts these values to volts. In the
% mean-square domain, the conversion factor must therefore be squared.
meanSquarePressure = (meanSquareVoltage / voltsPerPascal^2) * ...
    conversionFactor^2;
splOneSecond = 10 * log10( ...
    meanSquarePressure / referencePressureSquared) - gain;

%% SPL for each minute
samplesPerMinute = round(60 * integrationTime * sampleRate);
numberOfFullMinutes = floor(numberOfSamples / samplesPerMinute);
minuteMeanSquareVoltage = zeros(numberOfFullMinutes, 1);

for minuteIndex = 1:numberOfFullMinutes
    firstSample = (minuteIndex - 1) * samplesPerMinute + 1;
    lastSample = minuteIndex * samplesPerMinute;
    minuteSignal = audioSignal(firstSample:lastSample);
    minuteMeanSquareVoltage(minuteIndex) = mean(minuteSignal.^2);
end

% Include the final incomplete minute when samples remain.
firstRemainingSample = numberOfFullMinutes * samplesPerMinute + 1;
if firstRemainingSample <= numberOfSamples
    remainingSignal = audioSignal(firstRemainingSample:end);
    minuteMeanSquareVoltage(end + 1, 1) = mean(remainingSignal.^2);
end

minuteMeanSquarePressure = ...
    (minuteMeanSquareVoltage / voltsPerPascal^2) * conversionFactor^2;
splOneMinute = 10 * log10( ...
    minuteMeanSquarePressure / referencePressureSquared) - gain;
end
