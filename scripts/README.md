# Scripts and analysis tools

This directory contains MATLAB scripts and notebooks used for passive acoustic
monitoring and soundscape analysis in the Strait of Gibraltar.

## MATLAB acoustic analysis

The [`Analisis datos acusticos/`](Analisis%20datos%20acusticos/) directory
currently includes tools to:

- generate calibrated spectrograms up to 5 kHz;
- estimate broadband SPL from SYLENCE recordings;
- calculate one-third-octave SPL;
- split continuous recordings into five-minute WAV files;
- handle date and time information associated with detections.

Scripts with a `q_` prefix are workflow entry points. Functions called by
those scripts are stored beside them. Review each **User settings** section,
especially hydrophone sensitivity, gain, paths, and frequency limits.

## Cetacean notebooks

Notebooks for audio segmentation and multilabel dataset preparation are being
reviewed before publication. They will be added after embedded outputs, file
paths, dependencies, authorship, and upstream SEANIMALMOVE licences have been
verified.

## Data policy

Complete WAV recordings are not included. Small example clips may be published
under [`../characteristic-sounds/`](../characteristic-sounds/) when ownership,
metadata, and reuse permissions have been verified.
