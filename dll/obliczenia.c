#include "obliczenia.h"
#include <math.h>
#include <stddef.h>

static void setBlackPixel(unsigned char* image, int width, int height, int x, int y,
    unsigned char alpha, double radius, unsigned char kolor, int threadStart, int threadEnd);

int __cdecl generateRingOpsC(
    int width, int height, double centerX, double centerY, double radius,
    unsigned char alpha, unsigned char color,
    WavePixelOp* output, int capacity, int* written)
{
    if (!written || width <= 0 || height <= 0 || radius < 0.0 ||
        capacity < 0 || (capacity > 0 && !output)) return 1;

    *written = 0;
    if (alpha == 0) return 0;

    double centersX[3] = { centerX };
    double centersY[3] = { centerY };
    int countX = 1, countY = 1;

    if (radius < 0.5) {
        const int x = (int)lround(centerX);
        const int y = (int)lround(centerY);
        if (x >= 0 && x < width && y >= 0 && y < height) {
            if (*written >= capacity) return 2;
            WavePixelOp* op = &output[(*written)++];
            op->x = x; op->y = y; op->alpha = alpha; op->color = color; op->reserved = 0;
        }
        return 0;
    }

    if (centerX - radius <= 0.0) centersX[countX++] = -centerX;
    if (centerX + radius >= width - 1) centersX[countX++] = 2.0 * (width - 1) - centerX;
    if (centerY - radius <= 0.0) centersY[countY++] = -centerY;
    if (centerY + radius >= height - 1) centersY[countY++] = 2.0 * (height - 1) - centerY;

    const double angleStep = 1.0 / radius;
    const double twoPi = 2.0 * 3.1416;
    for (int copyY = 0; copyY < countY; ++copyY) {
        for (int copyX = 0; copyX < countX; ++copyX) {
            const double sourceX = centersX[copyX];
            const double sourceY = centersY[copyY];
            for (double angle = 0.0; angle < twoPi; angle += angleStep) {
                const int x = (int)lround(sourceX + radius * cos(angle));
                const int y = (int)lround(sourceY + radius * sin(angle));
                if (x < 0 || x >= width || y < 0 || y >= height) continue;
                if (*written >= capacity) return 2;
                WavePixelOp* op = &output[(*written)++];
                op->x = x; op->y = y; op->alpha = alpha; op->color = color; op->reserved = 0;
            }
        }
    }
    return 0;
}

void __cdecl applyWavePixelOpsC(
    unsigned char* image, int width, int height,
    const WavePixelOp* operations, int count)
{
    if (!image || !operations || count <= 0) return;
    for (int i = 0; i < count; ++i) {
        const WavePixelOp* op = &operations[i];
        setBlackPixel(image, width, height, op->x, op->y,
            op->alpha, 0.0, op->color, 0, height);
    }
}

static void setBlackPixel(unsigned char* image, int width, int height, int x, int y, 
    unsigned char alpha, double radius, unsigned char kolor, int threadStart, int threadEnd)
{
    if (x < 0 || x >= width || y < threadStart || y >= threadEnd || y < 0 || y >= height) {
        return;
    }

    if (alpha == 0) {
        return;
    }

    size_t index = ((size_t)y * (size_t)width + (size_t)x) * 4;

    double srcA = alpha / 255.0;
    double dstA = image[index + 3] / 255.0;

    double outA = srcA + dstA * (1.0 - srcA);

    if (outA <= 0.0)
        return;

    const unsigned char czerwony[3] = { 50, 50, 255 };
    const unsigned char jasnoniebieski[3] = { 250, 206, 80 };

    double t = kolor / 255.0;

    for (int c = 0; c < 3; ++c) {
        //double wynik = (kolor * srcA + image[index + c] * dstA * (1.0 - srcA)) / outA;
        //image[index + c] = (unsigned char)lround(wynik);
        double kolorKanalu =
            (1.0 - t) * czerwony[c] +
            t * jasnoniebieski[c];

        double wynik =
            (kolorKanalu * srcA +
                image[index + c] * dstA * (1.0 - srcA)) / outA;

        image[index + c] = (unsigned char)lround(wynik);
    }

    image[index + 3] = (unsigned char)lround(outA * 255.0);
}

