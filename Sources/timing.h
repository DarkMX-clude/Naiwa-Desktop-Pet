#pragma once
#include <math.h>
#include <stdint.h>

// One cell is an original pose. Reuse poses for beats instead of slowing down
// blinks and airborne frames to fill a longer action.
typedef struct {
    uint8_t cell;
    uint16_t ms;
} Step;
typedef struct {
    const Step *steps;
    int length;
} Motion;
enum {
    Idle,
    RunRight,
    RunLeft,
    Wave,
    LaughJump,
    Sigh,
    WaitForYou,
    Think,
    Review,
    BellyLaugh,
    MotionCount
};
enum { Columns = 8 };
static const Step idle[] = {{0, 600}, {1, 320}, {2, 240}, {3, 160}, {4, 320}, {5, 760}};
static const Step running[] = {{0, 160}, {1, 160}, {2, 160}, {3, 160}, {4, 160}, {5, 160},
                               {6, 160}, {7, 160}, {0, 160}, {1, 160}, {2, 160}, {3, 160}};
static const Step wave[] = {{0, 200}, {1, 200}, {2, 240}, {1, 200}, {2, 240},
                            {1, 200}, {2, 240}, {1, 200}, {3, 320}};
static const Step laughJump[] = {{0, 240}, {1, 160}, {2, 200}, {3, 160}, {0, 200},
                                 {1, 160}, {2, 200}, {3, 160}, {4, 320}};
static const Step sigh[] = {{0, 200}, {1, 200}, {2, 240}, {3, 400},
                            {4, 280}, {5, 240}, {6, 200}, {7, 560}};
static const Step waitForYou[] = {{0, 240}, {1, 240}, {2, 360}, {3, 440},
                                  {2, 280}, {4, 240}, {5, 360}};
static const Step think[] = {{0, 200}, {1, 240}, {2, 280}, {3, 400},
                             {2, 240}, {3, 320}, {4, 240}, {5, 320}};
static const Step review[] = {{0, 240}, {1, 240}, {2, 280}, {3, 360},
                              {2, 240}, {3, 320}, {4, 240}, {5, 360}};
static const Step bellyLaugh[] = {
    // Grin, tilt back and laugh. Feet stay planted through all three chuckles.
    {0, 120},
    {1, 160},
    {2, 120},
    {3, 200},
    {2, 120},
    {3, 160},
    {4, 120},
    {5, 120},
    {6, 120},
    {7, 200},
    {6, 120},
    {5, 120},
    {6, 120},
    {7, 200},
    {6, 160},
    {7, 280},
    // Catch a breath and relax back into the belly rub.
    {6, 120},
    {5, 120},
    {4, 160},
    {3, 160},
    {2, 120},
    {1, 200},
    {0, 280}};
#define SEQUENCE(poses) {poses, sizeof(poses) / sizeof(poses[0])}
static const Motion motions[MotionCount] = {
    SEQUENCE(idle),      SEQUENCE(running),   SEQUENCE(running),    SEQUENCE(wave),
    SEQUENCE(laughJump), SEQUENCE(sigh),      SEQUENCE(waitForYou), SEQUENCE(think),
    SEQUENCE(review),    SEQUENCE(bellyLaugh)};
#undef SEQUENCE
static int durationMS(int row) {
    int ms = 0;
    for (int i = 0; i < motions[row].length; i++)
        ms += motions[row].steps[i].ms;
    return ms;
}
static int sequenceFrame(int row, double seconds, int loop) {
    if (row < 0 || row >= MotionCount)
        return -1;
    Motion motion = motions[row];
    int total = durationMS(row);
    double elapsed = fmax(0., seconds) * 1000.;
    if (!loop && elapsed >= total)
        return -1;
    int ms = (int)fmod(elapsed, (double)total);
    for (int j = 0; j < motion.length; j++) {
        Step s = motion.steps[j];
        if (ms < s.ms)
            return row * Columns + s.cell;
        ms -= s.ms;
    }
    return -1;
}
