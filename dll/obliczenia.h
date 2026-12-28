#pragma once

#ifdef __cplusplus
extern "C" {
#endif

#ifdef OBLICZENIA_DLL_EXPORTS
#define OBLICZENIA_API __declspec(dllexport)
#else
#define OBLICZENIA_API __declspec(dllimport)
#endif

/* A single ordered blend operation. Keep this layout in sync with MASM. */
typedef struct WavePixelOp {
    int x;
    int y;
    unsigned char alpha;
    unsigned char color;
    unsigned short reserved;
} WavePixelOp;

OBLICZENIA_API int __cdecl generateWave(unsigned char* obraz, int szerokosc, int wysokosc, int numerKlatki, double krokCzasu,
    double rozmiarPiksela, double czestotliwosc, double predkoscDzwieku, double x_location, double y_location,
    int threadStart, int threadEnd);

/* Geometry is generated once per ring; only visible points are returned. */
OBLICZENIA_API int __cdecl generateRingOpsC(
    int width, int height, double centerX, double centerY, double radius,
    unsigned char alpha, unsigned char color,
    WavePixelOp* output, int capacity, int* written);

OBLICZENIA_API void __cdecl applyWavePixelOpsC(
    unsigned char* image, int width, int height,
    const WavePixelOp* operations, int count);

#ifdef __cplusplus
}

#endif
