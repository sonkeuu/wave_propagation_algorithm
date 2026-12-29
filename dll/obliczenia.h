#pragma once

#ifdef __cplusplus
extern "C" {
#endif

#ifdef OBLICZENIA_DLL_EXPORTS
#define OBLICZENIA_API __declspec(dllexport)
#else
#define OBLICZENIA_API __declspec(dllimport)
#endif

/* Writes the frame's accumulated BGRA pixel state; contains no visualization code. */
OBLICZENIA_API int __cdecl generateWave2(unsigned char* pixels, int width, int height,
    int frame, double dt, double dx, double frequency, double speed,
    double centerX, double centerY, int threadStart, int threadEnd);

#ifdef __cplusplus
}

#endif
