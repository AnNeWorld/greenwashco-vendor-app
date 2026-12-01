
import re

file_path = r'e:\difwa_vendor\difwa-continue-vendor-app\lib\src\features\dashboard\presentation\views\dashboard_view.dart'

with open(file_path, 'r') as f:
    lines = f.readlines()

for i, line in enumerate(lines):
    if re.search(r'\.w\b', line):
        # Filter out common ones
        if '.white' in line or '.width' in line or 'FontWeight.w' in line or '.withOpacity' in line:
            # Check if there is ANOTHER .w that is not these
            # This is a bit lazy but let's see
            clean_line = line.replace('.white', '').replace('.width', '').replace('FontWeight.w', '').replace('.withOpacity', '')
            if '.w' in clean_line:
                 print(f"Line {i+1}: {line.strip()}")
        else:
            print(f"Line {i+1}: {line.strip()}")