static void drawRing(
    unsigned char* image,
    int width,
    int height,
    double centerX,
    double centerY,
    double radius, 
    unsigned char alpha,
    unsigned char kolor,
    int threadStart, 
    int threadEnd)
{
    const double pi = 3.1416;

    if (radius < 0.5) {
        setBlackPixel(image, width, height, (int)lround(centerX), (int)lround(centerY), alpha, radius, kolor, threadStart, threadEnd);
        return;
    }

    double centersX[3] = { centerX };
    double centersY[3] = { centerY };

    int countX = 1;
    int countY = 1;

    // Dotknięcie lewej krawędzi
    if (centerX - radius <= 0) {
        centersX[countX++] = -centerX;
    }

    // Dotknięcie prawej krawędzi
    if (centerX + radius >= width - 1) {
        centersX[countX++] = 2.0 * (width - 1) - centerX;
    }

    // Dotknięcie górnej krawędzi
    if (centerY - radius <= 0) {
        centersY[countY++] = -centerY;
    }

    // Dotknięcie dolnej krawędzi
    if (centerY + radius >= height - 1) {
        centersY[countY++] = 2.0 * (height - 1) - centerY;
    }

    const double angleStep = 1.0 / radius;

    for (int copyY = 0; copyY < countY; ++copyY) {
        for (int copyX = 0; copyX < countX; ++copyX) {

            const double sourceX = centersX[copyX];
            const double sourceY = centersY[copyY];

            for (double angle = 0.0;
                angle < 2.0 * pi;
                angle += angleStep) {

                const int x = (int)lround(
                    sourceX + radius * cos(angle));

                const int y = (int)lround(
                    sourceY + radius * sin(angle));

                setBlackPixel(image, width, height,
                    x, y, alpha, radius, kolor, threadStart, threadEnd);
            }
        }
    }
}

static void drawRings(
    unsigned char* image, int width, int height,
    double centerX, double centerY,
    double radius, unsigned char alpha, int krok, int threadStart, int threadEnd)
{
    if (radius < 0.5)
        return;

    static const unsigned char kolory[7] = { 0, 43, 85, 128, 170, 213, 255 };

    const int pixelPerStep = 3;
    int indeks = ( krok / pixelPerStep ) % 12;
    int numerKoloru = indeks <= 6 ? indeks : 12 - indeks;

    int poziomAlpha = 256 - (int)lround(radius / 2.2);

    if (poziomAlpha < 0) poziomAlpha = 0;
    if (poziomAlpha > 255) poziomAlpha = 255;

    alpha = (unsigned char)poziomAlpha;

    if (alpha > 0) {
        drawRing(image, width, height, centerX, centerY, radius, alpha, kolory[numerKoloru], threadStart, threadEnd);
    }
    drawRings(image, width, height, centerX, centerY, radius - 1.0, alpha, krok + 1, threadStart, threadEnd);
}

int __cdecl generateWave(
    unsigned char* obraz,
    int szerokosc,
    int wysokosc,
    int klatka,
    double krokCzasu,
    double rozmiarPiksela,
    double czestotliwosc,
    double predkoscDzwieku,
    double x_location,
    double y_location,
    int threadStart, 
    int threadEnd)
{

    if (obraz == NULL || szerokosc <= 0 || wysokosc <= 0 || klatka < 0 ||
        krokCzasu <= 0.0 || rozmiarPiksela <= 0.0 ||
        czestotliwosc <= 0.0 || predkoscDzwieku <= 0.0) {
        return 1;
    }

    (void)czestotliwosc;

    //x_location = (szerokosc - 1) / 2.0;
    //y_location = (wysokosc - 1) / 2.0;
    const double time = (double)klatka * krokCzasu;
    const double radius = time * predkoscDzwieku / rozmiarPiksela;

    drawRings(obraz, szerokosc, wysokosc, x_location, y_location, radius, 0, 0, threadStart, threadEnd);
    return 0;
}
