
#include <iostream>
#include <fstream>
#include <sstream>
#include <vector>
#include <string>
#include <cmath>
#include <iomanip>
#include <limits>

using namespace std;

int main() {

    // 1. Known satellite parameters
    const double c = 3e8;
    const double fc = 1e9;
    const double h = 500e3;
    const double v = 7500.0;

    // 2. Read Phase 1 output
    ifstream file("data/cpp_estimated_doppler.csv");

    if (!file.is_open()) {
        cerr << "ERROR: Cannot open Doppler CSV!\n";
        return 1;
    }

    vector<double> time;
    vector<double> fd_measured;

    string line;
    getline(file, line); // Skip header

    while (getline(file, line)) {

        if (line.empty()) continue;

        stringstream ss(line);
        string t_str, fd_str;

        getline(ss, t_str, ',');
        getline(ss, fd_str, ',');

        try {
            time.push_back(stod(t_str));
            fd_measured.push_back(stod(fd_str));
        }
        catch (...) {
            cerr << "ERROR: Invalid CSV data!\n";
            return 1;
        }
    }

    file.close();

    if (time.empty()) {
        cerr << "ERROR: No Doppler measurements!\n";
        return 1;
    }

    cout << "Doppler measurements: "
         << time.size() << "\n";

    // 3. Grid Search
    double best_position = 0.0;
    double minimum_cost =
        numeric_limits<double>::infinity();

    for (double xr = -5000.0;
         xr <= 5000.0;
         xr += 10.0) {

        double cost = 0.0;

        for (size_t i = 0; i < time.size(); i++) {

            // Satellite horizontal coordinate
            double xs = v * time[i];

            // Satellite-receiver distance
            double dx = xs - xr;
            double R = sqrt(dx * dx + h * h);

            // Predicted Doppler
            double fd_predicted =
                -(fc / c) * (v * dx / R);

            // Squared difference
            double error =
                fd_measured[i] - fd_predicted;

            cost += error * error;
        }

        cost /= time.size();

        if (cost < minimum_cost) {
            minimum_cost = cost;
            best_position = xr;
        }
    }

    // 4. Print estimated position
    cout << fixed << setprecision(3);

    cout << "Estimated receiver position: "
         << best_position << " m\n";

    cout << "Minimum cost: "
         << minimum_cost << " Hz^2\n";

    // 5. Export output
    ofstream output("data/cpp_estimated_position.csv");

    if (!output.is_open()) {
        cerr << "ERROR: Cannot create output CSV!\n";
        return 1;
    }

    output << "Estimated_Position_m\n";
    output << best_position << "\n";

    output.close();

    cout << "Phase 2 completed successfully!\n";

    return 0;
}
