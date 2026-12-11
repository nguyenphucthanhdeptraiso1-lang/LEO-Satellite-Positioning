
import csv

# File paths
estimated_path = "data/baseline/base_L0/output/doppler_estimates_4B.csv"
truth_path = "data/baseline/base_L0/truth/truth_doppler.csv"

# Read estimated Doppler
with open(estimated_path, "r") as file:
    estimated = list(csv.DictReader(file))

# Read ground truth
with open(truth_path, "r") as file:
    truth = list(csv.DictReader(file))

print("Estimated Doppler samples:", len(estimated))
print("Ground truth samples:", len(truth))

print("First estimated sample:", estimated[0])
print("First ground truth sample:", truth[0])


from bisect import bisect_right

# Convert CSV strings to numbers
truth_times = [float(row["t_s"]) for row in truth]
truth_freqs = [float(row["f_D_hz"]) for row in truth]

# Linear interpolation of ground truth
def interpolate_truth(t):
    i = bisect_right(truth_times, t)

    if i == 0 or i == len(truth_times):
        raise ValueError(f"Time {t} is outside ground truth range")

    t0, t1 = truth_times[i - 1], truth_times[i]
    f0, f1 = truth_freqs[i - 1], truth_freqs[i]

    return f0 + (t - t0) * (f1 - f0) / (t1 - t0)


# Test interpolation for the first estimated sample
first_time = float(estimated[0]["t_s"])
first_estimate = float(estimated[0]["f_hat_hz"])

first_truth = interpolate_truth(first_time)

print("\nFirst sample comparison:")
print("Time:", first_time, "s")
print("Estimated Doppler:", first_estimate, "Hz")
print("Interpolated truth:", first_truth, "Hz")
print("Absolute error:", abs(first_estimate - first_truth), "Hz")



# Evaluate all Doppler estimates
errors = []

for row in estimated:
    t = float(row["t_s"])
    f_hat = float(row["f_hat_hz"])

    f_true = interpolate_truth(t)

    error = f_hat - f_true
    errors.append(error)

# Calculate MAE and RMSE
n = len(errors)

mae = sum(abs(e) for e in errors) / n

rmse = (
    sum(e ** 2 for e in errors) / n
) ** 0.5

print("\n===== L0 Doppler Evaluation =====")
print("Number of samples:", n)
print(f"MAE: {mae:.6f} Hz")
print(f"RMSE: {rmse:.6f} Hz")


