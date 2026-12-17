#include <cmath>
#include <iostream>
#include <vector>
#include <thread>
#include <chrono>
#include <opencv2/opencv.hpp>
#include "dll/obliczenia.h"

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

int NX = 640;
int NY = 480;
const int ms = 15;

double C = 343.0; // predkosc dzwieku okolo
double DX = 0.05; // 5 cm
double DT = 0.0001; // tu czas
double FREQUENCY = 500.0;
double PI = 3.1416;

double measureTime(void (*funkcja)(unsigned char*, int, int),unsigned char* zakresPikseliPomiaru,int pikselePomiaru,
    unsigned int liczbaWatkow,int powtorzeniaPomiaru)
{
    const auto start = std::chrono::steady_clock::now();

    for (int powtorzenie = 0; powtorzenie < powtorzeniaPomiaru; ++powtorzenie) {

        std::vector<std::thread> watki;
        int poczatek = 0;

        const int naWatek = pikselePomiaru / static_cast<int>(liczbaWatkow);
        const int reszta = pikselePomiaru % static_cast<int>(liczbaWatkow);

        for (unsigned int i = 0; i < liczbaWatkow; ++i) {

            const int ile = naWatek + (i < static_cast<unsigned int>(reszta) ? 1 : 0);
            const int koniec = poczatek + ile;

            watki.emplace_back(funkcja, zakresPikseliPomiaru, poczatek, koniec);
            poczatek = koniec;
        }

        for (auto& watek : watki) {
            watek.join();
        }
    }

    const auto koniec = std::chrono::steady_clock::now();
    const auto czas = std::chrono::duration<double, std::milli>(koniec - start).count();

    return czas;
}

int main() {
    // Pomiar czasu 

    int powtorzeniaPomiaru = 1;
    int pikselePomiaru = NX * NY;

    unsigned int liczbaWatkow = std::thread::hardware_concurrency();
    //unsigned int liczbaWatkow = 10;

    if (liczbaWatkow == 0) liczbaWatkow = 1;

    std::vector<unsigned char> buforPomiaru(pikselePomiaru, 0);

    const double czasCpp = measureTime(setRangeCpp, buforPomiaru.data(), pikselePomiaru, liczbaWatkow, powtorzeniaPomiaru);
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
    std::cout << "ASM: " << czasAsm3 << " ms (" << powtorzeniaPomiaru << " powtorzen) , watki: " << liczbaWatkow << std::endl;


  /* unsigned int liczbaWatkow = std::thread::hardware_concurrency();

    if (liczbaWatkow == 0)
        liczbaWatkow = 1;*/

    //std::cout << "Watki: " << liczbaWatkow << std::endl;

    // wizualizacja

 /*   for (int i = 0; i < 300; i++) {

        cv::Mat im = cv::Mat::zeros(NY, NX, CV_8UC3);
        im(cv::Rect(NY/2, NX/2, 5, 5)) = cv::Scalar(255, 255, 255);
        im(cv::Rect(i, i, 5, 5)) = cv::Scalar(255, 255, 255);
        cv::imshow("im", im);
        cv::waitKey(ms);
    }*/

    // Tu wizualizacja fali liczona przez DLL

    // White one-channel canvas is kept between frames so black rings accumulate.
    cv::Mat im(NY, NX, CV_8UC1, cv::Scalar(255));

    for (int numerKlatki = 0; ; ++numerKlatki) {

        const int status = generateWave(im.data, NX, NY, numerKlatki, DT, DX, FREQUENCY, C);

        if (status != 0) {
            std::cerr << "Blad obliczania klatki" << std::endl;
            return 1;
        }

        cv::imshow("Fala akustyczna", im);

        const int key = cv::waitKey(ms);
        if (key == 27 ||
            cv::getWindowProperty("Fala akustyczna", cv::WND_PROP_VISIBLE) < 1) {
            break;
        }
    }
    cv::destroyAllWindows();

    return 0;
}
