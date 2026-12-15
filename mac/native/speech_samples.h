// Sample-level work on rendered speech: trimming the silence AVSpeech leaves
// around a line, and fading its edges so a line that starts or stops on a
// non-zero sample does not click. Plain C++ with no framework calls and no
// state between calls; speech_samples_test.cpp exercises it on the host.
#pragma once

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <vector>

namespace speech::samples {

// Amplitude below which a sample counts as silence.
constexpr float kSilenceThreshold = 0.004f;
// Silence kept on each side of the trimmed speech, so a consonant is never clipped.
constexpr double kKeepEdgeSeconds = 0.005;
// Length of the ramp that brings a line in from silence.
constexpr double kFadeInSeconds = 0.002;
// Length of the ramp that takes a line out to silence.
constexpr double kFadeOutSeconds = 0.004;

// The speech between the first and last samples above the silence threshold,
// plus kKeepEdgeSeconds either side. Empty when nothing is above the threshold.
inline std::vector<float> Trim(const float* samples, size_t count, double sampleRate) {
    size_t start = 0;
    while (start < count && std::fabs(samples[start]) < kSilenceThreshold) start++;
    if (start == count) return {};
    size_t end = count - 1;
    while (end > start && std::fabs(samples[end]) < kSilenceThreshold) end--;
    size_t keep = (size_t)(kKeepEdgeSeconds * sampleRate);
    start = start > keep ? start - keep : 0;
    end = end + keep < count ? end + keep : count - 1;
    return std::vector<float>(samples + start, samples + end + 1);
}

// 0 at x = 0 rising smoothly to 1 at x = 1.
inline float RaisedCosine(float x) {
    return 0.5f - 0.5f * std::cos((float)M_PI * x);
}

// Ramp the first kFadeInSeconds up from zero and the last kFadeOutSeconds down
// to zero, in place, on a raised-cosine curve. AVSpeech can end a line
// mid-waveform (a plosive such as the end of "hundred"), and a line that
// starts or stops on a non-zero sample clicks against the silence around it.
// The ramps are too short to hear as a fade. On a line shorter than both
// ramps together, each ramp gets its share of the line.
inline void FadeEdges(std::vector<float>& samples, double sampleRate) {
    long n = (long)samples.size();
    if (n == 0) return;
    long fadeIn = std::max(1L, std::lround(kFadeInSeconds * sampleRate));
    long fadeOut = std::max(1L, std::lround(kFadeOutSeconds * sampleRate));
    if (fadeIn + fadeOut > n) {
        fadeIn = std::max(1L, n * fadeIn / (fadeIn + fadeOut));
        fadeOut = std::max(1L, n - fadeIn);
    }
    for (long i = 0; i < fadeIn && i < n; i++) samples[(size_t)i] *= RaisedCosine((float)i / fadeIn);
    for (long i = 0; i < fadeOut && i < n; i++) samples[(size_t)(n - 1 - i)] *= RaisedCosine((float)i / fadeOut);
}

} // namespace speech::samples
