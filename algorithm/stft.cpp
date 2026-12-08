
#include <iostream>
#include <fstream>
#include <sstream>
#include <vector>
#include <complex>
#include <cmath>
#include <iomanip>
#include <string>

using namespace std;

const double PI = acos(-1.0);
const double FS = 50000.0;

const int WINDOW_SIZE = 10000;
const int HOP_SIZE = 5000;
const int NFFT = 16384;

// FFT radix-2
void fft(vector<complex<double>>& a) {
    int n = static_cast<int>(a.size());

    // Bit reversal
    for (int i = 1, j = 0; i < n; i++) {
        int bit = n >> 1;

        while (j & bit) {
            j ^= bit;
            bit >>= 1;
        }

        j ^= bit;

        if (i < j) {
            swap(a[i], a[j]);
        }
    }

    // Butterfly operations
    for (int len = 2; len <= n; len <<= 1) {
        double angle = -2.0 * PI / len;
        complex<double> wlen(cos(angle), sin(angle));

        for (int i = 0; i < n; i += len) {
            complex<double> w(1.0, 0.0);

            for (int j = 0; j < len / 2; j++) {
                complex<double> u = a[i + j];
                complex<double> v = a[i + j + len / 2] * w;

                a[i + j] = u + v;
                a[i + j + len / 2] = u - v;

                w *= wlen;
            }
        }
    }
}

int main() {

    // STEP 1: Read I/Q data
    ifstream file("data/stft_measurements.csv");

    if (!file.is_open()) {
        cerr << "ERROR: Cannot open measurement CSV!\n";
        return 1;
    }

    vector<double> time;
    vector<complex<double>> signal;

    string line;
    getline(file, line); // Skip header

    while (getline(file, line)) {
        if (line.empty()) continue;

        stringstream ss(line);
        string t_str, i_str, q_str;

        getline(ss, t_str, ',');
        getline(ss, i_str, ',');
        getline(ss, q_str, ',');

        try {
            double t = stod(t_str);
            double I = stod(i_str);
            double Q = stod(q_str);

            time.push_back(t);
            signal.emplace_back(I, Q);
        } catch (...) {
            cerr << "ERROR: Invalid CSV data.\n";
            return 1;
        }
    }

    file.close();

    cout << "Samples read: " << signal.size() << "\n";

    if (signal.size() < WINDOW_SIZE) {
        cerr << "ERROR: Not enough samples.\n";
        return 1;
    }

    // STEP 2: Create Hann window
    vector<double> hann(WINDOW_SIZE);

    for (int n = 0; n < WINDOW_SIZE; n++) {
        hann[n] = 0.5 - 0.5 * cos(
            2.0 * PI * n / (WINDOW_SIZE - 1)
        );
    }

    // STEP 3: Prepare output CSV
    ofstream output("data/cpp_estimated_doppler.csv");

    if (!output.is_open()) {
        cerr << "ERROR: Cannot create output CSV.\n";
        return 1;
    }

    output << "Time_s,Estimated_Doppler_Hz\n";
    output << setprecision(12);

    int num_windows =
        (static_cast<int>(signal.size()) - WINDOW_SIZE)
        / HOP_SIZE + 1;

    cout << "STFT windows: " << num_windows << "\n";

    // STEP 4: STFT
    for (int k = 0; k < num_windows; k++) {

        int start = k * HOP_SIZE;

        // Zero padding to 16384 points
        vector<complex<double>> segment(
            NFFT, complex<double>(0.0, 0.0)
        );

        // Apply Hann window
        for (int n = 0; n < WINDOW_SIZE; n++) {
            segment[n] = signal[start + n] * hann[n];
        }

        // Compute FFT
        fft(segment);

        // Find spectral peak
        int peak_bin = 0;
        double max_magnitude = 0.0;

        for (int i = 0; i < NFFT; i++) {
            double magnitude = abs(segment[i]);

            if (magnitude > max_magnitude) {
                max_magnitude = magnitude;
                peak_bin = i;
            }
        }

        // Convert FFT bin to signed frequency
        int signed_bin = peak_bin;

        if (peak_bin >= NFFT / 2) {
            signed_bin = peak_bin - NFFT;
        }

        double estimated_fd =
            signed_bin * FS / NFFT;

        int center = start + (WINDOW_SIZE - 1) / 2;
        double center_time = time[center];

        output << center_time << ","
               << estimated_fd << "\n";

        cout << fixed << setprecision(3)
             << "Window " << k + 1
             << " | Time: " << center_time
             << " s | Doppler: "
             << estimated_fd << " Hz\n";
    }

    output.close();

    cout << "\nPhase 1 completed successfully!\n";
    cout << "Output: data/cpp_estimated_doppler.csv\n";

    return 0;
}
