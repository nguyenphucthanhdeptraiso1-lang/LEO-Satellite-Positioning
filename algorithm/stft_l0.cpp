
#include <iostream>
#include <fstream>
#include <cstdint>
#include <complex>
#include <vector>
#include <cmath> 
#include <iomanip>
using namespace std;



void fft(vector<complex<double>>& a) {
    int n = static_cast<int>(a.size());

    const double PI_FFT = acos(-1.0);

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
        double angle = -2.0 * PI_FFT / len;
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
    const string filename =
        "data/baseline/base_L0/input/iq.bin";

    ifstream file(filename, ios::binary | ios::ate);

    if (!file.is_open()) {
        cerr << "ERROR: Cannot open iq.bin\n";
        return 1;
    }

    // Determine the number of bytes
    streamsize file_size = file.tellg();

    // Each complex sample: I (4 bytes) + Q (4 bytes)
    const int bytes_per_sample = 8;

    if (file_size % bytes_per_sample != 0) {
        cerr << "ERROR: Invalid IQ file size\n";
        return 1;
    }

    int64_t num_samples = file_size / bytes_per_sample;

    cout << "File size: " << file_size << " bytes\n";
    cout << "Number of IQ samples: "
         << num_samples << "\n";

    // Return to the beginning of the file
    file.seekg(0, ios::beg);
    // Allocate memory for all complex IQ samples
    vector<complex<float>> iq;
    iq.reserve(num_samples);

    // Read all complex IQ samples
for (int64_t i = 0; i < num_samples; i++) {
    float I, Q;

    if (!file.read(reinterpret_cast<char*>(&I), sizeof(float)) ||
        !file.read(reinterpret_cast<char*>(&Q), sizeof(float))) {
        cerr << "ERROR: Failed to read IQ sample " << i << "\n";
        return 1;
    }

    iq.emplace_back(I, Q);
}

// Verify the loaded samples
cout << "Loaded IQ samples: " << iq.size() << "\n";

for (int i = 0; i < 3; i++) {
    cout << "Sample " << i
         << " | I = " << iq[i].real()
         << " | Q = " << iq[i].imag() << "\n";
}


const int fs = 8000;
const int window_size = 4000;
const int hop_size = 8000;

int num_windows = 0;

for (size_t start = 0;
     start + window_size <= iq.size();
     start += hop_size) {

    num_windows++;
}

cout << "STFT window size: " << window_size << " samples\n";
cout << "STFT hop size: " << hop_size << " samples\n";
cout << "Number of windows: " << num_windows << "\n";


const double PI = acos(-1.0);
const int fft_size = 8192;

// Output Doppler estimates
const string output_path =
    "data/baseline/base_L0/output/doppler_estimates_4B.csv";

ofstream output(output_path);

if (!output.is_open()) {
    cerr << "ERROR: Cannot create Doppler output file\n";
    return 1;
}

output << "t_s,f_hat_hz\n";
output << fixed << setprecision(6);

int processed_windows = 0;

for (size_t start = 0;
     start + window_size <= iq.size();
     start += hop_size) {

    // 1. Apply Hann window
    vector<complex<double>> fft_input(
        fft_size, complex<double>(0.0, 0.0)
    );

    for (int n = 0; n < window_size; n++) {
        double w = 0.5 * (
            1.0 - cos(2.0 * PI * n / (window_size - 1))
        );

        fft_input[n] =
            static_cast<complex<double>>(iq[start + n]) * w;
    }

    // 2. Compute FFT
    fft(fft_input);

    // 3. Find spectral peak
    int peak_bin = 0;
    double max_power = 0.0;

    for (int k = 0; k < fft_size; k++) {
        double power = norm(fft_input[k]);

        if (power > max_power) {
            max_power = power;
            peak_bin = k;
        }
    }

    // 4. Convert FFT bin to signed frequency
    int signed_bin = peak_bin;

    if (peak_bin >= fft_size / 2) {
        signed_bin = peak_bin - fft_size;
    }

    
int left = (peak_bin - 1 + fft_size) % fft_size;
int right = (peak_bin + 1) % fft_size;

// Magnitudes of three neighboring FFT bins
double y1 = abs(fft_input[left]);
double y2 = abs(fft_input[peak_bin]);
double y3 = abs(fft_input[right]);

// Parabolic peak interpolation
double denominator = y1 - 2.0 * y2 + y3;
double delta = 0.0;

if (abs(denominator) > 1e-12) {
    delta = 0.5 * (y1 - y3) / denominator;
}

// Estimated Doppler with sub-bin correction
double estimated_fd =
    (signed_bin + delta) *
    static_cast<double>(fs) / fft_size;


    // 5. Timestamp at the center of the window
    double time_s =
        (static_cast<double>(start) +
         (window_size - 1) / 2.0) / fs;

    // 6. Export one Doppler estimate
    output << time_s << "," << estimated_fd << "\n";

    processed_windows++;

    if (processed_windows <= 3 ||
        processed_windows > num_windows - 3) {
        cout << "Window " << processed_windows
             << " | t = " << time_s
             << " s | Doppler = "
             << estimated_fd << " Hz\n";
    }
}

output.close();

cout << "Processed windows: "
     << processed_windows << "\n";

cout << "Doppler estimates saved to: "
     << output_path << "\n";




    

    file.close();

    cout << "IQ binary reading successful!\n";
    return 0;
}
