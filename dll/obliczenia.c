#include "obliczenia.h"
#include <math.h>
#include <stddef.h>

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

    //if ( 
    //    x == (width - 1) / 2.0 &&
    //    y == (height - 1) / 2.0 &&
    //    //image[index] == 0 &&
    //    //image[index + 1] == 0 &&
    //    //image[index + 2] == 0 &&
    //    image[index + 3] >= alpha)
    //{
    //    return;
    //}

    //image[index] = kolor;      // Blue
    //image[index + 1] = kolor;      // Green
    //image[index + 2] = kolor;      // Red
    //image[index + 3] = alpha;  // Alpha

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

   /* const int copiesX = (int)ceil((radius + centerX) / width);
    const int copiesY = (int)ceil((radius + centerY) / height);
    const double angleStep = 1.0 / radius;

    for (int copyY = -copiesY; copyY <= copiesY; ++copyY) {
        const double sourceY = centerY + (double)copyY * height;

        for (int copyX = -copiesX; copyX <= copiesX; ++copyX) {
            const double sourceX = centerX + (double)copyX * width;

            const double nearestX = sourceX < 0.0 ? -sourceX : (sourceX > width - 1 ? sourceX - (width - 1) : 0.0);
            const double nearestY = sourceY < 0.0 ? -sourceY : (sourceY > height - 1 ? sourceY - (height - 1) : 0.0);
            const double nearestDistance = sqrt(nearestX * nearestX + nearestY * nearestY);

            const double farthestX = fmax(fabs(sourceX), fabs(sourceX - (width - 1)));
            const double farthestY = fmax(fabs(sourceY), fabs(sourceY - (height - 1)));
            const double farthestDistance = sqrt(farthestX * farthestX + farthestY * farthestY);

            if (radius < nearestDistance - 1.0 || radius > farthestDistance + 1.0) {
                continue;
            }

            for (double angle = 0.0; angle < 2.0 * pi; angle += angleStep) {
                const int x = (int)lround(sourceX + radius * cos(angle));
                const int y = (int)lround(sourceY + radius * sin(angle));
                setBlackPixel(image, width, height, x, y, alpha, radius, kolor);
            }
        }*/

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

    // Rysowanie wszystkich okręgów i ich kopii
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

    //if (radius > 1) {
    //    radius = radius - 1.0;
    //    
    //    const unsigned char kolory[7] = { 0, 43, 85, 128, 170, 213, 255 };

    //    const double pikseleNaStopien = 2.0;
    //    int krok = (int)(radius / pikseleNaStopien) % 12;
    //    int numerKoloru = krok <= 6 ? krok : 12 - krok;
    //    unsigned char kolor = kolory[numerKoloru];

    //    drawRing(image, width, height, centerX, centerY, radius, alpha, kolor);
    //}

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

    //const unsigned char kolory[7] = { 0, 43, 85, 128, 170, 213, 255 };

    //const int poziomJasnosci = klatka / 2;
    //const unsigned char alpha = (unsigned char)(poziomJasnosci < 255 ? poziomJasnosci : 255);

    (void)czestotliwosc;

    //x_location = (szerokosc - 1) / 2.0;
    //y_location = (wysokosc - 1) / 2.0;
    const double time = (double)klatka * krokCzasu;
    const double radius = time * predkoscDzwieku / rozmiarPiksela;

    //int poziomAlpha = 256 - (int)lround(radius/1.0);

    //if (poziomAlpha < 0) poziomAlpha = 0;
    //if (poziomAlpha > 255) poziomAlpha = 255;

    //const unsigned char alpha = (unsigned char)poziomAlpha;

    //const double pikseleNaStopien = 2.0;
    //int krok = (int)(radius / pikseleNaStopien) % 12;
    //int numerKoloru = krok <= 6 ? krok : 12 - krok;
    //unsigned char kolor = kolory[numerKoloru];

    drawRings(obraz, szerokosc, wysokosc, x_location, y_location, radius, 0, 0, threadStart, threadEnd);
    return 0;
}