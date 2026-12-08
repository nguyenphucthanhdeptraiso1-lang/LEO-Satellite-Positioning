
import csv
import math

# 1. Read Doppler ground truth
with open("data/stft_ground_truth.csv") as f:
    truth = list(csv.DictReader(f))

true_times = [float(r["Time_s"]) for r in truth]
true_fd = [float(r["Doppler_Hz"]) for r in truth]

# 2. Read C++ Phase 1 results
with open("data/cpp_estimated_doppler.csv") as f:
    estimates = list(csv.DictReader(f))

errors = []

# Find ground truth at each estimated time
for row in estimates:
    t = float(row["Time_s"])
    fd_est = float(row["Estimated_Doppler_Hz"])

    # Locate nearest ground truth timestamp
    index = min(
        range(len(true_times)),
        key=lambda i: abs(true_times[i] - t)
    )

    error = fd_est - true_fd[index]
    errors.append(error)

# 3. Doppler evaluation
mae = sum(abs(e) for e in errors) / len(errors)

rmse = math.sqrt(
    sum(e**2 for e in errors) / len(errors)
)

# 4. Read C++ Phase 2 result
with open("data/cpp_estimated_position.csv") as f:
    result = next(csv.DictReader(f))

estimated_position = float(
    result["Estimated_Position_m"]
)

# Ground truth from the simulation configuration
true_position = 1000.0

position_error = abs(
    estimated_position - true_position
)

# 5. Print evaluation results
print("====== BASELINE EVALUATION ======")
print(f"Doppler measurements: {len(errors)}")
print(f"Doppler MAE: {mae:.3f} Hz")
print(f"Doppler RMSE: {rmse:.3f} Hz")
print(f"True position: {true_position:.3f} m")
print(f"Estimated position: {estimated_position:.3f} m")
print(f"Position error: {position_error:.3f} m")
print("=================================")
