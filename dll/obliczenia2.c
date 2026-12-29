#include "obliczenia.h"
#include <math.h>
#include <stddef.h>

/*
 * Pixel-state renderer. The caller owns a width*height BGRA array and keeps
 * it between frames. This file only updates pixels; it does not display them.
 */
static void setPixelState2(unsigned char* pixels, int width, int height,
    int x, int y, unsigned char alpha, unsigned char color,
    int threadStart, int threadEnd)
{
    if (!pixels || x < 0 || x >= width || y < threadStart || y >= threadEnd ||
        y < 0 || y >= height || alpha == 0) return;

    const size_t index = ((size_t)y * (size_t)width + (size_t)x) * 4;
    const double srcA = alpha / 255.0;
    const double dstA = pixels[index + 3] / 255.0;
    const double outA = srcA + dstA * (1.0 - srcA);
    if (outA <= 0.0) return;

    const unsigned char red[3] = { 50, 50, 255 };
    const unsigned char lightBlue[3] = { 250, 206, 80 };
    const double t = color / 255.0;
    for (int channel = 0; channel < 3; ++channel) {
        const double source = (1.0 - t) * red[channel] + t * lightBlue[channel];
        const double result = (source * srcA + pixels[index + channel] * dstA * (1.0 - srcA)) / outA;
        pixels[index + channel] = (unsigned char)lround(result);
    }
    pixels[index + 3] = (unsigned char)lround(outA * 255.0);
}

static void drawRingState2(unsigned char* pixels, int width, int height,
    double centerX, double centerY, double radius,
    unsigned char alpha, unsigned char color, int threadStart, int threadEnd)
{
    const double twoPi = 2.0 * 3.1416;
    if (radius < 0.5) {
        setPixelState2(pixels, width, height, (int)lround(centerX), (int)lround(centerY),
            alpha, color, threadStart, threadEnd);
        return;
    }

    double centersX[3] = { centerX };
    double centersY[3] = { centerY };
    int countX = 1, countY = 1;
    if (centerX - radius <= 0.0) centersX[countX++] = -centerX;
    if (centerX + radius >= width - 1) centersX[countX++] = 2.0 * (width - 1) - centerX;
    if (centerY - radius <= 0.0) centersY[countY++] = -centerY;
    if (centerY + radius >= height - 1) centersY[countY++] = 2.0 * (height - 1) - centerY;

    const double angleStep = 1.0 / radius;
    for (int copyY = 0; copyY < countY; ++copyY) {
        for (int copyX = 0; copyX < countX; ++copyX) {
            for (double angle = 0.0; angle < twoPi; angle += angleStep) {
                const int x = (int)lround(centersX[copyX] + radius * cos(angle));
                const int y = (int)lround(centersY[copyY] + radius * sin(angle));
                setPixelState2(pixels, width, height, x, y, alpha, color, threadStart, threadEnd);
            }
        }
    }
}

int __cdecl generateWave2(unsigned char* pixels, int width, int height,
    int frame, double dt, double dx, double frequency, double speed,
    double centerX, double centerY, int threadStart, int threadEnd)
{
    if (!pixels || width <= 0 || height <= 0 || frame < 0 || dt <= 0.0 || dx <= 0.0 ||
        frequency <= 0.0 || speed <= 0.0 || threadStart < 0 || threadEnd > height ||
        threadStart > threadEnd) return 1;
    (void)frequency;

    static const unsigned char colors[7] = { 0, 43, 85, 128, 170, 213, 255 };
    double radius = ((double)frame * dt) * speed / dx;
    int step = 0;
    while (radius >= 0.5) {
        int colorIndex = (step / 3) % 12;
        if (colorIndex > 6) colorIndex = 12 - colorIndex;
        int alphaValue = 256 - (int)lround(radius / 2.2);
        if (alphaValue < 0) alphaValue = 0;
        if (alphaValue > 255) alphaValue = 255;
        if (alphaValue > 0) {
            drawRingState2(pixels, width, height, centerX, centerY, radius,
                (unsigned char)alphaValue, colors[colorIndex], threadStart, threadEnd);
        }
        radius -= 1.0;
        ++step;
    }
    return 0;
}
