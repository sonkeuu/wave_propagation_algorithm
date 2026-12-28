#include <cmath>
#include <iostream>
#include <vector>
#include <thread>
#include <chrono>
#include <string>
#include <opencv2/opencv.hpp>
#include "dll/obliczenia.h"

extern "C" __declspec(dllimport) int __cdecl generateWaveAsm(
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

extern "C" __declspec(dllimport) int __cdecl generateWave(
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

extern "C" __declspec(dllimport) void __cdecl applyWavePixelOpsAsm2(
    unsigned char* image, int width, int height,
    const WavePixelOp* operations, int count);

extern "C" __declspec(dllimport) int __cdecl generateRingOpsAsm2(
    int width, int height, double centerX, double centerY, double radius,
    unsigned char alpha, unsigned char color,
    WavePixelOp* output, int capacity, int* written);

extern "C" void changePixel(unsigned char* dane, int indeks);
extern "C" void calculateWavePhase(unsigned char* dane, int indeks);


void setRange(unsigned char* dane, int poczatek, int koniec) {
    for (int i = poczatek; i < koniec; i++) {
        changePixel(dane, i);
    }
}

void setRangeCpp(unsigned char* dane, int poczatek, int koniec) {
    for (int i = poczatek; i < koniec; ++i) { 
        dane[i] = 255; 
    }
}

// niewektorowe
cv::Mat applyAlpha(const cv::Mat& obraz)
{
    cv::Mat wynik(obraz.rows, obraz.cols, CV_8UC4);

    for (int y = 0; y < obraz.rows; ++y) {
        for (int x = 0; x < obraz.cols; ++x) {

            cv::Vec4b piksel = obraz.at<cv::Vec4b>(y, x);
            unsigned char alpha = piksel[3];

            for (int c = 0; c < 3; ++c) {

                wynik.at<cv::Vec3b>(y, x)[c] =
                    (piksel[c] * alpha + 255 * (255 - alpha)) / 255;
            }
        }
    }

    return wynik;
}

cv::Mat applyAlphaSIMD(const cv::Mat& obraz)
{
    cv::Mat bgra(obraz.rows, obraz.cols, CV_8UC4);

    const __m128i zero = _mm_setzero_si128();
    const __m128i max = _mm_set1_epi16(255);
    const __m128i jeden = _mm_set1_epi16(1);

    auto mieszaj = [&](__m128i piksele) {

        __m128i alpha = _mm_shufflelo_epi16(piksele, _MM_SHUFFLE(3, 3, 3, 3));
        alpha = _mm_shufflehi_epi16(alpha, _MM_SHUFFLE(3, 3, 3, 3));

        __m128i odwrotna = _mm_sub_epi16(max, alpha);
        __m128i wynik = _mm_add_epi16(_mm_mullo_epi16(piksele, alpha), _mm_mullo_epi16(max, odwrotna));

        return _mm_srli_epi16( _mm_add_epi16( _mm_add_epi16(wynik, jeden), _mm_srli_epi16(wynik, 8)), 8);
        };

    for (int y = 0; y < obraz.rows; ++y)
    {
        const cv::Vec4b* src = obraz.ptr<cv::Vec4b>(y);
        cv::Vec4b* dst = bgra.ptr<cv::Vec4b>(y);

        int x = 0;

        for (; x + 3 < obraz.cols; x += 4)
        {
            __m128i dane = _mm_loadu_si128(
                reinterpret_cast<const __m128i*>(src + x));

            __m128i dol = _mm_unpacklo_epi8(dane, zero);
            __m128i gora = _mm_unpackhi_epi8(dane, zero);

            dol = mieszaj(dol);
            gora = mieszaj(gora);

            __m128i wynik = _mm_packus_epi16(dol, gora);

            _mm_storeu_si128(
                reinterpret_cast<__m128i*>(dst + x), wynik);
        }

        for (; x < obraz.cols; ++x) {

            int alpha = src[x][3];
            for (int c = 0; c < 4; ++c)
                dst[x][c] = static_cast<unsigned char>((src[x][c] * alpha + 255 * (255 - alpha)) / 255);
        }
    }

    cv::Mat wynik;
    cv::cvtColor(bgra, wynik, cv::COLOR_BGRA2BGR);
    return wynik;
}

enum class WaveBackend { C, Asm };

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

    // With one worker, draw directly into the image and avoid building the
    // intermediate per-worker operation buffers.
    if (workers == 1) {
        if (backend == WaveBackend::Asm) {
            return generateWaveAsm2(im.data, width, height, numerKlatki,
                DT, DX, FREQUENCY, C, centerX, centerY, 0, height);
        }
        return generateWave(im.data, width, height, numerKlatki,
            DT, DX, FREQUENCY, C, centerX, centerY, 0, height);
    }

    const double radiusAtFrame = (static_cast<double>(numerKlatki) * DT) * C / DX;
    static const unsigned char colors[7] = { 0, 43, 85, 128, 170, 213, 255 };

    std::vector<std::vector<WavePixelOp>> opsByWorker(workers);
    std::vector<WavePixelOp> ringOps;
    int ringsInBatch = 0;
    auto flushBatch = [&]() {
        std::vector<std::thread> threads;
        threads.reserve(workers);
        for (int i = 0; i < workers; ++i) {
            if (opsByWorker[i].empty()) continue;
            threads.emplace_back([&, i]() {
                const auto* operations = opsByWorker[i].data();
                const int count = static_cast<int>(opsByWorker[i].size());
                if (backend == WaveBackend::Asm)
                    applyWavePixelOpsAsm2(im.data, width, height, operations, count);
                else
                    applyWavePixelOpsC(im.data, width, height, operations, count);
            });
        }
        for (auto& thread : threads) thread.join();
        for (auto& ops : opsByWorker) ops.clear();
        ringsInBatch = 0;
    };

    int step = 0;
    for (double radius = radiusAtFrame; radius >= 0.5; radius -= 1.0, ++step) {
        int colorIndex = (step / 3) % 12;
        if (colorIndex > 6) colorIndex = 12 - colorIndex;
        int alphaValue = 256 - static_cast<int>(std::lround(radius / 2.2));
        if (alphaValue < 0) alphaValue = 0;
        if (alphaValue > 255) alphaValue = 255;
        if (alphaValue != 0) {
            const int capacity = radius < 0.5 ? 1 :
                9 * (static_cast<int>(std::ceil(2.0 * 3.1416 * radius)) + 3);
            ringOps.resize(capacity);
            int written = 0;
            const auto generateRing = backend == WaveBackend::Asm
                ? generateRingOpsAsm2 : generateRingOpsC;
            const int status = generateRing(width, height, centerX, centerY,
                radius, static_cast<unsigned char>(alphaValue), colors[colorIndex],
                ringOps.data(), capacity, &written);
            if (status != 0) return status;
            for (int p = 0; p < written; ++p) {
                const int worker = std::min(workers - 1,
                    static_cast<int>((static_cast<long long>(ringOps[p].y) * workers) / height));
                opsByWorker[worker].push_back(ringOps[p]);
            }
            if (written > 0 && ++ringsInBatch == 24) flushBatch();
        }
    }
    if (ringsInBatch != 0) flushBatch();

    return 0;
}

//zmienne
int width = 640;
int height = 480;
const int ms = 35;

double C = 343.0; // predkosc dzwieku okolo
double DX = 0.05; // 5 cm
double DT = 0.0005; // tu czas
double FREQUENCY = 500.0;
double PI = 3.1416;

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
    WaveBackend backend = WaveBackend::Asm;
    if (argc > 1) {
        const std::string option = argv[1];
        if (option == "--asm") backend = WaveBackend::Asm;
        else if (option == "--c") backend = WaveBackend::C;
        else {
            std::cerr << "Uzycie: JA_projekt.exe [--c|--asm]\n";
            return 2;
        }
    }

    // Pomiar czasu 

    int powtorzeniaPomiaru = 1;
    int pikselePomiaru = width * height;

    //unsigned int liczbaWatkow = std::thread::hardware_concurrency();
    unsigned int liczbaWatkow = 1;

    if (liczbaWatkow == 0) liczbaWatkow = 1;

    std::vector<unsigned char> buforPomiaru(pikselePomiaru, 0);

// wizualizacja 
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
            std::cout << "Backend: " << (backend == WaveBackend::C ? "C" : "ASM")
                << " | Klatka: " << numerKlatki << " | Czas generowania: "
                << czasFali << " ms | Watki: " << liczbaWatkow << '\n';
        }

        cv::Mat wynik = applyAlphaSIMD(im);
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
