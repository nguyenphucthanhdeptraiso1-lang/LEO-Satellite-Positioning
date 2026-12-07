
#include <iostream>
#include <fstream>
#include <sstream>
#include <vector>
#include <string>
#include <complex>

using namespace std;

int main() {

    // 1. Open CSV file
    ifstream file("stft_measurements.csv");

    if (!file.is_open()) {
        cout << "Cannot open CSV file!" << endl;
        return 1;
    }

    // 2. Skip header
    string line;
    getline(file, line);

    // 3. Prepare arrays
    vector<double> time;
    vector<complex<double>> signal;

    // 4. Read data line by line
    while (getline(file, line)) {

        stringstream ss(line);

        string time_str, I_str, Q_str;

        getline(ss, time_str, ',');
        getline(ss, I_str, ',');
        getline(ss, Q_str, ',');

        double t = stod(time_str);
        double I = stod(I_str);
        double Q = stod(Q_str);

        time.push_back(t);
        signal.push_back(complex<double>(I, Q));
    }

    file.close();

    // 5. Check results
    cout << "Number of samples: "
         << signal.size() << endl;

    cout << "First 5 I/Q samples:" << endl;

    for (int i = 0; i < 5 && i < static_cast<int>(signal.size()); i++) {

        cout << "t = " << time[i]
             << "  I = " << signal[i].real()
             << "  Q = " << signal[i].imag()
             << endl;
    }

    return 0;
}
