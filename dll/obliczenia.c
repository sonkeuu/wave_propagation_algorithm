#include "obliczenia.h"
#include <math.h>
#include <stddef.h>

static void setBlackPixel(unsigned char* image, int width, int height, int x, int y, unsigned char jasnosc)
{
    if (x < 0 || x >= width || y < 0 || y >= height) {
        return;
    }

    image[(size_t)y * (size_t)width + (size_t)x] = 0;
}

static void drawRing(
    unsigned char* image,
    int width,
    int height,
    double centerX,
    double centerY,
    double radius, 
    unsigned char jasnosc)
{
    const double pi = 3.1416;

    if (radius < 0.5) {
        setBlackPixel(image, width, height, (int)lround(centerX), (int)lround(centerY), jasnosc);
        return;
    }

    const int copiesX = (int)ceil((radius + centerX) / width);
    const int copiesY = (int)ceil((radius + centerY) / height);
    const double angleStep = 1.0 / radius;

    for (int copyY = -copiesY; copyY <= copiesY; ++copyY) {
        const double sourceY = centerY + (double)copyY * height;

        for (int copyX = -copiesX; copyX <= copiesX; ++copyX) {
            const double sourceX = centerX + (double)copyX * width;

            const double nearestX = sourceX < 0.0 ? -sourceX :
                (sourceX > width - 1 ? sourceX - (width - 1) : 0.0);
            const double nearestY = sourceY < 0.0 ? -sourceY :
                (sourceY > height - 1 ? sourceY - (height - 1) : 0.0);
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
                setBlackPixel(image, width, height, x, y, jasnosc);
            }
        }
    }
}

int __cdecl generateWave(
    unsigned char* obraz,
    int szerokosc,
    int wysokosc,
    int klatka,
    double krokCzasu,
    double rozmiarPiksela,
    double czestotliwosc,
    double predkoscDzwieku)
{

    if (obraz == NULL || szerokosc <= 0 || wysokosc <= 0 || klatka < 0 ||
        krokCzasu <= 0.0 || rozmiarPiksela <= 0.0 ||
        czestotliwosc <= 0.0 || predkoscDzwieku <= 0.0) {
        return 1;
    }

    const int poziomJasnosci = klatka / 2;
    const unsigned char jasnosc = (unsigned char)(poziomJasnosci < 255 ? poziomJasnosci : 255);

    (void)czestotliwosc;

    const double centerX = (szerokosc - 1) / 2.0;
    const double centerY = (wysokosc - 1) / 2.0;
    const double time = (double)klatka * krokCzasu;
    const double radius = time * predkoscDzwieku / rozmiarPiksela;

    drawRing(obraz, szerokosc, wysokosc, centerX, centerY, radius, jasnosc);
    return 0;
}