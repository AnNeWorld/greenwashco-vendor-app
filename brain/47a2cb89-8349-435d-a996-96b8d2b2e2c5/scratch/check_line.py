
file_path = r'e:\difwa_vendor\difwa-continue-vendor-app\lib\src\features\dashboard\presentation\views\dashboard_view.dart'

with open(file_path, 'rb') as f:
    lines = f.readlines()

for i in range(217, 222):
    line = lines[i]
    print(f"Line {i+1} (bytes): {line}")
    print(f"Line {i+1} (decoded): {line.decode('utf-8', errors='replace')}")
