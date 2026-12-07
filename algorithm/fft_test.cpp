
#include <iostream>
#include <vector>
#include <complex>
#include <cmath>

using namespace std;

const double PI = acos(-1.0);

void fft(vector<complex<double>>& a) {
    int n = a.size();

    // Bit reversal permutation
    for (int i = 1, j = 0; i < n; i++) {
        int bit = n >> 1;

        for (; j & bit; bit >>= 1) {
            j ^= bit;
        }

        j ^= bit;

        if (i < j) {
            swap(a[i], a[j]);
        }
    }

    // FFT butterfly stages
    for (int len = 2; len <= n; len <<= 1) {
        double angle = -2 * PI / len;

        complex<double> wlen(cos(angle), sin(angle));

        for (int i = 0; i < n; i += len) {
            complex<double> w(1, 0);

            for (int j = 0; j < len / 2; j++) {
                complex<double> u = a[i + j];
                complex<double> v = a[i + j + len/2] * w;

                a[i + j] = u + v;
                a[i + j + len/2] = u - v;

                w *= wlen;
            }
        }
    }
}

int main() {
    // Eight samples of a complex sinusoid
    int N = 8;

    vector<complex<double>> x(N);

    for (int n = 0; n < N; n++) {
        double phase = 2 * PI * n / N;
        x[n] = complex<double>(cos(phase), sin(phase));
    }

    fft(x);

    cout << "FFT results:" << endl;

    for (int k = 0; k < N; k++) {
        cout << "Bin " << k
             << ": Magnitude = " << abs(x[k])
             << endl;
    }

    return 0;
}
