#include <cmath>
#include <iostream>
#include <vector>
#include <thread>
#include <chrono>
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

int generujFaleRownolegle(
    cv::Mat& im, int numerKlatki, int liczbaWatkow,
    double DT, double DX, double FREQUENCY, double C,
    double centerX, double centerY)
{
    if (liczbaWatkow <= 0)
        return 1;

    const int width = im.cols;
    const int height = im.rows;

    std::vector<std::thread> watki;
    std::vector<int> statusy(liczbaWatkow);

    for (int i = 0; i < liczbaWatkow; ++i)
    {
        int threadStart = height * i / liczbaWatkow;
        int threadEnd = height * (i + 1) / liczbaWatkow;

        watki.emplace_back([&, i, threadStart, threadEnd]()
            {
                statusy[i] = generateWave(
                    im.data, width, height,
                    numerKlatki, DT, DX, FREQUENCY,
                    C, centerX, centerY,
                    threadStart, threadEnd);
            });
    }

    for (auto& watek : watki)
        watek.join();

    for (int status : statusy)
        if (status != 0)
            return status;

    return 0;
}

//zmienne
int width = 640;
int height = 480;
const int ms = 10;

double C = 343.0; // predkosc dzwieku okolo
double DX = 0.05; // 5 cm
double DT = 0.0005; // tu czas
double FREQUENCY = 500.0;
double PI = 3.1416;

//double measureTime(void (*funkcja)(unsigned char*, int, int),unsigned char* zakresPikseliPomiaru,int pikselePomiaru,
//    unsigned int liczbaWatkow,int powtorzeniaPomiaru)
//{
//    const auto start = std::chrono::steady_clock::now();
//
//    for (int powtorzenie = 0; powtorzenie < powtorzeniaPomiaru; ++powtorzenie) {
//
//        std::vector<std::thread> watki;
//        int poczatek = 0;
//
//        const int naWatek = pikselePomiaru / static_cast<int>(liczbaWatkow);
//        const int reszta = pikselePomiaru % static_cast<int>(liczbaWatkow);
//
//        for (unsigned int i = 0; i < liczbaWatkow; ++i) {
//
//            const int ile = naWatek + (i < static_cast<unsigned int>(reszta) ? 1 : 0);
//            const int koniec = poczatek + ile;
//
//            watki.emplace_back(funkcja, zakresPikseliPomiaru, poczatek, koniec);
//            poczatek = koniec;
//        }
//
//        for (auto& watek : watki) {
//            watek.join();
//        }
//    }
//
//    const auto koniec = std::chrono::steady_clock::now();
//    const auto czas = std::chrono::duration<double, std::milli>(koniec - start).count();
//
//    return czas;
//}

template<typename Funkcja>
double measureTime(Funkcja funkcja)
{
    const auto start = std::chrono::steady_clock::now();

    funkcja();

    const auto koniec = std::chrono::steady_clock::now();

    return std::chrono::duration<double, std::milli>(
        koniec - start).count();
}

