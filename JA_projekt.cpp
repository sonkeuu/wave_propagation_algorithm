#include <algorithm>
#include <iostream>
#include <vector>
#include <thread>
#include <chrono>
#include <string>
#include <opencv2/opencv.hpp>
#include "dll/obliczenia.h"

extern "C" __declspec(dllimport) int __cdecl generateWaveAsm2(
    unsigned char* obraz,
    int szerokosc,
    int wysokosc,
    int numerKlatki,
    double krokCzasu,
    double rozmiarPiksela,
    double czestotliwosc,
    double predkoscDzwieku,
    double x_location,
    double y_location,
    int threadStart,
    int threadEnd);

cv::Mat applyAlphaParallel(const cv::Mat& obraz, int liczbaWatkow)
{
    if (obraz.empty() || obraz.type() != CV_8UC4)
        return cv::Mat();

    cv::Mat wynik(obraz.rows, obraz.cols, CV_8UC3);
    const int workers = std::max(1, std::min(liczbaWatkow, obraz.rows));
    std::vector<std::thread> threads;
    threads.reserve(workers);
    for (int i = 0; i < workers; ++i) {
        const int yStart = obraz.rows * i / workers;
        const int yEnd = obraz.rows * (i + 1) / workers;
        threads.emplace_back([&, yStart, yEnd]() {
            for (int y = yStart; y < yEnd; ++y) {
                const cv::Vec4b* src = obraz.ptr<cv::Vec4b>(y);
                cv::Vec3b* dst = wynik.ptr<cv::Vec3b>(y);
                for (int x = 0; x < obraz.cols; ++x) {
                    const int alpha = src[x][3];
                    for (int c = 0; c < 3; ++c) {
                        dst[x][c] = static_cast<unsigned char>(
                            (static_cast<int>(src[x][c]) * alpha + 255 * (255 - alpha)) / 255);
                    }
                }
            }
        });
    }
    for (auto& thread : threads) thread.join();
    return wynik;
}

enum class WaveBackend { Asm, C2 };

int generujFaleRownolegle(
    cv::Mat& im, int numerKlatki, int liczbaWatkow,
    double DT, double DX, double FREQUENCY, double C,
    double centerX, double centerY, WaveBackend backend)
{
    if (liczbaWatkow <= 0 || im.empty() || im.type() != CV_8UC4)
        return 1;

    const int width = im.cols;
    const int height = im.rows;
    const int workers = std::min(liczbaWatkow, height);
    std::vector<int> statuses(workers, 0);
    std::vector<std::thread> threads;
    threads.reserve(workers);

    for (int i = 0; i < workers; ++i) {
        const int start = height * i / workers;
        const int end = height * (i + 1) / workers;
        threads.emplace_back([&, i, start, end]() {
            if (backend == WaveBackend::Asm) {
                statuses[i] = generateWaveAsm2(im.data, width, height, numerKlatki,
                    DT, DX, FREQUENCY, C, centerX, centerY, start, end);
            }
            else {
                statuses[i] = generateWave2(im.data, width, height, numerKlatki,
                    DT, DX, FREQUENCY, C, centerX, centerY, start, end);
            }
        });
    }
    for (std::thread& thread : threads) thread.join();
    for (int status : statuses) {
        if (status != 0) return status;
    }
    return 0;
}

//zmienne
int width = 640;
int height = 480;
const int ms = 25;

double C = 343.0; // predkosc dzwieku okolo
double DX = 0.05; // 5 cm
double DT = 0.0005; // tu czas
double FREQUENCY = 500.0;

template<typename Funkcja>
double measureTime(Funkcja funkcja)
{
    const auto start = std::chrono::steady_clock::now();

    funkcja();

    const auto koniec = std::chrono::steady_clock::now();

    return std::chrono::duration<double, std::milli>(
        koniec - start).count();
}

int main(int argc, char** argv) {

    //unsigned int liczbaWatkow = std::thread::hardware_concurrency();
    unsigned int liczbaWatkow = 15;
    WaveBackend backend = WaveBackend::Asm;

    if (argc > 1) {
        const std::string option = argv[1];
        if (option == "--asm") backend = WaveBackend::Asm;
        else if (option == "--c2") backend = WaveBackend::C2;
        else {
            std::cerr << "Uzycie: JA_projekt.exe [--asm|--c2]\n";
            return 2;
        }
    }

    if (liczbaWatkow == 0) liczbaWatkow = 1;

    // Visualization buffer; each backend updates its pixels before display.
    cv::Mat im(height, width, CV_8UC4, cv::Scalar(255, 255, 255, 255));

    //const double centerX = (width - 1) / 2.0;
    //const double centerY = (height - 1) / 2.0;
    const double centerX = 200;
    const double centerY = 150;


    for (int numerKlatki = 0; ; ++numerKlatki) {

        int status = 0;
        double czasFali = measureTime([&] { status = generujFaleRownolegle(im, numerKlatki, liczbaWatkow, DT, DX, FREQUENCY, C, centerX, centerY, backend); });

        if (status != 0) {
            std::cerr << "Blad generowania fali, kod: " << status << '\n';
            return 1;
        }

        if (numerKlatki % 25 == 0) {
            const char* backendName = backend == WaveBackend::Asm ? "ASM" : "C2 pixel array";
            std::cout << "Backend: " << backendName
                << " | Klatka: " << numerKlatki << " | Czas generowania: "
                << czasFali << " ms | Watki: " << liczbaWatkow << '\n';
        }

        cv::Mat wynik = applyAlphaParallel(im, static_cast<int>(liczbaWatkow));
        cv::imshow("Fala akustyczna", wynik);

        const int key = cv::waitKey(ms);
        if (key == 27 ||
            cv::getWindowProperty("Fala akustyczna", cv::WND_PROP_VISIBLE) < 1) {
            break;
        }
    }
    cv::destroyAllWindows();

    return 0;
}
