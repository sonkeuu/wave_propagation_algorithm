#pragma once

#ifdef __cplusplus
extern "C" {
#endif

#ifdef OBLICZENIA_DLL_EXPORTS
#define OBLICZENIA_API __declspec(dllexport)
#else
#define OBLICZENIA_API __declspec(dllimport)
#endif

OBLICZENIA_API int __cdecl generateWave(unsigned char* obraz, int szerokosc, int wysokosc, int numerKlatki, double krokCzasu,
    double rozmiarPiksela, double czestotliwosc, double predkoscDzwieku, double x_location, double y_location,
    int threadStart, int threadEnd);

#ifdef __cplusplus
}

#endif