int main() {
    // Pomiar czasu 

    int powtorzeniaPomiaru = 1;
    int pikselePomiaru = width * height;

    //unsigned int liczbaWatkow = std::thread::hardware_concurrency();
    unsigned int liczbaWatkow = 10;

    if (liczbaWatkow == 0) liczbaWatkow = 1;

    std::vector<unsigned char> buforPomiaru(pikselePomiaru, 0);

    /*const double czasCpp = measureTime(setRangeCpp, buforPomiaru.data(), pikselePomiaru, liczbaWatkow, powtorzeniaPomiaru);
    const double czasAsm = measureTime(setRange, buforPomiaru.data(), pikselePomiaru, liczbaWatkow, powtorzeniaPomiaru);

    std::cout << "C++: " << czasCpp << " ms (" << powtorzeniaPomiaru << " powtorzen), watki: " << liczbaWatkow << std::endl;
    std::cout << "ASM: " << czasAsm << " ms (" << powtorzeniaPomiaru << " powtorzen) , watki: " << liczbaWatkow << std::endl;

    powtorzeniaPomiaru = 10;

    const double czasCpp1 = measureTime(setRangeCpp, buforPomiaru.data(), pikselePomiaru, liczbaWatkow, powtorzeniaPomiaru);
    const double czasAsm1 = measureTime(setRange, buforPomiaru.data(), pikselePomiaru, liczbaWatkow, powtorzeniaPomiaru);

    std::cout << "\nC++: " << czasCpp1 << " ms (" << powtorzeniaPomiaru << " powtorzen), watki: " << liczbaWatkow << std::endl;
    std::cout << "ASM: " << czasAsm1 << " ms (" << powtorzeniaPomiaru << " powtorzen) , watki: " << liczbaWatkow << std::endl;

    powtorzeniaPomiaru = 1;
    liczbaWatkow = 10;

    const double czasCpp2 = measureTime(setRangeCpp, buforPomiaru.data(), pikselePomiaru, liczbaWatkow, powtorzeniaPomiaru);
    const double czasAsm2 = measureTime(setRange, buforPomiaru.data(), pikselePomiaru, liczbaWatkow, powtorzeniaPomiaru);

    std::cout << "\nC++: " << czasCpp2 << " ms (" << powtorzeniaPomiaru << " powtorzen), watki: " << liczbaWatkow << std::endl;
    std::cout << "ASM: " << czasAsm2 << " ms (" << powtorzeniaPomiaru << " powtorzen) , watki: " << liczbaWatkow << std::endl;

    liczbaWatkow = 10;
    powtorzeniaPomiaru = 10;

    const double czasCpp3 = measureTime(setRangeCpp, buforPomiaru.data(), pikselePomiaru, liczbaWatkow, powtorzeniaPomiaru);
    const double czasAsm3 = measureTime(setRange, buforPomiaru.data(), pikselePomiaru, liczbaWatkow, powtorzeniaPomiaru);

    std::cout << "\nC++: " << czasCpp3 << " ms (" << powtorzeniaPomiaru << " powtorzen), watki: " << liczbaWatkow << std::endl;
    std::cout << "ASM: " << czasAsm3 << " ms (" << powtorzeniaPomiaru << " powtorzen) , watki: " << liczbaWatkow << std::endl;*/

// wizualizacja 
    cv::Mat im(height, width, CV_8UC4, cv::Scalar(255, 255, 255, 255));

    //const double centerX = (width - 1) / 2.0;
    //const double centerY = (height - 1) / 2.0;
    const double centerX = 200;
    const double centerY = 150;


    for (int numerKlatki = 0; ; ++numerKlatki) {

        //const int status = generateWaveAsm(im.data, width, height, numerKlatki, DT, DX, FREQUENCY, C, centerX, centerY, threadStart, threadEnd);
        //const double czasCpp3 = measureTime(drawRings(), buforPomiaru.data(), pikselePomiaru, liczbaWatkow, powtorzeniaPomiaru);

        //if (status != 0) {
        //    std::cerr << "Blad obliczania klatki" << std::endl;
        //    return 1;
        //}
        std::vector<int> statusy(liczbaWatkow);

       /* double czasFali = measureTime([&]() {
            std::vector<std::thread> watki;

            for (int i = 0; i < liczbaWatkow; ++i)
            {
                int threadStart = height * i / liczbaWatkow;
                int threadEnd = height * (i + 1) / liczbaWatkow;

                watki.emplace_back([&, i, threadStart, threadEnd]()
                    {
                        statusy[i] = generateWaveAsm(
                            im.data, width, height,
                            numerKlatki, DT, DX, FREQUENCY,
                            C, centerX, centerY,
                            threadStart, threadEnd);
                    });
            }

            for (auto& watek : watki) {
                watek.join();
            }});

        for (int status : statusy) {
            if (status != 0) {
                std::cerr << "Blad generowania fali\n";
                return 1;
            }
        }*/

        liczbaWatkow = 1;
        int status = 0;
        double czasFali = measureTime([&] { status = generujFaleRownolegle(im, numerKlatki, liczbaWatkow, DT, DX, FREQUENCY, C, centerX, centerY); });

        if (status != 0) {
            std::cerr << "Blad generowania fali, kod: " << status << '\n';
            return 1;
        }

        if (numerKlatki % 100 == 0) {
            std::cout << "Klatka: " << numerKlatki << " | Czas generowania: " << czasFali << " ms | Watki: " << liczbaWatkow << '\n';
        }

        //cv::imshow("Fala akustyczna", im);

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
