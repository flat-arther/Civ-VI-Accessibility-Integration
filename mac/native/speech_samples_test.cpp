// Host test for speech_samples.h: trimming and edge fades on synthetic
// signals. Build: cmake --build --preset default --target samplestest, then
// run build/samplestest; it exits non-zero on a failed check.
#include "speech_samples.h"

#include <cmath>
#include <cstdio>
#include <vector>

using namespace speech::samples;

namespace {
int g_failures = 0;

void Check(bool ok, const char* what) {
    printf("%s: %s\n", ok ? "ok  " : "FAIL", what);
    if (!ok) g_failures++;
}

constexpr double kRate = 22050;

// A 440 Hz tone at amplitude 0.5 between `lead` and `tail` samples of silence.
std::vector<float> Tone(size_t lead, size_t body, size_t tail) {
    std::vector<float> s(lead + body + tail, 0.0f);
    for (size_t i = 0; i < body; i++) s[lead + i] = 0.5f * std::sin(2 * M_PI * 440 * i / kRate) + 0.1f;
    return s;
}
}

int main() {
    // Trim keeps the speech plus 5 ms either side.
    size_t keep = (size_t)(kKeepEdgeSeconds * kRate);
    std::vector<float> tone = Tone(4000, 1000, 3000);
    std::vector<float> trimmed = Trim(tone.data(), tone.size(), kRate);
    Check(trimmed.size() == 1000 + 2 * keep, "trim keeps the speech and 5 ms on each side");

    std::vector<float> silence(5000, 0.001f);
    Check(Trim(silence.data(), silence.size(), kRate).empty(), "trim of silence is empty");

    std::vector<float> edge = Tone(0, 1000, 0);
    Check(Trim(edge.data(), edge.size(), kRate).size() == 1000, "trim never reads outside the input");

    // FadeEdges starts and ends at zero and leaves the middle alone.
    std::vector<float> flat(2000, 0.5f);
    FadeEdges(flat, kRate);
    Check(flat.front() == 0.0f, "fade starts at zero");
    Check(std::fabs(flat.back()) < 1e-6f, "fade ends at zero");
    Check(flat[1000] == 0.5f, "fade leaves the middle unchanged");
    long fadeIn = std::lround(kFadeInSeconds * kRate);
    Check(flat[(size_t)fadeIn] == 0.5f && flat[(size_t)fadeIn - 1] < 0.5f, "fade-in lasts 2 ms");

    // A line shorter than both ramps still fades at both ends without overrun.
    std::vector<float> tiny(10, 0.5f);
    FadeEdges(tiny, kRate);
    Check(tiny.front() == 0.0f && std::fabs(tiny.back()) < 1e-6f, "short line fades at both ends");

    std::vector<float> empty;
    FadeEdges(empty, kRate);
    Check(empty.empty(), "empty line is left alone");

    printf("%s\n", g_failures ? "FAILED" : "all checks passed");
    return g_failures ? 1 : 0;
}
